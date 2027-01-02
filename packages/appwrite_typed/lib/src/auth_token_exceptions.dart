import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/auth_exceptions.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// The ways asking for a code or a link that verifies the email can fail.
sealed class RequestEmailVerificationException implements ClientFailure {
  const RequestEmailVerificationException();

  /// Classifies an error thrown by the SDK call.
  static RequestEmailVerificationException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) =>
      const RequestEmailVerificationNoConnection(),
    AppwriteException(type: 'user_blocked') =>
      const RequestEmailVerificationBlocked(),
    AppwriteException(type: 'general_smtp_disabled') =>
      const RequestEmailVerificationMailUnavailable(),
    AppwriteException(type: 'user_email_already_verified') =>
      const RequestEmailVerificationAlreadyVerified(),
    AppwriteException(code: 401) => const RequestEmailVerificationNotSignedIn(),
    AppwriteException(code: 429) => const RequestEmailVerificationRateLimited(),
    AppwriteException(code: 400, :final message) =>
      RequestEmailVerificationRejected(
        Option.fromNullable(message),
      ),
    AppwriteException(serverErrorCode: final code?) =>
      RequestEmailVerificationServerError(code),
    _ => RequestEmailVerificationUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    RequestEmailVerificationNoConnection() => FailureKind.noConnection,
    RequestEmailVerificationTimedOut() => FailureKind.timedOut,
    RequestEmailVerificationBlocked() => FailureKind.blocked,
    RequestEmailVerificationMailUnavailable() => FailureKind.unavailable,
    RequestEmailVerificationAlreadyVerified() => FailureKind.conflict,
    RequestEmailVerificationNotSignedIn() => FailureKind.notSignedIn,
    RequestEmailVerificationRateLimited() => FailureKind.rateLimited,
    RequestEmailVerificationRejected() => FailureKind.rejected,
    RequestEmailVerificationServerError() => FailureKind.serverError,
    RequestEmailVerificationUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class RequestEmailVerificationNoConnection
    extends RequestEmailVerificationException
    implements NoConnectionFailure {
  /// Creates a [RequestEmailVerificationNoConnection].
  const RequestEmailVerificationNoConnection();

  @override
  String toString() => 'RequestEmailVerificationNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class RequestEmailVerificationTimedOut
    extends RequestEmailVerificationException
    implements TimedOutFailure {
  /// Creates a [RequestEmailVerificationTimedOut].
  const RequestEmailVerificationTimedOut();

  @override
  String toString() => 'RequestEmailVerificationTimedOut()';
}

/// The account is blocked.
final class RequestEmailVerificationBlocked
    extends RequestEmailVerificationException
    implements BlockedFailure {
  /// Creates a [RequestEmailVerificationBlocked].
  const RequestEmailVerificationBlocked();

  @override
  String toString() => 'RequestEmailVerificationBlocked()';
}

/// The server cannot send email: SMTP is not set up on it.
final class RequestEmailVerificationMailUnavailable
    extends RequestEmailVerificationException {
  /// Creates a [RequestEmailVerificationMailUnavailable].
  const RequestEmailVerificationMailUnavailable();

  @override
  String toString() => 'RequestEmailVerificationMailUnavailable()';
}

/// The email of the account is verified already.
final class RequestEmailVerificationAlreadyVerified
    extends RequestEmailVerificationException {
  /// Creates a [RequestEmailVerificationAlreadyVerified].
  const RequestEmailVerificationAlreadyVerified();

  @override
  String toString() => 'RequestEmailVerificationAlreadyVerified()';
}

/// Nobody is signed in.
final class RequestEmailVerificationNotSignedIn
    extends RequestEmailVerificationException
    implements NotSignedInFailure {
  /// Creates a [RequestEmailVerificationNotSignedIn].
  const RequestEmailVerificationNotSignedIn();

  @override
  String toString() => 'RequestEmailVerificationNotSignedIn()';
}

/// Too many requests: try again later.
final class RequestEmailVerificationRateLimited
    extends RequestEmailVerificationException
    implements RateLimitedFailure {
  /// Creates a [RequestEmailVerificationRateLimited].
  const RequestEmailVerificationRateLimited();

  @override
  String toString() => 'RequestEmailVerificationRateLimited()';
}

/// The server refused the request as invalid, for example a link to a host
/// that is not registered as a platform of the project.
final class RequestEmailVerificationRejected
    extends RequestEmailVerificationException {
  /// Creates a [RequestEmailVerificationRejected].
  const RequestEmailVerificationRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'RequestEmailVerificationRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class RequestEmailVerificationServerError
    extends RequestEmailVerificationException
    implements ServerErrorFailure {
  /// Creates a [RequestEmailVerificationServerError].
  const RequestEmailVerificationServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'RequestEmailVerificationServerError(statusCode: $statusCode)';
}

/// Anything else.
final class RequestEmailVerificationUnexpected
    extends RequestEmailVerificationException
    implements UnexpectedFailure {
  /// Creates a [RequestEmailVerificationUnexpected].
  const RequestEmailVerificationUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'RequestEmailVerificationUnexpected($error)';
}

/// The ways verifying the email with a code or a link can fail.
sealed class ConfirmEmailVerificationException implements ClientFailure {
  const ConfirmEmailVerificationException();

  /// Classifies an error thrown by the SDK call.
  static ConfirmEmailVerificationException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) =>
      const ConfirmEmailVerificationNoConnection(),
    AppwriteException(type: 'user_invalid_token' || 'user_not_found') =>
      const ConfirmEmailVerificationInvalidToken(),
    AppwriteException(code: 429) => const ConfirmEmailVerificationRateLimited(),
    AppwriteException(code: 400, :final message) =>
      ConfirmEmailVerificationRejected(
        Option.fromNullable(message),
      ),
    AppwriteException(serverErrorCode: final code?) =>
      ConfirmEmailVerificationServerError(code),
    _ => ConfirmEmailVerificationUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    ConfirmEmailVerificationNoConnection() => FailureKind.noConnection,
    ConfirmEmailVerificationTimedOut() => FailureKind.timedOut,
    ConfirmEmailVerificationInvalidToken() => FailureKind.rejected,
    ConfirmEmailVerificationRateLimited() => FailureKind.rateLimited,
    ConfirmEmailVerificationRejected() => FailureKind.rejected,
    ConfirmEmailVerificationServerError() => FailureKind.serverError,
    ConfirmEmailVerificationUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ConfirmEmailVerificationNoConnection
    extends ConfirmEmailVerificationException
    implements NoConnectionFailure {
  /// Creates a [ConfirmEmailVerificationNoConnection].
  const ConfirmEmailVerificationNoConnection();

  @override
  String toString() => 'ConfirmEmailVerificationNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class ConfirmEmailVerificationTimedOut
    extends ConfirmEmailVerificationException
    implements TimedOutFailure {
  /// Creates a [ConfirmEmailVerificationTimedOut].
  const ConfirmEmailVerificationTimedOut();

  @override
  String toString() => 'ConfirmEmailVerificationTimedOut()';
}

/// The code or the link is wrong, was used already or has expired.
final class ConfirmEmailVerificationInvalidToken
    extends ConfirmEmailVerificationException {
  /// Creates a [ConfirmEmailVerificationInvalidToken].
  const ConfirmEmailVerificationInvalidToken();

  @override
  String toString() => 'ConfirmEmailVerificationInvalidToken()';
}

/// Too many requests: try again later.
final class ConfirmEmailVerificationRateLimited
    extends ConfirmEmailVerificationException
    implements RateLimitedFailure {
  /// Creates a [ConfirmEmailVerificationRateLimited].
  const ConfirmEmailVerificationRateLimited();

  @override
  String toString() => 'ConfirmEmailVerificationRateLimited()';
}

/// The server refused the request as invalid, for example a link to a host
/// that is not registered as a platform of the project.
final class ConfirmEmailVerificationRejected
    extends ConfirmEmailVerificationException {
  /// Creates a [ConfirmEmailVerificationRejected].
  const ConfirmEmailVerificationRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'ConfirmEmailVerificationRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class ConfirmEmailVerificationServerError
    extends ConfirmEmailVerificationException
    implements ServerErrorFailure {
  /// Creates a [ConfirmEmailVerificationServerError].
  const ConfirmEmailVerificationServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'ConfirmEmailVerificationServerError(statusCode: $statusCode)';
}

/// Anything else.
final class ConfirmEmailVerificationUnexpected
    extends ConfirmEmailVerificationException
    implements UnexpectedFailure {
  /// Creates a [ConfirmEmailVerificationUnexpected].
  const ConfirmEmailVerificationUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ConfirmEmailVerificationUnexpected($error)';
}

/// The ways asking for a code or a link that resets the password can fail.
///
/// An email nobody registered is not one of them: the server answers the same
/// as for a registered one, so as not to reveal which emails have accounts.
sealed class RequestRecoveryException implements ClientFailure {
  const RequestRecoveryException();

  /// Classifies an error thrown by the SDK call.
  static RequestRecoveryException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const RequestRecoveryNoConnection(),
    AppwriteException(type: 'general_smtp_disabled') =>
      const RequestRecoveryMailUnavailable(),
    AppwriteException(code: 429) => const RequestRecoveryRateLimited(),
    AppwriteException(code: 400, :final message) => RequestRecoveryRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(serverErrorCode: final code?) =>
      RequestRecoveryServerError(code),
    _ => RequestRecoveryUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    RequestRecoveryNoConnection() => FailureKind.noConnection,
    RequestRecoveryTimedOut() => FailureKind.timedOut,
    RequestRecoveryMailUnavailable() => FailureKind.unavailable,
    RequestRecoveryRateLimited() => FailureKind.rateLimited,
    RequestRecoveryRejected() => FailureKind.rejected,
    RequestRecoveryServerError() => FailureKind.serverError,
    RequestRecoveryUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class RequestRecoveryNoConnection extends RequestRecoveryException
    implements NoConnectionFailure {
  /// Creates a [RequestRecoveryNoConnection].
  const RequestRecoveryNoConnection();

  @override
  String toString() => 'RequestRecoveryNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class RequestRecoveryTimedOut extends RequestRecoveryException
    implements TimedOutFailure {
  /// Creates a [RequestRecoveryTimedOut].
  const RequestRecoveryTimedOut();

  @override
  String toString() => 'RequestRecoveryTimedOut()';
}

/// The server cannot send email: SMTP is not set up on it.
final class RequestRecoveryMailUnavailable extends RequestRecoveryException {
  /// Creates a [RequestRecoveryMailUnavailable].
  const RequestRecoveryMailUnavailable();

  @override
  String toString() => 'RequestRecoveryMailUnavailable()';
}

/// Too many requests: try again later.
final class RequestRecoveryRateLimited extends RequestRecoveryException
    implements RateLimitedFailure {
  /// Creates a [RequestRecoveryRateLimited].
  const RequestRecoveryRateLimited();

  @override
  String toString() => 'RequestRecoveryRateLimited()';
}

/// The server refused the request as invalid, for example a link to a host
/// that is not registered as a platform of the project.
final class RequestRecoveryRejected extends RequestRecoveryException {
  /// Creates a [RequestRecoveryRejected].
  const RequestRecoveryRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'RequestRecoveryRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class RequestRecoveryServerError extends RequestRecoveryException
    implements ServerErrorFailure {
  /// Creates a [RequestRecoveryServerError].
  const RequestRecoveryServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'RequestRecoveryServerError(statusCode: $statusCode)';
}

/// Anything else.
final class RequestRecoveryUnexpected extends RequestRecoveryException
    implements UnexpectedFailure {
  /// Creates a [RequestRecoveryUnexpected].
  const RequestRecoveryUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'RequestRecoveryUnexpected($error)';
}

/// The ways setting a new password with a code or a link can fail.
sealed class ConfirmRecoveryException implements ClientFailure {
  const ConfirmRecoveryException();

  /// Classifies an error thrown by the SDK call.
  static ConfirmRecoveryException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const ConfirmRecoveryNoConnection(),
    AppwriteException(type: 'password_recently_used') =>
      const ConfirmRecoveryWeakPassword(PasswordProblem.recentlyUsed),
    AppwriteException(type: 'password_personal_data') =>
      const ConfirmRecoveryWeakPassword(PasswordProblem.containsPersonalData),
    AppwriteException(type: 'password_pwned') =>
      const ConfirmRecoveryWeakPassword(PasswordProblem.breached),
    AppwriteException(type: 'user_invalid_token' || 'user_not_found') =>
      const ConfirmRecoveryInvalidToken(),
    AppwriteException(code: 429) => const ConfirmRecoveryRateLimited(),
    AppwriteException(code: 400, :final message) => ConfirmRecoveryRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(serverErrorCode: final code?) =>
      ConfirmRecoveryServerError(code),
    _ => ConfirmRecoveryUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    ConfirmRecoveryNoConnection() => FailureKind.noConnection,
    ConfirmRecoveryTimedOut() => FailureKind.timedOut,
    ConfirmRecoveryWeakPassword() => FailureKind.rejected,
    ConfirmRecoveryInvalidToken() => FailureKind.rejected,
    ConfirmRecoveryInvalidPassword() => FailureKind.rejected,
    ConfirmRecoveryRateLimited() => FailureKind.rateLimited,
    ConfirmRecoveryRejected() => FailureKind.rejected,
    ConfirmRecoveryServerError() => FailureKind.serverError,
    ConfirmRecoveryUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ConfirmRecoveryNoConnection extends ConfirmRecoveryException
    implements NoConnectionFailure {
  /// Creates a [ConfirmRecoveryNoConnection].
  const ConfirmRecoveryNoConnection();

  @override
  String toString() => 'ConfirmRecoveryNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class ConfirmRecoveryTimedOut extends ConfirmRecoveryException
    implements TimedOutFailure {
  /// Creates a [ConfirmRecoveryTimedOut].
  const ConfirmRecoveryTimedOut();

  @override
  String toString() => 'ConfirmRecoveryTimedOut()';
}

/// The server refused the password as unsafe; [problem] says why. This check
/// is a setting of the project and is off unless it was turned on.
final class ConfirmRecoveryWeakPassword extends ConfirmRecoveryException {
  /// Creates a [ConfirmRecoveryWeakPassword].
  const ConfirmRecoveryWeakPassword(this.problem);

  /// Why the password was refused.
  final PasswordProblem problem;

  @override
  String toString() => 'ConfirmRecoveryWeakPassword($problem)';
}

/// The code or the link is wrong, was used already or has expired.
final class ConfirmRecoveryInvalidToken extends ConfirmRecoveryException {
  /// Creates a [ConfirmRecoveryInvalidToken].
  const ConfirmRecoveryInvalidToken();

  @override
  String toString() => 'ConfirmRecoveryInvalidToken()';
}

/// The new password is shorter than 8 characters or longer than 256. Found
/// before anything was sent.
final class ConfirmRecoveryInvalidPassword extends ConfirmRecoveryException {
  /// Creates a [ConfirmRecoveryInvalidPassword].
  const ConfirmRecoveryInvalidPassword();

  @override
  String toString() => 'ConfirmRecoveryInvalidPassword()';
}

/// Too many requests: try again later.
final class ConfirmRecoveryRateLimited extends ConfirmRecoveryException
    implements RateLimitedFailure {
  /// Creates a [ConfirmRecoveryRateLimited].
  const ConfirmRecoveryRateLimited();

  @override
  String toString() => 'ConfirmRecoveryRateLimited()';
}

/// The server refused the request as invalid, for example a link to a host
/// that is not registered as a platform of the project.
final class ConfirmRecoveryRejected extends ConfirmRecoveryException {
  /// Creates a [ConfirmRecoveryRejected].
  const ConfirmRecoveryRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'ConfirmRecoveryRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class ConfirmRecoveryServerError extends ConfirmRecoveryException
    implements ServerErrorFailure {
  /// Creates a [ConfirmRecoveryServerError].
  const ConfirmRecoveryServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ConfirmRecoveryServerError(statusCode: $statusCode)';
}

/// Anything else.
final class ConfirmRecoveryUnexpected extends ConfirmRecoveryException
    implements UnexpectedFailure {
  /// Creates a [ConfirmRecoveryUnexpected].
  const ConfirmRecoveryUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ConfirmRecoveryUnexpected($error)';
}

/// The ways asking for a code or a link that signs in can fail.
sealed class RequestSignInException implements ClientFailure {
  const RequestSignInException();

  /// Classifies an error thrown by the SDK call.
  static RequestSignInException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const RequestSignInNoConnection(),
    AppwriteException(type: 'general_smtp_disabled') =>
      const RequestSignInMailUnavailable(),
    AppwriteException(type: 'general_phone_disabled') =>
      const RequestSignInSmsUnavailable(),
    AppwriteException(type: 'user_auth_method_unsupported') =>
      const RequestSignInMethodDisabled(),
    AppwriteException(type: 'user_count_exceeded') =>
      const RequestSignInUserLimitReached(),
    AppwriteException(code: 429) => const RequestSignInRateLimited(),
    AppwriteException(code: 400, :final message) => RequestSignInRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(serverErrorCode: final code?) => RequestSignInServerError(
      code,
    ),
    _ => RequestSignInUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    RequestSignInNoConnection() => FailureKind.noConnection,
    RequestSignInTimedOut() => FailureKind.timedOut,
    RequestSignInSmsUnavailable() => FailureKind.unavailable,
    RequestSignInMailUnavailable() => FailureKind.unavailable,
    RequestSignInMethodDisabled() => FailureKind.unavailable,
    RequestSignInUserLimitReached() => FailureKind.unavailable,
    RequestSignInRateLimited() => FailureKind.rateLimited,
    RequestSignInRejected() => FailureKind.rejected,
    RequestSignInServerError() => FailureKind.serverError,
    RequestSignInUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class RequestSignInNoConnection extends RequestSignInException
    implements NoConnectionFailure {
  /// Creates a [RequestSignInNoConnection].
  const RequestSignInNoConnection();

  @override
  String toString() => 'RequestSignInNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class RequestSignInTimedOut extends RequestSignInException
    implements TimedOutFailure {
  /// Creates a [RequestSignInTimedOut].
  const RequestSignInTimedOut();

  @override
  String toString() => 'RequestSignInTimedOut()';
}

/// The server cannot send SMS: no SMS provider is set up on it.
final class RequestSignInSmsUnavailable extends RequestSignInException {
  /// Creates a [RequestSignInSmsUnavailable].
  const RequestSignInSmsUnavailable();

  @override
  String toString() => 'RequestSignInSmsUnavailable()';
}

/// The server cannot send email: SMTP is not set up on it.
final class RequestSignInMailUnavailable extends RequestSignInException {
  /// Creates a [RequestSignInMailUnavailable].
  const RequestSignInMailUnavailable();

  @override
  String toString() => 'RequestSignInMailUnavailable()';
}

/// This way of signing in is turned off in the project.
final class RequestSignInMethodDisabled extends RequestSignInException {
  /// Creates a [RequestSignInMethodDisabled].
  const RequestSignInMethodDisabled();

  @override
  String toString() => 'RequestSignInMethodDisabled()';
}

/// The email has no account, and the project has as many users as it is
/// allowed to have.
final class RequestSignInUserLimitReached extends RequestSignInException {
  /// Creates a [RequestSignInUserLimitReached].
  const RequestSignInUserLimitReached();

  @override
  String toString() => 'RequestSignInUserLimitReached()';
}

/// Too many requests: try again later.
final class RequestSignInRateLimited extends RequestSignInException
    implements RateLimitedFailure {
  /// Creates a [RequestSignInRateLimited].
  const RequestSignInRateLimited();

  @override
  String toString() => 'RequestSignInRateLimited()';
}

/// The server refused the request as invalid, for example an email that is
/// not an address, or a link to a host that is not registered as a platform
/// of the project.
final class RequestSignInRejected extends RequestSignInException {
  /// Creates a [RequestSignInRejected].
  const RequestSignInRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'RequestSignInRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class RequestSignInServerError extends RequestSignInException
    implements ServerErrorFailure {
  /// Creates a [RequestSignInServerError].
  const RequestSignInServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'RequestSignInServerError(statusCode: $statusCode)';
}

/// Anything else.
final class RequestSignInUnexpected extends RequestSignInException
    implements UnexpectedFailure {
  /// Creates a [RequestSignInUnexpected].
  const RequestSignInUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'RequestSignInUnexpected($error)';
}

/// The ways asking for a code that verifies the phone can fail.
sealed class RequestPhoneVerificationException implements ClientFailure {
  const RequestPhoneVerificationException();

  /// Classifies an error thrown by the SDK call.
  static RequestPhoneVerificationException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) =>
      const RequestPhoneVerificationNoConnection(),
    AppwriteException(type: 'user_blocked') =>
      const RequestPhoneVerificationBlocked(),
    AppwriteException(type: 'general_phone_disabled') =>
      const RequestPhoneVerificationSmsUnavailable(),
    AppwriteException(type: 'user_phone_already_verified') =>
      const RequestPhoneVerificationAlreadyVerified(),
    AppwriteException(type: 'user_phone_not_found') =>
      const RequestPhoneVerificationNoPhone(),
    AppwriteException(code: 401) => const RequestPhoneVerificationNotSignedIn(),
    AppwriteException(code: 429) => const RequestPhoneVerificationRateLimited(),
    AppwriteException(code: 400, :final message) =>
      RequestPhoneVerificationRejected(
        Option.fromNullable(message),
      ),
    AppwriteException(serverErrorCode: final code?) =>
      RequestPhoneVerificationServerError(code),
    _ => RequestPhoneVerificationUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    RequestPhoneVerificationNoConnection() => FailureKind.noConnection,
    RequestPhoneVerificationTimedOut() => FailureKind.timedOut,
    RequestPhoneVerificationBlocked() => FailureKind.blocked,
    RequestPhoneVerificationSmsUnavailable() => FailureKind.unavailable,
    RequestPhoneVerificationAlreadyVerified() => FailureKind.conflict,
    RequestPhoneVerificationNoPhone() => FailureKind.conflict,
    RequestPhoneVerificationNotSignedIn() => FailureKind.notSignedIn,
    RequestPhoneVerificationRateLimited() => FailureKind.rateLimited,
    RequestPhoneVerificationRejected() => FailureKind.rejected,
    RequestPhoneVerificationServerError() => FailureKind.serverError,
    RequestPhoneVerificationUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class RequestPhoneVerificationNoConnection
    extends RequestPhoneVerificationException
    implements NoConnectionFailure {
  /// Creates a [RequestPhoneVerificationNoConnection].
  const RequestPhoneVerificationNoConnection();

  @override
  String toString() => 'RequestPhoneVerificationNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class RequestPhoneVerificationTimedOut
    extends RequestPhoneVerificationException
    implements TimedOutFailure {
  /// Creates a [RequestPhoneVerificationTimedOut].
  const RequestPhoneVerificationTimedOut();

  @override
  String toString() => 'RequestPhoneVerificationTimedOut()';
}

/// The account is blocked.
final class RequestPhoneVerificationBlocked
    extends RequestPhoneVerificationException
    implements BlockedFailure {
  /// Creates a [RequestPhoneVerificationBlocked].
  const RequestPhoneVerificationBlocked();

  @override
  String toString() => 'RequestPhoneVerificationBlocked()';
}

/// The server cannot send SMS: no SMS provider is set up on it.
final class RequestPhoneVerificationSmsUnavailable
    extends RequestPhoneVerificationException {
  /// Creates a [RequestPhoneVerificationSmsUnavailable].
  const RequestPhoneVerificationSmsUnavailable();

  @override
  String toString() => 'RequestPhoneVerificationSmsUnavailable()';
}

/// The phone of the account is verified already.
final class RequestPhoneVerificationAlreadyVerified
    extends RequestPhoneVerificationException {
  /// Creates a [RequestPhoneVerificationAlreadyVerified].
  const RequestPhoneVerificationAlreadyVerified();

  @override
  String toString() => 'RequestPhoneVerificationAlreadyVerified()';
}

/// The account has no phone: set one first.
final class RequestPhoneVerificationNoPhone
    extends RequestPhoneVerificationException {
  /// Creates a [RequestPhoneVerificationNoPhone].
  const RequestPhoneVerificationNoPhone();

  @override
  String toString() => 'RequestPhoneVerificationNoPhone()';
}

/// Nobody is signed in.
final class RequestPhoneVerificationNotSignedIn
    extends RequestPhoneVerificationException
    implements NotSignedInFailure {
  /// Creates a [RequestPhoneVerificationNotSignedIn].
  const RequestPhoneVerificationNotSignedIn();

  @override
  String toString() => 'RequestPhoneVerificationNotSignedIn()';
}

/// Too many requests: try again later.
final class RequestPhoneVerificationRateLimited
    extends RequestPhoneVerificationException
    implements RateLimitedFailure {
  /// Creates a [RequestPhoneVerificationRateLimited].
  const RequestPhoneVerificationRateLimited();

  @override
  String toString() => 'RequestPhoneVerificationRateLimited()';
}

/// The server refused the request as invalid.
final class RequestPhoneVerificationRejected
    extends RequestPhoneVerificationException {
  /// Creates a [RequestPhoneVerificationRejected].
  const RequestPhoneVerificationRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'RequestPhoneVerificationRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class RequestPhoneVerificationServerError
    extends RequestPhoneVerificationException
    implements ServerErrorFailure {
  /// Creates a [RequestPhoneVerificationServerError].
  const RequestPhoneVerificationServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'RequestPhoneVerificationServerError(statusCode: $statusCode)';
}

/// Anything else.
final class RequestPhoneVerificationUnexpected
    extends RequestPhoneVerificationException
    implements UnexpectedFailure {
  /// Creates a [RequestPhoneVerificationUnexpected].
  const RequestPhoneVerificationUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'RequestPhoneVerificationUnexpected($error)';
}

/// The ways verifying the phone with a code can fail.
sealed class ConfirmPhoneVerificationException implements ClientFailure {
  const ConfirmPhoneVerificationException();

  /// Classifies an error thrown by the SDK call.
  static ConfirmPhoneVerificationException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) =>
      const ConfirmPhoneVerificationNoConnection(),
    AppwriteException(type: 'user_invalid_token' || 'user_not_found') =>
      const ConfirmPhoneVerificationInvalidToken(),
    AppwriteException(code: 429) => const ConfirmPhoneVerificationRateLimited(),
    AppwriteException(code: 400, :final message) =>
      ConfirmPhoneVerificationRejected(
        Option.fromNullable(message),
      ),
    AppwriteException(serverErrorCode: final code?) =>
      ConfirmPhoneVerificationServerError(code),
    _ => ConfirmPhoneVerificationUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    ConfirmPhoneVerificationNoConnection() => FailureKind.noConnection,
    ConfirmPhoneVerificationTimedOut() => FailureKind.timedOut,
    ConfirmPhoneVerificationInvalidToken() => FailureKind.rejected,
    ConfirmPhoneVerificationRateLimited() => FailureKind.rateLimited,
    ConfirmPhoneVerificationRejected() => FailureKind.rejected,
    ConfirmPhoneVerificationServerError() => FailureKind.serverError,
    ConfirmPhoneVerificationUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ConfirmPhoneVerificationNoConnection
    extends ConfirmPhoneVerificationException
    implements NoConnectionFailure {
  /// Creates a [ConfirmPhoneVerificationNoConnection].
  const ConfirmPhoneVerificationNoConnection();

  @override
  String toString() => 'ConfirmPhoneVerificationNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class ConfirmPhoneVerificationTimedOut
    extends ConfirmPhoneVerificationException
    implements TimedOutFailure {
  /// Creates a [ConfirmPhoneVerificationTimedOut].
  const ConfirmPhoneVerificationTimedOut();

  @override
  String toString() => 'ConfirmPhoneVerificationTimedOut()';
}

/// The code is wrong, was used already or has expired.
final class ConfirmPhoneVerificationInvalidToken
    extends ConfirmPhoneVerificationException {
  /// Creates a [ConfirmPhoneVerificationInvalidToken].
  const ConfirmPhoneVerificationInvalidToken();

  @override
  String toString() => 'ConfirmPhoneVerificationInvalidToken()';
}

/// Too many requests: try again later.
final class ConfirmPhoneVerificationRateLimited
    extends ConfirmPhoneVerificationException
    implements RateLimitedFailure {
  /// Creates a [ConfirmPhoneVerificationRateLimited].
  const ConfirmPhoneVerificationRateLimited();

  @override
  String toString() => 'ConfirmPhoneVerificationRateLimited()';
}

/// The server refused the request as invalid.
final class ConfirmPhoneVerificationRejected
    extends ConfirmPhoneVerificationException {
  /// Creates a [ConfirmPhoneVerificationRejected].
  const ConfirmPhoneVerificationRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'ConfirmPhoneVerificationRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class ConfirmPhoneVerificationServerError
    extends ConfirmPhoneVerificationException
    implements ServerErrorFailure {
  /// Creates a [ConfirmPhoneVerificationServerError].
  const ConfirmPhoneVerificationServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'ConfirmPhoneVerificationServerError(statusCode: $statusCode)';
}

/// Anything else.
final class ConfirmPhoneVerificationUnexpected
    extends ConfirmPhoneVerificationException
    implements UnexpectedFailure {
  /// Creates a [ConfirmPhoneVerificationUnexpected].
  const ConfirmPhoneVerificationUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ConfirmPhoneVerificationUnexpected($error)';
}
