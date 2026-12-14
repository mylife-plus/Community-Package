import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { cloudflareTest, readD1Migrations } from '@cloudflare/vitest-plugin';
import { defineConfig } from 'vitest/config';

// Tests run on the committed template, so they work the same for everyone.
const template = path.join(import.meta.dirname, 'wrangler.example.jsonc');
const local = path.join(import.meta.dirname, 'wrangler.jsonc');

/// A wrangler config file without its comments.
function readConfig(file: string) {
  const json = readFileSync(file, 'utf8')
    .split('\n')
    // Comments in these files always sit on their own lines.
    .filter((line) => !line.trimStart().startsWith('//'))
    .join('\n')
    .replace(/,(\s*[}\]])/g, '$1');
  return JSON.parse(json);
}

/// The config without the account's own values, for comparing a local
/// wrangler.jsonc with the template. The currency and the daily post limit
/// are the account's own too.
function sharedConfig(file: string): unknown {
  const config = readConfig(file);
  delete config.name;
  for (const db of config.d1_databases ?? []) {
    delete db.database_name;
    delete db.database_id;
  }
  for (const index of config.vectorize ?? []) delete index.index_name;
  if (config.vars) {
    delete config.vars.CURRENCY;
    delete config.vars.DAILY_POST_LIMIT;
  }
  return config;
}

// A deploy uses wrangler.jsonc; a binding or limit changed in only one of
// the two files would test one thing and deploy another.
if (existsSync(local)) {
  const a = JSON.stringify(sharedConfig(template));
  const b = JSON.stringify(sharedConfig(local));
  if (a !== b) {
    throw new Error(
      'wrangler.jsonc and wrangler.example.jsonc differ in more than the Worker name, CURRENCY, ' +
        'DAILY_POST_LIMIT, the D1 database and the Vectorize index. Make the same change in both files.',
    );
  }
}

// The template minus Workers AI and Vectorize, which only run on Cloudflare
// and would win over the fakes bound below. Paths made absolute, because
// the copy lives elsewhere.
function testConfigPath(): string {
  const config = readConfig(template);
  delete config.ai;
  delete config.vectorize;
  // The admin secrets come from the bindings below, not from .dev.vars.
  delete config.secrets;
  config.main = path.join(import.meta.dirname, config.main);
  for (const db of config.d1_databases ?? []) db.migrations_dir = path.join(import.meta.dirname, db.migrations_dir);
  const dir = path.join(import.meta.dirname, '.wrangler', 'test');
  mkdirSync(dir, { recursive: true });
  const file = path.join(dir, 'wrangler.test.json');
  writeFileSync(file, JSON.stringify(config, null, 2));
  return file;
}

export default defineConfig({
  plugins: [
    cloudflareTest(async () => {
      const migrations = await readD1Migrations(path.join(import.meta.dirname, 'migrations'));
      return {
        wrangler: { configPath: testConfigPath() },
        // Workers AI and Vectorize only run on Cloudflare. The tests use
        // test/fakes/ai-vectorize-worker.js instead, so they need no account.
        remoteBindings: false,
        miniflare: {
          bindings: {
            // Test-only binding, read by test/apply-migrations.ts.
            TEST_MIGRATIONS: migrations,
            // Made-up admin secrets for the tests (test/admin.test.ts).
            ADMIN_EMAIL: 'admin@example.com',
            ADMIN_PASSWORD: 'test-password',
            JWT_SECRET: 'test-jwt-secret-that-is-long-enough-for-hs256',
            // Made-up Stripe key; test/tips.test.ts fakes Stripe's API.
            STRIPE_SECRET_KEY: 'rk_test_fake',
          },
          serviceBindings: {
            AI: { name: 'fake-bindings', entrypoint: 'FakeAi' },
            VECTORIZE: { name: 'fake-bindings', entrypoint: 'FakeVectorize' },
          },
          workers: [
            {
              name: 'fake-bindings',
              modules: true,
              scriptPath: path.join(import.meta.dirname, 'test/fakes/ai-vectorize-worker.js'),
              compatibilityDate: '2026-11-04',
            },
          ],
        },
      };
    }),
  ],
  test: {
    setupFiles: ['./test/apply-migrations.ts'],
  },
});
