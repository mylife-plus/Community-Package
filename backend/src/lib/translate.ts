import type { Context } from 'hono';
import type { AppEnv } from './context';

/**
 * Translation of what users write (feedback, Problem descriptions and
 * steps, comments) into the reader's app language, with Workers AI.
 *
 * Each translation is saved in `translations`, keyed by a hash of the
 * source language and text plus the target language, so a text is only
 * translated once. An edit changes the hash, so the edited text is
 * translated again.
 *
 * Reading never waits long: a response waits at most [TRANSLATION_WAIT_MS]
 * for new translations. Whatever is not ready by then is sent in the
 * original, marked pending, and keeps translating after the response
 * (waitUntil), so the next load has it. A failed translation is not saved,
 * so the next load tries again.
 */

/** Workers AI translation model (https://developers.cloudflare.com/workers-ai/models/m2m100-1.2b/). */
export const TRANSLATION_MODEL = '@cf/meta/m2m100-1.2b';

/** Longest a response waits for new translations. */
export const TRANSLATION_WAIT_MS = 1500;

/** Most new translations started for one response. The rest wait for the next load. */
export const MAX_NEW_TRANSLATIONS = 30;

/** D1 allows 100 bound parameters per query; one is the target language. */
const LOOKUP_CHUNK = 90;

const LANG_PATTERN = /^[a-z]{2,3}$/;

/** A text in the reader's language, or null to show the original. */
export type Translated = {
  text: string | null;
  /** Not ready yet: being translated, or waiting for the next load. */
  pending: boolean;
};

type Job = {
  lang: string;
  text: string;
  hash?: string;
  result?: string | null;
  failed?: boolean;
};

const NOT_TRANSLATED: Translated = { text: null, pending: false };

/**
 * Collects the texts of one response, then translates them in one go.
 * Call [want] for each text, [run] once, then [get] for each text.
 */
export class Translator {
  private readonly jobs = new Map<string, Job>();

  /** The reader's language, from `?lang=`. Null (no translation) when missing or malformed. */
  readonly target: string | null;

  constructor(private readonly c: Context<AppEnv>) {
    const lang = c.req.query('lang');
    this.target = lang && LANG_PATTERN.test(lang) ? lang : null;
  }

  /** Asks for [text], written in [lang]. Texts already in the reader's language are skipped. */
  want(lang: string, text: string | null | undefined): void {
    if (!this.needs(lang, text)) return;
    const key = jobKey(lang, text!);
    if (!this.jobs.has(key)) this.jobs.set(key, { lang, text: text! });
  }

  /** [text] in the reader's language, once [run] is done. */
  get(lang: string, text: string | null | undefined): Translated {
    if (!this.needs(lang, text)) return NOT_TRANSLATED;
    const job = this.jobs.get(jobKey(lang, text!));
    if (!job) return NOT_TRANSLATED;
    if (job.result !== undefined) return { text: job.result, pending: false };
    if (job.failed) return NOT_TRANSLATED;
    return { text: null, pending: true };
  }

  /** Reads saved translations, then translates the missing ones within the wait. */
  async run(): Promise<void> {
    const target = this.target;
    if (target === null || this.jobs.size === 0) return;
    const jobs = [...this.jobs.values()];
    await Promise.all(
      jobs.map(async (job) => {
        job.hash = await sourceHash(job.lang, job.text);
      }),
    );

    try {
      await this.readSaved(target, jobs);
    } catch (err) {
      // Without the cache, everything shows in the original this time.
      console.error('translate: lookup failed', { error: errorName(err) });
      for (const job of jobs) job.failed = true;
      return;
    }

    const missing = jobs.filter((job) => job.result === undefined).slice(0, MAX_NEW_TRANSLATIONS);
    if (missing.length === 0) return;
    const work = Promise.all(missing.map((job) => this.translate(target, job)));
    this.c.executionCtx.waitUntil(work);

    let timer: ReturnType<typeof setTimeout> | undefined;
    await Promise.race([
      work,
      new Promise<void>((resolve) => {
        timer = setTimeout(resolve, TRANSLATION_WAIT_MS);
      }),
    ]);
    clearTimeout(timer);
  }

