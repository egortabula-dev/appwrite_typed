import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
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

  test('every family of failures has its own NoConnection variant, and '
      'keeps Unexpected for the rest', () {
    final families =
        <String, Object Function(Object error, StackTrace stackTrace)>{
          'GetAuthUser': GetAuthUserException.fromError,
          'SignUp': SignUpException.fromError,
          'SignIn': SignInException.fromError,
          'SignOut': SignOutException.fromError,
          'GetSessions': GetSessionsException.fromError,
          'UpdateAuthUser': UpdateAuthUserException.fromError,
          'RequestEmailVerification':
              RequestEmailVerificationException.fromError,
          'ConfirmEmailVerification':
              ConfirmEmailVerificationException.fromError,
          'RequestRecovery': RequestRecoveryException.fromError,
          'ConfirmRecovery': ConfirmRecoveryException.fromError,
          'RequestSignIn': RequestSignInException.fromError,
          'RequestPhoneVerification':
              RequestPhoneVerificationException.fromError,
          'ConfirmPhoneVerification':
              ConfirmPhoneVerificationException.fromError,
          'UploadFile': UploadFileException.fromError,
          'GetFile': GetFileException.fromError,
          'GetFiles': GetFilesException.fromError,
          'UpdateFile': UpdateFileException.fromError,
          'DeleteFile': DeleteFileException.fromError,
          'ReadFile': ReadFileException.fromError,
          'GetIdentities': GetIdentitiesException.fromError,
          'RemoveIdentity': RemoveIdentityException.fromError,
          'CreateJwt': CreateJwtException.fromError,
          'GetMfaFactors': GetMfaFactorsException.fromError,
          'StartMfaChallenge': StartMfaChallengeException.fromError,
          'ConfirmMfaChallenge': ConfirmMfaChallengeException.fromError,
          'MfaAuthenticator': MfaAuthenticatorException.fromError,
          'MfaRecoveryCodes': MfaRecoveryCodesException.fromError,
          'DeactivateAccount': DeactivateAccountException.fromError,
          'GetSession': GetSessionException.fromError,
          'RefreshSession': RefreshSessionException.fromError,
          'PushTarget': PushTargetException.fromError,
          'GetMemberships': GetMembershipsException.fromError,
          'GetUserPhoto': GetUserPhotoException.fromError,
          'Transaction': TransactionException.fromError,
        };

    expect(families, hasLength(34));
    for (final MapEntry(key: name, value: classify) in families.entries) {
      expect(
        '${classify(_hostNotFound, StackTrace.empty)}',
        '${name}NoConnection()',
      );
      expect(
        '${classify(_refused, StackTrace.empty)}',
        '${name}NoConnection()',
      );
      expect(
        '${classify(StateError('bug'), StackTrace.empty)}',
        startsWith('${name}Unexpected('),
      );
    }
  });
}
