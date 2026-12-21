# community_package

Community feedback screens for the My-life Plus apps (SpaceTime, Inventory, money): feedback list, new feedback, comments, progress, costs and tips. The package talks to a Cloudflare Worker in `backend/`.

Work in progress. Setup and configuration steps for host apps will be added here as the screens land.

## Repository layout

| Path | Contents |
|---|---|
| `lib/` | The Flutter package |
| `test/` | Package tests |
| `backend/` | Cloudflare Worker (Hono, TypeScript), D1 database |

## Package

```bash
flutter pub get
flutter analyze lib test
flutter test
```

Apps need Flutter 3.35.6 or newer. Developing the package itself needs a recent Flutter: its dev tools (`build_runner`, `freezed`, `json_serializable`) need Dart 3.12+.

### Adding it to an app

```dart
// At startup
await CommunityPackage.init(CommunityConfig(
  backendUrl: 'https://<worker>.workers.dev',
  appId: 'inventory',
  privacyPolicyUrl: 'https://example.com/privacy', // optional
  paymentLinkUrl: 'https://buy.stripe.com/...',     // optional: tips (see "Tips")
  screens: [ // optional: the screen picker of Problems and Improvements
    ScreenNode('Inventory', children: [
      ScreenNode('Sell Items', children: [ScreenNode('Add Items')]),
    ]),
    ScreenNode('Settings'),
  ],
  // optional: change some labels (see below)
  labelOverrides: (labels, locale) => labels.copyWith(communityTitle: 'Our Community'),
));

// MaterialApp / GetMaterialApp (optional; without it the labels are English)
localizationsDelegates: [CommunityLocalizations.delegate, ...],

// Settings rows
onTap: () => CommunityPackage.openCommunity(context),   // "Community app"
onTap: () => CommunityPackage.openNewFeedback(context), // "Give feedback"

// Unread dot on the settings icon, and the count on the "Community app" row
// (works with Riverpod, GetX or plain widgets)
ValueListenableBuilder<bool>(
  valueListenable: CommunityPackage.hasUnread,
  builder: (_, unread, child) => Badge(isLabelVisible: unread, smallSize: 11, child: child),
  child: const Icon(Icons.settings),
);
ValueListenableBuilder<int>(
  valueListenable: CommunityPackage.unreadCount,
  builder: (_, count, _) => count > 0 ? Text('$count') : const SizedBox.shrink(),
);
```

- `hasUnread` and `unreadCount` tell how many of the user's own feedback have news: comments from someone else or a new status since they last opened it. They show the last known answer at startup, and ask the server again at `init`, when the app comes back to the foreground and when the community screens close. `CommunityPackage.refreshUnread()` asks now. Before `init` they read false and 0.
- Labels come in English, German, Spanish, French and Portuguese (Portugal), picked by the app's language code (`de_AT` gets German, `pt_BR` Portuguese). Other languages, and apps without the delegate, get English.
- `labelOverrides` changes some of these labels. It gets the labels the package would show and the app's locale, and returns the labels to show, usually `labels.copyWith(...)` with the labels to change; return `labels` unchanged for languages you don't override. Every label is a field of `CommunityLocalizations`. It applies with or without the delegate (without it, `labels` is English). The function runs once per language, not on every build.
- `paymentLinkUrl` is the app's Stripe Payment Link. "give a Tip" on the Community App screen and the 🧧 button on Costs & Tips open it in the browser; without it both are left out. The Costs & Tips screen is always there.
- Without `privacyPolicyUrl` the privacy notice leaves out the "Read our full Privacy Policy" sentence.
- `screens` lists the app's screens, top level first, in the order they should appear. Write the names in English: they are saved with each Problem, and each Improvement that names one, as a path (`Inventory > Sell Items > Add Items`), so everyone reads the same names in every language. Give each screen a `label` (`label: (context) => ...`) to show its title in the app's language in the picker and on Problem cards; the saved path stays in English, and screens without a label show their name. The picker adds the package's own screens under "Community", with their own labels. A Problem needs a screen; for an Improvement it is optional. Without `screens` neither form asks one.
- Authors edit their own feedback with the ✏️ on its card (the admin, any feedback). An Idea or an Improvement: its type, its text and, for an Improvement, its screen. A Problem: what went wrong, the steps and the screen; it stays a Problem. The device details can't be edited.
- My History lists the user's own feedback, and with its Feedback / Comments switch their own comments and replies, each with the feedback it is on, newest or oldest first and searchable. Tapping a comment opens its feedback with the comment marked and in view. Unlinked content no longer shows there.
- Problems carry the OS version, the app version and the phone model, read with `device_info_plus` and `package_info_plus`. Both are kept below the versions that need Android Gradle Plugin 8.12.1.
- The anonymous ID is created only after the user agrees to the privacy notice. iOS keeps it in the Keychain; Android derives it from a SHA-256 hash of ANDROID_ID. Neither needs extra setup.
- `flutter_secure_storage` 11 (picked on Dart 3.8+) and `android_id` 0.6 (picked on Flutter 3.47+) need Android `minSdk` 24.