  private needs(lang: string, text: string | null | undefined): boolean {
    return this.target !== null && lang !== this.target && typeof text === 'string' && worthTranslating(text);
  }

  private async readSaved(target: string, jobs: Job[]): Promise<void> {
    const byHash = new Map<string, Job[]>();
    for (const job of jobs) byHash.set(job.hash!, [...(byHash.get(job.hash!) ?? []), job]);
    const hashes = [...byHash.keys()];
    const db = this.c.env.DB;
    const statements = [];
    for (let i = 0; i < hashes.length; i += LOOKUP_CHUNK) {
      const chunk = hashes.slice(i, i + LOOKUP_CHUNK);
      const placeholders = chunk.map((_, j) => `?${j + 2}`).join(', ');
      statements.push(
        db
          .prepare(`SELECT source_hash, text FROM translations WHERE target_lang = ?1 AND source_hash IN (${placeholders})`)
          .bind(target, ...chunk),
      );
    }
    const results = await db.batch<{ source_hash: string; text: string }>(statements);
    for (const result of results) {
      for (const row of result.results) {
        for (const job of byHash.get(row.source_hash) ?? []) job.result = shown(job.text, row.text);
      }
    }
  }

  private async translate(target: string, job: Job): Promise<void> {
    try {
      const output = (await this.c.env.AI.run(TRANSLATION_MODEL, {
        text: job.text,
        source_lang: job.lang,
        target_lang: target,
      })) as { translated_text?: unknown };
      const translated = typeof output.translated_text === 'string' ? output.translated_text.trim() : '';
      if (translated === '') throw new Error('Empty translation');
      if (padded(job.text, translated)) {
        // Not saved, so it is never shown.
        job.failed = true;
        return;
      }
      // Shown even if saving fails; saved so it is translated only once.
      job.result = shown(job.text, translated);
      await this.c.env.DB.prepare(
        'INSERT OR IGNORE INTO translations (source_hash, target_lang, text) VALUES (?1, ?2, ?3)',
      )
        .bind(job.hash, target, translated)
        .run();
    } catch (err) {
      if (job.result === undefined) job.failed = true;
      // Never the text or the error message, which could quote it.
      console.error('translate: failed', { source: job.lang, target, error: errorName(err) });
    }
  }
}

/** A translation that only repeats the source shows nothing (no "Show original"). */
function shown(source: string, translated: string): string | null {
  return translated === source.trim() || padded(source, translated) ? null : translated;
}

/** Texts with fewer letters than this are kept as written. */
export const MIN_LETTERS = 3;

/**
 * Whether [text] goes to the model. Texts with no letters (numbers,
 * emoji, punctuation) or fewer than [MIN_LETTERS] letters ("A", "OK",
 * "#2") are kept as written: the model tends to add words to them
 * ("11" came back as "11 ist").
 */
export function worthTranslating(text: string): boolean {
  return (text.match(/\p{L}/gu)?.length ?? 0) >= MIN_LETTERS;
}

/**
 * A single word that came back as more than two words: the model made
 * something up, so the original stays.
 */
export function padded(source: string, translated: string): boolean {
  return /^\S+$/.test(source.trim()) && translated.trim().split(/\s+/).length > 2;
}

function jobKey(lang: string, text: string): string {
  return `${lang}\n${text}`;
}

/**
 * The `translations.source_hash` of [text] written in [lang]: hex SHA-256
 * of the language, a newline and the text. The language is part of it,
 * because the same words translate differently from another language.
 */
export async function sourceHash(lang: string, text: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(jobKey(lang, text)));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

function errorName(err: unknown): string {
  return err instanceof Error ? err.name : typeof err;
}
