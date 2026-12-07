import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:fpdart/fpdart.dart' show TaskEither;
import 'package:yandex_login_sdk/yandex_login_sdk.dart';

void main() {
  final client = Client()
      .setEndpoint('https://appwrite.egortabula.dev/v1')
      .setProject('testproject');
  runApp(
    AuthCheckApp(
      auth: AuthClient(
        realtime: Realtime(client),
        teams: Teams(client),
        account: Account(client),
      ),
    ),
  );
}

/// A screen with one purpose: to try the browser sign-in by hand.
class AuthCheckApp extends StatefulWidget {
  /// Creates the application over [auth].
  const AuthCheckApp({required this.auth, super.key});

  /// The generated client under test.
  final AuthClient auth;

  @override
  State<AuthCheckApp> createState() => _AuthCheckAppState();
}

class _AuthCheckAppState extends State<AuthCheckApp> {
  String _last = '—';

  @override
  void initState() {
    super.initState();
    unawaited(_run('restore', widget.auth.restore()));
  }

  Future<void> _run<L, R>(String name, TaskEither<L, R> task) async {
    setState(() => _last = '$name: …');
    final result = await task.run();
    final text = result.match(
      (failure) => '$name: LEFT ${failure.runtimeType}\n$failure',
      (value) => '$name: RIGHT ${value.runtimeType}',
    );
    debugPrint('AUTHCHECK $text');
    if (mounted) setState(() => _last = text);
  }

  /// The id of the application at Yandex OAuth, the same as in the spec.
  static const _yandexClientId = '8cb5a2c753d2462da461fc2dc74047a1';

  /// What a repository would do: the SDK of Yandex gives the token, the
  /// client signs in with it.
  Future<void> _signInWithYandex() async {
    setState(() => _last = 'yandex sdk: …');
    final String token;
    try {
      token = (await YandexLoginSdk.signIn(clientId: _yandexClientId)).token;
    } on YandexAuthException catch (error) {
      debugPrint('AUTHCHECK yandex sdk: ${error.runtimeType} $error');
      if (mounted) {
        setState(() => _last = 'yandex sdk: ${error.runtimeType}\n$error');
      }
      return;
    }
    await _run('yandex', widget.auth.signInWithYandex(token: token));
  }

  String _describe(AuthUserState state) => switch (state) {
    AuthUnknown() => 'AuthUnknown',
    SignedOut() => 'SignedOut',
    MfaRequired(:final factors) =>
      'MfaRequired: ${factors.map((factor) => factor.name).join(', ')}',
    SignedIn(:final user) =>
      'SignedIn\nid: ${user.id}\n'
          'name: ${user.name.toNullable()}\n'
          'email: ${user.email.toNullable()}\n'
          'emailVerified: ${user.isEmailVerified}',
  };

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      appBar: AppBar(title: const Text('Auth check')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StreamBuilder<AuthUserState>(
              stream: widget.auth.state,
              builder: (context, snapshot) => Text(
                'state: ${_describe(snapshot.data ?? widget.auth.state.value)}',
                key: const Key('state'),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => _run(
                'github',
                widget.auth.signInWithOAuth(
                  provider: AuthOAuthProvider.github,
                ),
              ),
              child: const Text('Sign in with GitHub'),
            ),
            FilledButton(
              onPressed: _signInWithYandex,
              child: const Text('Sign in with Yandex (native)'),
            ),
            OutlinedButton(
              onPressed: () => _run('signOut', widget.auth.signOut()),
              child: const Text('Sign out'),
            ),
            OutlinedButton(
              onPressed: () => _run('sessions', widget.auth.getSessions()),
              child: const Text('Sessions'),
            ),
            const SizedBox(height: 16),
            Text(_last, key: const Key('last')),
          ],
        ),
      ),
    ),
  );
}
