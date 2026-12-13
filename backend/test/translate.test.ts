import { env, exports } from 'cloudflare:workers';
import { beforeAll, describe, expect, it, vi } from 'vitest';
import { problemText } from '../src/lib/feedback';
import {
  APP_DESCRIPTIONS,
  FALLBACK_TRANSLATION_MODEL,
  MAX_NEW_TRANSLATIONS,
  MAX_OUTPUT_TOKENS,
  TRANSLATION_MODEL,
  TRANSLATION_WAIT_MS,
  type TranslationApp,
  padded,
  readModelAnswer,
  sourceHash,
  translationPrompt,
  worthTranslating,
} from '../src/lib/translate';

// AI is the fake in test/fakes/ai-vectorize-worker.js: both models
// translate "text" into "[de] text", and "same:…" into itself.
type TranslateInput = { text: string; source_lang: string; target_lang: string; model: string };
type ModelInput = {
  messages: { role: string; content: string }[];
  temperature: number;
  max_tokens: number;
  chat_template_kwargs: { enable_thinking: boolean };
};
type FakeAi = {
  translatedInputs(): Promise<TranslateInput[]>;
  modelInputs(): Promise<ModelInput[]>;
  scriptAnswers(...answers: string[]): Promise<void>;
  failNextTranslations(count?: number): Promise<void>;
  delayTranslations(ms: number): Promise<void>;
};
const fakeAi = env.AI as unknown as FakeAi;

const BASE = 'https://example.com/v1';

const INVENTORY: TranslationApp = { name: 'Inventory', description: 'an inventory app' };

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

