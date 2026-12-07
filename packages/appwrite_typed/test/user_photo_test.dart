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

  group('updatePhoto', () {
    void answerUpload(Object Function() respond) => when(
      () => client.chunkedUpload(
        path: any(named: 'path'),
        params: any(named: 'params'),
        paramName: any(named: 'paramName'),
        idParamName: any(named: 'idParamName'),
        headers: any(named: 'headers'),
        onProgress: any(named: 'onProgress'),
        responseType: any(named: 'responseType'),
        method: any(named: 'method'),
      ),
    ).thenAnswer((_) async => respond() as Response<dynamic>);

    final photo = InputFile.fromBytes(
      bytes: Uint8List.fromList([1, 2, 3]),
      filename: 'me.png',
    );

    test('puts the file with PUT on the photo of the account', () async {
      // Arrange
      answerUpload(() => Response<dynamic>(data: _account()));

      // Act
      final result = await auth.updatePhoto(file: photo).run();

      // Assert
      expect(result, Either<UpdatePhotoException, Unit>.right(unit));
      final captured = verify(
        () => client.chunkedUpload(
          path: '/avatars/photo',
          params: captureAny(named: 'params'),
          paramName: 'file',
          idParamName: any(named: 'idParamName'),
          headers: any(named: 'headers'),
          onProgress: any(named: 'onProgress'),
          responseType: any(named: 'responseType'),
          method: HttpMethod.put,
        ),
      ).captured;
      expect((captured.single as Map)['file'], same(photo));
    });

    test('fails without a request for bytes over the limit', () async {
      // Act
      final result = await auth
          .updatePhoto(
            file: InputFile.fromBytes(
              bytes: Uint8List(maximumPhotoBytes + 1),
              filename: 'big.png',
            ),
          )
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isA<UpdatePhotoTooLarge>());
      verifyNever(
        () => client.chunkedUpload(
          path: any(named: 'path'),
          params: any(named: 'params'),
          paramName: any(named: 'paramName'),
          idParamName: any(named: 'idParamName'),
          headers: any(named: 'headers'),
          onProgress: any(named: 'onProgress'),
          responseType: any(named: 'responseType'),
          method: any(named: 'method'),
        ),
      );
    });

    for (final (error, matcher) in <(Object, Matcher)>[
      (
        AppwriteException(
          'Photo must be at most 5MB',
          400,
          'storage_invalid_file_size',
        ),
        isA<UpdatePhotoTooLarge>(),
      ),
      (
        AppwriteException(
          'File extension not allowed',
          400,
          'storage_file_type_unsupported',
        ),
        isA<UpdatePhotoUnsupportedType>(),
      ),
      (
        AppwriteException('missing scopes', 401, 'general_unauthorized_scope'),
        isA<UpdatePhotoNotSignedIn>(),
      ),
      (AppwriteException('', 401, 'user_blocked'), isA<UpdatePhotoBlocked>()),
      (AppwriteException('', 429), isA<UpdatePhotoRateLimited>()),
      (AppwriteException('bad', 400), isA<UpdatePhotoRejected>()),
      (
        AppwriteException('', 500, 'general_unknown', '{}'),
        isA<UpdatePhotoServerError>(),
      ),
      (
        AppwriteException('SocketException: Connection refused'),
        isA<UpdatePhotoNoConnection>(),
      ),
      (StateError('bug'), isA<UpdatePhotoUnexpected>()),
    ]) {
      test('turns $error into its variant', () async {
        // Arrange
        answerUpload(
          () => Error.throwWithStackTrace(error, StackTrace.current),
        );

        // Act
        final result = await auth.updatePhoto(file: photo).run();

        // Assert
        expect(result.getLeft().toNullable(), matcher);
      });
    }
  });

  group('deletePhoto', () {
    test('deletes the photo of the account', () async {
      // Arrange
      when(
        () => client.call(
          any(),
          path: any(named: 'path'),
          params: any(named: 'params'),
          headers: any(named: 'headers'),
          responseType: any(named: 'responseType'),
        ),
      ).thenAnswer((_) async => Response<dynamic>(data: ''));

      // Act
      final result = await auth.deletePhoto().run();

      // Assert
      expect(result, Either<DeletePhotoException, Unit>.right(unit));
      verify(
        () => client.call(
          HttpMethod.delete,
          path: '/avatars/photo',
          params: any(named: 'params'),
          headers: any(named: 'headers'),
          responseType: any(named: 'responseType'),
        ),
      ).called(1);
    });

    test('says when nobody is signed in', () async {
      // Arrange
      when(
        () => client.call(
          any(),
          path: any(named: 'path'),
          params: any(named: 'params'),
          headers: any(named: 'headers'),
          responseType: any(named: 'responseType'),
        ),
      ).thenThrow(
        AppwriteException('missing scopes', 401, 'general_unauthorized_scope'),
      );

      // Act
      final result = await auth.deletePhoto().run();

      // Assert
      expect(result.getLeft().toNullable(), isA<DeletePhotoNotSignedIn>());
    });
  });
}

Map<String, dynamic> _account() => {
  r'$id': 'u1',
  r'$createdAt': '2026-01-01T00:00:00.000+00:00',
  r'$updatedAt': '2026-01-01T00:00:00.000+00:00',
  'name': 'Ann',
  'registration': '2026-01-01T00:00:00.000+00:00',
  'status': true,
  'labels': <String>[],
  'passwordUpdate': '',
  'email': '',
  'phone': '',
  'emailVerification': false,
  'phoneVerification': false,
  'mfa': false,
  'prefs': <String, dynamic>{},
  'targets': <Map<String, dynamic>>[],
  'accessedAt': '',
};
