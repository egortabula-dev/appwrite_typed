import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

const _endpoint = 'https://appwrite.example.com/v1';

AppwriteServer _server(Either<ServerSetupFailure, AppwriteServer> setUp) =>
    setUp.getOrElse((failure) => fail('Not set up: $failure'));

void main() {
  group('AppwriteServer.forExecution', () {
    test('connects with the key to the server it is given', () {
      // Act
      final server = _server(
        AppwriteServer.forExecution(
          endpoint: _endpoint,
          project: 'project',
          apiKey: 'key',
        ),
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
          endpoint: _endpoint,
          project: 'project',
          apiKey: 'key',
          userJwt: const Some('jwt'),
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
          endpoint: _endpoint,
          project: 'project',
          apiKey: 'key',
          userJwt: const Some(''),
        ),
      );

      // Assert
      expect(server.asUser, isA<None>());
    });

    test('says what is missing', () {
      for (final (endpoint, project, apiKey, failure) in [
        ('', 'project', 'key', isA<MissingEndpoint>()),
        (_endpoint, '', 'key', isA<MissingProject>()),
        (_endpoint, 'project', '', isA<MissingKey>()),
      ]) {
        expect(
          AppwriteServer.forExecution(
            endpoint: endpoint,
            project: project,
            apiKey: apiKey,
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
        AppwriteServer.fromHeaders(
          {
            'X-Appwrite-Key': 'key',
            'x-appwrite-user-jwt': 'jwt',
            'content-length': 0,
          },
          endpoint: _endpoint,
          project: 'project',
        ),
      );

      // Assert
      expect(server.client.config['key'], 'key');
      expect(server.asUser.toNullable()!.config['jWT'], 'jwt');
    });

    test('fails without a key', () {
      expect(
        AppwriteServer.fromHeaders(
          {'x-appwrite-user-jwt': 'jwt'},
          endpoint: _endpoint,
          project: 'project',
        ).getLeft().toNullable(),
        isA<MissingKey>(),
      );
    });
  });
}
