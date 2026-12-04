// Puts every existing feedback into the similar search index: feedback
// posted before the index existed, or whose indexing failed. Safe to run
// again; each run replaces the vectors it writes.
//
//   npm run backfill
//   npm run backfill -- --config wrangler.production.jsonc
//
// Uses wrangler.jsonc (or the --config file, relative to backend/) and your
// `wrangler login`. Reads the feedback from the
// remote D1 database with `wrangler d1 execute --remote`, then embeds it and
// writes it through the AI and VECTORIZE bindings (remote, see
// https://developers.cloudflare.com/workers/local-development/#remote-bindings).
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { getPlatformProxy } from 'wrangler';
import { type IndexedFeedback, indexFeedback } from '../src/lib/similar.ts';

/** Texts per embedding call. */
const BATCH_SIZE = 50;

const root = path.join(import.meta.dirname, '..');
const { values: args } = parseArgs({
  options: { config: { type: 'string', default: 'wrangler.jsonc' } },
});
const configPath = path.resolve(root, args.config);

function databaseName(): string {
  const json = readFileSync(configPath, 'utf8')
    .split('\n')
    .filter((line) => !line.trimStart().startsWith('//'))
    .join('\n')
    .replace(/,(\s*[}\]])/g, '$1');
  const name = JSON.parse(json).d1_databases?.[0]?.database_name;
  if (typeof name !== 'string') throw new Error(`No D1 database in ${configPath}`);
  return name;
}

function readFeedback(): IndexedFeedback[] {
  const output = execFileSync(
    'npx',
    [
      'wrangler',
      'd1',
      'execute',
      databaseName(),
      '--remote',
      '--config',
      configPath,
      '--json',
      '--command',
      'SELECT id, app_id, type, number, text FROM feedback ORDER BY id',
    ],
    { cwd: root, encoding: 'utf8', maxBuffer: 256 * 1024 * 1024, stdio: ['ignore', 'pipe', 'inherit'] },
  );
  const [result] = JSON.parse(output) as { results: IndexedFeedback[] }[];
  if (!result) throw new Error('Unexpected wrangler d1 output');
  return result.results;
}

const rows = readFeedback();
console.log(`Feedback to index: ${rows.length}`);

const proxy = await getPlatformProxy<Env>({ configPath, persist: false });
try {
  for (let start = 0; start < rows.length; start += BATCH_SIZE) {
    const batch = rows.slice(start, start + BATCH_SIZE);
    await indexFeedback(proxy.env, batch);
    console.log(`Indexed ${start + batch.length} / ${rows.length}`);
  }
  console.log('Done. New vectors can take a few seconds to show up in searches.');
} finally {
  await proxy.dispose();
}
