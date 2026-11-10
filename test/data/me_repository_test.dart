import 'dart:async';

import 'package:community_package/src/core/cache/prefs_cache.dart';
import 'package:community_package/src/core/errors/app_error.dart';
import 'package:community_package/src/data/models/feedback_query.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

const _unread = '/v1/me/unread';

Map<String, dynamic> unreadJson(List<int> numbers) => {
  'hasUnread': numbers.isNotEmpty,
  'count': numbers.length,
  'numbers': numbers,
};

void main() {
  late FakeBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    backend = FakeBackend();
  });

  group('MeRepository', () {
    test('refresh takes the server’s numbers into the stream and the listenables', () async {
      final me = backend.me();
      addTearDown(me.dispose);
      final seen = <Set<int>>[];
      me.unreadStream.listen(seen.add);
      backend.answerAt('GET', _unread, unreadJson([7, 3]));

      await me.refresh();
      await pumpEventQueue();

      expect(me.numbers, {7, 3});
      expect(me.count.value, 2);
      expect(me.hasUnread.value, isTrue);
      expect(seen, [
        {7, 3},
      ]);
    });

    test('without an ID nothing is unread and nothing is asked', () async {
      final me = backend.me(anonId: null);
      addTearDown(me.dispose);
      await me.refresh();
      expect(me.hasUnread.value, isFalse);
      expect(backend.requests, isEmpty);
    });

    test('shows the saved numbers first, then the server’s', () async {
      final cache = PrefsCache();
      final first = backend.me(cache: cache);
      backend.answerAt('GET', _unread, unreadJson([4]));
      await first.refresh();
      first.dispose();

      final gate = Completer<void>();
      backend.answerAtLater('GET', _unread, gate.future, unreadJson([]));
      final me = backend.me(cache: cache);
      addTearDown(me.dispose);
      final refresh = me.refresh();
      await pumpEventQueue();
      expect(me.numbers, {4});

      gate.complete();
      await refresh;
      expect(me.hasUnread.value, isFalse);
    });

    test('a failed refresh keeps what is shown and does not throw', () async {
      final me = backend.me();
      addTearDown(me.dispose);
      backend.answerAt('GET', _unread, unreadJson([2]));
      await me.refresh();
      backend.offlineAt('GET', _unread);
      await me.refresh();
      expect(me.numbers, {2});
    });

    test('calls while a refresh runs share it', () async {
      final me = backend.me();
      addTearDown(me.dispose);
      backend.answerAt('GET', _unread, unreadJson([1]));
      await Future.wait([me.refresh(), me.refresh()]);
      expect(backend.requests.where((r) => r.url.path == _unread), hasLength(1));
    });

    test('markRead drops the number, also from an answer that was on its way', () async {
      final me = backend.me();
      addTearDown(me.dispose);
      backend.answerAt('GET', _unread, unreadJson([5, 2]));
      await me.refresh();

      await me.markRead(5);
      expect(me.numbers, {2});

      final gate = Completer<void>();
      backend.answerAtLater('GET', _unread, gate.future, unreadJson([5, 2]));
      final refresh = me.refresh();
      await pumpEventQueue();
      await me.markRead(2);
      gate.complete();
      await refresh;
      expect(me.numbers, {5});
    });

    test('unlink posts to /me/unlink and clears the dots; a failure throws and keeps them', () async {
      final me = backend.me();
      addTearDown(me.dispose);
      backend.answerAt('GET', _unread, unreadJson([3]));
      await me.refresh();

      backend.failAt('POST', '/v1/me/unlink', status: 429, code: 'rate_limited');
      await expectLater(me.unlink(), throwsA(isA<AppError>()));
      expect(me.numbers, {3});

      backend.answerAt('POST', '/v1/me/unlink', {'feedback': 1, 'comments': 0, 'reactions': 0});
      await me.unlink();
      expect(me.hasUnread.value, isFalse);
      expect(backend.requests.last.headers['X-Anon-Id'], isNull, reason: 'the fake API sends no ID');
    });
  });

  group('FeedbackRepository.markSeen', () {
    test('clears the dots in every list and the count, then tells the server', () async {
      final me = backend.me();
      addTearDown(me.dispose);
      final repository = backend.repository(me: me);
      addTearDown(repository.dispose);
      backend.answerAt('GET', _unread, unreadJson([4]));
      await me.refresh();
      backend.answerAt('GET', '/v1/feedback', {
        'items': [feedbackJson(4, isMine: true, unreadComments: true, unreadStatus: true, status: 'done')],
        'nextCursor': null,
      });
      const mine = FeedbackQuery(scope: FeedbackScope.mine);
      final page = await repository.getFeedbackList(query: mine);
      expect(page.items.single.unread, isTrue);

      final lists = <bool>[];
      repository.feedbackListStream.listen((list) => lists.add(list.page.items.single.unread));
      await repository.markSeen(4);
      await pumpEventQueue();

      expect(lists.last, isFalse);
      expect(me.hasUnread.value, isFalse);
      final post = backend.requests.last;
      expect('${post.method} ${post.url.path}', 'POST /v1/feedback/4/seen');
    });

    test('a failed seen asks the server for the dots again, without throwing', () async {
      final me = backend.me();
      addTearDown(me.dispose);
      final repository = backend.repository(me: me);
      addTearDown(repository.dispose);
      backend.failAt('POST', '/v1/feedback/4/seen');
      backend.answerAt('GET', _unread, unreadJson([4]));

      await repository.markSeen(4);
      await pumpEventQueue();
      expect(me.numbers, {4});
    });
  });

  test('the list asks for mine=1 in My History', () async {
    final repository = backend.repository();
    addTearDown(repository.dispose);
    backend.answer(pageJson([]));
    await repository.getFeedbackList(query: const FeedbackQuery(scope: FeedbackScope.mine));
    expect(backend.requests.single.url.queryParameters, {'mine': '1', 'lang': 'en'});
  });
}
