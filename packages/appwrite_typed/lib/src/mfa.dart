import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// A second-factor challenge the server started, waiting for its code.
///
/// Returned by the method that starts the challenge and accepted only by the
/// method that confirms it, so the two calls cannot be mismatched.
final class MfaChallenge {
  /// Creates an [MfaChallenge].
  const MfaChallenge({
    required this.id,
    required this.factor,
    required this.expiresAt,
  });

  /// The id of the challenge.
  final String id;

  /// The factor the code is expected from.
  final MfaFactor factor;

  /// When the challenge stops working.
  final DateTime expiresAt;

  @override
  String toString() => 'MfaChallenge($factor, expiresAt: $expiresAt)';
}

/// What an authenticator application needs to start giving codes for the
/// account. The authenticator is not in use until a code from it confirms
/// it.
final class MfaAuthenticatorSetup {
  /// Creates an [MfaAuthenticatorSetup].
  const MfaAuthenticatorSetup({required this.secret, required this.uri});

  /// The secret, for typing it into the application by hand.
  final String secret;

  /// The `otpauth://` address with the secret: show it as a QR code.
  final Uri uri;

  @override
  String toString() => 'MfaAuthenticatorSetup()';
}

/// The ways reading the second factors of the account can fail.
sealed class GetMfaFactorsException implements ClientFailure {
  const GetMfaFactorsException();

