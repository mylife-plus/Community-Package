import { env, exports } from 'cloudflare:workers';
import { beforeAll, describe, expect, it, vi } from 'vitest';
import { problemText } from '../src/lib/feedback';
import { MAX_NEW_TRANSLATIONS, TRANSLATION_WAIT_MS, padded, sourceHash, worthTranslating } from '../src/lib/translate';

// AI is the fake in test/fakes/ai-vectorize-worker.js: it translates
// "text" into "[de] text", and "same:…" into itself.
type TranslateInput = { text: string; source_lang: string; target_lang: string };
type FakeAi = {
  translatedInputs(): Promise<TranslateInput[]>;
  failNextTranslations(count?: number): Promise<void>;
  delayTranslations(ms: number): Promise<void>;
};
const fakeAi = env.AI as unknown as FakeAi;

const BASE = 'https://example.com/v1';

type Translation = { text: string; description: string | null; steps: string[] | null } | null;
type Item = Record<string, unknown> & {
  number: number;
  text: string;
  translation: Translation;
  translationPending: boolean;
};
type Comment = Record<string, unknown> & {
  id: number;
  text: string;
  translatedText: string | null;
  translationPending: boolean;
  replies: Comment[];
};

function request(method: string, path: string, { lang, anonId, body }: { lang?: string; anonId?: string; body?: unknown } = {}) {
  const headers: Record<string, string> = { 'X-App-Id': 'inventory' };
  if (anonId) headers['X-Anon-Id'] = anonId;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const url = `${BASE}${path}${lang ? `${path.includes('?') ? '&' : '?'}lang=${lang}` : ''}`;
  return exports.default.fetch(url, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
}

async function post(body: Record<string, unknown>, lang: string): Promise<Item> {
  const res = await request('POST', '/feedback', { lang, anonId: crypto.randomUUID(), body });
  expect(res.status).toBe(201);
  return (await res.json()) as Item;
}

async function detail(number: number, lang?: string): Promise<Item> {
  const res = await request('GET', `/feedback/${number}`, { lang });
  expect(res.status).toBe(200);
  return (await res.json()) as Item;
}

async function comments(number: number, lang: string): Promise<Comment[]> {
  const res = await request('GET', `/feedback/${number}/comments`, { lang });
  expect(res.status).toBe(200);
  return ((await res.json()) as { items: Comment[] }).items;
}

async function comment(number: number, text: string, lang: string, parentId?: number) {
  const res = await request('POST', `/feedback/${number}/comments`, {
    lang,
    anonId: crypto.randomUUID(),
    body: { text, parentId },
  });
  expect(res.status).toBe(201);
  return (await res.json()) as { comment: Comment; feedback: Item };
}

/** How often the model was asked for [text] into [target]. */
async function calls(text: string, target: string) {
  return (await fakeAi.translatedInputs()).filter((i) => i.text === text && i.target_lang === target).length;
}

async function saved(lang: string, text: string, target: string) {
  const row = await env.DB.prepare('SELECT text FROM translations WHERE source_hash = ?1 AND target_lang = ?2')
    .bind(await sourceHash(lang, text), target)
    .first<{ text: string }>();
  return row?.text ?? null;
}

beforeAll(async () => {
  await env.DB.prepare("INSERT INTO apps (id, name, next_number) VALUES ('inventory', 'Inventory', 1)").run();
});

describe('translation of feedback', () => {
  it('shows a post in the reader language, translated once and saved', async () => {
    const { number } = await post({ type: 'idea', text: 'Regale nach Farbe sortieren' }, 'de');

    const first = await detail(number, 'en');
    expect(first.text).toBe('Regale nach Farbe sortieren');
    expect(first.translation).toEqual({ text: '[en] Regale nach Farbe sortieren', description: null, steps: null });
    expect(first.translationPending).toBe(false);

    // The list and a second read come from the saved translation.
    const res = await request('GET', '/feedback', { lang: 'en' });
    const { items } = (await res.json()) as { items: Item[] };
    expect(items.find((i) => i.number === number)?.translation?.text).toBe('[en] Regale nach Farbe sortieren');
    await detail(number, 'en');
    expect(await calls('Regale nach Farbe sortieren', 'en')).toBe(1);
    expect((await fakeAi.translatedInputs()).find((i) => i.text === 'Regale nach Farbe sortieren')).toMatchObject({
      source_lang: 'de',
      target_lang: 'en',
    });
    expect(await saved('de', 'Regale nach Farbe sortieren', 'en')).toBe('[en] Regale nach Farbe sortieren');

    // Another reader language is its own translation.
    expect((await detail(number, 'fr')).translation?.text).toBe('[fr] Regale nach Farbe sortieren');
  });

  it('does not translate for a reader in the author language, or without ?lang=', async () => {
    const { number } = await post({ type: 'idea', text: 'Nur auf Deutsch lesen' }, 'de');
    expect(await detail(number, 'de')).toMatchObject({ translation: null, translationPending: false });
    expect(await detail(number)).toMatchObject({ translation: null, translationPending: false });
    expect(await calls('Nur auf Deutsch lesen', 'de')).toBe(0);
  });

  it('keys a translation by the source language too', async () => {
    const a = await post({ type: 'idea', text: 'Mode sombre' }, 'fr');
    const b = await post({ type: 'idea', text: 'Mode sombre' }, 'de');
    await detail(a.number, 'en');
    await detail(b.number, 'en');
    expect(await calls('Mode sombre', 'en')).toBe(2);
    expect(await saved('fr', 'Mode sombre', 'en')).not.toBeNull();
    expect(await saved('de', 'Mode sombre', 'en')).not.toBeNull();
  });

  it('translates a Problem description and each step, and keeps the screen path', async () => {
    const { number } = await post(
      {
        type: 'problem',
        description: 'App stürzt ab',
        steps: ['Plus tippen', 'Foto wählen'],
        screenPath: 'Inventory > Sell Item',
      },
      'de',
    );
    const item = await detail(number, 'en');
    expect(item.screenPath).toBe('Inventory > Sell Item');
    expect(item.steps).toEqual(['Plus tippen', 'Foto wählen']);
    expect(item.translation).toEqual({
      text: problemText('[en] App stürzt ab', ['[en] Plus tippen', '[en] Foto wählen']),
      description: '[en] App stürzt ab',
      steps: ['[en] Plus tippen', '[en] Foto wählen'],
    });
  });

  it('translates an older Problem saved without a description', async () => {
    const { number } = await post({ type: 'problem', description: 'Alt', steps: ['Liste öffnen'] }, 'de');
    await env.DB.prepare("UPDATE feedback SET description = NULL, text = ?1 WHERE app_id = 'inventory' AND number = ?2")
      .bind(problemText(null, ['Liste öffnen']), number)
      .run();
    expect((await detail(number, 'en')).translation).toEqual({
      text: '1. [en] Liste öffnen',
      description: null,
      steps: ['[en] Liste öffnen'],
    });
  });

  it('shows nothing extra when the translation only repeats the text', async () => {
    const { number } = await post({ type: 'idea', text: 'same: iPhone 17' }, 'de');
    expect(await detail(number, 'en')).toMatchObject({ translation: null, translationPending: false });
    await detail(number, 'en');
    // Saved anyway, so it is not asked for again.
    expect(await calls('same: iPhone 17', 'en')).toBe(1);
  });

  it('shows the original when translating fails, saves nothing, and tries again on the next read', async () => {
    const { number } = await post({ type: 'idea', text: 'Fehler beim Übersetzen' }, 'de');
    await fakeAi.failNextTranslations(1);
    expect(await detail(number, 'en')).toMatchObject({
      text: 'Fehler beim Übersetzen',
      translation: null,
      translationPending: false,
    });
    expect(await saved('de', 'Fehler beim Übersetzen', 'en')).toBeNull();

    expect((await detail(number, 'en')).translation?.text).toBe('[en] Fehler beim Übersetzen');
    expect(await calls('Fehler beim Übersetzen', 'en')).toBe(2);
  });

  it('shows the original when the translation comes back empty, saves nothing, and tries again', async () => {
    const { number } = await post({ type: 'idea', text: 'empty: leere Antwort' }, 'de');
    expect(await detail(number, 'en')).toMatchObject({
      text: 'empty: leere Antwort',
      translation: null,
      translationPending: false,
    });
    expect(await saved('de', 'empty: leere Antwort', 'en')).toBeNull();

    await detail(number, 'en');
    expect(await calls('empty: leere Antwort', 'en')).toBe(2);
  });

  it(
    'answers in the original when translating is slow, then saves it for the next read',
    async () => {
      const { number } = await post({ type: 'idea', text: 'Langsame Übersetzung' }, 'de');
      await fakeAi.delayTranslations(TRANSLATION_WAIT_MS + 1000);
      try {
        const started = Date.now();
        const first = await detail(number, 'en');
        expect(Date.now() - started).toBeLessThan(TRANSLATION_WAIT_MS + 900);
        expect(first).toMatchObject({ translation: null, translationPending: true });
      } finally {
        await fakeAi.delayTranslations(0);
      }
      // Finishes after the response.
      await vi.waitFor(async () => expect(await saved('de', 'Langsame Übersetzung', 'en')).not.toBeNull(), {
        timeout: 5000,
        interval: 100,
      });
      expect(await detail(number, 'en')).toMatchObject({
        translation: { text: '[en] Langsame Übersetzung' },
        translationPending: false,
      });
      expect(await calls('Langsame Übersetzung', 'en')).toBe(1);
    },
    10_000,
  );

  it(`starts at most ${MAX_NEW_TRANSLATIONS} new translations per response`, async () => {
    const steps = (n: number) => Array.from({ length: 10 }, (_, i) => `Grenze ${n} Schritt ${i + 1}`);
    const posted: Item[] = [];
    for (let n = 1; n <= 4; n++) {
      posted.push(await post({ type: 'problem', description: `Grenze ${n}`, steps: steps(n) }, 'de'));
    }
    const all = posted.flatMap((p) => [p.description as string, ...(p.steps as string[])]);
    const asked = async () => (await fakeAi.translatedInputs()).filter((i) => all.includes(i.text)).length;

    const page = async () => {
      const res = await request('GET', '/feedback', { lang: 'es' });
      const { items } = (await res.json()) as { items: Item[] };
      return items.filter((i) => posted.some((p) => p.number === i.number));
    };
    const first = await page();
    expect(await asked()).toBe(MAX_NEW_TRANSLATIONS);
    expect(first.some((i) => i.translationPending)).toBe(true);

    const second = await page();
    expect(await asked()).toBe(44);
    expect(second.every((i) => !i.translationPending && i.translation !== null)).toBe(true);
  });

  it('keeps the translation on the item a heart answers with', async () => {
    const { number } = await post({ type: 'idea', text: 'Herz behalten' }, 'de');
    const res = await request('PUT', `/feedback/${number}/reaction`, { lang: 'en', anonId: crypto.randomUUID() });
    expect(res.status).toBe(200);
    expect(((await res.json()) as Item).translation?.text).toBe('[en] Herz behalten');
  });

  it('translates feedback on the Costs tab', async () => {
    const { number } = await post({ type: 'idea', text: 'Kosten anzeigen' }, 'de');
    await env.DB.prepare("UPDATE feedback SET cost_cents = 500 WHERE app_id = 'inventory' AND number = ?1").bind(number).run();
    const res = await request('GET', '/costs', { lang: 'en' });
    const { items } = (await res.json()) as { items: Item[] };
    expect(items.find((i) => i.number === number)?.translation?.text).toBe('[en] Kosten anzeigen');
  });

  it('translates the text again after an edit', async () => {
    const anonId = crypto.randomUUID();
    const created = await request('POST', '/feedback', { lang: 'de', anonId, body: { type: 'idea', text: 'Vorher' } });
    const { number } = (await created.json()) as Item;
    expect((await detail(number, 'en')).translation?.text).toBe('[en] Vorher');
    const edited = await request('PATCH', `/feedback/${number}`, { lang: 'de', anonId, body: { text: 'Nachher' } });
    expect(edited.status).toBe(200);
    expect((await detail(number, 'en')).translation?.text).toBe('[en] Nachher');
  });
});

describe('texts kept as written', () => {
  it('keeps texts without letters: numbers, emoji, punctuation', async () => {
    for (const text of ['11', '🎉🎉', '?!', '12.5 %']) {
      const { number } = await post({ type: 'idea', text }, 'de');
      expect(await detail(number, 'en')).toMatchObject({ translation: null, translationPending: false });
      expect(await calls(text, 'en')).toBe(0);
    }
  });

  it('keeps texts with fewer than 3 letters', async () => {
    for (const text of ['A', 'OK', '#2', 'Ja 👍']) {
      const { number } = await post({ type: 'idea', text }, 'de');
      expect(await detail(number, 'en')).toMatchObject({ translation: null, translationPending: false });
      expect(await calls(text, 'en')).toBe(0);
    }
    // 3 letters is enough.
    const { number } = await post({ type: 'idea', text: 'Neu' }, 'de');
    expect((await detail(number, 'en')).translation?.text).toBe('[en] Neu');
  });

  it('applies the letter rules to each Problem step and comment', async () => {
    const { number } = await post({ type: 'problem', description: 'Kaputt', steps: ['Liste öffnen', '2'] }, 'de');
    expect((await detail(number, 'en')).translation?.steps).toEqual(['[en] Liste öffnen', '2']);
    await comment(number, 'OK', 'de');
    const [thread] = await comments(number, 'en');
    expect(thread).toMatchObject({ text: 'OK', translatedText: null, translationPending: false });
  });

  it('drops a single word that comes back as more than two words, and does not save it', async () => {
    const { number } = await post({ type: 'idea', text: 'Padded' }, 'de');
    expect(await detail(number, 'en')).toMatchObject({ translation: null, translationPending: false });
    expect(await saved('de', 'Padded', 'en')).toBeNull();
  });

  it('keeps a translation of several words for a text of several words', async () => {
    const { number } = await post({ type: 'idea', text: 'Padded text' }, 'de');
    expect((await detail(number, 'en')).translation?.text).toBe('Padded text ist sehr gut');
  });

  it('checks the rules on their own', () => {
    expect(worthTranslating('11')).toBe(false);
    expect(worthTranslating('OK')).toBe(false);
    expect(worthTranslating('Neu')).toBe(true);
    expect(worthTranslating('Ärger')).toBe(true);
    expect(padded('Idee', 'Idea is good')).toBe(true);
    expect(padded('Idee', 'An idea')).toBe(false);
    expect(padded('Gute Idee', 'A very good idea')).toBe(false);
  });
});

describe('translation of comments', () => {
  it('translates comments and replies, but not deleted placeholders', async () => {
    const { number } = await post({ type: 'idea', text: 'Kommentare übersetzen' }, 'de');
    const top = await comment(number, 'Gute Idee', 'de');
    // The author writes in their own language: nothing to translate for them.
    expect(top.comment).toMatchObject({ translatedText: null, translationPending: false });
    expect(top.feedback.translation).toBeNull();
    await comment(number, 'Ich auch', 'de', top.comment.id);
    await comment(number, 'Me too', 'en', top.comment.id);

    const [thread] = await comments(number, 'en');
    expect(thread).toMatchObject({ text: 'Gute Idee', translatedText: '[en] Gute Idee', translationPending: false });
    expect(thread!.replies.map((r) => [r.text, r.translatedText])).toEqual([
      ['Ich auch', '[en] Ich auch'],
      ['Me too', null],
    ]);
    expect(await calls('Me too', 'en')).toBe(0);

    // A top-level comment with replies stays as an empty placeholder.
    const deleted = await env.DB.prepare('UPDATE comments SET deleted_at = 1, text = ?2 WHERE id = ?1')
      .bind(top.comment.id, 'Gelöscht')
      .run();
    expect(deleted.success).toBe(true);
    const [placeholder] = await comments(number, 'en');
    expect(placeholder).toMatchObject({ text: '', translatedText: null, translationPending: false });
    expect(await calls('Gelöscht', 'en')).toBe(0);
  });

  it('answers a new comment with the feedback in the reader language', async () => {
    const { number } = await post({ type: 'idea', text: 'Antwort mit Übersetzung' }, 'de');
    const { comment: c, feedback } = await comment(number, 'Nice', 'en');
    expect(c.translatedText).toBeNull();
    expect(feedback.translation?.text).toBe('[en] Antwort mit Übersetzung');
  });
});
