import 'dart:async';

import 'package:community_package/src/core/cache/prefs_cache.dart';
import 'package:community_package/src/core/errors/app_error.dart';
import 'package:community_package/src/data/models/costs_tips.dart';
import 'package:community_package/src/data/repositories/costs_tips_repository.dart';
import 'package:community_package/src/data/repositories/feedback_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

Map<String, dynamic> costsJson(Map<int, int> costs) => {
  'totalCents': costs.values.fold(0, (a, b) => a + b),
  'items': [for (final e in costs.entries) feedbackJson(e.key, costCents: e.value)],
};

Map<String, dynamic> tipsJson(List<int> amounts) => {
  'totalCents': amounts.fold(0, (a, b) => a + b),
  'items': [
    for (final (i, a) in amounts.indexed)
      {'name': '☕️ Coffee Tip', 'amountCents': a, 'createdAt': '2026-11-0${i + 1}T10:00:00.000Z'},
  ],
};

void main() {
  late FakeBackend backend;
  late FeedbackRepository feedback;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    backend = FakeBackend();
    feedback = backend.repository();
  });

  CostsTipsRepository repo([PrefsCache? cache]) {
    final r = CostsTipsRepository(backend.api, cache ?? PrefsCache(), feedback);
    addTearDown(r.dispose);
    return r;
  }

  test('getCosts reads the server, publishes it and saves it', () async {
    final r = repo();
    final seen = <CostsSummary>[];
    r.costsStream.listen(seen.add);
    backend.answerAt('GET', '/v1/costs', costsJson({2: 5000, 5: 30}));

    final costs = await r.getCosts();
    await pumpEventQueue();

    expect(costs.totalCents, 5030);
    expect(costs.items.map((i) => i.number), [2, 5]);
    expect(seen, [costs]);
    expect(backend.requests.single.url.queryParameters, {'lang': 'en'});
    expect(backend.requests.single.headers['X-App-Id'], 'inventory');
  });

  test('a second read comes from memory, on the stream, and revalidates behind it', () async {
    final r = repo();
    backend.answerAt('GET', '/v1/costs', costsJson({2: 100}));
    await r.getCosts();
    final seen = <CostsSummary>[];
    r.costsStream.listen(seen.add);
    backend.answerAt('GET', '/v1/costs', costsJson({2: 100, 3: 200}));

    final cached = await r.getCosts();
    expect(cached.totalCents, 100);
    await pumpEventQueue();
    expect(seen.map((c) => c.totalCents), [100, 300]);
  });

  test('the saved tips show at the next start, then the server’s', () async {
    final cache = PrefsCache();
    backend.answerAt('GET', '/v1/tips', tipsJson([289]));
    await repo(cache).getTips();

    final next = repo(cache);
    final seen = <TipsSummary>[];
    next.tipsStream.listen(seen.add);
    final gate = Completer<void>();
    backend.answerAtLater('GET', '/v1/tips', gate.future, tipsJson([289, 1000]));

    final first = await next.getTips();
    expect(first.totalCents, 289);
    gate.complete();
    await pumpEventQueue();
    expect(seen.map((t) => t.totalCents), [289, 1289]);
    expect(seen.last.items.first.name, '☕️ Coffee Tip');
  });

  test('offline with saved tips: the saved ones, also when they are old', () async {
    final cache = PrefsCache(now: () => DateTime(2026));
    backend.answerAt('GET', '/v1/tips', tipsJson([500]));
    await repo(cache).getTips();

    final later = PrefsCache(now: () => DateTime(2027));
    backend.offlineAt('GET', '/v1/tips');
    final tips = await repo(later).getTips();
    expect(tips.totalCents, 500);
  });

  test('without anything saved, a failure throws', () async {
    backend.offlineAt('GET', '/v1/costs');
    await expectLater(repo().getCosts(), throwsA(isA<AppError>()));
  });

  test('pull-to-refresh of the tips asks for refresh=1 and passes on what the backend did, without saving it', () async {
    final cache = PrefsCache();
    final r = repo(cache);
    backend.answerAt('GET', '/v1/tips', tipsJson([100]));
    await r.getTips();
    backend.answerAt('GET', '/v1/tips', {...tipsJson([100]), 'refresh': 'too_soon', 'checkedAt': '2026-11-11T07:00:00.000Z'});

    final fresh = await r.getTips(forceRefresh: true);

    expect(backend.requests.last.url.queryParameters, {'refresh': '1', 'lang': 'en'});
    expect(fresh.refresh, TipsRefresh.tooSoon);
    expect(fresh.checkedAt, DateTime.utc(2026, 11, 11, 7));
    final saved = await cache.read('tips_inventory', ttl: const Duration(days: 1));
    expect((saved as Map).containsKey('refresh'), isFalse);
  });

  test('a pull-to-refresh is not answered by a plain request already on its way', () async {
    final r = repo();
    final gate = Completer<void>();
    backend.answerAtLater('GET', '/v1/tips', gate.future, tipsJson([100]));
    final plain = r.getTips();
    // Let the plain request reach the network first.
    await pumpEventQueue();
    backend.answerAt('GET', '/v1/tips', {...tipsJson([100, 200]), 'refresh': 'done'});
    final forced = await r.getTips(forceRefresh: true);
    gate.complete();
    await plain;
    expect(forced.totalCents, 300);
    expect(backend.requests.where((q) => q.url.queryParameters['refresh'] == '1'), hasLength(1));
  });

  test('pull-to-refresh failure throws and keeps what was shown', () async {
    final r = repo();
    backend.answerAt('GET', '/v1/costs', costsJson({2: 100}));
    await r.getCosts();
    final seen = <CostsSummary>[];
    r.costsStream.listen(seen.add);
    backend.failAt('GET', '/v1/costs');

    await expectLater(r.getCosts(forceRefresh: true), throwsA(isA<AppError>()));
    await pumpEventQueue();
    expect(seen, isEmpty);
  });

  test('a heart on a costed feedback shows on the Costs tab without a reload', () async {
    final r = repo();
    backend.answerAt('GET', '/v1/costs', costsJson({2: 100}));
    final costs = await r.getCosts();
    final seen = <CostsSummary>[];
    r.costsStream.listen(seen.add);
    backend.answerAt('PUT', '/v1/feedback/2/reaction', feedbackJson(2, costCents: 100, reacted: true, reactionCount: 1));

    await feedback.setReaction(costs.items.single, on: true);
    await pumpEventQueue();

    expect(seen.last.items.single.reacted, isTrue);
    expect(seen.last.items.single.reactionCount, 1);
    expect(backend.requests.where((q) => q.url.path == '/v1/costs'), hasLength(1));
  });

  test('a cost set or changed by the admin reloads the Costs tab', () async {
    final r = repo();
    backend.answerAt('GET', '/v1/costs', costsJson({2: 100}));
    await r.getCosts();
    // The admin edits from the detail screen, which has the feedback.
    backend.answerAt('GET', '/v1/feedback/7', feedbackJson(7));
    await feedback.getFeedback(7);
    final seen = <CostsSummary>[];
    r.costsStream.listen(seen.add);
    backend.answerAt('PATCH', '/v1/admin/feedback/7', feedbackJson(7, costCents: 900));
    backend.answerAt('GET', '/v1/costs', costsJson({7: 900, 2: 100}));

    await feedback.setAdminFields(7, status: null, costCents: 900, githubUrl: null);
    await pumpEventQueue();

    expect(seen.last.totalCents, 1000);
    expect(seen.last.items.map((i) => i.number), [7, 2]);
  });
}
