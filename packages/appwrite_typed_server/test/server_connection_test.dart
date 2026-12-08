import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

const _environment = {
  'APPWRITE_FUNCTION_API_ENDPOINT': 'https://appwrite.example.com/v1',
  'APPWRITE_FUNCTION_PROJECT_ID': 'project',
};

AppwriteServer _server(Either<ServerSetupFailure, AppwriteServer> setUp) =>
    setUp.getOrElse((failure) => fail('Not set up: $failure'));

void main() {
  group('AppwriteServer.forExecution', () {
    test('connects with the key to the server of the environment', () {
      // Act
      final server = _server(
        AppwriteServer.forExecution(apiKey: 'key', environment: _environment),
      );

      // Assert
      expect(server.client.endPoint, 'https://appwrite.example.com/v1');
      expect(server.client.config, {'project': 'project', 'key': 'key'});
      expect(server.asUser, isA<None>());
    });

    test('connects as the user with the token of the user', () {
      // Act
      final server = _server(
        AppwriteServer.forExecution(
          apiKey: 'key',
          userJwt: const Some('jwt'),
          environment: _environment,
        ),
      );

      // Assert
      final asUser = server.asUser.toNullable()!;
      expect(asUser.endPoint, 'https://appwrite.example.com/v1');
      expect(asUser.config, {'project': 'project', 'jWT': 'jwt'});
    });

    test('takes an empty token for none', () {
      // Act
      final server = _server(
        AppwriteServer.forExecution(
          apiKey: 'key',
          userJwt: const Some(''),
          environment: _environment,
        ),
      );

      // Assert
      expect(server.asUser, isA<None>());
    });

    test('says what the environment and the request lack', () {
      for (final (environment, apiKey, failure) in [
        (<String, String>{}, 'key', isA<MissingEndpoint>()),
        (
          {'APPWRITE_FUNCTION_API_ENDPOINT': 'https://a.example.com/v1'},
          'key',
          isA<MissingProject>(),
        ),
        (
          {..._environment, 'APPWRITE_FUNCTION_PROJECT_ID': ''},
          'key',
          isA<MissingProject>(),
        ),
        (_environment, '', isA<MissingKey>()),
      ]) {
        expect(
          AppwriteServer.forExecution(
            apiKey: apiKey,
            environment: environment,
          ).getLeft().toNullable(),
          failure,
        );
      }
    });
  });

  group('AppwriteServer.connect', () {
    test('connects to the server it is given', () {
      // Act
      final server = AppwriteServer.connect(
        endpoint: 'https://backend.example.com/v1',
        project: 'other',
        apiKey: 'key',
        userJwt: const Some('jwt'),
        selfSigned: true,
      );

      // Assert
      expect(server.client.endPoint, 'https://backend.example.com/v1');
      expect(server.client.config, {'project': 'other', 'key': 'key'});
      expect(server.asUser.toNullable()!.config['jWT'], 'jwt');
    });
  });

  group('AppwriteServer.fromHeaders', () {
    test('reads the key and the token of the user in any case', () {
      // Act
      final server = _server(
        AppwriteServer.fromHeaders({
          'X-Appwrite-Key': 'key',
          'x-appwrite-user-jwt': 'jwt',
          'content-length': 0,
        }, environment: _environment),
      );

      // Assert
      expect(server.client.config['key'], 'key');
      expect(server.asUser.toNullable()!.config['jWT'], 'jwt');
    });

    test('fails without a key', () {
      expect(
        AppwriteServer.fromHeaders({
          'x-appwrite-user-jwt': 'jwt',
        }, environment: _environment).getLeft().toNullable(),
        isA<MissingKey>(),
      );
    });
  });
}
