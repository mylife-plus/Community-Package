import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../errors/app_error.dart';

/// HTTP client for the community Worker. Every failure becomes an [AppError].
class ApiClient {
  ApiClient({
    required String backendUrl,
    required this.appId,
    Future<String?> Function()? anonId,
    Future<String?> Function()? adminToken,
    void Function(String token)? onAdminTokenRejected,
    http.Client? httpClient,
    this.timeout = defaultTimeout,
  }) : _baseUrl = _trimSlash(backendUrl),
       _anonId = anonId ?? _nothing,
       _adminToken = adminToken ?? _nothing,
       _onAdminTokenRejected = onAdminTokenRejected,
       _http = httpClient ?? http.Client();

  /// Not tuned yet: a guess for a single D1 query over a mobile network.
  static const defaultTimeout = Duration(seconds: 15);

  final String _baseUrl;
  final http.Client _http;
  final String appId;
  final Duration timeout;

  /// The user's app language, sent as `?lang=`. Updated by the package's
  /// root widget.
  String languageCode = 'en';

  /// The user's anonymous ID, asked for on every request. Null until the
  /// user agreed to the privacy notice, and then no `X-Anon-Id` is sent.
  final Future<String?> Function() _anonId;

  /// The admin token, sent as `Authorization: Bearer` on writes and on
  /// admin-only reads: other reads are the same for everyone, and must keep
  /// working when the token is no longer valid.
  final Future<String?> Function() _adminToken;

  /// Told when the backend rejects the admin token that was sent.
  final void Function(String token)? _onAdminTokenRejected;

  final _reachableController = StreamController<bool>.broadcast();

  /// False once a request could not reach the backend (offline, timeout,
  /// dropped connection); true again after the next answer of any kind.
  bool get reachable => _reachable;
  bool _reachable = true;

  /// Each change of [reachable].
  Stream<bool> get reachableStream => _reachableController.stream;

  /// GET `/v1[path]` and decode the JSON object it returns. [admin] sends
  /// the admin token, for reads only the admin may make.
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String?> query = const {},
    bool admin = false,
  }) async {
    final uri = _uri(path, query);
    final headers = await _headers(admin: admin);
    return _send(() => _http.get(uri, headers: headers), headers);
  }

  /// POST [body] as JSON to `/v1[path]` and decode the JSON object it returns.
  Future<Map<String, dynamic>> postJson(String path, Map<String, Object?> body) async {
    final uri = _uri(path, const {});
    final headers = {...await _headers(admin: true), 'Content-Type': 'application/json; charset=utf-8'};
    return _send(() => _http.post(uri, headers: headers, body: jsonEncode(body)), headers);
  }

  /// PATCH [body] as JSON to `/v1[path]` and decode the JSON object it returns.
  Future<Map<String, dynamic>> patchJson(String path, Map<String, Object?> body) async {
    final uri = _uri(path, const {});
    final headers = {...await _headers(admin: true), 'Content-Type': 'application/json; charset=utf-8'};
    return _send(() => _http.patch(uri, headers: headers, body: jsonEncode(body)), headers);
  }

  /// PUT `/v1[path]`, with [body] as JSON if given, and decode the JSON
  /// object it returns.
  Future<Map<String, dynamic>> putJson(String path, [Map<String, Object?>? body]) async {
    final uri = _uri(path, const {});
    final headers = {
      ...await _headers(admin: true),
      if (body != null) 'Content-Type': 'application/json; charset=utf-8',
    };
    return _send(() => _http.put(uri, headers: headers, body: body == null ? null : jsonEncode(body)), headers);
  }

  /// DELETE `/v1[path]` and decode the JSON object it returns.
  Future<Map<String, dynamic>> deleteJson(String path) async {
    final uri = _uri(path, const {});
    final headers = await _headers(admin: true);
    return _send(() => _http.delete(uri, headers: headers), headers);
  }

  /// Every request carries `?lang=`: readers get content in their language,
  /// and new posts are saved with the author's language.
  Uri _uri(String path, Map<String, String?> query) => Uri.parse('$_baseUrl/v1$path').replace(
    queryParameters: {
      for (final entry in query.entries)
        if (entry.value != null) entry.key: entry.value!,
      'lang': languageCode,
    },
  );

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() request, Map<String, String> headers) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on SocketException catch (e) {
      // http's IOClient wraps socket failures in a ClientException that also
      // implements SocketException (package:http lib/src/io_client.dart), so
      // this must come before the ClientException clause.
      debugPrint('community api: offline: $e');
      _setReachable(false);
      throw const AppError(AppErrorType.offline);
    } on TimeoutException {
      _setReachable(false);
      throw const AppError(AppErrorType.network, message: 'Request timed out');
    } on http.ClientException catch (e) {
      _setReachable(false);
      throw AppError(AppErrorType.network, message: e.message);
    }
    _setReachable(true);
    try {
      return _decode(response);
    } on AppError catch (e) {
      final sent = headers['Authorization'];
      if (e.type == AppErrorType.unauthorized && sent != null && sent.startsWith(_bearer)) {
        _onAdminTokenRejected?.call(sent.substring(_bearer.length));
      }
      rethrow;
    }
  }

  static const _bearer = 'Bearer ';

  void _setReachable(bool value) {
    if (_reachable == value) return;
    _reachable = value;
    if (!_reachableController.isClosed) _reachableController.add(value);
  }

  void dispose() => _reachableController.close();

  Future<Map<String, String>> _headers({bool admin = false}) async {
    final anonId = await _anonId();
    final adminToken = admin ? await _adminToken() : null;
    return {
      'Accept': 'application/json',
      'X-App-Id': appId,
      if (anonId != null) 'X-Anon-Id': anonId,
      if (adminToken != null) 'Authorization': '$_bearer$adminToken',
    };
  }

  Map<String, dynamic> _decode(http.Response response) {
    Object? body;
    try {
      body = response.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null;
    }
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    if (!ok) {
      final error = AppError.fromResponse(response.statusCode, body);
      debugPrint('community api: ${response.statusCode} $error');
      throw error;
    }
    if (body is! Map<String, dynamic>) {
      throw const AppError(AppErrorType.network, message: 'Unreadable response');
    }
    return body;
  }

  static Future<String?> _nothing() async => null;

  static String _trimSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}
