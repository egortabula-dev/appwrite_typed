// Checks what the auth client returns when the server cannot be reached.
// Needs no server and no key: the address does not exist.

import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );

  // `.invalid` never resolves: this is a device without a network.
  Account offline() => Account(
    Client().setEndpoint('https://no-such-host.invalid/v1').setProject('any'),
  );

  test('signing in without a connection is NoConnection', () async {
    final auth = AuthClient(
      realtime: Realtime(Client()),
      teams: Teams(Client()),
      account: offline(),
    );

    final result = await auth
        .signInWithEmailPassword(email: 'a@b.c', password: 'secret-123')
        .run();

    expect(result.getLeft().toNullable(), isA<SignInNoConnection>());
    expect(auth.state.value, isA<AuthUnknown<AuthUser>>());
  });

  test('restore without a connection is NoConnection and leaves the state '
      'unknown', () async {
    final auth = AuthClient(
      realtime: Realtime(Client()),
      teams: Teams(Client()),
      account: offline(),
    );

    final result = await auth.restore().run();

    expect(result.getLeft().toNullable(), isA<GetAuthUserNoConnection>());
    expect(auth.state.value, isA<AuthUnknown<AuthUser>>());
  });

  test('asking for a code and a JWT without a connection is '
      'NoConnection', () async {
    final auth = AuthClient(
      realtime: Realtime(Client()),
      teams: Teams(Client()),
      account: offline(),
    );

    expect(
      (await auth.sendSignInCode(email: 'a@b.c').run()).getLeft().toNullable(),
      isA<RequestSignInNoConnection>(),
    );
    expect(
      (await auth.createJwt().run()).getLeft().toNullable(),
      isA<CreateJwtNoConnection>(),
    );
  });

  test('a server that never answers ends a sign-in at the limit of the '
      'client with TimedOut', () async {
    final silent = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    silent.listen((socket) {});
    addTearDown(silent.close);
    final auth = AuthClient(
      realtime: Realtime(Client()),
      teams: Teams(Client()),
      account: Account(
        Client()
            .setEndpoint('http://127.0.0.1:${silent.port}/v1')
            .setProject('any'),
      ),
      timeout: const Some(Duration(milliseconds: 500)),
    );

    final signIn = await auth
        .signInWithEmailPassword(email: 'a@b.c', password: 'secret-123')
        .run();
    final restore = await auth.restore().run();

    expect(signIn.getLeft().toNullable(), isA<SignInTimedOut>());
    expect(restore.getLeft().toNullable(), isA<GetAuthUserTimedOut>());
    expect(auth.state.value, isA<AuthUnknown<AuthUser>>());
  });
}
