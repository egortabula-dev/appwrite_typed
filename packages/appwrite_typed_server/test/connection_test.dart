import 'dart:async';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:test/test.dart';

/// What the SDK throws when the host is not found: the text of the original
/// error and no status code. Taken from a real run.
final _hostNotFound = AppwriteException(
  'ClientException with SocketException: Failed host lookup: '
  "'no-such-host.invalid' (OS Error: nodename nor servname provided, or not "
  'known, errno = 8), uri=https://no-such-host.invalid/v1/account',
);

final _refused = AppwriteException(
  'ClientException with SocketException: Connection refused (OS Error: '
  'Connection refused, errno = 61), address = 127.0.0.1, port = 49553',
);

void main() {
  group('isNoConnection', () {
    test('knows what the SDK throws when the server is not reached', () {
      for (final error in [
        _hostNotFound,
        _refused,
        AppwriteException('HandshakeException: Handshake error in client'),
        AppwriteException('ClientException: XMLHttpRequest error.'),
        AppwriteException('TimeoutException after 0:00:10.000000'),
        TimeoutException('no answer'),
      ]) {
        expect(isNoConnection(error), isTrue, reason: '$error');
      }
    });

    test('is not fooled by an answer of the server or another error', () {
      for (final error in <Object>[
        AppwriteException('Server Error', 500, 'general_unknown'),
        AppwriteException('SocketException in a message', 400),
        AppwriteException('Something else went wrong'),
        AppwriteException(),
        const FormatException('SocketException'),
        StateError('offline'),
      ]) {
        expect(isNoConnection(error), isFalse, reason: '$error');
      }
    });
  });

  group('isNoSuchRow', () {
    test('is the answer that the row is not there', () {
      expect(
        AppwriteException('no', 404, 'row_not_found', '{}').isNoSuchRow,
        isTrue,
      );
      expect(
        AppwriteException('no', 404, 'document_not_found', '{}').isNoSuchRow,
        isTrue,
      );
    });

    test('is an id of the row no row can have', () {
      expect(
        AppwriteException(
          'Invalid `rowId` param: UID must contain at most 36 chars. Valid '
              'chars are a-z, A-Z, 0-9, and underscore. Can\'t start with a '
              'leading underscore',
          400,
          'general_argument_invalid',
          '{}',
        ).isNoSuchRow,
        isTrue,
      );
    });

    test('is not another invalid argument, or another answer', () {
      for (final error in [
        AppwriteException(
          'Invalid `queries` param: Invalid query',
          400,
          'general_argument_invalid',
          '{}',
        ),
        AppwriteException('no', 404, 'table_not_found', '{}'),
        AppwriteException('Invalid `rowId` param', 500, 'general_unknown'),
        AppwriteException(),
      ]) {
        expect(error.isNoSuchRow, isFalse, reason: '$error');
      }
    });
  });

  group('serverErrorCode', () {
    test('is the code of an answer that says the server failed', () {
      for (final code in [500, 502, 503, 504]) {
        expect(
          AppwriteException(
            'Server Error',
            code,
            'general',
            '{}',
          ).serverErrorCode,
          code,
        );
      }
    });

    test('is null for 501, for other codes and without an answer', () {
      for (final error in [
        AppwriteException('Not implemented', 501, 'general', '{}'),
        AppwriteException('Not found', 404, 'row_not_found', '{}'),
        AppwriteException('Made by the SDK', 500),
        AppwriteException('No connection'),
      ]) {
        expect(error.serverErrorCode, isNull, reason: '$error');
      }
    });
  });
}
