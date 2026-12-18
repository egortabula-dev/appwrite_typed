import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:test/test.dart';

/// The classifier of every operation that sends a request.
const _families =
    <String, Exception Function(Object error, StackTrace stackTrace)>{
      'GetAuthUser': GetAuthUserException.fromError,
      'SignUp': SignUpException.fromError,
      'SignIn': SignInException.fromError,
      'SignOut': SignOutException.fromError,
      'GetSessions': GetSessionsException.fromError,
      'UpdateAuthUser': UpdateAuthUserException.fromError,
      'RequestEmailVerification': RequestEmailVerificationException.fromError,
      'ConfirmEmailVerification': ConfirmEmailVerificationException.fromError,
      'RequestRecovery': RequestRecoveryException.fromError,
      'ConfirmRecovery': ConfirmRecoveryException.fromError,
      'RequestSignIn': RequestSignInException.fromError,
      'RequestPhoneVerification': RequestPhoneVerificationException.fromError,
      'ConfirmPhoneVerification': ConfirmPhoneVerificationException.fromError,
      'DeactivateAccount': DeactivateAccountException.fromError,
      'GetSession': GetSessionException.fromError,
      'RefreshSession': RefreshSessionException.fromError,
      'PushTarget': PushTargetException.fromError,
      'GetMemberships': GetMembershipsException.fromError,
      'GetIdentities': GetIdentitiesException.fromError,
      'RemoveIdentity': RemoveIdentityException.fromError,
      'CreateJwt': CreateJwtException.fromError,
      'GetMfaFactors': GetMfaFactorsException.fromError,
      'StartMfaChallenge': StartMfaChallengeException.fromError,
      'ConfirmMfaChallenge': ConfirmMfaChallengeException.fromError,
      'MfaAuthenticator': MfaAuthenticatorException.fromError,
      'MfaRecoveryCodes': MfaRecoveryCodesException.fromError,
      'Passkey': PasskeyException.fromError,
      'GetDevice': GetDeviceException.fromError,
      'SwitchAccount': SwitchAccountException.fromError,
      'UploadFile': uploadFileExceptionOf,
      'GetFile': getFileExceptionOf,
      'GetExecution': getExecutionExceptionOf,
      'GetExecutions': getExecutionsExceptionOf,
      'ListTransactions': listTransactionsExceptionOf,
      'DeleteTransaction': deleteTransactionExceptionOf,
      'GetFiles': getFilesExceptionOf,
      'UpdateFile': updateFileExceptionOf,
      'DeleteFile': deleteFileExceptionOf,
      'ReadFile': readFileExceptionOf,
      'GetUserPhoto': getUserPhotoExceptionOf,
      'UpdatePhoto': UpdatePhotoException.fromError,
      'DeletePhoto': DeletePhotoException.fromError,
      'GetAvatar': getAvatarExceptionOf,
      'GetLocale': getLocaleExceptionOf,
      'GetPresences': GetPresencesException.fromError,
      'SetPresence': SetPresenceException.fromError,
      'UpdatePresence': UpdatePresenceException.fromError,
      'ClearPresence': ClearPresenceException.fromError,
      'SubscribeToTopic': SubscribeToTopicException.fromError,
      'UnsubscribeFromTopic': UnsubscribeFromTopicException.fromError,
      'ReceivePush': ReceivePushException.fromError,
      'Transaction': transactionExceptionOf,
      'CreateTeam': CreateTeamException.fromError,
      'GetTeams': GetTeamsException.fromError,
      'GetTeam': GetTeamException.fromError,
      'UpdateTeam': UpdateTeamException.fromError,
      'DeleteTeam': DeleteTeamException.fromError,
      'GetTeamMembers': GetTeamMembersException.fromError,
      'InviteToTeam': InviteToTeamException.fromError,
      'UpdateTeamMemberRoles': UpdateTeamMemberRolesException.fromError,
      'RemoveTeamMember': RemoveTeamMemberException.fromError,
      'LeaveTeam': LeaveTeamException.fromError,
      'AcceptTeamInvitation': AcceptTeamInvitationException.fromError,
      'GetVector': getVectorExceptionOf,
      'ListVectors': listVectorsExceptionOf,
      'WriteVector': writeVectorExceptionOf,
      'DeleteVector': deleteVectorExceptionOf,
    };

/// The variants that mean the same in every operation, by the end of their
/// name, and the interface each of them implements.
const _shared = {
  'NoConnection': 'NoConnectionFailure',
  'TimedOut': 'TimedOutFailure',
  'RateLimited': 'RateLimitedFailure',
  'ServerError': 'ServerErrorFailure',
  'Forbidden': 'ForbiddenFailure',
  'NotSignedIn': 'NotSignedInFailure',
  'Blocked': 'BlockedFailure',
  'Unexpected': 'UnexpectedFailure',
};

final _declaration = RegExp(
  r'^(?:final |sealed )?class (\w+)\s+extends\s+(\w+Exception)'
  r'(?:\s+implements\s+(\w+))?\s*\{',
  multiLine: true,
);

/// The files that declare the failures of the package: its own, and the
/// transactions, files, the locale, images, executions and the documents
/// of VectorsDB it shares with the server through the core.
List<File> _sources() => [
  ...Directory('lib/src').listSync().whereType<File>(),
  File('../appwrite_typed_core/lib/src/transactions.dart'),
  File('../appwrite_typed_core/lib/src/file_exceptions.dart'),
  File('../appwrite_typed_core/lib/src/locale.dart'),
  File('../appwrite_typed_core/lib/src/avatars.dart'),
  File('../appwrite_typed_core/lib/src/user_photo.dart'),
  File('../appwrite_typed_core/lib/src/executions.dart'),
  File('../appwrite_typed_core/lib/src/stored_transactions.dart'),
  File('../appwrite_typed_core/lib/src/vector_exceptions.dart'),
];

