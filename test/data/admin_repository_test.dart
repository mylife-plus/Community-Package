import 'dart:convert';

import 'package:community_package/src/core/errors/app_error.dart';
import 'package:community_package/src/core/identity/admin_token_store.dart';
import 'package:community_package/src/data/repositories/admin_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_backend.dart';
import '../helpers/feedback_json.dart';

class _FailingStore implements AdminTokenStore {
  @override
  Future<String?> read() => throw PlatformException(code: 'keychain');

  @override
  Future<void> write(String token) => throw PlatformException(code: 'keychain');

  @override
  Future<void> delete() => throw PlatformException(code: 'keychain');
}

void main() {
  late FakeBackend backend;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    backend = FakeBackend();
  });

  test('starts signed out, or signed in with a saved token', () async {
    expect(await backend.admin.load(), isFalse);
    final signedIn = FakeBackend()..adminTokens.token = 'saved';
    final changes = <bool>[];
    signedIn.admin.adminStream.listen(changes.add);
    expect(await signedIn.admin.load(), isTrue);
    expect(signedIn.admin.isAdmin, isTrue);
    await pumpEventQueue();
    expect(changes, [true]);
  });

  test('a storage that fails to read counts as signed out', () async {
    final admin = AdminRepository(_FailingStore());
    expect(await admin.load(), isFalse);
    expect(await admin.token(), isNull);
  });

  test('login sends email and password, keeps the token and announces it', () async {
    backend.answerAt('POST', '/v1/admin/login', {'token': 'new-token'});
    final changes = <bool>[];
    backend.admin.adminStream.listen(changes.add);

    await backend.admin.login(email: ' admin@example.com ', password: ' secret ');

    final request = backend.requests.single;
    expect(jsonDecode(request.body), {'email': 'admin@example.com', 'password': ' secret '});
    expect(request.headers.containsKey('Authorization'), isFalse);
    expect(backend.adminTokens.token, 'new-token');
    expect(await backend.admin.token(), 'new-token');
    expect(backend.admin.isAdmin, isTrue);
    await pumpEventQueue();
    expect(changes, [true]);
  });

  test('a wrong login throws unauthorized and keeps nothing', () async {
    backend.failAt('POST', '/v1/admin/login', status: 401, code: 'unauthorized');

    await expectLater(
      backend.admin.login(email: 'a@b.c', password: 'x'),
      throwsA(isA<AppError>().having((e) => e.type, 'type', AppErrorType.unauthorized)),
    );
    expect(backend.adminTokens.token, isNull);
    expect(backend.admin.isAdmin, isFalse);
  });

  test('a token that cannot be saved is a storage error', () async {
    final failing = FakeBackend();
    failing.answerAt('POST', '/v1/admin/login', {'token': 't'});
    final admin = AdminRepository(_FailingStore())..attach(failing.api);
    await expectLater(
      admin.login(email: 'a@b.c', password: 'x'),
      throwsA(isA<AppError>().having((e) => e.type, 'type', AppErrorType.storage)),
    );
    expect(admin.isAdmin, isFalse);
  });

  test('logout forgets the token', () async {
    backend.adminTokens.token = 'saved';
    await backend.admin.load();
    await backend.admin.logout();
    expect(backend.adminTokens.token, isNull);
    expect(backend.admin.isAdmin, isFalse);
    expect(await backend.admin.token(), isNull);
  });

  test('a rejected token signs out; a newer one stays', () async {
    backend.adminTokens.token = 'old';
    await backend.admin.load();
    backend.failAt('PATCH', '/v1/admin/feedback/3', status: 401, code: 'unauthorized');
    final repository = backend.repository();

    await expectLater(
      repository.setAdminFields(3, status: null, costCents: null, githubUrl: null),
      throwsA(isA<AppError>().having((e) => e.type, 'type', AppErrorType.unauthorized)),
    );
    await pumpEventQueue();
    expect(backend.admin.isAdmin, isFalse);
    expect(backend.adminTokens.token, isNull);

    backend.answerAt('POST', '/v1/admin/login', {'token': 'newer'});
    await backend.admin.login(email: 'a@b.c', password: 'x');
    await backend.admin.onTokenRejected('old');
    expect(backend.admin.isAdmin, isTrue);
    expect(backend.adminTokens.token, 'newer');
  });

  test('the token goes with writes only', () async {
    backend.adminTokens.token = 'tok';
    backend.answerAt('GET', '/v1/feedback/3', feedbackJson(3));
    backend.answerAt('PUT', '/v1/feedback/3/reaction', feedbackJson(3, reacted: true, reactionCount: 1));
    final repository = backend.repository();

    await repository.getFeedback(3);
    await repository.setReaction((await repository.getFeedback(3)), on: true);

    final get = backend.requests.firstWhere((r) => r.method == 'GET');
    final put = backend.requests.firstWhere((r) => r.method == 'PUT');
    expect(get.headers.containsKey('Authorization'), isFalse);
    expect(put.headers['Authorization'], 'Bearer tok');
  });

  test('a 401 without a token signs nobody out', () async {
    backend.adminTokens.token = null;
    backend.failAt('PATCH', '/v1/admin/feedback/3', status: 401, code: 'unauthorized');
    var rejected = 0;
    final admin = backend.admin;
    admin.adminStream.listen((_) => rejected++);
    await expectLater(
      backend.repository().setAdminFields(3, status: null, costCents: null, githubUrl: null),
      throwsA(isA<AppError>()),
    );
    await pumpEventQueue();
    expect(rejected, 0);
  });
}
