// Checks the photo of a user against a real Appwrite server.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates the test account
// and deletes it afterwards.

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

/// The first bytes of every PNG file.
const _png = [0x89, 0x50, 0x4E, 0x47];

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

Future<(int, String, List<int>)> _open(Uri url) async {
  final client = HttpClient();
  try {
    final response = await (await client.getUrl(url)).close();
    final bytes = await response.fold<List<int>>(
      [],
      (all, chunk) => all..addAll(chunk),
    );
    return (
      response.statusCode,
      response.headers.contentType?.mimeType ?? '',
      bytes,
    );
  } finally {
    client.close();
  }
}

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  final skip = apiKey == null ? 'APPWRITE_API_KEY is not set' : null;

  group('the photo of a user', skip: skip, () {
    final userId = AuthUserId(
      'photo-${DateTime.now().millisecondsSinceEpoch}',
    );
    late AuthClient auth;

    setUpAll(() async {
      _useRealServer();
      auth = AuthClient(
        realtime: Realtime(Client()),
        teams: Teams(Client()),
        account: Account(
          Client().setEndpoint(_endpoint).setProject('testproject'),
        ),
      );
      expect(
        await _asServer(
          'POST',
          '/users',
          apiKey!,
          body: {'userId': userId.value, 'name': 'Photo Check'},
        ),
        201,
      );
    });

    tearDownAll(() async {
      await _asServer('DELETE', '/users/${userId.value}', apiKey!);
      await auth.close();
    });

    test('of a user without a photo is a picture all the same', () async {
      final result = await auth.getPhoto(userId: Some(userId)).run();

      expect(result.toNullable()?.take(4), _png);
    });

    test('comes in the size and format asked for', () async {
      final small = await auth
          .getPhoto(userId: Some(userId), photo: UserPhoto.square(32))
          .run();
      final large = await auth
          .getPhoto(userId: Some(userId), photo: UserPhoto.square(512))
          .run();
      final webp = await auth
          .getPhoto(
            userId: Some(userId),
            photo: const UserPhoto(output: Some(PhotoFormat.webp)),
          )
          .run();

      expect(
        small.toNullable()!.length,
        lessThan(large.toNullable()!.length),
      );
      expect(utf8.decode(webp.toNullable()!.sublist(8, 12)), 'WEBP');
    });

    test('of nobody, asked by a guest, is the placeholder', () async {
      final result = await auth.getPhoto().run();

      expect(result.toNullable()?.take(4), _png);
    });

    test('of an unknown user is GetUserPhotoNotFound', () async {
      final result = await auth
          .getPhoto(userId: const Some(AuthUserId('no-such-user')))
          .run();

      expect(result.getLeft().toNullable(), isA<GetUserPhotoNotFound>());
    });

    test('of a size the server does not render is rejected', () async {
      final result = await auth
          .getPhoto(
            userId: Some(userId),
            photo: UserPhoto.square(UserPhoto.maximumSize + 1),
          )
          .run();

      expect(result.getLeft().toNullable(), isA<GetUserPhotoRejected>());
    });

    test('opens by its direct link without a session', () async {
      final (status, type, bytes) = await _open(
        auth.photoUrl(
          userId: userId,
          photo: const UserPhoto(
            width: Some(48),
            height: Some(48),
            output: Some(PhotoFormat.jpg),
          ),
        ),
      );

      expect(status, 200);
      expect(type, 'image/jpeg');
      expect(bytes, isNotEmpty);
    });
  });
}
