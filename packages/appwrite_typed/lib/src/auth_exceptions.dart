import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed/src/passkeys.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:flutter/services.dart';
import 'package:fpdart/fpdart.dart';

/// Why the server refused a password as unsafe.
enum PasswordProblem {
  /// It is one of the last passwords of the account.
  recentlyUsed,

  /// It contains the name, the email, the phone or the id of the account.
  containsPersonalData,

  /// It is known from a data breach.
  breached,
}

/// The ways reading the signed-in account can fail. Nobody being signed in is
/// not one of them: that is an answer, not a failure.
sealed class GetAuthUserException implements ClientFailure {
  const GetAuthUserException();

  /// Classifies an error thrown by the SDK call.
  static GetAuthUserException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const GetAuthUserNoConnection(),
        AppwriteException(type: 'user_blocked') => const GetAuthUserBlocked(),
        AppwriteException(type: 'user_more_factors_required') =>
          const GetAuthUserMfaRequired({}),
        AppwriteException(code: 429) => const GetAuthUserRateLimited(),
        AppwriteException(serverErrorCode: final code?) =>
          GetAuthUserServerError(code),
        _ => GetAuthUserUnexpected(error, stackTrace),
      };

  @override
  FailureKind get kind => switch (this) {
    GetAuthUserNoConnection() => FailureKind.noConnection,
    GetAuthUserTimedOut() => FailureKind.timedOut,
    GetAuthUserMfaRequired() => FailureKind.mfaRequired,
    GetAuthUserBlocked() => FailureKind.blocked,
    GetAuthUserMalformedUser() => FailureKind.malformed,
    GetAuthUserRateLimited() => FailureKind.rateLimited,
    GetAuthUserServerError() => FailureKind.serverError,
    GetAuthUserUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetAuthUserNoConnection extends GetAuthUserException
    implements NoConnectionFailure {
  /// Creates a [GetAuthUserNoConnection].
  const GetAuthUserNoConnection();

  @override
  String toString() => 'GetAuthUserNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetAuthUserTimedOut extends GetAuthUserException
    implements TimedOutFailure {
  /// Creates a [GetAuthUserTimedOut].
  const GetAuthUserTimedOut();

  @override
  String toString() => 'GetAuthUserTimedOut()';
}

/// The first step of the sign-in is done, and the account asks for a second
/// factor: start a challenge for one of [factors] and confirm it.
final class GetAuthUserMfaRequired extends GetAuthUserException {
  /// Creates a [GetAuthUserMfaRequired].
  const GetAuthUserMfaRequired(this.factors);

  /// The second factors the account can use.
  final Set<MfaFactor> factors;

  @override
  String toString() => 'GetAuthUserMfaRequired($factors)';
}

/// The account is blocked.
final class GetAuthUserBlocked extends GetAuthUserException
    implements BlockedFailure {
  /// Creates a [GetAuthUserBlocked].
  const GetAuthUserBlocked();

  @override
  String toString() => 'GetAuthUserBlocked()';
}

/// The server answered, but the account it described could not be read.
final class GetAuthUserMalformedUser extends GetAuthUserException
    implements MalformedFailure {
  /// Creates a [GetAuthUserMalformedUser].
  const GetAuthUserMalformedUser(this.failure);

  /// The account that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetAuthUserMalformedUser($failure)';
}

/// Too many requests: try again later.
final class GetAuthUserRateLimited extends GetAuthUserException
    implements RateLimitedFailure {
  /// Creates a [GetAuthUserRateLimited].
  const GetAuthUserRateLimited();

  @override
  String toString() => 'GetAuthUserRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetAuthUserServerError extends GetAuthUserException
    implements ServerErrorFailure {
  /// Creates a [GetAuthUserServerError].
  const GetAuthUserServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetAuthUserServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetAuthUserUnexpected extends GetAuthUserException
    implements UnexpectedFailure {
  /// Creates a [GetAuthUserUnexpected].
  const GetAuthUserUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetAuthUserUnexpected($error)';
}

/// The ways creating an account can fail.
sealed class SignUpException implements ClientFailure {
  const SignUpException();

  /// Classifies an error thrown by the SDK call.
  static SignUpException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const SignUpNoConnection(),
        AppwriteException(type: 'user_count_exceeded') =>
          const SignUpUserLimitReached(),
        AppwriteException(type: 'user_auth_method_unsupported') =>
          const SignUpMethodDisabled(),
        AppwriteException(type: 'password_recently_used') =>
          const SignUpWeakPassword(PasswordProblem.recentlyUsed),
        AppwriteException(type: 'password_personal_data') =>
          const SignUpWeakPassword(PasswordProblem.containsPersonalData),
        AppwriteException(type: 'password_pwned') => const SignUpWeakPassword(
          PasswordProblem.breached,
        ),
        AppwriteException(code: 409) => const SignUpAlreadyExists(),
        AppwriteException(code: 429) => const SignUpRateLimited(),
        AppwriteException(code: 400, :final message) => SignUpRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) => SignUpServerError(
          code,
        ),
        _ => SignUpUnexpected(error, stackTrace),
      };

  @override
  FailureKind get kind => switch (this) {
    SignUpNoConnection() => FailureKind.noConnection,
    SignUpTimedOut() => FailureKind.timedOut,
    SignUpUserLimitReached() => FailureKind.unavailable,
    SignUpMethodDisabled() => FailureKind.unavailable,
    SignUpWeakPassword() => FailureKind.rejected,
    SignUpAlreadyExists() => FailureKind.alreadyExists,
    SignUpInvalidPassword() => FailureKind.rejected,
    SignUpMalformedUser() => FailureKind.malformed,
    SignUpRateLimited() => FailureKind.rateLimited,
    SignUpRejected() => FailureKind.rejected,
    SignUpServerError() => FailureKind.serverError,
    SignUpUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class SignUpNoConnection extends SignUpException
    implements NoConnectionFailure {
  /// Creates a [SignUpNoConnection].
  const SignUpNoConnection();

  @override
  String toString() => 'SignUpNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class SignUpTimedOut extends SignUpException implements TimedOutFailure {
  /// Creates a [SignUpTimedOut].
  const SignUpTimedOut();

  @override
  String toString() => 'SignUpTimedOut()';
}

/// The project has as many users as it is allowed to have.
final class SignUpUserLimitReached extends SignUpException {
  /// Creates a [SignUpUserLimitReached].
  const SignUpUserLimitReached();

  @override
  String toString() => 'SignUpUserLimitReached()';
}

/// Signing in with an email and a password is turned off in the project.
final class SignUpMethodDisabled extends SignUpException {
  /// Creates a [SignUpMethodDisabled].
  const SignUpMethodDisabled();

  @override
  String toString() => 'SignUpMethodDisabled()';
}

/// The server refused the password as unsafe; [problem] says why. This check
/// is a setting of the project and is off unless it was turned on.
final class SignUpWeakPassword extends SignUpException {
  /// Creates a [SignUpWeakPassword].
  const SignUpWeakPassword(this.problem);

  /// Why the password was refused.
  final PasswordProblem problem;

  @override
  String toString() => 'SignUpWeakPassword($problem)';
}

/// An account with this email, or with this id, already exists. The server
/// does not say which of the two is taken.
final class SignUpAlreadyExists extends SignUpException
    implements AlreadyExistsFailure {
  /// Creates a [SignUpAlreadyExists].
  const SignUpAlreadyExists();

  @override
  String toString() => 'SignUpAlreadyExists()';
}

/// The password is shorter than 8 characters or longer than 256. Found before
/// anything was sent.
final class SignUpInvalidPassword extends SignUpException {
  /// Creates a [SignUpInvalidPassword].
  const SignUpInvalidPassword();

  @override
  String toString() => 'SignUpInvalidPassword()';
}

/// The server answered, but the account it described could not be read.
final class SignUpMalformedUser extends SignUpException
    implements MalformedFailure {
  /// Creates a [SignUpMalformedUser].
  const SignUpMalformedUser(this.failure);

  /// The account that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'SignUpMalformedUser($failure)';
}

/// Too many requests: try again later.
final class SignUpRateLimited extends SignUpException
    implements RateLimitedFailure {
  /// Creates a [SignUpRateLimited].
  const SignUpRateLimited();

  @override
  String toString() => 'SignUpRateLimited()';
}

/// The server refused the request as invalid, for example an email that is
/// not an address.
final class SignUpRejected extends SignUpException {
  /// Creates a [SignUpRejected].
  const SignUpRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'SignUpRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class SignUpServerError extends SignUpException
    implements ServerErrorFailure {
  /// Creates a [SignUpServerError].
  const SignUpServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'SignUpServerError(statusCode: $statusCode)';
}

/// Anything else.
final class SignUpUnexpected extends SignUpException
    implements UnexpectedFailure {
  /// Creates a [SignUpUnexpected].
  const SignUpUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'SignUpUnexpected($error)';
}

/// The ways signing in can fail.
sealed class SignInException implements ClientFailure {
  const SignInException();

  /// Classifies an error thrown by the SDK call.
  static SignInException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const SignInNoConnection(),
    AppwriteException(type: 'project_provider_disabled') =>
      const SignInProviderDisabled(),
    PlatformException(code: 'CANCELED') ||
    PasskeyCeremonyCancelled() => const SignInCancelled(),
    AppwriteException(
      type: 'user_oauth2_unauthorized' ||
          'user_oauth2_bad_request' ||
          'user_oauth2_provider_error' ||
          'user_oauth2_provider_failure' ||
          'user_oauth2_state_invalid' ||
          'user_missing_id',
      :final message,
    ) =>
      SignInProviderFailed(Option.fromNullable(message)),
    AppwriteException(code: 409) => const SignInAccountExists(),
    AppwriteException(type: 'user_invalid_token' || 'user_passkey_invalid') =>
      const SignInInvalidToken(),
    AppwriteException(type: 'user_auth_method_unsupported') =>
      const SignInMethodDisabled(),
    AppwriteException(type: 'user_count_exceeded') =>
      const SignInUserLimitReached(),
    AppwriteException(type: 'user_password_reset_required') =>
      const SignInPasswordResetRequired(),
    AppwriteException(type: 'user_invalid_credentials') =>
      const SignInInvalidCredentials(),
    AppwriteException(type: 'user_blocked') => const SignInBlocked(),
    AppwriteException(type: 'user_session_already_exists') =>
      const SignInAlreadySignedIn(),
    AppwriteException(type: 'user_more_factors_required') =>
      const SignInMfaRequired({}),
    AppwriteException(code: 429) => const SignInRateLimited(),
    AppwriteException(code: 400, :final message) => SignInRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(serverErrorCode: final code?) => SignInServerError(code),
    _ => SignInUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    SignInNoConnection() => FailureKind.noConnection,
    SignInTimedOut() => FailureKind.timedOut,
    SignInMfaRequired() => FailureKind.mfaRequired,
    SignInProviderDisabled() => FailureKind.unavailable,
    SignInCancelled() => FailureKind.cancelled,
    SignInProviderFailed() => FailureKind.unavailable,
    SignInAccountExists() => FailureKind.alreadyExists,
    SignInInvalidToken() => FailureKind.rejected,
    SignInUserLimitReached() => FailureKind.unavailable,
    SignInMethodDisabled() => FailureKind.unavailable,
    SignInPasswordResetRequired() => FailureKind.conflict,
    SignInInvalidCredentials() => FailureKind.rejected,
    SignInBlocked() => FailureKind.blocked,
    SignInAlreadySignedIn() => FailureKind.conflict,
    SignInMalformedUser() => FailureKind.malformed,
    SignInRateLimited() => FailureKind.rateLimited,
    SignInRejected() => FailureKind.rejected,
    SignInServerError() => FailureKind.serverError,
    SignInUnexpected() => FailureKind.unexpected,
  };

  // These answer the read of the account, which follows the write.
  @override
  bool get mayHaveBeenApplied => switch (this) {
    SignInMfaRequired() => true,
    _ => kind.canFollowAppliedWrite,
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class SignInNoConnection extends SignInException
    implements NoConnectionFailure {
  /// Creates a [SignInNoConnection].
  const SignInNoConnection();

  @override
  String toString() => 'SignInNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class SignInTimedOut extends SignInException implements TimedOutFailure {
  /// Creates a [SignInTimedOut].
  const SignInTimedOut();

  @override
  String toString() => 'SignInTimedOut()';
}

/// The first step of the sign-in is done, and the account asks for a second
/// factor. The session exists already: start a challenge for one of
/// [factors] and confirm it to finish signing in.
final class SignInMfaRequired extends SignInException {
  /// Creates a [SignInMfaRequired].
  const SignInMfaRequired(this.factors);

  /// The second factors the account can use.
  final Set<MfaFactor> factors;

  @override
  String toString() => 'SignInMfaRequired($factors)';
}

/// Signing in with a token of this provider is turned off in the project.
///
/// Native sign-in is a setting of its own for every provider, apart from
/// signing in through the browser.
final class SignInProviderDisabled extends SignInException {
  /// Creates a [SignInProviderDisabled].
  const SignInProviderDisabled();

  @override
  String toString() => 'SignInProviderDisabled()';
}

/// The user closed the browser before the provider answered, or cancelled
/// the ceremony of a passkey.
///
/// A provider that is turned off in the project ends here too: the server
/// shows the user a page saying so, and all the user can do is close it.
final class SignInCancelled extends SignInException {
  /// Creates a [SignInCancelled].
  const SignInCancelled();

  @override
  String toString() => 'SignInCancelled()';
}

/// The provider refused, answered with an error, or took too long.
final class SignInProviderFailed extends SignInException {
  /// Creates a [SignInProviderFailed].
  const SignInProviderFailed(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'SignInProviderFailed($message)';
}

/// The email of the provider account belongs to an account of the project
/// that is not linked to this provider.
final class SignInAccountExists extends SignInException
    implements AlreadyExistsFailure {
  /// Creates a [SignInAccountExists].
  const SignInAccountExists();

  @override
  String toString() => 'SignInAccountExists()';
}

/// The code or the link is wrong, was used already or has expired. For a
/// passkey: the server could not verify the credential, or the project has
/// no relying party to verify it against.
final class SignInInvalidToken extends SignInException {
  /// Creates a [SignInInvalidToken].
  const SignInInvalidToken();

  @override
  String toString() => 'SignInInvalidToken()';
}

/// The sign-in would have created an account, and the project has as many
/// users as it is allowed to have. Those who have an account still sign in.
final class SignInUserLimitReached extends SignInException {
  /// Creates a [SignInUserLimitReached].
  const SignInUserLimitReached();

  @override
  String toString() => 'SignInUserLimitReached()';
}

/// This way of signing in is turned off in the project: an email and a
/// password, or passkeys.
final class SignInMethodDisabled extends SignInException {
  /// Creates a [SignInMethodDisabled].
  const SignInMethodDisabled();

  @override
  String toString() => 'SignInMethodDisabled()';
}

/// The account must set a new password before it can sign in: recover the
/// password first.
final class SignInPasswordResetRequired extends SignInException {
  /// Creates a [SignInPasswordResetRequired].
  const SignInPasswordResetRequired();

  @override
  String toString() => 'SignInPasswordResetRequired()';
}

/// The email and the password do not match an account. The server does not
/// say which of the two is wrong.
final class SignInInvalidCredentials extends SignInException {
  /// Creates a [SignInInvalidCredentials].
  const SignInInvalidCredentials();

  @override
  String toString() => 'SignInInvalidCredentials()';
}

/// The account is blocked.
final class SignInBlocked extends SignInException implements BlockedFailure {
  /// Creates a [SignInBlocked].
  const SignInBlocked();

  @override
  String toString() => 'SignInBlocked()';
}

/// Somebody is signed in already: sign out first.
final class SignInAlreadySignedIn extends SignInException {
  /// Creates a [SignInAlreadySignedIn].
  const SignInAlreadySignedIn();

  @override
  String toString() => 'SignInAlreadySignedIn()';
}

/// The server answered, but the account it described could not be read.
final class SignInMalformedUser extends SignInException
    implements MalformedFailure {
  /// Creates a [SignInMalformedUser].
  const SignInMalformedUser(this.failure);

  /// The account that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'SignInMalformedUser($failure)';
}

/// Too many requests: try again later.
final class SignInRateLimited extends SignInException
    implements RateLimitedFailure {
  /// Creates a [SignInRateLimited].
  const SignInRateLimited();

  @override
  String toString() => 'SignInRateLimited()';
}

/// The server refused the request as invalid, for example an email that is
/// not an address.
final class SignInRejected extends SignInException {
  /// Creates a [SignInRejected].
  const SignInRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'SignInRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class SignInServerError extends SignInException
    implements ServerErrorFailure {
  /// Creates a [SignInServerError].
  const SignInServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'SignInServerError(statusCode: $statusCode)';
}

/// Anything else.
final class SignInUnexpected extends SignInException
    implements UnexpectedFailure {
  /// Creates a [SignInUnexpected].
  const SignInUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'SignInUnexpected($error)';
}

/// The ways signing out, or ending another session, can fail.
sealed class SignOutException implements ClientFailure {
  const SignOutException();

  /// Classifies an error thrown by the SDK call.
  static SignOutException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const SignOutNoConnection(),
        AppwriteException(type: 'user_blocked') => const SignOutBlocked(),
        AppwriteException(code: 404) => const SignOutNotFound(),
        AppwriteException(code: 401) => const SignOutNotSignedIn(),
        AppwriteException(code: 429) => const SignOutRateLimited(),
        AppwriteException(serverErrorCode: final code?) => SignOutServerError(
          code,
        ),
        _ => SignOutUnexpected(error, stackTrace),
      };

  @override
  FailureKind get kind => switch (this) {
    SignOutNoConnection() => FailureKind.noConnection,
    SignOutTimedOut() => FailureKind.timedOut,
    SignOutBlocked() => FailureKind.blocked,
    SignOutNotFound() => FailureKind.notFound,
    SignOutNotSignedIn() => FailureKind.notSignedIn,
    SignOutRateLimited() => FailureKind.rateLimited,
    SignOutServerError() => FailureKind.serverError,
    SignOutUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class SignOutNoConnection extends SignOutException
    implements NoConnectionFailure {
  /// Creates a [SignOutNoConnection].
  const SignOutNoConnection();

  @override
  String toString() => 'SignOutNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class SignOutTimedOut extends SignOutException
    implements TimedOutFailure {
  /// Creates a [SignOutTimedOut].
  const SignOutTimedOut();

  @override
  String toString() => 'SignOutTimedOut()';
}

/// The account is blocked.
final class SignOutBlocked extends SignOutException implements BlockedFailure {
  /// Creates a [SignOutBlocked].
  const SignOutBlocked();

  @override
  String toString() => 'SignOutBlocked()';
}

/// There is no such session.
final class SignOutNotFound extends SignOutException
    implements NotFoundFailure {
  /// Creates a [SignOutNotFound].
  const SignOutNotFound();

  @override
  String toString() => 'SignOutNotFound()';
}

/// Nobody is signed in.
final class SignOutNotSignedIn extends SignOutException
    implements NotSignedInFailure {
  /// Creates a [SignOutNotSignedIn].
  const SignOutNotSignedIn();

  @override
  String toString() => 'SignOutNotSignedIn()';
}

/// Too many requests: try again later.
final class SignOutRateLimited extends SignOutException
    implements RateLimitedFailure {
  /// Creates a [SignOutRateLimited].
  const SignOutRateLimited();

  @override
  String toString() => 'SignOutRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class SignOutServerError extends SignOutException
    implements ServerErrorFailure {
  /// Creates a [SignOutServerError].
  const SignOutServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'SignOutServerError(statusCode: $statusCode)';
}

/// Anything else.
final class SignOutUnexpected extends SignOutException
    implements UnexpectedFailure {
  /// Creates a [SignOutUnexpected].
  const SignOutUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'SignOutUnexpected($error)';
}

/// The ways listing the sessions of the account can fail.
sealed class GetSessionsException implements ClientFailure {
  const GetSessionsException();

  /// Classifies an error thrown by the SDK call.
  static GetSessionsException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const GetSessionsNoConnection(),
        AppwriteException(type: 'user_blocked') => const GetSessionsBlocked(),
        AppwriteException(code: 401) => const GetSessionsNotSignedIn(),
        AppwriteException(code: 429) => const GetSessionsRateLimited(),
        AppwriteException(serverErrorCode: final code?) =>
          GetSessionsServerError(code),
        _ => GetSessionsUnexpected(error, stackTrace),
      };

  @override
  FailureKind get kind => switch (this) {
    GetSessionsNoConnection() => FailureKind.noConnection,
    GetSessionsTimedOut() => FailureKind.timedOut,
    GetSessionsBlocked() => FailureKind.blocked,
    GetSessionsMalformedSession() => FailureKind.malformed,
    GetSessionsNotSignedIn() => FailureKind.notSignedIn,
    GetSessionsRateLimited() => FailureKind.rateLimited,
    GetSessionsServerError() => FailureKind.serverError,
    GetSessionsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetSessionsNoConnection extends GetSessionsException
    implements NoConnectionFailure {
  /// Creates a [GetSessionsNoConnection].
  const GetSessionsNoConnection();

  @override
  String toString() => 'GetSessionsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetSessionsTimedOut extends GetSessionsException
    implements TimedOutFailure {
  /// Creates a [GetSessionsTimedOut].
  const GetSessionsTimedOut();

  @override
  String toString() => 'GetSessionsTimedOut()';
}

/// The account is blocked.
final class GetSessionsBlocked extends GetSessionsException
    implements BlockedFailure {
  /// Creates a [GetSessionsBlocked].
  const GetSessionsBlocked();

  @override
  String toString() => 'GetSessionsBlocked()';
}

/// The server answered, but a session it described could not be read.
final class GetSessionsMalformedSession extends GetSessionsException
    implements MalformedFailure {
  /// Creates a [GetSessionsMalformedSession].
  const GetSessionsMalformedSession(this.failure);

  /// The session that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetSessionsMalformedSession($failure)';
}

/// Nobody is signed in.
final class GetSessionsNotSignedIn extends GetSessionsException
    implements NotSignedInFailure {
  /// Creates a [GetSessionsNotSignedIn].
  const GetSessionsNotSignedIn();

  @override
  String toString() => 'GetSessionsNotSignedIn()';
}

/// Too many requests: try again later.
final class GetSessionsRateLimited extends GetSessionsException
    implements RateLimitedFailure {
  /// Creates a [GetSessionsRateLimited].
  const GetSessionsRateLimited();

  @override
  String toString() => 'GetSessionsRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetSessionsServerError extends GetSessionsException
    implements ServerErrorFailure {
  /// Creates a [GetSessionsServerError].
  const GetSessionsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetSessionsServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetSessionsUnexpected extends GetSessionsException
    implements UnexpectedFailure {
  /// Creates a [GetSessionsUnexpected].
  const GetSessionsUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetSessionsUnexpected($error)';
}

/// The ways changing the name, the email, the password or the preferences of
/// the account can fail.
sealed class UpdateAuthUserException implements ClientFailure {
  const UpdateAuthUserException();

  /// Classifies an error thrown by the SDK call.
  static UpdateAuthUserException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const UpdateAuthUserNoConnection(),
    AppwriteException(type: 'password_recently_used') =>
      const UpdateAuthUserWeakPassword(PasswordProblem.recentlyUsed),
    AppwriteException(type: 'password_personal_data') =>
      const UpdateAuthUserWeakPassword(PasswordProblem.containsPersonalData),
    AppwriteException(type: 'password_pwned') =>
      const UpdateAuthUserWeakPassword(PasswordProblem.breached),
    AppwriteException(type: 'user_invalid_credentials') =>
      const UpdateAuthUserWrongPassword(),
    AppwriteException(type: 'user_blocked') => const UpdateAuthUserBlocked(),
    AppwriteException(code: 409) => const UpdateAuthUserAlreadyExists(),
    AppwriteException(code: 401) => const UpdateAuthUserNotSignedIn(),
    AppwriteException(code: 429) => const UpdateAuthUserRateLimited(),
    AppwriteException(code: 400, :final message) => UpdateAuthUserRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(serverErrorCode: final code?) =>
      UpdateAuthUserServerError(code),
    _ => UpdateAuthUserUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    UpdateAuthUserNoConnection() => FailureKind.noConnection,
    UpdateAuthUserTimedOut() => FailureKind.timedOut,
    UpdateAuthUserWeakPassword() => FailureKind.rejected,
    UpdateAuthUserWrongPassword() => FailureKind.rejected,
    UpdateAuthUserBlocked() => FailureKind.blocked,
    UpdateAuthUserAlreadyExists() => FailureKind.alreadyExists,
    UpdateAuthUserInvalidPassword() => FailureKind.rejected,
    UpdateAuthUserMalformedUser() => FailureKind.malformed,
    UpdateAuthUserNotSignedIn() => FailureKind.notSignedIn,
    UpdateAuthUserRateLimited() => FailureKind.rateLimited,
    UpdateAuthUserRejected() => FailureKind.rejected,
    UpdateAuthUserServerError() => FailureKind.serverError,
    UpdateAuthUserUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateAuthUserNoConnection extends UpdateAuthUserException
    implements NoConnectionFailure {
  /// Creates a [UpdateAuthUserNoConnection].
  const UpdateAuthUserNoConnection();

  @override
  String toString() => 'UpdateAuthUserNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class UpdateAuthUserTimedOut extends UpdateAuthUserException
    implements TimedOutFailure {
  /// Creates a [UpdateAuthUserTimedOut].
  const UpdateAuthUserTimedOut();

  @override
  String toString() => 'UpdateAuthUserTimedOut()';
}

/// The server refused the password as unsafe; [problem] says why. This check
/// is a setting of the project and is off unless it was turned on.
final class UpdateAuthUserWeakPassword extends UpdateAuthUserException {
  /// Creates an [UpdateAuthUserWeakPassword].
  const UpdateAuthUserWeakPassword(this.problem);

  /// Why the password was refused.
  final PasswordProblem problem;

  @override
  String toString() => 'UpdateAuthUserWeakPassword($problem)';
}

/// The current password given to confirm the change is wrong.
final class UpdateAuthUserWrongPassword extends UpdateAuthUserException {
  /// Creates an [UpdateAuthUserWrongPassword].
  const UpdateAuthUserWrongPassword();

  @override
  String toString() => 'UpdateAuthUserWrongPassword()';
}

/// The account is blocked.
final class UpdateAuthUserBlocked extends UpdateAuthUserException
    implements BlockedFailure {
  /// Creates an [UpdateAuthUserBlocked].
  const UpdateAuthUserBlocked();

  @override
  String toString() => 'UpdateAuthUserBlocked()';
}

/// An account with this email, or with this id, already exists. The server
/// does not say which of the two is taken.
final class UpdateAuthUserAlreadyExists extends UpdateAuthUserException
    implements AlreadyExistsFailure {
  /// Creates an [UpdateAuthUserAlreadyExists].
  const UpdateAuthUserAlreadyExists();

  @override
  String toString() => 'UpdateAuthUserAlreadyExists()';
}

/// The password is shorter than 8 characters or longer than 256. Found before
/// anything was sent.
final class UpdateAuthUserInvalidPassword extends UpdateAuthUserException {
  /// Creates an [UpdateAuthUserInvalidPassword].
  const UpdateAuthUserInvalidPassword();

  @override
  String toString() => 'UpdateAuthUserInvalidPassword()';
}

/// The server answered, but the account it described could not be read.
final class UpdateAuthUserMalformedUser extends UpdateAuthUserException
    implements MalformedFailure {
  /// Creates an [UpdateAuthUserMalformedUser].
  const UpdateAuthUserMalformedUser(this.failure);

  /// The account that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateAuthUserMalformedUser($failure)';
}

/// Nobody is signed in.
final class UpdateAuthUserNotSignedIn extends UpdateAuthUserException
    implements NotSignedInFailure {
  /// Creates an [UpdateAuthUserNotSignedIn].
  const UpdateAuthUserNotSignedIn();

  @override
  String toString() => 'UpdateAuthUserNotSignedIn()';
}

/// Too many requests: try again later.
final class UpdateAuthUserRateLimited extends UpdateAuthUserException
    implements RateLimitedFailure {
  /// Creates an [UpdateAuthUserRateLimited].
  const UpdateAuthUserRateLimited();

  @override
  String toString() => 'UpdateAuthUserRateLimited()';
}

/// The server refused the request as invalid, for example an email that is
/// not an address.
final class UpdateAuthUserRejected extends UpdateAuthUserException {
  /// Creates an [UpdateAuthUserRejected].
  const UpdateAuthUserRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'UpdateAuthUserRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class UpdateAuthUserServerError extends UpdateAuthUserException
    implements ServerErrorFailure {
  /// Creates a [UpdateAuthUserServerError].
  const UpdateAuthUserServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdateAuthUserServerError(statusCode: $statusCode)';
}

/// Anything else.
final class UpdateAuthUserUnexpected extends UpdateAuthUserException
    implements UnexpectedFailure {
  /// Creates an [UpdateAuthUserUnexpected].
  const UpdateAuthUserUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateAuthUserUnexpected($error)';
}
