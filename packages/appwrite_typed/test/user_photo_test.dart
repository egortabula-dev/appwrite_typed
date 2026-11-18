import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/src/enums.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockAccount extends Mock implements Account {}

class _MockClient extends Mock implements Client {}

extension type const _UserId(String value) implements Object {}

void main() {
  late _MockAccount account;
  late _MockClient client;
  late AccountAuth<_UserId, Map<String, dynamic>, String> auth;

  setUpAll(() {
    registerFallbackValue(HttpMethod.get);
    registerFallbackValue(ResponseType.bytes);
  });

  setUp(() {
    account = _MockAccount();
    client = _MockClient();
    when(() => account.client).thenReturn(client);
    when(() => client.endPoint).thenReturn('https://example.com/v1');
    when(() => client.config).thenReturn({'project': 'shop'});
    auth = AccountAuth(
      account: account,
      toId: _UserId.new,
      toPrefs: (prefs) => prefs,
      fromPrefs: (prefs) => prefs,
      toLabel: Option.of,
    );
  });

  void answer(Object Function() respond) => when(
    () => client.call(
      any(),
      path: any(named: 'path'),
      params: any(named: 'params'),
      headers: any(named: 'headers'),
      responseType: any(named: 'responseType'),
    ),
  ).thenAnswer((_) async => respond() as Response<dynamic>);

  Map<String, dynamic> sentParams() =>
      verify(
            () => client.call(
              HttpMethod.get,
              path: '/avatars/photo',
              params: captureAny(named: 'params'),
              headers: any(named: 'headers'),
              responseType: ResponseType.bytes,
            ),
          ).captured.single
          as Map<String, dynamic>;

  group('userPhotoUrl', () {
    test('points at the photo of the user in the project', () {
      // Act
      final url = userPhotoUrl(client: client, userId: 'u1');

      // Assert
      expect(
        url.toString(),
        'https://example.com/v1/avatars/photo?project=shop&userId=u1',
      );
    });

    test('carries the settings of the photo', () {
      // Act
      final url = auth.photoUrl(
        userId: const _UserId('u1'),
        photo: const UserPhoto(
          width: Some(64),
          height: Some(32),
          quality: Some(80),
          output: Some(PhotoFormat.webp),
          rating: Some(PhotoRating.pg),
        ),
      );

      // Assert
      expect(url.queryParameters, {
        'project': 'shop',
        'userId': 'u1',
        'width': '64',
        'height': '32',
        'quality': '80',
        'output': 'webp',
        'rating': 'pg',
      });
    });

    test('UserPhoto.square sets both sides', () {
      // Act
      final parameters = UserPhoto.square(48).toParameters();

      // Assert
      expect(parameters, {'width': '48', 'height': '48'});
    });
  });

  group('getPhoto', () {
    test('asks for the signed-in user when no id is given', () async {
      // Arrange
      final bytes = Uint8List.fromList([1, 2, 3]);
      answer(() => Response<dynamic>(data: bytes));

      // Act
      final result = await auth.getPhoto().run();

      // Assert
      expect(result.toNullable(), bytes);
      expect(sentParams(), {'userId': 'current()'});
    });

    test('asks for the given user with the settings', () async {
      // Arrange
      answer(() => Response<dynamic>(data: Uint8List(0)));

      // Act
      await auth
          .getPhoto(
            userId: const Some(_UserId('u1')),
            photo: UserPhoto.square(64),
          )
          .run();

      // Assert
      expect(sentParams(), {'userId': 'u1', 'width': 64, 'height': 64});
    });

    for (final (error, matcher) in <(Object, Matcher)>[
      (
        AppwriteException('', 404, 'user_not_found'),
        isA<GetUserPhotoNotFound>(),
      ),
      (AppwriteException('', 429), isA<GetUserPhotoRateLimited>()),
      (
        AppwriteException('Invalid `width` param', 400),
        isA<GetUserPhotoRejected>().having(
          (rejected) => rejected.message,
          'message',
          const Some('Invalid `width` param'),
        ),
      ),
      (Exception('offline'), isA<GetUserPhotoUnexpected>()),
    ]) {
      test('turns $error into its variant', () async {
        // Arrange
        when(
          () => client.call(
            any(),
            path: any(named: 'path'),
            params: any(named: 'params'),
            headers: any(named: 'headers'),
            responseType: any(named: 'responseType'),
          ),
        ).thenThrow(error);

        // Act
        final result = await auth.getPhoto().run();

        // Assert
        expect(result.getLeft().toNullable(), matcher);
      });
    }
  });
}
