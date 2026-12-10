// Checks on a real Appwrite server that the address createOAuthToken opens
// is one the server takes: it sends the browser on to the provider, with
// the token asked for and the address of the application to come back to.
//
// Skipped unless APPWRITE_API_KEY is set: the project of the other live
// tests, with GitHub turned on. Signing in at GitHub itself needs a person,
// so the browser here only records the address and is closed. Nothing is
// created on the server.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

const _endpoint = 'https://appwrite.egortabula.dev/v1';

/// The answer of the server to [url], without following it.
Future<(int, Option<Uri>)> _open(String url) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(Uri.parse(url))
      ..followRedirects = false;
    final response = await request.close();
    await response.drain<void>();
    return (
      response.statusCode,
      Option.fromNullable(
        response.headers.value(HttpHeaders.locationHeader),
      ).map(Uri.parse),
    );
  } finally {
    client.close();
  }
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

  final opened = <({String url, String callbackUrlScheme})>[];
  AccountAuth<AuthUserId, Unit, Never> auth(String address) => AccountAuth(
    account: Account(
      Client().setEndpoint(_endpoint).setProject('testproject'),
    ),
    toId: AuthUserId.new,
    toPrefs: (_) => unit,
    fromPrefs: (_) => const {},
    toLabel: (_) => const Option.none(),
    browser: ({required url, required callbackUrlScheme}) async {
      opened.add((url: url, callbackUrlScheme: callbackUrlScheme));
      throw PlatformException(code: 'CANCELED');
    },
    oauthReturn: (project) async => (
      address: address,
      callbackUrlScheme: 'appwrite-callback-$project',
    ),
  );

  test('the server sends the browser on to the provider for a token', () async {
    // Act
    final client = auth('appwrite-callback-testproject://oauth');
    final result = await client
        .createOAuthToken(
          provider: OAuthProvider.github,
          scopes: ['read:user'],
        )
        .run();
    await client.close();

    // Assert
    expect(result.getLeft().toNullable(), isA<SignInCancelled>());
    final (status, location) = await _open(opened.last.url);
    expect(status, 301);
    final github = location.toNullable()!;
    expect(github.host, 'github.com');
    expect(github.queryParameters['scope'], contains('read:user'));
    final state =
        jsonDecode(github.queryParameters['state']!) as Map<String, dynamic>;
    expect(state['token'], isTrue);
    expect(state['success'], 'appwrite-callback-testproject://oauth');
    expect(state['failure'], 'appwrite-callback-testproject://oauth');
  });

  test('an address that is not a platform of the project is refused', () async {
    // Act
    final client = auth('https://not-a-platform.example.com/');
    await client.createOAuthToken(provider: OAuthProvider.github).run();
    await client.close();

    // Assert: the browser shows the error and never comes back.
    final (status, location) = await _open(opened.last.url);
    expect(status, 400);
    expect(location, const None());
  });
}
