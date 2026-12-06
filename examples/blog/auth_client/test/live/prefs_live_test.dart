// Checks against a real Appwrite server that changing one preference leaves
// the others alone: the ones this build does not know, and the ones another
// device has changed since.
//
// Skipped unless APPWRITE_API_KEY is set. The key makes the test account,
// writes its preferences as a newer build would, and deletes it afterwards.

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

T _right<L, T>(Either<L, T> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

const _endpoint = 'https://appwrite.egortabula.dev/v1';

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();

  /// Calls the server API on behalf of the key.
  Future<Object?> asServer(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final client = HttpClient();
    try {
      final request = await client.openUrl(
        method,
        Uri.parse('$_endpoint$path'),
      );
      request.headers
        ..set('X-Appwrite-Project', 'testproject')
        ..set('X-Appwrite-Key', apiKey)
        ..contentType = ContentType.json;
      if (body != null) request.write(jsonEncode(body));
      final response = await request.close();
      final text = await utf8.decodeStream(response);
      expect(response.statusCode, lessThan(300), reason: text);
      return text.isEmpty ? null : jsonDecode(text);
    } finally {
      client.close();
    }
  }

  final userId = 'prefs-${DateTime.now().millisecondsSinceEpoch}';
  final auth = AuthClient(
    realtime: Realtime(Client()),
    teams: Teams(Client()),
    account: Account(
      Client().setEndpoint(_endpoint).setProject('testproject'),
    ),
  );

  Future<Object?> stored() => asServer('GET', '/users/$userId/prefs');
  Future<void> store(Map<String, dynamic> prefs) =>
      asServer('PATCH', '/users/$userId/prefs', {'prefs': prefs});

  setUpAll(() async {
    const password = 'first-Passw0rd';
    await asServer('POST', '/users', {
      'userId': userId,
      'email': '$userId@example.com',
      'password': password,
    });
    _right(
      await auth
          .signInWithEmailPassword(
            email: '$userId@example.com',
            password: password,
          )
          .run(),
    );
  });

  tearDownAll(() async {
    await auth.signOut().run();
    await auth.close();
    await asServer('DELETE', '/users/$userId');
  });

  test(
    'an account without preferences gets only the one that is set',
    () async {
      final user = _right(
        await auth.updatePrefs((p) => p.copyWith(onboarded: true)).run(),
      );

      expect(user.prefs.onboarded, isTrue);
      expect(await stored(), {'onboarded': true});
    },
  );

  test('the ones of a newer build stay', () async {
    await store({
      'theme': 'sepia',
      'fontSize': 18,
      'layout': {'columns': 2},
      'pinned': ['a', 'b'],
    });

    final user = _right(
      await auth
          .updatePrefs((p) => p.copyWith(locale: const Option.of('ru')))
          .run(),
    );

    expect(user.prefs.theme, const UnknownValue<AuthTheme>('sepia'));
    expect(await stored(), {
      'theme': 'sepia',
      'fontSize': 18,
      'layout': {'columns': 2},
      'pinned': ['a', 'b'],
      'locale': 'ru',
    });
  });

  test('one that another device has changed since stays changed', () async {
    await store({'theme': 'light'});
    _right(await auth.restore().run());
    await store({'theme': 'dark'});

    final user = _right(
      await auth.updatePrefs((p) => p.copyWith(onboarded: true)).run(),
    );

    expect(user.prefs.theme, const KnownValue(AuthTheme.dark));
    expect(await stored(), {'theme': 'dark', 'onboarded': true});
  });

  test('one that is cleared is gone, the others stay', () async {
    await store({'locale': 'ru', 'fontSize': 18});

    _right(
      await auth
          .updatePrefs((p) => p.copyWith(locale: const Option.none()))
          .run(),
    );

    expect(await stored(), {'fontSize': 18});
  });

  test('the last one can be cleared', () async {
    await store({'locale': 'ru'});

    final user = _right(
      await auth
          .updatePrefs((p) => p.copyWith(locale: const Option.none()))
          .run(),
    );

    expect(user.prefs, const AuthPrefs());
    // The server refuses an empty object, so the key stays without a value.
    expect(await stored(), {'locale': null});
  });

  test('two changes made at once are both kept', () async {
    await store({'theme': 'dark'});

    await Future.wait([
      auth.updatePrefs((p) => p.copyWith(onboarded: true)).run(),
      auth.updatePrefs((p) => p.copyWith(locale: const Option.of('ru'))).run(),
    ]);

    expect(await stored(), {
      'theme': 'dark',
      'onboarded': true,
      'locale': 'ru',
    });
  });
}
