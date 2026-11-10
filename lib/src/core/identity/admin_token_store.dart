import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the admin token is kept on the phone.
abstract interface class AdminTokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

/// The Keychain on iOS, the Keystore-backed storage on Android
/// (flutter_secure_storage), like the anonymous ID. The token stays until
/// the admin logs out.
class SecureAdminTokenStore implements AdminTokenStore {
  SecureAdminTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage(iOptions: _options);

  static const key = 'community_admin_token';

  // Same accessibility as the anonymous ID (anon_id_source.dart).
  static const _options = IOSOptions(accessibility: KeychainAccessibility.first_unlock);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() async {
    final value = await _storage.read(key: key);
    return value == null || value.isEmpty ? null : value;
  }

  @override
  Future<void> write(String token) => _storage.write(key: key, value: token);

  @override
  Future<void> delete() => _storage.delete(key: key);
}

/// For tests: keeps the token in memory.
class MemoryAdminTokenStore implements AdminTokenStore {
  MemoryAdminTokenStore([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> delete() async => token = null;
}
