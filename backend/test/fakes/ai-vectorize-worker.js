// Stand-ins for the Workers AI and Vectorize bindings in tests. Neither has
// a local simulator (https://developers.cloudflare.com/workers/local-development/#remote-bindings),
// and the tests must run without a Cloudflare account. vitest.config.ts
// binds AI and VECTORIZE to the two entrypoints below over RPC.
import { WorkerEntrypoint } from 'cloudflare:workers';

const DIMENSIONS = 1024;

/** Every text the fake model was asked to embed, for assertions. */
const embedded = [];
/** Vectors by namespace, then by ID. */
const namespaces = new Map();
let failNextEmbed = null;

// A bag of words hashed into the vector, then normalised: texts that share
// words score high, texts that share none score 0. Enough to test the
// plumbing; real meaning (and other languages) needs the real model.
function fakeEmbedding(text) {
  const vector = new Array(DIMENSIONS).fill(0);
  for (const word of text.toLowerCase().match(/[\p{L}\p{N}]+/gu) ?? []) {
    let hash = 0;
    for (const ch of word) hash = (hash * 31 + ch.codePointAt(0)) >>> 0;
    vector[hash % DIMENSIONS] += 1;
  }
  const length = Math.hypot(...vector) || 1;
  return vector.map((v) => v / length);
}

function cosine(a, b) {
  let dot = 0;
  for (let i = 0; i < a.length; i++) dot += a[i] * b[i];
  return dot;
}

/** Every translation asked for: { text, source_lang, target_lang, model }, one per text. */
const translations = [];
/** Every request to the chat model, as sent. */
const modelInputs = [];
let failNextTranslations = 0;
let translateDelayMs = 0;
/** Answers the chat model gives next instead of translating, in order. */
const scriptedAnswers = [];

const CHAT_MODEL = '@cf/google/gemma-4-26b-a4b-it';
const LANGUAGE_CODES = new Map(
  ['en', 'de', 'es', 'fr', 'pt', 'it', 'nl'].map((code) => [new Intl.DisplayNames(['en'], { type: 'language' }).of(code), code]),
);

// "[de] text": shows which language a text was translated into. A text
// starting with "same:" comes back unchanged, like a name or a number; one
// starting with "Padded" comes back with three words added; one starting
// with "empty:" comes back blank.
function fakeTranslation(input) {
  if (input.text.startsWith('same:')) return input.text;
  if (input.text.startsWith('empty:')) return '';
  // A single word the model pads out with words of its own.
  if (input.text.startsWith('Padded')) return `${input.text} ist sehr gut`;
  return `[${input.target_lang}] ${input.text}`;
}

export class FakeAi extends WorkerEntrypoint {
  async run(model, input) {
    if (model === '@cf/meta/m2m100-1.2b') return this.translate(input);
    if (model === CHAT_MODEL) return this.chat(input);
    if (model !== '@cf/baai/bge-m3') throw new Error(`Unexpected model ${model}`);
    const texts = Array.isArray(input.text) ? input.text : [input.text];
    embedded.push(...texts);
    if (failNextEmbed) {
      const message = failNextEmbed;
      failNextEmbed = null;
      throw new Error(message);
    }
    return { shape: [texts.length, DIMENSIONS], data: texts.map(fakeEmbedding) };
  }

  async translate(input) {
    translations.push({ text: input.text, source_lang: input.source_lang, target_lang: input.target_lang, model: '@cf/meta/m2m100-1.2b' });
    if (translateDelayMs > 0) await new Promise((resolve) => setTimeout(resolve, translateDelayMs));
    if (failNextTranslations > 0) {
      failNextTranslations--;
      throw new Error('Translation failed');
    }
    return { translated_text: fakeTranslation(input) };
  }

  // The chat model: a JSON array of texts in, the same array translated
  // the way fakeTranslation does it out, in the shape Workers AI answers.
  async chat(input) {
    modelInputs.push(input);
    const [, from, to] = input.messages[0].content.match(/Translate from (.+?) to (.+?)\./) ?? [];
    const source_lang = LANGUAGE_CODES.get(from) ?? from;
    const target_lang = LANGUAGE_CODES.get(to) ?? to;
    const parts = JSON.parse(input.messages[1].content);
    for (const text of parts) translations.push({ text, source_lang, target_lang, model: CHAT_MODEL });
    if (translateDelayMs > 0) await new Promise((resolve) => setTimeout(resolve, translateDelayMs));
    if (failNextTranslations > 0) {
      failNextTranslations--;
      throw new Error('Translation failed');
    }
    const content =
      scriptedAnswers.length > 0
        ? scriptedAnswers.shift()
        : JSON.stringify(parts.map((text) => fakeTranslation({ text, target_lang })));
    return {
      object: 'chat.completion',
      choices: [{ index: 0, message: { role: 'assistant', content }, finish_reason: 'stop' }],
      usage: { prompt_tokens: 100, completion_tokens: 20, total_tokens: 120 },
    };
  }

  // Test controls, not part of the real binding.
  translatedInputs() {
    return [...translations];
  }
  /** The requests the chat model got. */
  modelInputs() {
    return [...modelInputs];
  }
  /** The chat model's next answers, as raw text, instead of translating. */
  scriptAnswers(...answers) {
    scriptedAnswers.push(...answers);
  }
  /** The next [count] translation requests (of either model) throw. */
  failNextTranslations(count = 1) {
    failNextTranslations = count;
  }
  /** Every translation takes this long from now on (0 to stop). */
  delayTranslations(ms) {
    translateDelayMs = ms;
  }
  embeddedTexts() {
    return [...embedded];
  }
  /** The next run throws an error with this message. */
  failNext(message) {
    failNextEmbed = message;
  }
}

export class FakeVectorize extends WorkerEntrypoint {
  async upsert(vectors) {
    for (const v of vectors) {
      const ns = v.namespace ?? '';
      if (!namespaces.has(ns)) namespaces.set(ns, new Map());
      namespaces.get(ns).set(v.id, { id: v.id, values: Array.from(v.values), namespace: ns, metadata: v.metadata });
    }
    return { mutationId: crypto.randomUUID() };
  }

  async deleteByIds(ids) {
    for (const ns of namespaces.values()) for (const id of ids) ns.delete(id);
    return { mutationId: crypto.randomUUID() };
  }

  async query(vector, options = {}) {
    const topK = options.topK ?? 5;
    const pool = [...(namespaces.get(options.namespace ?? '')?.values() ?? [])];
    const matches = pool
      .map((v) => ({ id: v.id, score: cosine(Array.from(vector), v.values), namespace: v.namespace }))
      .sort((a, b) => b.score - a.score)
      .slice(0, topK);
    return { matches, count: matches.length };
  }

  // Test controls, not part of the real binding.
  stored(namespace) {
    return [...(namespaces.get(namespace)?.values() ?? [])].map(({ id, metadata }) => ({ id, metadata }));
  }
  /** Saves a vector for [text] directly, as an index left over from old data would hold. */
  put(namespace, id, text, metadata = {}) {
    return this.upsert([{ id, namespace, values: fakeEmbedding(text), metadata }]);
  }
}

export default {
  fetch() {
    return new Response('fake bindings', { status: 404 });
  },
};
