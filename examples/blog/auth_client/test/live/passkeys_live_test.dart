// Checks passkeys of the account against a real Appwrite server.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates one account and
// deletes it afterwards. Passkeys are not set up in the project of the
// tests: it has no relying party. So this checks the list, the passkeys
// that are not there, and how a project without passkeys answers; the
// ceremony itself needs a real authenticator.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

const _endpoint = 'https://appwrite.egortabula.dev/v1';

Future<int> _asServer(
  String method,
  String path,
  String apiKey, {
  Map<String, dynamic>? body,
}) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(method, Uri.parse('$_endpoint$path'));
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', apiKey)
      ..contentType = ContentType.json;
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode;
  } finally {
    client.close();
  }
}

AuthClient _device() {
  final client = Client().setEndpoint(_endpoint).setProject('testproject');
  return AuthClient(
    account: Account(client),
    realtime: Realtime(client),
    teams: Teams(client),
  );
}

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = 'passkeys-$run';
  final email = 'test-passkeys-$run@example.com';
  const password = 'first-Passw0rd';
  final signedIn = _device();
  final guest = _device();
  var ceremonies = 0;
  Future<Option<Map<String, dynamic>>> ceremony(Map<String, dynamic> _) async {
    ceremonies++;
    return const None();
  }

  setUpAll(() async {
    expect(
      await _asServer(
        'POST',
        '/users',
        apiKey,
        body: {'userId': userId, 'email': email, 'password': password},
      ),
      201,
    );
    expect(
      (await signedIn
              .signInWithEmailPassword(email: email, password: password)
              .run())
          .isRight(),
      isTrue,
    );
  });

  tearDownAll(() async {
    await _asServer('DELETE', '/users/$userId', apiKey);
    await signedIn.close();
    await guest.close();
  });

  test('a new account has no passkeys', () async {
    final passkeys = await signedIn.getPasskeys().run();
    expect(passkeys.getRight().toNullable(), isEmpty);
  });

  test('a passkey that is not there is not found', () async {
    final renamed = await signedIn
        .renamePasskey(passkeyId: const PasskeyId('missing'), name: 'Phone')
        .run();
    final removed = await signedIn
        .removePasskey(passkeyId: const PasskeyId('missing'))
        .run();
    expect(renamed.getLeft().toNullable(), isA<PasskeyNotFound>());
    expect(removed.getLeft().toNullable(), isA<PasskeyNotFound>());
  });

  test('a project without passkeys refuses them before the ceremony', () async {
    final added = await signedIn.addPasskey(ceremony: ceremony).run();
    final signIn = await guest.signInWithPasskey(ceremony: ceremony).run();

    expect(added.getLeft().toNullable(), isA<PasskeyDisabled>());
    expect(signIn.getLeft().toNullable(), isA<SignInMethodDisabled>());
    expect(ceremonies, 0);
    // The refusal does not end the session.
    expect(signedIn.state.value, isA<SignedIn<AuthUser>>());
  });
}
