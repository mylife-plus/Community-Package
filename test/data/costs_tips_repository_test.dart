import 'dart:async';
import 'dart:convert';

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

  test(
    'pull-to-refresh of the tips asks for refresh=1 and passes on what the backend did, without saving it',
    () async {
      final cache = PrefsCache();
      final r = repo(cache);
      backend.answerAt('GET', '/v1/tips', tipsJson([100]));
      await r.getTips();
      backend.answerAt('GET', '/v1/tips', {
        ...tipsJson([100]),
        'refresh': 'too_soon',
        'checkedAt': '2026-11-11T07:00:00.000Z',
      });

      final fresh = await r.getTips(forceRefresh: true);

      expect(backend.requests.last.url.queryParameters, {'refresh': '1', 'lang': 'en'});
      expect(fresh.refresh, TipsRefresh.tooSoon);
      expect(fresh.checkedAt, DateTime.utc(2026, 11, 11, 7));
      final saved = await cache.read('tips_inventory', ttl: const Duration(days: 1));
      expect((saved as Map).containsKey('refresh'), isFalse);
    },
  );

  test('a pull-to-refresh is not answered by a plain request already on its way', () async {
    final r = repo();
    final gate = Completer<void>();
    backend.answerAtLater('GET', '/v1/tips', gate.future, tipsJson([100]));
    final plain = r.getTips();
    // Let the plain request reach the network first.
    await pumpEventQueue();
    backend.answerAt('GET', '/v1/tips', {
      ...tipsJson([100, 200]),
      'refresh': 'done',
    });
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
    backend.answerAt(
      'PUT',
      '/v1/feedback/2/reaction',
      feedbackJson(2, costCents: 100, reacted: true, reactionCount: 1),
    );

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

  group('admin', () {
    Map<String, dynamic> cost(int id, String date, int cents) => {
      'id': id,
      'date': date,
      'description': 'Server $id',
      'amountCents': cents,
      'category': {'id': 1, 'emoji': '🔄', 'name': 'Maintenance'},
    };

    setUp(() => backend.adminTokens.token = 'tok');

    test('categories are read with the admin token, once per app', () async {
      final r = repo();
      backend.answerAt('GET', '/v1/admin/cost-categories', {
        'items': [
          {'id': 1, 'emoji': '🔄', 'name': 'Maintenance'},
        ],
      });
      final first = await r.getCategories();
      final second = await r.getCategories();
      expect(first.single.name, 'Maintenance');
      expect(second, same(first));
      expect(backend.requests.single.headers['Authorization'], 'Bearer tok');

      backend.answerAt('POST', '/v1/admin/cost-categories', {'id': 2, 'emoji': '🖥️', 'name': 'Servers'});
      await r.addCategory(emoji: '🖥️', name: 'Servers');
      expect((await r.getCategories()).map((c) => c.name), ['Maintenance', 'Servers']);
    });

    test('a new cost shows at once with the total, is saved, and the tab loads again behind it', () async {
      final r = repo();
      backend.answerAt('GET', '/v1/costs', {
        ...costsJson({2: 5000}),
        'totalCents': 5100,
        'manual': [cost(1, '2026-10-01', 100)],
      });
      await r.getCosts();
      final seen = <CostsSummary>[];
      r.costsStream.listen(seen.add);
      backend.answerAt('POST', '/v1/admin/costs', cost(2, '2026-11-02', 700));
      final fresh = {
        ...costsJson({2: 5000}),
        'totalCents': 5800,
        'manual': [cost(2, '2026-11-02', 700), cost(1, '2026-10-01', 100)],
      };
      backend.answerAt('GET', '/v1/costs', fresh);

      await r.addCost(day: DateTime(2026, 11, 2), categoryId: 1, description: 'Server 2', amountCents: 700);
      expect(seen.first.totalCents, 5800);
      expect(seen.first.manual.map((c) => c.id), [2, 1]);
      final post = backend.requests.firstWhere((q) => q.method == 'POST');
      expect(jsonDecode(post.body), {
        'date': '2026-11-02',
        'categoryId': 1,
        'description': 'Server 2',
        'amountCents': 700,
      });
      await pumpEventQueue();
      expect(seen.last, CostsSummary.fromJson(fresh));

      // Saved: a new repository on the same disk shows it first.
      final again = repo();
      backend.answerAt('GET', '/v1/costs', fresh);
      expect((await again.getCosts()).manual.length, 2);
    });

    test('a request started before a change does not write over it', () async {
      final r = repo();
      backend.answerAt('GET', '/v1/costs', costsJson({}));
      await r.getCosts();
      final gate = Completer<void>();
      backend.answerAtLater('GET', '/v1/costs', gate.future, costsJson({}));
      unawaited(r.getCosts()); // revalidates behind the memory hit, held at the gate
      await pumpEventQueue();
      backend.answerAt('POST', '/v1/admin/costs', cost(2, '2026-11-02', 700));
      backend.answerAt('GET', '/v1/costs', {
        ...costsJson({}),
        'totalCents': 700,
        'manual': [cost(2, '2026-11-02', 700)],
      });
      final seen = <CostsSummary>[];
      r.costsStream.listen(seen.add);

      await r.addCost(day: DateTime(2026, 11, 2), categoryId: 1, description: 'Server 2', amountCents: 700);
      await pumpEventQueue();
      gate.complete();
      await pumpEventQueue();
      expect(seen.map((c) => c.totalCents), everyElement(700));
    });

    test('deleting a cost or a manual tip takes it off at once', () async {
      final r = repo();
      backend.answerAt('GET', '/v1/costs', {
        'totalCents': 800,
        'items': <Object>[],
        'manual': [cost(2, '2026-11-02', 700), cost(1, '2026-10-01', 100)],
      });
      final costs = await r.getCosts();
      final manualTip = {
        'id': 4,
        'manual': true,
        'name': '🍺 Beer',
        'emoji': '🍺',
        'title': 'Beer',
        'date': '2026-11-03',
        'amountCents': 500,
        'createdAt': '2026-11-03T12:00:00.000Z',
      };
      final tips = tipsJson([289]);
      backend.answerAt('GET', '/v1/tips', {
        ...tips,
        'totalCents': 789,
        'items': [manualTip, ...tips['items'] as List],
      });
      final loadedTips = await r.getTips();
      await pumpEventQueue();
      final seenCosts = <CostsSummary>[];
      final seenTips = <TipsSummary>[];
      r.costsStream.listen(seenCosts.add);
      r.tipsStream.listen(seenTips.add);

      backend.answerAt('DELETE', '/v1/admin/costs/2', {'id': 2});
      backend.answerAt('GET', '/v1/costs', {
        'totalCents': 100,
        'items': <Object>[],
        'manual': [cost(1, '2026-10-01', 100)],
      });
      await r.deleteCost(costs.manual.first);
      expect(seenCosts.first.totalCents, 100);
      expect(seenCosts.first.manual.map((c) => c.id), [1]);

      backend.answerAt('DELETE', '/v1/admin/tips/4', {'id': 4});
      backend.answerAt('GET', '/v1/tips', tips);
      await r.deleteTip(loadedTips.items.first);
      expect(seenTips.first.totalCents, 289);
      expect(seenTips.first.items.single.manual, isFalse);
      expect(() => r.deleteTip(loadedTips.items.last), throwsArgumentError);
    });

    test('editing a cost or a manual tip shows the new values and total at once', () async {
      final r = repo();
      backend.answerAt('GET', '/v1/costs', {
        'totalCents': 800,
        'items': <Object>[],
        'manual': [cost(2, '2026-11-02', 700), cost(1, '2026-10-01', 100)],
      });
      await r.getCosts();
      final manualTip = {
        'id': 4,
        'manual': true,
        'name': '🍕 Pizza',
        'emoji': '🍕',
        'title': 'Pizza',
        'date': '2026-11-03',
        'amountCents': 500,
        'createdAt': '2026-11-03T12:00:00.000Z',
      };
      final tips = tipsJson([289]);
      backend.answerAt('GET', '/v1/tips', {...tips, 'totalCents': 789, 'items': [manualTip, ...tips['items'] as List]});
      final loadedTips = await r.getTips();
      await pumpEventQueue();
      final seenCosts = <CostsSummary>[];
      final seenTips = <TipsSummary>[];
      r.costsStream.listen(seenCosts.add);
      r.tipsStream.listen(seenTips.add);

      backend.answerAt('PUT', '/v1/admin/costs/1', cost(1, '2026-11-05', 300));
      backend.answerAt('GET', '/v1/costs', {
        'totalCents': 1000,
        'items': <Object>[],
        'manual': [cost(1, '2026-11-05', 300), cost(2, '2026-11-02', 700)],
      });
      await r.updateCost(1, day: DateTime(2026, 11, 5), categoryId: 1, description: 'x', amountCents: 300);
      expect(jsonDecode(backend.requests.lastWhere((q) => q.method == 'PUT').body), {'date': '2026-11-05', 'categoryId': 1, 'description': 'x', 'amountCents': 300});
      expect(seenCosts.first.totalCents, 1000);
      // Newest first: the edited cost moves up.
      expect(seenCosts.first.manual.map((c) => c.id), [1, 2]);

      final edited = {...manualTip, 'title': 'Cake', 'name': '🍰 Cake', 'emoji': '🍰', 'amountCents': 900};
      backend.answerAt('PUT', '/v1/admin/tips/4', edited);
      backend.answerAt('GET', '/v1/tips', {...tips, 'totalCents': 1189, 'items': [edited, ...tips['items'] as List]});
      await r.updateTip(loadedTips.items.first, day: DateTime(2026, 11, 3), emoji: '🍰', title: 'Cake', amountCents: 900);
      expect(seenTips.first.totalCents, 1189);
      expect(seenTips.first.items.first.name, '🍰 Cake');
      expect(
        () => r.updateTip(loadedTips.items.last, day: DateTime(2026, 11, 3), emoji: '🍰', title: 'x', amountCents: 1),
        throwsArgumentError,
      );
    });

    test('a failed add throws and changes nothing', () async {
      final r = repo();
      backend.answerAt('GET', '/v1/tips', tipsJson([289]));
      await r.getTips();
      await pumpEventQueue();
      final seen = <TipsSummary>[];
      r.tipsStream.listen(seen.add);
      backend.failAt('POST', '/v1/admin/tips', status: 400, code: 'bad_request');
      await expectLater(
        r.addTip(day: DateTime(2026, 11, 2), emoji: '🍺', title: 'Beer', amountCents: 500),
        throwsA(isA<AppError>()),
      );
      await pumpEventQueue();
      expect(seen, isEmpty);
    });
  });
}