  /// Classifies an error thrown by the SDK call.
  static GetMfaFactorsException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const GetMfaFactorsNoConnection(),
    AppwriteException(code: 401) => const GetMfaFactorsNotSignedIn(),
    AppwriteException(code: 429) => const GetMfaFactorsRateLimited(),
    AppwriteException(serverErrorCode: final code?) => GetMfaFactorsServerError(
      code,
    ),
    _ => GetMfaFactorsUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    GetMfaFactorsNoConnection() => FailureKind.noConnection,
    GetMfaFactorsTimedOut() => FailureKind.timedOut,
    GetMfaFactorsNotSignedIn() => FailureKind.notSignedIn,
    GetMfaFactorsRateLimited() => FailureKind.rateLimited,
    GetMfaFactorsServerError() => FailureKind.serverError,
    GetMfaFactorsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetMfaFactorsNoConnection extends GetMfaFactorsException
    implements NoConnectionFailure {
  /// Creates a [GetMfaFactorsNoConnection].
  const GetMfaFactorsNoConnection();

  @override
  String toString() => 'GetMfaFactorsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetMfaFactorsTimedOut extends GetMfaFactorsException
    implements TimedOutFailure {
  /// Creates a [GetMfaFactorsTimedOut].
  const GetMfaFactorsTimedOut();

  @override
  String toString() => 'GetMfaFactorsTimedOut()';
}

/// Nobody is signed in.
final class GetMfaFactorsNotSignedIn extends GetMfaFactorsException
    implements NotSignedInFailure {
  /// Creates a [GetMfaFactorsNotSignedIn].
  const GetMfaFactorsNotSignedIn();

  @override
  String toString() => 'GetMfaFactorsNotSignedIn()';
}

/// Too many requests: try again later.
final class GetMfaFactorsRateLimited extends GetMfaFactorsException
    implements RateLimitedFailure {
  /// Creates a [GetMfaFactorsRateLimited].
  const GetMfaFactorsRateLimited();

  @override
  String toString() => 'GetMfaFactorsRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetMfaFactorsServerError extends GetMfaFactorsException
    implements ServerErrorFailure {
  /// Creates a [GetMfaFactorsServerError].
  const GetMfaFactorsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetMfaFactorsServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetMfaFactorsUnexpected extends GetMfaFactorsException
    implements UnexpectedFailure {
  /// Creates a [GetMfaFactorsUnexpected].
  const GetMfaFactorsUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetMfaFactorsUnexpected($error)';
}

/// The ways starting a second-factor challenge can fail.
sealed class StartMfaChallengeException implements ClientFailure {
  const StartMfaChallengeException();

  /// Classifies an error thrown by the SDK call.
  static StartMfaChallengeException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const StartMfaChallengeNoConnection(),
    AppwriteException(type: 'user_phone_not_found') =>
      const StartMfaChallengeNoPhone(),
    AppwriteException(type: 'user_email_not_verified') =>
      const StartMfaChallengeEmailNotVerified(),
    AppwriteException(type: 'general_smtp_disabled') =>
      const StartMfaChallengeMailUnavailable(),
    AppwriteException(type: 'general_phone_disabled') =>
      const StartMfaChallengeSmsUnavailable(),
    AppwriteException(code: 401) => const StartMfaChallengeNotSignedIn(),
    AppwriteException(code: 429) => const StartMfaChallengeRateLimited(),
    AppwriteException(code: 400, :final message) => StartMfaChallengeRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(serverErrorCode: final code?) =>
      StartMfaChallengeServerError(code),
    _ => StartMfaChallengeUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    StartMfaChallengeNoConnection() => FailureKind.noConnection,
    StartMfaChallengeTimedOut() => FailureKind.timedOut,
    StartMfaChallengeEmailNotVerified() => FailureKind.conflict,
    StartMfaChallengeMailUnavailable() => FailureKind.unavailable,
    StartMfaChallengeNoPhone() => FailureKind.conflict,
    StartMfaChallengeNotSignedIn() => FailureKind.notSignedIn,
    StartMfaChallengeRateLimited() => FailureKind.rateLimited,
    StartMfaChallengeRejected() => FailureKind.rejected,
    StartMfaChallengeSmsUnavailable() => FailureKind.unavailable,
    StartMfaChallengeServerError() => FailureKind.serverError,
    StartMfaChallengeUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class StartMfaChallengeNoConnection extends StartMfaChallengeException
    implements NoConnectionFailure {
  /// Creates a [StartMfaChallengeNoConnection].
  const StartMfaChallengeNoConnection();

  @override
  String toString() => 'StartMfaChallengeNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class StartMfaChallengeTimedOut extends StartMfaChallengeException
    implements TimedOutFailure {
  /// Creates a [StartMfaChallengeTimedOut].
  const StartMfaChallengeTimedOut();

  @override
  String toString() => 'StartMfaChallengeTimedOut()';
}

/// The email of the account is not verified, so it cannot be a factor.
final class StartMfaChallengeEmailNotVerified
    extends StartMfaChallengeException {
  /// Creates a [StartMfaChallengeEmailNotVerified].
  const StartMfaChallengeEmailNotVerified();

  @override
  String toString() => 'StartMfaChallengeEmailNotVerified()';
}

/// The server cannot send email: SMTP is not set up on it.
final class StartMfaChallengeMailUnavailable
    extends StartMfaChallengeException {
  /// Creates a [StartMfaChallengeMailUnavailable].
  const StartMfaChallengeMailUnavailable();

  @override
  String toString() => 'StartMfaChallengeMailUnavailable()';
}

/// The account has no phone to send the code to.
final class StartMfaChallengeNoPhone extends StartMfaChallengeException {
  /// Creates a [StartMfaChallengeNoPhone].
  const StartMfaChallengeNoPhone();

  @override
  String toString() => 'StartMfaChallengeNoPhone()';
}

/// Nobody is signed in.
final class StartMfaChallengeNotSignedIn extends StartMfaChallengeException
    implements NotSignedInFailure {
  /// Creates a [StartMfaChallengeNotSignedIn].
  const StartMfaChallengeNotSignedIn();

  @override
  String toString() => 'StartMfaChallengeNotSignedIn()';
}

/// Too many requests: try again later.
final class StartMfaChallengeRateLimited extends StartMfaChallengeException
    implements RateLimitedFailure {
  /// Creates a [StartMfaChallengeRateLimited].
  const StartMfaChallengeRateLimited();

  @override
  String toString() => 'StartMfaChallengeRateLimited()';
}

/// The server refused the request as invalid.
final class StartMfaChallengeRejected extends StartMfaChallengeException {
  /// Creates a [StartMfaChallengeRejected].
  const StartMfaChallengeRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'StartMfaChallengeRejected($message)';
}

/// The server cannot send SMS: no SMS provider is set up on it.
final class StartMfaChallengeSmsUnavailable extends StartMfaChallengeException {
  /// Creates a [StartMfaChallengeSmsUnavailable].
  const StartMfaChallengeSmsUnavailable();

  @override
  String toString() => 'StartMfaChallengeSmsUnavailable()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class StartMfaChallengeServerError extends StartMfaChallengeException
    implements ServerErrorFailure {
  /// Creates a [StartMfaChallengeServerError].
  const StartMfaChallengeServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'StartMfaChallengeServerError(statusCode: $statusCode)';
}

/// Anything else.
final class StartMfaChallengeUnexpected extends StartMfaChallengeException
    implements UnexpectedFailure {
  /// Creates a [StartMfaChallengeUnexpected].
  const StartMfaChallengeUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'StartMfaChallengeUnexpected($error)';
}

/// The ways confirming a second-factor challenge can fail.
sealed class ConfirmMfaChallengeException implements ClientFailure {
  const ConfirmMfaChallengeException();

  /// Classifies an error thrown by the SDK call.
  static ConfirmMfaChallengeException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const ConfirmMfaChallengeNoConnection(),
    AppwriteException(type: 'user_invalid_token') =>
      const ConfirmMfaChallengeInvalidCode(),
    AppwriteException(code: 401) => const ConfirmMfaChallengeNotSignedIn(),
    AppwriteException(code: 429) => const ConfirmMfaChallengeRateLimited(),
    AppwriteException(code: 400, :final message) => ConfirmMfaChallengeRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(serverErrorCode: final code?) =>
      ConfirmMfaChallengeServerError(code),
    _ => ConfirmMfaChallengeUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    ConfirmMfaChallengeNoConnection() => FailureKind.noConnection,
    ConfirmMfaChallengeTimedOut() => FailureKind.timedOut,
    ConfirmMfaChallengeInvalidCode() => FailureKind.rejected,
    ConfirmMfaChallengeMalformedUser() => FailureKind.malformed,
    ConfirmMfaChallengeNotSignedIn() => FailureKind.notSignedIn,
    ConfirmMfaChallengeRateLimited() => FailureKind.rateLimited,
    ConfirmMfaChallengeRejected() => FailureKind.rejected,
    ConfirmMfaChallengeServerError() => FailureKind.serverError,
    ConfirmMfaChallengeUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ConfirmMfaChallengeNoConnection extends ConfirmMfaChallengeException
    implements NoConnectionFailure {
  /// Creates a [ConfirmMfaChallengeNoConnection].
  const ConfirmMfaChallengeNoConnection();

  @override
  String toString() => 'ConfirmMfaChallengeNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class ConfirmMfaChallengeTimedOut extends ConfirmMfaChallengeException
    implements TimedOutFailure {
  /// Creates a [ConfirmMfaChallengeTimedOut].
  const ConfirmMfaChallengeTimedOut();

  @override
  String toString() => 'ConfirmMfaChallengeTimedOut()';
}

/// The code is wrong, was used already or has expired. A code of an
/// authenticator works once: wait for the next one.
final class ConfirmMfaChallengeInvalidCode
    extends ConfirmMfaChallengeException {
  /// Creates a [ConfirmMfaChallengeInvalidCode].
  const ConfirmMfaChallengeInvalidCode();

  @override
  String toString() => 'ConfirmMfaChallengeInvalidCode()';
}

/// The server answered, but the account it described could not be read.
final class ConfirmMfaChallengeMalformedUser
    extends ConfirmMfaChallengeException
    implements MalformedFailure {
  /// Creates a [ConfirmMfaChallengeMalformedUser].
  const ConfirmMfaChallengeMalformedUser(this.failure);

  /// The account that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'ConfirmMfaChallengeMalformedUser($failure)';
}

/// Nobody is signed in.
final class ConfirmMfaChallengeNotSignedIn extends ConfirmMfaChallengeException
    implements NotSignedInFailure {
  /// Creates a [ConfirmMfaChallengeNotSignedIn].
  const ConfirmMfaChallengeNotSignedIn();

  @override
  String toString() => 'ConfirmMfaChallengeNotSignedIn()';
}

/// Too many requests: try again later.
final class ConfirmMfaChallengeRateLimited extends ConfirmMfaChallengeException
    implements RateLimitedFailure {
  /// Creates a [ConfirmMfaChallengeRateLimited].
  const ConfirmMfaChallengeRateLimited();

  @override
  String toString() => 'ConfirmMfaChallengeRateLimited()';
}

/// The server refused the request as invalid.
final class ConfirmMfaChallengeRejected extends ConfirmMfaChallengeException {
  /// Creates a [ConfirmMfaChallengeRejected].
  const ConfirmMfaChallengeRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'ConfirmMfaChallengeRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class ConfirmMfaChallengeServerError extends ConfirmMfaChallengeException
    implements ServerErrorFailure {
  /// Creates a [ConfirmMfaChallengeServerError].
  const ConfirmMfaChallengeServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'ConfirmMfaChallengeServerError(statusCode: $statusCode)';
}

/// Anything else.
final class ConfirmMfaChallengeUnexpected extends ConfirmMfaChallengeException
    implements UnexpectedFailure {
  /// Creates a [ConfirmMfaChallengeUnexpected].
  const ConfirmMfaChallengeUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ConfirmMfaChallengeUnexpected($error)';
}

/// The ways adding, confirming or removing the authenticator of the
/// account can fail.
sealed class MfaAuthenticatorException implements ClientFailure {
  const MfaAuthenticatorException();

  /// Classifies an error thrown by the SDK call.
  static MfaAuthenticatorException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const MfaAuthenticatorNoConnection(),
    AppwriteException(type: 'user_invalid_token') =>
      const MfaAuthenticatorInvalidCode(),
    AppwriteException(type: 'user_authenticator_not_found') =>
      const MfaAuthenticatorNotFound(),
    AppwriteException(type: 'user_challenge_required') =>
      const MfaAuthenticatorChallengeRequired(),
    AppwriteException(type: 'user_more_factors_required') =>
      const MfaAuthenticatorMfaRequired(),
    AppwriteException(type: 'user_authenticator_last_factor') =>
      const MfaAuthenticatorLastFactor(),
    AppwriteException(code: 401) => const MfaAuthenticatorNotSignedIn(),
    AppwriteException(code: 429) => const MfaAuthenticatorRateLimited(),
    AppwriteException(code: 400, :final message) => MfaAuthenticatorRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(serverErrorCode: final code?) =>
      MfaAuthenticatorServerError(code),
    _ => MfaAuthenticatorUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    MfaAuthenticatorNoConnection() => FailureKind.noConnection,
    MfaAuthenticatorTimedOut() => FailureKind.timedOut,
    MfaAuthenticatorChallengeRequired() => FailureKind.mfaRequired,
    MfaAuthenticatorInvalidCode() => FailureKind.rejected,
    MfaAuthenticatorMfaRequired() => FailureKind.mfaRequired,
    MfaAuthenticatorLastFactor() => FailureKind.conflict,
    MfaAuthenticatorNotFound() => FailureKind.notFound,
    MfaAuthenticatorNotSignedIn() => FailureKind.notSignedIn,
    MfaAuthenticatorRateLimited() => FailureKind.rateLimited,
    MfaAuthenticatorRejected() => FailureKind.rejected,
    MfaAuthenticatorServerError() => FailureKind.serverError,
    MfaAuthenticatorUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class MfaAuthenticatorNoConnection extends MfaAuthenticatorException
    implements NoConnectionFailure {
  /// Creates a [MfaAuthenticatorNoConnection].
  const MfaAuthenticatorNoConnection();

  @override
  String toString() => 'MfaAuthenticatorNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class MfaAuthenticatorTimedOut extends MfaAuthenticatorException
    implements TimedOutFailure {
  /// Creates a [MfaAuthenticatorTimedOut].
  const MfaAuthenticatorTimedOut();

  @override
  String toString() => 'MfaAuthenticatorTimedOut()';
}

/// The session has not passed a second factor yet, and the server asks for
/// one before this: start a challenge and confirm it, then try again.
final class MfaAuthenticatorChallengeRequired
    extends MfaAuthenticatorException {
  /// Creates a [MfaAuthenticatorChallengeRequired].
  const MfaAuthenticatorChallengeRequired();

  @override
  String toString() => 'MfaAuthenticatorChallengeRequired()';
}

/// The code is wrong, was used already or has expired. A code of an
/// authenticator works once: wait for the next one.
final class MfaAuthenticatorInvalidCode extends MfaAuthenticatorException {
  /// Creates a [MfaAuthenticatorInvalidCode].
  const MfaAuthenticatorInvalidCode();

  @override
  String toString() => 'MfaAuthenticatorInvalidCode()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class MfaAuthenticatorMfaRequired extends MfaAuthenticatorException {
  /// Creates a [MfaAuthenticatorMfaRequired].
  const MfaAuthenticatorMfaRequired();

  @override
  String toString() => 'MfaAuthenticatorMfaRequired()';
}

/// The authenticator is the last confirmed factor of an account with the
/// second factor on: the server keeps it until the second factor is turned
/// off. Appwrite 2.8 and later.
final class MfaAuthenticatorLastFactor extends MfaAuthenticatorException {
  /// Creates a [MfaAuthenticatorLastFactor].
  const MfaAuthenticatorLastFactor();

  @override
  String toString() => 'MfaAuthenticatorLastFactor()';
}

/// The account has no authenticator: add one first.
final class MfaAuthenticatorNotFound extends MfaAuthenticatorException
    implements NotFoundFailure {
  /// Creates a [MfaAuthenticatorNotFound].
  const MfaAuthenticatorNotFound();

  @override
  String toString() => 'MfaAuthenticatorNotFound()';
}

/// Nobody is signed in.
final class MfaAuthenticatorNotSignedIn extends MfaAuthenticatorException
    implements NotSignedInFailure {
  /// Creates a [MfaAuthenticatorNotSignedIn].
  const MfaAuthenticatorNotSignedIn();

  @override
  String toString() => 'MfaAuthenticatorNotSignedIn()';
}

/// Too many requests: try again later.
final class MfaAuthenticatorRateLimited extends MfaAuthenticatorException
    implements RateLimitedFailure {
  /// Creates a [MfaAuthenticatorRateLimited].
  const MfaAuthenticatorRateLimited();

  @override
  String toString() => 'MfaAuthenticatorRateLimited()';
}

/// The server refused the request as invalid.
final class MfaAuthenticatorRejected extends MfaAuthenticatorException {
  /// Creates a [MfaAuthenticatorRejected].
  const MfaAuthenticatorRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'MfaAuthenticatorRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class MfaAuthenticatorServerError extends MfaAuthenticatorException
    implements ServerErrorFailure {
  /// Creates a [MfaAuthenticatorServerError].
  const MfaAuthenticatorServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'MfaAuthenticatorServerError(statusCode: $statusCode)';
}

/// Anything else.
final class MfaAuthenticatorUnexpected extends MfaAuthenticatorException
    implements UnexpectedFailure {
  /// Creates a [MfaAuthenticatorUnexpected].
  const MfaAuthenticatorUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'MfaAuthenticatorUnexpected($error)';
}

/// The ways creating, reading or regenerating the recovery codes of the
/// account can fail.
sealed class MfaRecoveryCodesException implements ClientFailure {
  const MfaRecoveryCodesException();

  /// Classifies an error thrown by the SDK call.
  static MfaRecoveryCodesException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const MfaRecoveryCodesNoConnection(),
    AppwriteException(type: 'user_challenge_required') =>
      const MfaRecoveryCodesChallengeRequired(),
    AppwriteException(type: 'user_more_factors_required') =>
      const MfaRecoveryCodesMfaRequired(),
    AppwriteException(type: 'user_recovery_codes_already_exists') =>
      const MfaRecoveryCodesAlreadyExist(),
    AppwriteException(code: 401) => const MfaRecoveryCodesNotSignedIn(),
    AppwriteException(code: 429) => const MfaRecoveryCodesRateLimited(),
    AppwriteException(serverErrorCode: final code?) =>
      MfaRecoveryCodesServerError(code),
    _ => MfaRecoveryCodesUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    MfaRecoveryCodesNoConnection() => FailureKind.noConnection,
    MfaRecoveryCodesTimedOut() => FailureKind.timedOut,
    MfaRecoveryCodesAlreadyExist() => FailureKind.alreadyExists,
    MfaRecoveryCodesChallengeRequired() => FailureKind.mfaRequired,
    MfaRecoveryCodesMfaRequired() => FailureKind.mfaRequired,
    MfaRecoveryCodesNotSignedIn() => FailureKind.notSignedIn,
    MfaRecoveryCodesRateLimited() => FailureKind.rateLimited,
    MfaRecoveryCodesServerError() => FailureKind.serverError,
    MfaRecoveryCodesUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class MfaRecoveryCodesNoConnection extends MfaRecoveryCodesException
    implements NoConnectionFailure {
  /// Creates a [MfaRecoveryCodesNoConnection].
  const MfaRecoveryCodesNoConnection();

  @override
  String toString() => 'MfaRecoveryCodesNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class MfaRecoveryCodesTimedOut extends MfaRecoveryCodesException
    implements TimedOutFailure {
  /// Creates a [MfaRecoveryCodesTimedOut].
  const MfaRecoveryCodesTimedOut();

  @override
  String toString() => 'MfaRecoveryCodesTimedOut()';
}

/// The account has recovery codes already: read them or regenerate them.
final class MfaRecoveryCodesAlreadyExist extends MfaRecoveryCodesException
    implements AlreadyExistsFailure {
  /// Creates a [MfaRecoveryCodesAlreadyExist].
  const MfaRecoveryCodesAlreadyExist();

  @override
  String toString() => 'MfaRecoveryCodesAlreadyExist()';
}

/// The session has not passed a second factor yet, and the server asks for
/// one before this: start a challenge and confirm it, then try again.
final class MfaRecoveryCodesChallengeRequired
    extends MfaRecoveryCodesException {
  /// Creates a [MfaRecoveryCodesChallengeRequired].
  const MfaRecoveryCodesChallengeRequired();

  @override
  String toString() => 'MfaRecoveryCodesChallengeRequired()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class MfaRecoveryCodesMfaRequired extends MfaRecoveryCodesException {
  /// Creates a [MfaRecoveryCodesMfaRequired].
  const MfaRecoveryCodesMfaRequired();

  @override
  String toString() => 'MfaRecoveryCodesMfaRequired()';
}

/// Nobody is signed in.
final class MfaRecoveryCodesNotSignedIn extends MfaRecoveryCodesException
    implements NotSignedInFailure {
  /// Creates a [MfaRecoveryCodesNotSignedIn].
  const MfaRecoveryCodesNotSignedIn();

  @override
  String toString() => 'MfaRecoveryCodesNotSignedIn()';
}

/// Too many requests: try again later.
final class MfaRecoveryCodesRateLimited extends MfaRecoveryCodesException
    implements RateLimitedFailure {
  /// Creates a [MfaRecoveryCodesRateLimited].
  const MfaRecoveryCodesRateLimited();

  @override
  String toString() => 'MfaRecoveryCodesRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class MfaRecoveryCodesServerError extends MfaRecoveryCodesException
    implements ServerErrorFailure {
  /// Creates a [MfaRecoveryCodesServerError].
  const MfaRecoveryCodesServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'MfaRecoveryCodesServerError(statusCode: $statusCode)';
}

/// Anything else.
final class MfaRecoveryCodesUnexpected extends MfaRecoveryCodesException
    implements UnexpectedFailure {
  /// Creates a [MfaRecoveryCodesUnexpected].
  const MfaRecoveryCodesUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'MfaRecoveryCodesUnexpected($error)';
}
