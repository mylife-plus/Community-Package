import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api/api_client.dart';
import '../../core/api/read_response.dart';
import '../../core/errors/app_error.dart';
import '../../core/identity/admin_token_store.dart';

/// The admin login on this phone. The token is kept until the admin logs
/// out, or until the server stops accepting it (the email, password or
/// signing secret changed), and is the same for every app.
///
/// Every change of [isAdmin] is pushed to [adminStream].
class AdminRepository {
  AdminRepository(this._store);

  final AdminTokenStore _store;
  final _controller = StreamController<bool>.broadcast();

  /// Set by [attach]: the client needs this repository for its token, and
  /// this repository needs the client to log in.
  ApiClient? _api;

  Future<String?>? _token;

  /// Signed in as admin. False until [load] has read the phone's storage.
  bool get isAdmin => _isAdmin;
  bool _isAdmin = false;

  Stream<bool> get adminStream => _controller.stream;

  void attach(ApiClient api) => _api = api;

  /// Reads the token saved on the phone, once. A failed read counts as
  /// signed out.
  Future<bool> load() async {
    await _readToken();
    return _isAdmin;
  }

  /// The token for the API client, or null when not signed in.
  Future<String?> token() => _readToken();

  /// Signs in with [email] and [password] and keeps the token. Throws
  /// [AppError]: [AppErrorType.unauthorized] for a wrong login.
  Future<void> login({required String email, required String password}) async {
    final api = _api;
    if (api == null) throw StateError('AdminRepository.attach was not called');
    final json = await api.postJson('/admin/login', {'email': email.trim(), 'password': password});
    final token = readResponse(() => json['token'] as String, what: 'admin login');
    try {
      await _store.write(token);
    } catch (e) {
      debugPrint('community: could not save the admin token: $e');
      throw const AppError(AppErrorType.storage);
    }
    _token = Future.value(token);
    _set(true);
  }

  /// Forgets the token on this phone.
  Future<void> logout() async {
    _token = Future.value(null);
    _set(false);
    try {
      await _store.delete();
    } catch (e) {
      debugPrint('community: could not delete the admin token: $e');
    }
  }

  /// The server rejected [rejected]: signed out, without asking. A token
  /// from a newer login stays.
  Future<void> onTokenRejected(String rejected) async {
    if (await _readToken() == rejected) await logout();
  }

  void dispose() => _controller.close();

  Future<String?> _readToken() => _token ??= () async {
    String? token;
    try {
      token = await _store.read();
    } catch (e) {
      debugPrint('community: could not read the admin token: $e');
    }
    _set(token != null);
    return token;
  }();

  void _set(bool value) {
    if (_isAdmin == value) return;
    _isAdmin = value;
    if (!_controller.isClosed) _controller.add(value);
  }
}
