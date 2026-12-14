import { Hono } from 'hono';
import { pruneBlocks, pruneNotices } from './lib/blocks';
import { appContext } from './lib/context';
import { prunePostLog } from './lib/dailyLimit';
import { ApiError, errorResponse } from './lib/errors';
import { syncAllTips } from './lib/stripe';
import { admin } from './routes/admin';
import { adminCosts } from './routes/adminCosts';
import { comments } from './routes/comments';
import { costs } from './routes/costs';
import { feedback } from './routes/feedback';
import { health } from './routes/health';
import { me } from './routes/me';
import { similar } from './routes/similar';
import { tips } from './routes/tips';

const app = new Hono<{ Bindings: Env }>().basePath('/v1');

app.route('/health', health);

// Routes that belong to one app need X-App-Id. Listed by path, so unknown
// paths still answer 404 instead of complaining about a missing header.
app.use('/feedback', appContext);
app.use('/feedback/*', appContext);
app.route('/feedback', feedback);
app.use('/comments/*', appContext);
app.route('/comments', comments);
app.use('/me/*', appContext);
app.route('/me', me);
app.use('/similar', appContext);
app.route('/similar', similar);
app.use('/costs', appContext);
app.route('/costs', costs);
app.use('/tips', appContext);
app.route('/tips', tips);
// The login needs no X-App-Id; the admin's feedback routes add it themselves.
app.route('/admin', admin);
app.route('/admin', adminCosts);

app.notFound((c) => errorResponse(c, new ApiError('not_found', 'Not found', 404)));

app.onError((err, c) => {
  if (err instanceof ApiError) return errorResponse(c, err);
  console.error('unhandled error', err);
  return errorResponse(c, new ApiError('server_error', 'Something went wrong', 500));
});

export default {
  fetch: app.fetch,
  // Cron trigger (wrangler config): reads new tips from Stripe, and deletes
  // the notices, blocks and post log entries that are no longer needed.
  async scheduled(_controller, env, ctx) {
    ctx.waitUntil(syncAllTips(env));
    ctx.waitUntil(
      pruneNotices(env.DB).catch((err) => console.error('notices: pruning failed', { err: String(err) })),
    );
    ctx.waitUntil(
      pruneBlocks(env.DB).catch((err) => console.error('blocks: pruning failed', { err: String(err) })),
    );
    ctx.waitUntil(
      prunePostLog(env.DB).catch((err) => console.error('daily limit: pruning failed', { err: String(err) })),
    );
  },
} satisfies ExportedHandler<Env>;