function request(
  method: string,
  path: string,
  { lang, anonId, body, app = 'inventory' }: { lang?: string; anonId?: string; body?: unknown; app?: string } = {},
) {
  const headers: Record<string, string> = { 'X-App-Id': app };
  if (anonId) headers['X-Anon-Id'] = anonId;
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const url = `${BASE}${path}${lang ? `${path.includes('?') ? '&' : '?'}lang=${lang}` : ''}`;
  return exports.default.fetch(url, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
}

async function post(body: Record<string, unknown>, lang: string, app?: string): Promise<Item> {
  const res = await request('POST', '/feedback', { lang, anonId: crypto.randomUUID(), body, app });
  expect(res.status).toBe(201);
  return (await res.json()) as Item;
}

async function detail(number: number, lang?: string, app?: string): Promise<Item> {
  const res = await request('GET', `/feedback/${number}`, { lang, app });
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

/** How often [model] was asked for [text] into [target]. */
async function calls(text: string, target: string, model = TRANSLATION_MODEL) {
  return (await fakeAi.translatedInputs()).filter((i) => i.text === text && i.target_lang === target && i.model === model)
    .length;
}

async function saved(lang: string, text: string, target: string, app = 'inventory') {
  const row = await env.DB.prepare('SELECT text FROM translations WHERE source_hash = ?1 AND target_lang = ?2')
    .bind(await sourceHash(app, lang, text), target)
    .first<{ text: string }>();
  return row?.text ?? null;
}

beforeAll(async () => {
  await env.DB.prepare(
    "INSERT INTO apps (id, name, next_number) VALUES ('inventory', 'Inventory', 1), ('spacetime', 'SpaceTime', 1), ('otherapp', 'Other', 1)",
  ).run();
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

  // Johannes, round 3: steps like "Speichern tippen" need the description
  // as context, and must come back in the same order and number.
  it('translates a Problem description and its steps in one request, and saves them once', async () => {
    const { number } = await post(
      { type: 'problem', description: 'Menge springt auf 0', steps: ['Artikel öffnen', 'Menge auf 5 ändern', 'Speichern tippen'] },
      'de',
    );
    const before = (await fakeAi.modelInputs()).length;
    expect((await detail(number, 'en')).translation?.steps).toEqual([
      '[en] Artikel öffnen',
      '[en] Menge auf 5 ändern',
      '[en] Speichern tippen',
    ]);
    const inputs = (await fakeAi.modelInputs()).slice(before);
    expect(inputs).toHaveLength(1);
    expect(JSON.parse(inputs[0]!.messages[1]!.content)).toEqual([
      'Menge springt auf 0',
      'Artikel öffnen',
      'Menge auf 5 ändern',
      'Speichern tippen',
    ]);
    expect(inputs[0]!.messages[0]!.content).toBe(translationPrompt('de', 'en', 4, true, INVENTORY));

    // Saved as one: the next read asks for nothing.
    await detail(number, 'en');
    expect((await fakeAi.modelInputs()).length).toBe(before + 1);
    const { results } = await env.DB.prepare('SELECT text FROM translations WHERE text LIKE ?1').bind('%Speichern tippen%').all();
    expect(results.map((r) => JSON.parse(r.text as string))).toEqual([
      ['[en] Menge springt auf 0', '[en] Artikel öffnen', '[en] Menge auf 5 ändern', '[en] Speichern tippen'],
    ]);
  });

  it('tells the model which app the texts are about, by the name in the apps table', async () => {
    const inInventory = await post({ type: 'idea', text: 'Artikel nach Farbe sortieren' }, 'de');
    await detail(inInventory.number, 'en');
    expect((await fakeAi.modelInputs()).at(-1)!.messages[0]!.content).toContain(
      'The strings are user feedback about the app Inventory, an inventory app. Translate each word with the meaning it has in that app.',
    );

    const inSpaceTime = await post({ type: 'idea', text: 'Orte nach Farbe sortieren' }, 'de', 'spacetime');
    await detail(inSpaceTime.number, 'en', 'spacetime');
    const spaceTime = (await fakeAi.modelInputs()).at(-1)!;
    expect(spaceTime.messages[0]!.content).toBe(
      translationPrompt('de', 'en', 1, false, { name: 'SpaceTime', description: APP_DESCRIPTIONS.spacetime! }),
    );
    expect(spaceTime.messages[0]!.content).toContain('about the app SpaceTime, a map app for memories and places.');

    // An app without a description is named only.
    const inOther = await post({ type: 'idea', text: 'Andere App testen' }, 'de', 'otherapp');
    await detail(inOther.number, 'en', 'otherapp');
    expect((await fakeAi.modelInputs()).at(-1)!.messages[0]!.content).toContain('about the app Other. Translate each word');
  });

  it('keys a translation by the app too', async () => {
    const a = await post({ type: 'idea', text: 'Artikel suchen' }, 'de');
    const b = await post({ type: 'idea', text: 'Artikel suchen' }, 'de', 'spacetime');
    await detail(a.number, 'en');
    await detail(b.number, 'en', 'spacetime');
    expect(await calls('Artikel suchen', 'en')).toBe(2);
    expect(await saved('de', 'Artikel suchen', 'en')).not.toBeNull();
    expect(await saved('de', 'Artikel suchen', 'en', 'spacetime')).not.toBeNull();
  });

  it('asks the new model without thinking, at temperature 0, with a cap on the answer', async () => {
    const { number } = await post({ type: 'idea', text: 'Einstellungen prüfen' }, 'de');
    await detail(number, 'fr');
    const input = (await fakeAi.modelInputs()).at(-1)!;
    expect(input).toMatchObject({ temperature: 0, chat_template_kwargs: { enable_thinking: false } });
    expect(input.max_tokens).toBeLessThanOrEqual(MAX_OUTPUT_TOKENS);
    expect(input.messages[0]!.content).toBe(translationPrompt('de', 'fr', 1, false, INVENTORY));
    expect(input.messages[0]!.content).toContain('Translate from German to French.');
    expect(JSON.parse(input.messages[1]!.content)).toEqual(['Einstellungen prüfen']);
  });

  it.each([
    ['not JSON', 'Here is the translation: [en] Ausweich'],
    ['another count', '["[en] Ausweich", "extra"]'],
    ['an empty string', '[""]'],
    ['a runaway', JSON.stringify(['[en] Ausweich '.repeat(20)])],
  ])('uses the old model when the answer is %s', async (_, answer) => {
    const text = `Ausweich ${crypto.randomUUID().slice(0, 8)}`;
    const { number } = await post({ type: 'idea', text }, 'de');
    vi.spyOn(console, 'error').mockImplementation(() => {});
    await fakeAi.scriptAnswers(answer);
    expect((await detail(number, 'en')).translation?.text).toBe(`[en] ${text}`);
    expect(await calls(text, 'en', FALLBACK_TRANSLATION_MODEL)).toBe(1);
  });

  it('with the old model, translates a Problem part by part; a part that fails is tried again next time', async () => {
    const { number } = await post({ type: 'problem', description: 'Teilweise kaputt', steps: ['empty: Schritt', 'Liste öffnen'] }, 'de');
    vi.spyOn(console, 'error').mockImplementation(() => {});
    await fakeAi.scriptAnswers('nope');
    expect((await detail(number, 'en')).translation).toEqual({
      text: problemText('[en] Teilweise kaputt', ['empty: Schritt', '[en] Liste öffnen']),
      description: '[en] Teilweise kaputt',
      steps: ['empty: Schritt', '[en] Liste öffnen'],
    });
    const before = (await fakeAi.modelInputs()).length;
    await detail(number, 'en');
    expect((await fakeAi.modelInputs()).length).toBe(before + 1);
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

  it('shows the original when both models fail, saves nothing, and tries again on the next read', async () => {
    const { number } = await post({ type: 'idea', text: 'Fehler beim Übersetzen' }, 'de');
    await fakeAi.failNextTranslations(2);
    expect(await detail(number, 'en')).toMatchObject({
      text: 'Fehler beim Übersetzen',
      translation: null,
      translationPending: false,
    });
    expect(await saved('de', 'Fehler beim Übersetzen', 'en')).toBeNull();

    expect((await detail(number, 'en')).translation?.text).toBe('[en] Fehler beim Übersetzen');
    expect(await calls('Fehler beim Übersetzen', 'en')).toBe(2);
    expect(await calls('Fehler beim Übersetzen', 'en', FALLBACK_TRANSLATION_MODEL)).toBe(1);
  });

  it('falls back to the old model when the new one fails, and saves its translation', async () => {
    const { number } = await post({ type: 'idea', text: 'Ersatz Modell' }, 'de');
    vi.spyOn(console, 'error').mockImplementation(() => {});
    await fakeAi.failNextTranslations(1);
    expect((await detail(number, 'en')).translation?.text).toBe('[en] Ersatz Modell');
    expect(await calls('Ersatz Modell', 'en', FALLBACK_TRANSLATION_MODEL)).toBe(1);
    expect(await saved('de', 'Ersatz Modell', 'en')).toBe('[en] Ersatz Modell');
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
    // A page has at most 20 posts, so a thread with many replies.
    const { number } = await post({ type: 'idea', text: 'same: Grenze' }, 'de');
    const { comment: thread } = await comment(number, 'Grenze Anfang', 'de');
    const texts = ['Grenze Anfang'];
    for (let n = 1; n <= MAX_NEW_TRANSLATIONS + 3; n++) {
      texts.push(`Grenze Antwort ${n}`);
      await comment(number, `Grenze Antwort ${n}`, 'de', thread.id);
    }
    const asked = async () => (await fakeAi.translatedInputs()).filter((i) => texts.includes(i.text)).length;
    const pending = (threads: Comment[]) => threads.flatMap((c) => [c, ...c.replies]).some((c) => c.translationPending);

    expect(pending(await comments(number, 'es'))).toBe(true);
    expect(await asked()).toBe(MAX_NEW_TRANSLATIONS);
    expect(pending(await comments(number, 'es'))).toBe(false);
    expect(await asked()).toBe(texts.length);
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

  it('reads the new model\'s answer only when it fits', () => {
    const parts = ['Menge springt auf 0', 'Artikel öffnen', '2'];
    expect(readModelAnswer('["The quantity jumps to 0", "Open item", "two"]', parts)).toEqual([
      'The quantity jumps to 0',
      'Open item',
      '2',
    ]);
    expect(readModelAnswer('```json\n["A", "B", "2"]\n```', parts)).toEqual(['A', 'B', '2']);
    expect(readModelAnswer('["A", "B"]', parts)).toBeNull();
    expect(readModelAnswer('["A", 2, "2"]', parts)).toBeNull();
    expect(readModelAnswer('["A", " ", "2"]', parts)).toBeNull();
    expect(readModelAnswer('{"text": "A"}', parts)).toBeNull();
    expect(readModelAnswer(null, parts)).toBeNull();
    expect(readModelAnswer(JSON.stringify(['x'.repeat(200)]), ['kurz'])).toBeNull();
    expect(readModelAnswer('["Idea is very good"]', ['Idee'])).toBeNull();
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