/// Every variant the package declares: its name, its family, and what it
/// implements.
List<({String name, String family, String? interface})> _variants() => [
  for (final file in _sources())
    for (final match in _declaration.allMatches(file.readAsStringSync()))
      (name: match[1]!, family: match[2]!, interface: match[3]),
];

void main() {
  group('every operation that sends a request', () {
    test('is in the list of this test', () {
      // Arrange
      final families = {
        for (final variant in _variants())
          // A stream is not a request: it is checked on its own below.
          if (variant.name.endsWith('NoConnection') &&
              variant.family != 'WatchException')
            variant.family.replaceFirst(RegExp(r'Exception$'), ''),
      };

      // Assert
      expect(_families.keys.toSet(), families);
    });

    for (final MapEntry(key: family, value: classify) in _families.entries) {
      test('$family names what it shares with the others', () {
        // Arrange
        final bug = StateError('bug');
        final trace = StackTrace.current;

        // Act
        final offline = classify(
          AppwriteException('SocketException: Connection refused'),
          trace,
        );
        final limited = classify(
          AppwriteException('slow down', 429, 'general_rate_limit_exceeded'),
          trace,
        );
        final down = classify(
          AppwriteException('Bad Gateway', 503, '', 'Bad Gateway'),
          trace,
        );
        final madeBySdk = classify(AppwriteException('no session', 500), trace);
        final unknown = classify(bug, trace);

        // Assert
        expect(offline, isA<NoConnectionFailure>());
        expect(limited, isA<RateLimitedFailure>());
        expect(
          down,
          isA<ServerErrorFailure>().having(
            (it) => it.statusCode,
            'statusCode',
            503,
          ),
        );
        expect('$down', '${family}ServerError(statusCode: 503)');
        expect(madeBySdk, isA<UnexpectedFailure>());
        expect(
          unknown,
          isA<UnexpectedFailure>()
              .having((it) => it.error, 'error', same(bug))
              .having((it) => it.stackTrace, 'stackTrace', same(trace)),
        );
      });
    }
  });

  group('a variant', () {
    test('that means the same in every operation implements the interface '
        'of that meaning', () {
      for (final variant in _variants()) {
        for (final MapEntry(key: ending, value: interface) in _shared.entries) {
          if (variant.name.endsWith(ending)) {
            expect(variant.interface, interface, reason: variant.name);
          }
        }
      }
    });

    test('of something that did not decode says what it was', () {
      // Arrange
      final malformed = [
        for (final variant in _variants())
          if (variant.name.contains('Malformed')) variant,
      ];

      // Assert
      expect(malformed, isNotEmpty);
      for (final variant in malformed) {
        expect(
          variant.interface,
          // A token is not an item with an id: the failure to read one
          // carries the error itself.
          variant.name == 'CreateJwtMalformed' ? isNull : 'MalformedFailure',
          reason: variant.name,
        );
      }
    });

    test('is read by this test, however it is declared', () {
      // Arrange
      final declared = RegExp(
        r'^(?:final )?class \w+\s+extends\s+\w+Exception\b',
        multiLine: true,
      );
      final all = [
        for (final file in _sources())
          ...declared.allMatches(file.readAsStringSync()),
      ];

      // Assert
      expect(_variants(), hasLength(all.length));
    });

    test('of an operation alone implements none of them', () {
      expect(
        const UploadFileAlreadyExists(),
        isNot(
          anyOf(
            isA<ForbiddenFailure>(),
            isA<UnexpectedFailure>(),
            isA<ServerErrorFailure>(),
          ),
        ),
      );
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
              "chars are a-z, A-Z, 0-9, and underscore. Can't start with a "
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
    test('is the code of an answer of 500 and above', () {
      expect(
        AppwriteException(
          'down',
          500,
          'general_unknown',
          '{}',
        ).serverErrorCode,
        500,
      );
      expect(AppwriteException('gate', 504, '', '').serverErrorCode, 504);
    });

    test('is nothing for another answer, or with no answer behind', () {
      for (final error in [
        AppwriteException('no', 404, 'row_not_found', '{}'),
        // The server does not do this at all: nothing to wait out.
        AppwriteException('off', 501, 'user_auth_method_unsupported', '{}'),
        AppwriteException('Invalid OAuth2 Response.', 500),
        AppwriteException('SocketException: Connection refused'),
        AppwriteException(),
      ]) {
        expect(error.serverErrorCode, isNull, reason: '$error');
      }
    });
  });

  test('a stream of events shares a lost connection, what did not decode '
      'and its catch-all', () {
    // Arrange
    final bug = StateError('bug');
    final trace = StackTrace.current;

    // Act
    final unknown = WatchException.fromError(bug, trace);

    // Assert
    expect(
      unknown,
      isA<UnexpectedFailure>()
          .having((it) => it.error, 'error', same(bug))
          .having((it) => it.stackTrace, 'stackTrace', same(trace)),
    );
    expect(const WatchNoConnection(), isA<NoConnectionFailure>());
    expect(
      WatchMalformed(
        MappingFailure(itemId: 'r1', error: bug, stackTrace: StackTrace.empty),
      ),
      isA<MalformedFailure>().having((it) => it.failure.itemId, 'itemId', 'r1'),
    );
  });
}
