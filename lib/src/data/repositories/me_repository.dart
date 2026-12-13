import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api/api_client.dart';
import '../../core/api/read_response.dart';
import '../../core/cache/prefs_cache.dart';
import '../../core/errors/app_error.dart';
import '../models/moderation_notice.dart';
import '../models/my_comment.dart';

/// The user's own state in this app (`/v1/me`): which of their feedback
/// has news, their comments, the admin's notices to them, and unlinking
/// their ID. Owns the unread stream.
///
/// The unread numbers come from the server (`GET /me/unread`). The last
/// answer is kept on disk, so the dots show at startup and offline.
class MeRepository {
  MeRepository(this._api, this._cache, {required Future<String?> Function() anonId}) : _anonId = anonId;

  /// Not tuned yet: the saved numbers are only a first paint until the
  /// server answers, so they may be old.
  static const cacheTtl = Duration(days: 30);

  final ApiClient _api;
  final PrefsCache _cache;
  final Future<String?> Function() _anonId;
  final _controller = StreamController<Set<int>>.broadcast();
  final _count = ValueNotifier<int>(0);
  final _hasUnread = ValueNotifier<bool>(false);

  Set<int> _numbers = const {};
  bool _diskRead = false;
  bool _disposed = false;
  Future<void>? _request;

  /// Numbers marked read while a request was on its way: its answer was
  /// made before, so it may still list them.
  final _readMeanwhile = <int>{};

  /// The numbers of the user's own feedback with news, each time they change.
  Stream<Set<int>> get unreadStream => _controller.stream;

  /// The numbers of the user's own feedback with news, as last known.
  Set<int> get numbers => _numbers;

  /// How many of the user's own feedback have news.
  ValueListenable<int> get count => _count;

  /// Any of the user's own feedback has news.
  ValueListenable<bool> get hasUnread => _hasUnread;

  String get _diskKey => 'unread_${_api.appId}';

  /// Asks the server which feedback has news. The first call shows the
  /// saved answer first. Never throws: a failure keeps what is shown.
  /// Calls meanwhile share the request.
  Future<void> refresh() {
    final running = _request;
    if (running != null) return running;
    late final Future<void> request;
    request = _refresh().whenComplete(() {
      if (identical(_request, request)) _request = null;
    });
    _request = request;
    return request;
  }

  /// Feedback [number] was opened: no dot for it any more. The server is
  /// told by [FeedbackRepository.markSeen].
  Future<void> markRead(int number) async {
    _readMeanwhile.add(number);
    if (_numbers.contains(number)) await _set(_numbers.difference({number}));
  }

  /// One page of the user's own comments and replies in this app, each
  /// with its feedback (My History). Not saved: My History asks again each
  /// time. Without an ID nothing is the user's own. Throws [AppError].
  Future<MyCommentPage> getMyComments({
    MyCommentSort sort = MyCommentSort.newest,
    String search = '',
    String? cursor,
  }) async {
    if (await _anonId() == null) return const MyCommentPage(items: []);
    final json = await _api.getJson(
      '/me/comments',
      query: {
        if (sort != MyCommentSort.newest) 'sort': sort.name,
        if (search.isNotEmpty) 'q': search,
        'cursor': cursor,
      },
    );
    return readResponse(() => MyCommentPage.fromJson(json), what: 'my comments');
  }

  /// The user's notices they haven't seen yet, oldest first: what the admin
  /// deleted of theirs and why. Without an ID there are none. Never
  /// throws: after a failure there are none for now, and they come again
  /// the next time.
  Future<List<ModerationNotice>> unseenNotices() async {
    try {
      if (await _anonId() == null) return const [];
      final json = await _api.getJson('/me/notices');
      return readResponse<List<ModerationNotice>>(
        () => [
          for (final item in json['items'] as List<dynamic>) ModerationNotice.fromJson(item as Map<String, dynamic>),
        ],
        what: 'notices',
      );
    } on AppError catch (e) {
      debugPrint('community: notices failed: $e');
      return const [];
    }
  }

  /// The user tapped OK on notice [id]: it isn't shown again. Never throws:
  /// if the server missed it, the notice shows once more next time.
  Future<void> markNoticeSeen(int id) async {
    try {
      await _api.postJson('/me/notices/$id/seen', const {});
    } on AppError catch (e) {
      debugPrint('community: marking notice $id seen failed: $e');
    }
  }

  /// Unlinks the user's ID from all their feedback, comments and hearts in
  /// this app. The content stays. Throws [AppError].
  Future<void> unlink() async {
    await _api.postJson('/me/unlink', const {});
    await _set(const {});
  }

  void dispose() {
    _disposed = true;
    _controller.close();
    _count.dispose();
    _hasUnread.dispose();
  }

  Future<void> _refresh() async {
    if (!_diskRead) {
      _diskRead = true;
      await _readDisk();
    }
    _readMeanwhile.clear();
    try {
      final anonId = await _anonId();
      // Without an ID nothing is the user's own.
      if (anonId == null) return await _set(const {});
      final json = await _api.getJson('/me/unread');
      final numbers = readResponse(
        () => {for (final number in json['numbers'] as List<dynamic>) number as int},
        what: 'unread',
      );
      await _set(numbers.difference(_readMeanwhile));
    } on AppError catch (e) {
      debugPrint('community: unread refresh failed: $e');
    }
  }

  Future<void> _readDisk() async {
    try {
      final json = await _cache.read(_diskKey, ttl: cacheTtl);
      if (json is List<dynamic> && _numbers.isEmpty) {
        await _set({for (final number in json) number as int}, persist: false);
      }
    } catch (e) {
      debugPrint('community: unreadable saved unread numbers: $e');
    }
  }

  Future<void> _set(Set<int> numbers, {bool persist = true}) async {
    if (_disposed) return;
    final changed = !setEquals(numbers, _numbers);
    _numbers = Set.unmodifiable(numbers);
    _count.value = numbers.length;
    _hasUnread.value = numbers.isNotEmpty;
    if (changed) _controller.add(_numbers);
    if (!persist) return;
    try {
      await _cache.write(_diskKey, (numbers.toList()..sort()).reversed.toList());
    } catch (e) {
      debugPrint('community: could not save unread numbers: $e');
    }
  }
}
