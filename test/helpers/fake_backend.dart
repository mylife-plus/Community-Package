import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:community_package/src/core/api/api_client.dart';
import 'package:community_package/src/core/cache/prefs_cache.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/data/repositories/admin_repository.dart';
import 'package:community_package/src/data/repositories/comment_repository.dart';
import 'package:community_package/src/data/repositories/feedback_repository.dart';
import 'package:community_package/src/data/repositories/me_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A scripted backend: each request answers with the next queued response.
/// Answers queued for a method and path ([answerAt], [failAt]) go first, so
/// requests that run side by side can't take each other's answers.
class FakeBackend {
  final _responses = <FutureOr<http.Response> Function(http.Request)>[];
  final _byPath = <String, List<FutureOr<http.Response> Function(http.Request)>>{};
  final requests = <http.Request>[];

  /// The user's own feedback with news, as `GET /v1/me/unread` answers.
  final unreadNumbers = <int>{};

  /// The admin's unseen notices to the user, as `GET /v1/me/notices` answers.
  final notices = <Map<String, dynamic>>[];

  /// Answers the next `[method] [path]` request, for example
  /// `answerAt('GET', '/v1/feedback/3', ...)`.
  void answerAt(String method, String path, Map<String, dynamic> json, {int status = 200}) =>
      _queue(method, path).add((_) => _json(json, status));

  /// Answers the next `[method] [path]` request once [gate] completes.
  void answerAtLater(
    String method,
    String path,
    Future<void> gate,
    Map<String, dynamic> json, {
    int status = 200,
  }) => _queue(method, path).add((_) async {
    await gate;
    return _json(json, status);
  });

  /// UTF-8, like the Worker: `http.Response` would encode a String as
  /// Latin-1 and fail on emoji.
  static http.Response _json(Map<String, dynamic> json, int status) =>
      http.Response.bytes(utf8.encode(jsonEncode(json)), status, headers: {'content-type': 'application/json; charset=utf-8'});

  void failAt(
    String method,
    String path, {
    int status = 500,
    String code = 'server_error',
    Map<String, dynamic>? details,
  }) => _queue(method, path).add(
    (_) => http.Response(
      jsonEncode({
        'error': {'code': code, 'message': 'x', if (details != null) 'details': details},
      }),
      status,
    ),
  );

  /// The next `[method] [path]` request finds no connection.
  void offlineAt(String method, String path) =>
      _queue(method, path).add((_) => throw const SocketException('Network is unreachable'));

  /// The next `[method] [path]` request answers [body] as it is.
  void answerRawAt(String method, String path, String body, {int status = 200}) =>
      _queue(method, path).add((_) => http.Response(body, status));

  List<FutureOr<http.Response> Function(http.Request)> _queue(String method, String path) =>
      _byPath.putIfAbsent('$method $path', () => []);

  void answer(Map<String, dynamic> json, {int status = 200}) =>
      _responses.add((_) => http.Response(jsonEncode(json), status));

  /// Answers once [gate] completes, to test what happens meanwhile.
  void answerLater(Future<void> gate, Map<String, dynamic> json, {int status = 200}) =>
      _responses.add((_) async {
        await gate;
        return http.Response(jsonEncode(json), status);
      });

  void fail({int status = 500, String code = 'server_error', Map<String, dynamic>? details}) => _responses.add(
    (_) => http.Response(
      jsonEncode({
        'error': {'code': code, 'message': 'x', if (details != null) 'details': details},
      }),
      status,
    ),
  );

  late final http.Client client = MockClient((request) async {
    requests.add(request);
    final queue = _byPath['${request.method} ${request.url.path}'];
    if (queue != null && queue.isNotEmpty) return queue.removeAt(0)(request);
    // Typing 15+ characters on New Feedback searches similar feedback.
    // Unless a test queues an answer for it, it finds none.
    if (request.method == 'POST' && request.url.path == '/v1/similar') {
      return http.Response(jsonEncode({'items': <Object>[]}), 200);
    }
    // Screens ask for the unread dots when they open, and opening own
    // feedback marks it seen. Unless a test queues answers, the server's
    // unread numbers are [unreadNumbers].
    if (request.method == 'GET' && request.url.path == '/v1/me/unread') {
      final numbers = unreadNumbers.toList();
      return http.Response(jsonEncode({'hasUnread': numbers.isNotEmpty, 'count': numbers.length, 'numbers': numbers}), 200);
    }
    // My History asks for the user's own comments when it opens. Unless a
    // test queues answers, there are none.
    if (request.method == 'GET' && request.url.path == '/v1/me/comments') {
      return http.Response(jsonEncode({'items': <Object>[], 'nextCursor': null}), 200);
    }
    // Opening the community screens asks for the admin's notices. Unless
    // a test queues answers, there are [notices]; marking one seen takes
    // it out.
    if (request.method == 'GET' && request.url.path == '/v1/me/notices') {
      return http.Response.bytes(utf8.encode(jsonEncode({'items': notices})), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    }
    final noticeSeen = RegExp(r'^/v1/me/notices/(\d+)/seen$').firstMatch(request.url.path);
    if (request.method == 'POST' && noticeSeen != null) {
      final id = int.parse(noticeSeen.group(1)!);
      notices.removeWhere((notice) => notice['id'] == id);
      return http.Response(jsonEncode({'id': id}), 200);
    }
    final seen = RegExp(r'^/v1/feedback/(\d+)/seen$').firstMatch(request.url.path);
    if (request.method == 'POST' && seen != null) {
      final number = int.parse(seen.group(1)!);
      unreadNumbers.remove(number);
      return http.Response(jsonEncode({'number': number}), 200);
    }
    return _responses.removeAt(0)(request);
  });

  /// The admin token on the "phone". Set [MemoryAdminTokenStore.token]
  /// before the first request to start signed in.
  final adminTokens = MemoryAdminTokenStore();

  /// The admin login, on [api].
  late final AdminRepository admin = AdminRepository(adminTokens)..attach(api);

  /// One API client, shared by the repositories built from this backend.
  late final ApiClient api = ApiClient(
    backendUrl: 'https://example.com',
    appId: 'inventory',
    adminToken: () => admin.token(),
    onAdminTokenRejected: (token) => admin.onTokenRejected(token),
    httpClient: client,
  );

  FeedbackRepository repository({PrefsCache? cache, MeRepository? me}) =>
      FeedbackRepository(api, cache ?? PrefsCache(), me: me);

  /// The unread numbers and unlink, for a user with [anonId].
  MeRepository me({PrefsCache? cache, String? anonId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'}) =>
      MeRepository(api, cache ?? PrefsCache(), anonId: () async => anonId);

  CommentRepository commentRepository(FeedbackRepository feedback) => CommentRepository(api, feedback);
}
