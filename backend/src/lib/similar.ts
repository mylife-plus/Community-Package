/**
 * Similar feedback search: bge-m3 embeddings in a Vectorize index.
 *
 * One vector per feedback. Vector ID = feedback ID, namespace = app ID, so
 * a query only ever returns feedback from the same app. The app ID, type
 * and number are also kept as metadata.
 */

/** Workers AI embedding model: multilingual, 1024 dimensions. */
export const EMBEDDING_MODEL = '@cf/baai/bge-m3';

/** How many matches a search returns at most. */
export const SIMILAR_TOP_K = 5;

/**
 * Lowest cosine score that counts as similar. Picked from German and
 * English samples on test data: the same idea in the other language scored
 * 0.73 to 0.91 (0.62 to 0.65 for two-word fragments), unrelated text at
 * most 0.63. Lowered from 0.63 after the M2 test on production data: loose
 * paraphrases scored 0.59 to 0.62 and were missed; unrelated posts stayed
 * at 0.50 or less.
 */
export const SIMILAR_MIN_SCORE = 0.58;

/** The fields of a feedback row that go into the index. */
export type IndexedFeedback = {
  id: number;
  app_id: string;
  type: string;
  number: number;
  text: string;
};

type EmbeddingOutput = { data?: number[][] };

/** One embedding per text, in the same order. */
export async function embed(ai: Ai, texts: string[]): Promise<number[][]> {
  const output = (await ai.run(EMBEDDING_MODEL, { text: texts })) as EmbeddingOutput;
  const vectors = output.data;
  if (!Array.isArray(vectors) || vectors.length !== texts.length) {
    throw new Error('Unexpected embedding response');
  }
  return vectors;
}

/** Saves (or replaces) the vectors of these feedback items. */
export async function indexFeedback(env: Env, rows: IndexedFeedback[]): Promise<void> {
  if (rows.length === 0) return;
  const vectors = await embed(
    env.AI,
    rows.map((row) => row.text),
  );
  await env.VECTORIZE.upsert(
    rows.map((row, i) => ({
      id: String(row.id),
      values: vectors[i]!,
      namespace: row.app_id,
      metadata: { app_id: row.app_id, type: row.type, number: row.number },
    })),
  );
}

/** Removes the vectors of deleted feedback. */
export async function removeFeedback(env: Env, ids: number[]): Promise<void> {
  if (ids.length === 0) return;
  await env.VECTORIZE.deleteByIds(ids.map(String));
}

/** A match: the feedback ID and its score. */
export type SimilarMatch = { id: number; score: number };

/**
 * Feedback of [appId] with a meaning close to [text], best first: at most
 * [SIMILAR_TOP_K], each scoring at least [SIMILAR_MIN_SCORE].
 *
 * [text] is a post that is not saved yet. It is only embedded, never stored
 * or logged.
 */
export async function findSimilar(env: Env, appId: string, text: string): Promise<SimilarMatch[]> {
  const [vector] = await embed(env.AI, [text]);
  const result = await env.VECTORIZE.query(vector!, {
    topK: SIMILAR_TOP_K,
    namespace: appId,
    returnMetadata: 'none',
  });
  return result.matches
    .filter((match) => match.score >= SIMILAR_MIN_SCORE)
    .map((match) => ({ id: Number(match.id), score: match.score }))
    .filter((match) => Number.isSafeInteger(match.id));
}
