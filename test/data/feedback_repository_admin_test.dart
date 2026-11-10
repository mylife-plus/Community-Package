import 'dart:convert';

import 'package:community_package/src/core/cache/prefs_cache.dart';
import 'package:community_package/src/data/models/feedback_item.dart';
import 'package:community_package/src/data/models/feedback_query.dart';
import 'package:community_package/src/data/models/timeline_event.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

void main() {
  late FakeBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    backend = FakeBackend()..adminTokens.token = 'tok';
  });

  test('setAdminFields sends every field and updates the lists and the item', () async {
    backend.answerAt('GET', '/v1/feedback', pageJson([3, 2, 1]));
    backend.answerAt(
      'PATCH',
      '/v1/admin/feedback/2',
      feedbackJson(2, status: 'in_progress', costCents: 5000, githubUrl: 'https://github.com/a/b/issues/1'),
    );
    final repository = backend.repository();
    await repository.getFeedbackList();
    final lists = <FeedbackList>[];
    final items = <FeedbackItem>[];
    repository.feedbackListStream.listen(lists.add);
    repository.itemStream.listen(items.add);

    final fresh = await repository.setAdminFields(
      2,
      status: FeedbackStatus.inProgress,
      costCents: 5000,
      githubUrl: 'https://github.com/a/b/issues/1',
    );
    await pumpEventQueue();

    final patch = backend.requests.last;
    expect(patch.headers['Authorization'], 'Bearer tok');
    expect(jsonDecode(patch.body), {
      'status': 'in_progress',
      'costCents': 5000,
      'githubUrl': 'https://github.com/a/b/issues/1',
    });
    expect(fresh.status, FeedbackStatus.inProgress);
    expect(items.last.costCents, 5000);
    expect(lists.last.page.items.firstWhere((i) => i.number == 2).status, FeedbackStatus.inProgress);
  });

  test('null clears a field', () async {
    backend.answerAt('PATCH', '/v1/admin/feedback/2', feedbackJson(2));
    await backend.repository().setAdminFields(2, status: null, costCents: null, githubUrl: null);
    expect(jsonDecode(backend.requests.last.body), {'status': null, 'costCents': null, 'githubUrl': null});
  });

  test('deleteFeedback takes it out of every list, the detail copy and the disk', () async {
    final cache = PrefsCache();
    backend.answerAt('GET', '/v1/feedback', pageJson([3, 2, 1]));
    backend.answerAt('DELETE', '/v1/feedback/2', {'number': 2});
    final repository = backend.repository(cache: cache);
    await repository.getFeedbackList();
    final lists = <FeedbackList>[];
    repository.feedbackListStream.listen(lists.add);

    await repository.deleteFeedback(2);
    await pumpEventQueue();

    expect(backend.requests.last.headers['Authorization'], 'Bearer tok');
    expect(lists.last.page.items.map((i) => i.number), [3, 1]);
    // A new repository starts from the disk: #2 is gone there too.
    backend.answerAt('GET', '/v1/feedback', pageJson([3, 1]));
    final next = backend.repository(cache: cache);
    final cached = await next.getFeedbackList();
    expect(cached.items.map((i) => i.number), [3, 1]);
  });

  test('a failed delete keeps the feedback', () async {
    backend.answerAt('GET', '/v1/feedback', pageJson([3, 2, 1]));
    backend.failAt('DELETE', '/v1/feedback/2', status: 401, code: 'unauthorized');
    final repository = backend.repository();
    await repository.getFeedbackList();
    final lists = <FeedbackList>[];
    repository.feedbackListStream.listen(lists.add);

    await expectLater(repository.deleteFeedback(2), throwsA(anything));
    expect(lists, isEmpty);
  });

  test('getTimeline reads the events in order and skips unknown kinds', () async {
    backend.answerAt('GET', '/v1/feedback/2/timeline', {
      'items': [
        {'kind': 'created', 'at': '2026-10-01T10:00:00.000Z'},
        {'kind': 'reopened', 'at': '2026-10-02T10:00:00.000Z'},
        {'kind': 'in_progress', 'at': '2026-10-03T10:00:00.000Z'},
      ],
    });
    final events = await backend.repository().getTimeline(2);
    expect(events.map((e) => e.kind), [TimelineKind.created, TimelineKind.inProgress]);
    expect(events.first.at, DateTime.utc(2026, 10, 1, 10));
    expect(backend.requests.last.headers.containsKey('Authorization'), isFalse);
  });
}
