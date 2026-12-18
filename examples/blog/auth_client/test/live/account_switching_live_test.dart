// Checks account switching against a real Appwrite server (2.8 or later):
// two accounts signed in on one device, switching between them, signing out
// of one and of the whole device.
//
// Skipped unless APPWRITE_API_KEY is set. The key makes the two accounts and
// deletes them afterwards; the device ends with them.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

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

L _left<L, R>(Either<L, R> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

R _right<L, R>(Either<L, R> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  final skip = apiKey == null ? 'APPWRITE_API_KEY is not set' : null;

  group('account switching', skip: skip, () {
    final run = DateTime.now().millisecondsSinceEpoch;
    const password = 'switch-Passw0rd';
    final ann = (id: AuthUserId('ann-$run'), email: 'ann-$run@example.com');
    final bob = (id: AuthUserId('bob-$run'), email: 'bob-$run@example.com');
    final client = Client().setEndpoint(_endpoint).setProject('testproject');
    late AuthClient auth;

    setUpAll(() async {
      _useRealServer();
      auth = AuthClient(
        realtime: Realtime(client),
        teams: Teams(client),
        account: Account(client),
      );
      for (final (user, name) in [(ann, 'Ann'), (bob, 'Bob')]) {
        expect(
          await _asServer(
            'POST',
            '/users',
            apiKey!,
            body: {
              'userId': user.id.value,
              'email': user.email,
              'password': password,
              'name': name,
            },
          ),
          201,
        );
      }
    });

    tearDownAll(() async {
      await auth.signOutOnDevice().run();
      for (final user in [ann, bob]) {
        await _asServer('DELETE', '/users/${user.id.value}', apiKey!);
      }
      await auth.close();
    });

    test('before the device is opened there is none', () async {
      expect(_left(await auth.getDevice().run()), isA<GetDeviceNotFound>());
    });

    test('two accounts sign in on one device and are switched', () async {
      final opened = _right(await auth.openDevice().run());
      expect(opened.sessions, isEmpty);
      expect(opened.activeSessionId, const None());
      expect(_right(await auth.openDevice().run()).id, opened.id);

      _right(
        await auth
            .signInWithEmailPassword(email: ann.email, password: password)
            .run(),
      );
      _right(
        await auth
            .signInWithEmailPassword(email: bob.email, password: password)
            .run(),
      );

      final device = _right(await auth.getDevice().run());
      expect(device.id, opened.id);
      expect(
        {
          for (final session in device.sessions)
            session.userId: (session.userName, session.isCurrent),
        },
        {
          ann.id: (const Some('Ann'), false),
          bob.id: (const Some('Bob'), true),
        },
      );
      expect(device.active.map((session) => session.userId), Some(bob.id));

      final annSession = device.sessions.singleWhere(
        (session) => session.userId == ann.id,
      );
      final switched = _right(
        await auth.switchAccount(sessionId: annSession.id).run(),
      );
      expect(switched.id, ann.id);
      expect(auth.state.value, isA<SignedIn<AuthUser>>());
      expect(
        (auth.state.value as SignedIn<AuthUser>).user.id,
        ann.id,
      );

      expect(
        _left(
          await auth.switchAccount(sessionId: const SessionId('nope')).run(),
        ),
        isA<SwitchAccountSessionNotFound>(),
      );
    });

    test('signing out of the current account keeps the other', () async {
      _right(await auth.signOut().run());
      expect(auth.state.value, isA<SignedOut<AuthUser>>());

      final device = _right(await auth.getDevice().run());
      expect(device.sessions.map((session) => session.userId), [bob.id]);
      expect(device.activeSessionId, const None());

      final back = _right(
        await auth.switchAccount(sessionId: device.sessions.single.id).run(),
      );
      expect(back.id, bob.id);
    });

    test('signing out on the device signs out everyone', () async {
      _right(await auth.signOutOnDevice().run());
      expect(auth.state.value, isA<SignedOut<AuthUser>>());
      expect(_left(await auth.getDevice().run()), isA<GetDeviceNotFound>());
      expect(_right(await auth.restore().run()), const None());
    });
  });
}