## Backend

Requires Node.js and a Cloudflare account with `npx wrangler login` done.

### Set up your own backend

The repository holds no account, database or Worker IDs. `backend/wrangler.example.jsonc` is a template; your own copy, `backend/wrangler.jsonc`, is git-ignored.

```bash
cd backend
npm install
cp wrangler.example.jsonc wrangler.jsonc

# Create the database. Add --jurisdiction eu to keep the data in the EU
# (it can only be set when the database is created).
npx wrangler d1 create community

# Create the index for similar feedback search. bge-m3 vectors have 1024
# dimensions; both values can only be set when the index is created.
npx wrangler vectorize create community-feedback --dimensions=1024 --metric=cosine
```

In `wrangler.jsonc`, set `name` (your Worker's name), put the `database_name` and `database_id` that `d1 create` printed into `d1_databases`, and the index name into `vectorize[0].index_name`. Workers AI needs no setup; it is billed to your account per use. Then:

```bash
npx wrangler d1 migrations apply community --remote

# One row per app that uses the package. The id is the app's `appId`.
npx wrangler d1 execute community --remote \
  --command "INSERT INTO apps (id, name) VALUES ('myapp', 'My App')"

# The admin login (see "Admin" below). Each command asks for the value.
npx wrangler secret put ADMIN_EMAIL
npx wrangler secret put ADMIN_PASSWORD
npx wrangler secret put JWT_SECRET    # a long random value: openssl rand -base64 64
npx wrangler secret put STRIPE_SECRET_KEY   # see "Tips" below

npm run deploy      # prints https://<name>.<your-subdomain>.workers.dev
```

Use that URL as `backendUrl` in the app. Check it with `GET /v1/health`. The deploy stops with an error while one of the four secrets is missing.

New feedback goes into the index as it is posted. Feedback that is already in the database (from an older version, an import, or `seed/dev.sql`) needs one run of:

```bash
npm run backfill    # embeds all feedback into the index; safe to run again
```

It uses your `wrangler.jsonc` and `wrangler login`. For another config file, pass it with `--config` (relative to `backend/`): `npm run backfill -- --config wrangler.production.jsonc`. New vectors can take a minute to show up in searches.

`seed/dev.sql` fills a database with invented sample data for development. It deletes everything first, so never run it on a database in use.

Each rate limit's `namespace_id` must be unique within your Cloudflare account; change them if another Worker already uses 1001–1008.

### Tips (Stripe)

Each app gets its own Stripe Payment Link, so each app shows only its own tips. The app opens the link in the browser; the Worker reads the completed payments from the Stripe API and keeps them in D1. The apps never talk to Stripe, and no personal data of the person tipping is stored or shown: only the amount and the time. Every tip is named "🧧 Tip", whatever was bought.

**Currency.** All costs and tips of a backend are in one currency, set by the Worker var `CURRENCY` in the wrangler config: a lowercase ISO code such as `"usd"` or `"eur"`, `"usd"` when not set. Every price on every app's Payment Link must use that currency: the Worker counts only payments in it and leaves out the rest. Costs and tips the admin adds are in the same currency. The API sends it as `currency` (on `GET /v1/costs`, `GET /v1/tips` and each feedback item), and the app shows `$` for usd, `€` for eur and the code in capitals for any other. Changing it later doesn't convert amounts already saved.

1. In the Stripe Dashboard, for each app: create a product (its name isn't shown in the apps: every tip is listed as "🧧 Tip") with one-time prices in the backend's currency (fixed amounts, or one where the customer chooses the amount), then a Payment Link for it. Note the link's ID (`plink_...`) and URL (`https://buy.stripe.com/...`).
2. Create a restricted key (Developers → API keys → Create restricted key) with **Read** on **Checkout Sessions** and nothing else, and store it on the Worker: `npx wrangler secret put STRIPE_SECRET_KEY`. Use a test-mode key while testing.
3. Put each link's ID on its app's row:

   ```bash
   npx wrangler d1 execute community --remote \
     --command "UPDATE apps SET payment_link_id = 'plink_...' WHERE id = 'myapp'"
   ```

4. Put each link's URL in that app's `CommunityConfig(paymentLinkUrl: ...)`.

A cron trigger (every 15 minutes, `triggers.crons` in the wrangler config) reads new payments for every app with a link (and deletes the moderation notices and blocks that are no longer needed, see Moderation); `GET /v1/tips` also reads them first when the last read is older than 15 minutes. If Stripe can't be reached, the tips already read are shown. A payment counts once Stripe reports it as paid.

### Translation

What users write is shown in the reader's app language. Feedback, a Problem's description and steps, and comments and replies are translated on the Worker with Workers AI (`@cf/google/gemma-4-26b-a4b-it`, with thinking off), from the language the author's app was set to when they wrote it into the reader's `?lang=`. A Problem's description and steps go in one request, so short steps like "Speichern tippen" have the description as context, and they come back in the same order and number. A Problem's screen path keeps the app's own screen labels. Admin cost descriptions and manual tip titles are not translated.

- The model gets the texts as a JSON array and must answer with a JSON array of the same length. The answer is checked: a reply that is not such an array, has an empty string, runs far longer than its text, or turns a single word into more than two, is not used. Then, or when the model fails, the older `@cf/meta/m2m100-1.2b` translates each text on its own.
- Emojis, numbers, #references, links and names are kept. A post that reads like an instruction to the model is translated, not followed.
- The model is told which app the texts are about: the app's name from the `apps` table and what it does (`APP_DESCRIPTIONS` in `backend/src/lib/translate.ts`; Inventory is "an inventory app"). So a word gets the meaning it has in that app: "Artikel öffnen" in Inventory is "Open item", not "Open article". An app missing from `APP_DESCRIPTIONS` is named only; add it there when a new app joins.

- Each translation is saved in the `translations` table, keyed by a SHA-256 of the app, the source language and the text, plus the target language, so a text is translated once per app and language. An edit changes the text, so it is translated again.
- Reading never waits long: a response waits at most 1.5 s for new translations and starts at most 30 of them. Anything not ready is sent as written with `translationPending: true` and keeps translating in the background; the app reloads once, quietly, about 3 s later. A failed translation is not saved and is tried again on the next read.
- In the app, the detail screen has "Show original" under the feedback and under each comment and reply. Lists show the translation only.
- Kept as written, never sent to the model: texts with fewer than 3 letters (only numbers, emoji or punctuation, or short ones like "OK" or "#2"). A single word that comes back as more than two words is dropped and not saved.
- Search in lists and comments matches the text as written. Similar feedback search works across languages anyway.
- Known limitation: the source language is the author's app language, not detected from the text. Someone whose app is set to German but who writes in English gets their text translated as if it were German. The model usually notices and translates it from English anyway, but not always.
- Workers AI needs no setup. Translation is billed per use: about 1.5 to 2.5 Neurons a translation (USD 0.10 per million input tokens, 0.30 per million output tokens), so about USD 0.20 to 0.30 per 10,000 translations. The free 10,000 Neurons a day cover about 4,000 to 5,700 translations.
- To translate everything again (for example after changing the model), delete the saved ones: `DELETE FROM translations`.

### Admin

There is one admin account, the same for every app on the backend. In an app, a long-press on the Community App title opens the admin login. Once signed in, the admin can set the progress status, the cost and the GitHub issue link of any feedback, delete any feedback, and edit or delete any comment. On Costs & Tips the admin adds costs and tips that belong to no feedback (+), and taps one to change or delete it. Their emoji is optional and picked from every emoji. Comments the admin writes show an "Admin" label.

#### Moderation

When the admin deletes someone else's feedback or comment (Delete in the admin sheet, in the edit sheet or in Edit comment), one popup asks for:

- the broken rule (required): private information, unrelated content, or harassment or hate speech;
- a short note to the author (optional, up to 200 characters);
- a block (optional): a number of days, 1 to 365. Empty or 0 is no block.

Cancel goes back to the sheet; Delete deletes it and closes the sheet too. Cancel or Save in any sheet closes it back to the screen below, and a sheet or popup never opens a second copy of itself (a tap that reaches the screen while one is still closing opens nothing). A comment with replies stays as a "Comment deleted" placeholder. Deleting the admin's own feedback or comments (from this phone, or posted as admin) only asks to confirm, as before. The edit sheets have no separate Block user button any more.

Each such delete leaves its author a notice: the rule, the note, with a block how long it still lasts ("Blocked for 2 days", rounded up: days from one day on, hours under a day, with 24 of them shown as "1 day", minutes under an hour) with its exact end in the phone's time and date format on the line below, and the deleted feedback or comment as its card (type and number at the top left, when it was posted at the top right, the text, a Problem with its description, screen, steps and device line; no comments or hearts). A deleted comment shows as a comment with the number of the feedback it was on. Notices from before migration 0011 show only the text. The next time the author opens the community screens (Community App or Give feedback), a popup shows each unseen notice; OK closes it and marks it seen. Without a block a notice shows only once.

While a block lasts, its author can't post, comment, reply, edit or heart (or take a heart back) in that app; reading everything still works. Each try shows the same notice popup instead, and the server counts the notice as seen. Blocks apply only in the app where they were set. The author's anonymous ID is stored with the notice and the block on the server and is never sent to any app. Notices and blocks hold deleted text, so they are not kept longer than needed: the cron trigger deletes a notice once it has been seen and its block, if any, has ended, and deletes a block once it has ended. Unlinking deletes all of the author's notices and ended blocks in that app; a running block stays until it ends, so unlinking can't end a block early. Content without an author (unlinked, or written by the admin) is deleted with no notice and no block, and the admin is told so.

- The email and password are the Worker secrets `ADMIN_EMAIL` and `ADMIN_PASSWORD`. Change either in the Cloudflare dashboard (Workers & Pages → your Worker → Settings → Variables and Secrets) or with `npx wrangler secret put`. The email is not case-sensitive; the password is.
- The admin stays signed in on a phone until logging out there (long-press the title again). The login does not expire on its own.
- Changing the email or the password signs the admin out on every phone. Changing `JWT_SECRET` does the same.
- Logins are limited to 5 per minute per IP.
- For `npm run dev`, put the three values in `backend/.dev.vars` (git-ignored):

  ```
  ADMIN_EMAIL=admin@example.com
  ADMIN_PASSWORD=<a password>
  JWT_SECRET=<openssl rand -base64 64>
  STRIPE_SECRET_KEY=<a test-mode restricted key>
  ```

### Develop

```bash
npm run typecheck   # TypeScript, src, tests and scripts
npm test            # Vitest in the Workers runtime, on wrangler.example.jsonc
npm run dev         # local Worker on http://localhost:8787
npm run deploy      # deploy with your wrangler.jsonc
```

Change bindings or limits in both `wrangler.example.jsonc` and your `wrangler.jsonc`: the tests stop with an error when the two differ in anything but the Worker name, the database, the index, `CURRENCY` and `DAILY_POST_LIMIT`. The tests replace Workers AI and Vectorize with a fake (`test/fakes/ai-vectorize-worker.js`), so they need no Cloudflare account. Run `npm run cf-typegen` after such a change and commit the updated `worker-configuration.d.ts`.

**Daily post limit.** Each user may post at most 5 new feedback, comments and replies together per app in any 24 hours (rolling, not the calendar day). The 6th answers 429 `daily_limit` with `details.limit` and `details.nextAt`, the time the oldest of those posts turns 24 hours old and the next one fits; the app shows it in a popup in the user's language and keeps what they typed. Edits and hearts don't count. Deleted posts still count, so deleting one doesn't free a slot, and unlinking doesn't reset the count. The admin is never limited. The number is the Worker var `DAILY_POST_LIMIT` in the wrangler config (text, a whole number of at least 1; 5 when not set or not such a number). Change it there and deploy, or in the Cloudflare dashboard (Workers & Pages → your Worker → Settings → Variables and Secrets); the next `wrangler deploy` sets it back to the value in the wrangler config. Posts can be deleted, so the Worker doesn't count them in the feedback and comments tables: it keeps a log of post times per app and anonymous ID (`post_log`, migration 0010), and the cron trigger deletes entries once they are 24 hours old.

Writes are rate-limited per anonymous ID and per IP with the Workers Rate Limiting binding: posts 10 per minute per ID and 60 per IP, hearts 30 per minute per ID and 120 per IP, comments 10 per minute per ID and 60 per IP, each counted apart so hearts or comments never block a post. Similar searches are limited to 60 per minute per IP, admin logins to 5 per minute per IP. The limits are set in `ratelimits` in the wrangler config.

The tests use made-up admin secrets and a made-up Stripe key from `vitest.config.ts`, not `.dev.vars`, and answer Stripe's API with a fake, so they never call Stripe.

### Endpoints

Feedback routes need `X-App-Id`; writes also need `X-Anon-Id`. Admin requests send `Authorization: Bearer <token>` from `/v1/admin/login`; the admin may comment without `X-Anon-Id`. A missing, wrong or outdated token answers 401 `unauthorized`.

| Method | Path | Result |
|---|---|---|
| GET | `/v1/health` | `{"status":"ok","db":"ok"}` when the Worker can reach D1 |
| GET | `/v1/feedback` | 20 items and a `nextCursor`. Optional: `sort` (`newest`, `oldest`, `reactions`, `comments`), `type` and `status` (comma lists), `q` (words in the text, or a number such as `21` or `#21`), `mine=1` (only the caller's own, My History), `progress=1` (only feedback with a status), `cursor`. Items carry `unread`, `unreadComments` and `unreadStatus`, true only on the caller's own feedback |
| POST | `/v1/feedback` | Creates feedback, returns the item. Text and a Problem's description (required): up to 100 characters; steps: up to 500 each. A Problem's `screenPath`, and an Improvement's (optional). Counts against the daily post limit |
| PATCH | `/v1/feedback/:number` | Edit your own feedback; the admin, any. Fields left out stay. Improvement and Idea: `type` (`improvement` or `idea`), `text` (up to 100 characters) and, for an Improvement, `screenPath` (`null` clears it; an Idea has none). Problem: `description` (required, not blank, up to 100 characters), `steps` and `screenPath`, checked as on create; the type stays. Adds `edited` to the timeline |
| DELETE | `/v1/feedback/:number` | Deletes the feedback with its comments, hearts and timeline: your own while it has no status (`403` with `details.field` `status` after), the admin any |
| PUT / DELETE | `/v1/feedback/:number/reaction` | Heart on / off, returns the item |
| GET | `/v1/feedback/:number/timeline` | `{"items": [{"kind", "at"}]}`, oldest first. Kinds: `created`, `edited`, `planned`, `in_progress`, `done` |
| POST | `/v1/feedback/:number/seen` | The author opened their feedback: its comments and status so far are read. Changes nothing for anyone else. Returns `{"number"}` |
| GET | `/v1/me/unread` | `{"hasUnread", "count", "numbers"}`: the caller's own feedback with comments from someone else or a status set since they last opened it (`seen`), newest number first. Empty without `X-Anon-Id` |
| GET | `/v1/me/comments` | The caller's own comments and replies in this app, 20 per page with a `nextCursor`, each `{"id", "parentId", "text", "edited", "createdAt", "feedback"}` with its feedback item. Optional: `sort` (`newest`, `oldest`), `q` (words in the comment), `cursor`. Deleted and unlinked comments are left out. Empty without `X-Anon-Id` |
| POST | `/v1/me/unlink` | Removes the caller's ID from all their feedback, comments and hearts in this app. The content and the heart counts stay; read marks, the admin's notices and ended blocks go; a running block stays until it ends. The ID itself keeps working for new posts. Returns `{"feedback", "comments", "reactions"}` (rows changed) |
| GET / POST | `/v1/feedback/:number/comments` | Comments with their replies / a new comment or reply (`parentId`), up to 100 characters. A new one counts against the daily post limit |
| PATCH / DELETE | `/v1/comments/:id` | Edit / delete your own comment; the admin, any comment |
| POST | `/v1/admin/login` | `{"email", "password"}` → `{"token"}`. Needs no `X-App-Id` |
| PATCH | `/v1/admin/feedback/:number` | Admin: any of `status` (`planned`, `in_progress`, `done`), `costCents` (0 to 100000000) and `githubUrl` (a `https://github.com/` link); `null` clears one. A new status is added to the timeline |
| POST | `/v1/admin/removals` | Admin: `{"feedbackNumber"}` or `{"commentId"}`, plus `reason` (`private_info`, `unrelated`, `hate`), optional `note` (up to 200 characters) and optional `days` (1 to 365). Deletes the content, leaves its author a notice and, with `days`, blocks them in this app; returns `{"notice", "block": {"reason", "until"} or null, "feedback"}` (`notice` is false for content without an author; `feedback` is null when the feedback itself was deleted) |
| POST | `/v1/admin/blocks` | Admin, for app versions before removals: the same with `days` required and no note. Content without an author answers `400` with `details.field` `author`; returns `{"block": {"reason", "until"}, "feedback"}` |
| GET | `/v1/me/notices` | `{"items": [{"id", "targetType", "feedbackNumber", "targetText", "reason", "note", "until", "createdAt", "postedAt", "feedbackType", "description", "steps", "screenPath", "osVersion", "appVersion", "deviceModel"}]}`: the caller's unseen notices in this app, oldest first, at most 20. `until` is null without a block or once it has ended. `postedAt` (when the deleted content was posted) and, for a feedback, `feedbackType` and a Problem's fields are there only when set, and not on notices from before migration 0011 |
| POST | `/v1/me/notices/:id/seen` | Marks the caller's notice seen; safe to repeat. `404` for a notice that isn't theirs |
| GET | `/v1/costs` | `{"totalCents", "items", "manual"}`: the feedback the admin set a cost on and the costs the admin added (`manual`: `{"id", "date", "description", "amountCents", "category": {"id", "emoji", "name"}}`), each newest first, and the sum of all of them |
| GET | `/v1/tips` | `{"totalCents", "items": [{"name", "amountCents", "createdAt"}]}`: the app's tips, newest first, including the ones the admin added (these also have `"manual": true`, `id`, `emoji`, `title` and `date`). Reads Stripe first when the last read is older than 15 minutes |
| GET | `/v1/admin/cost-categories` | Admin: `{"items": [{"id", "emoji", "name"}]}`, oldest first. Every app starts with 🔄 Maintenance |
| POST | `/v1/admin/cost-categories` | Admin: `{"emoji", "name"}` (one emoji, or `null` for none; name up to 25 characters). A name the app already has returns that category |
| POST | `/v1/admin/costs` | Admin: `{"date": "YYYY-MM-DD", "categoryId", "description", "amountCents"}` (description up to 100 characters, 1 to 100000000 cents): a cost that belongs to no feedback |
| PUT | `/v1/admin/costs/:id` | Admin: changes such a cost; the same fields and checks as when adding it |
| DELETE | `/v1/admin/costs/:id` | Admin: deletes such a cost |
| POST | `/v1/admin/tips` | Admin: `{"date": "YYYY-MM-DD", "emoji", "title", "amountCents"}` (emoji optional, `null` for none; title up to 25 characters): a tip given outside Stripe |
| PUT | `/v1/admin/tips/:id` | Admin: changes such a tip; the same fields and checks as when adding it |
| DELETE | `/v1/admin/tips/:id` | Admin: deletes such a tip |
| POST | `/v1/similar` | `{"text": "...", "type": "improvement"}` (text 15 to 2000 characters; `type` is `improvement`, `problem` or `idea`, optional) → `{"items": [...]}`: up to 5 feedback items of the same app and type with a similar meaning (cosine score at least 0.65), in any language, best first. Without `type`, any type. The text is never stored or logged |

Every feedback item in a response also has `translation` (`{"text", "description", "steps"}` in the reader's `?lang=`, or `null` to show the original) and `translationPending`. Every comment and reply has `translatedText` (or `null`) and `translationPending`. See "Translation" above.

Errors always use this shape:

```json
{ "error": { "code": "not_found", "message": "Not found" } }
```

A new feedback, comment or reply over the daily limit answers 429 `daily_limit`, with `details`: `limit` (the number per 24 hours) and `nextAt` (when the next post fits, ISO 8601 UTC). App versions before this treat it as `rate_limited`.

A blocked user's posts, comments, replies, edits and hearts (on and off) answer 403 `blocked`, with `details` for the notice popup: `reason`, `note`, `until`, `targetType` (`feedback` or `comment`), `targetText` and `feedbackNumber`, plus the notice's `postedAt`, `feedbackType` and Problem fields as in `GET /v1/me/notices`. Deleting their own content still works.
