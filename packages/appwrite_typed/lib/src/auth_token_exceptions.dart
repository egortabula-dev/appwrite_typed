import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/auth_exceptions.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:fpdart/fpdart.dart';

/// The ways asking for a code or a link that verifies the email can fail.
sealed class RequestEmailVerificationException implements Exception {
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
    _ => RequestEmailVerificationUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or no answer in time. Nothing says whether the request got
/// through.
final class RequestEmailVerificationNoConnection
    extends RequestEmailVerificationException {
  /// Creates a [RequestEmailVerificationNoConnection].
  const RequestEmailVerificationNoConnection();

  @override
  String toString() => 'RequestEmailVerificationNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class RequestEmailVerificationTimedOut
    extends RequestEmailVerificationException {
  /// Creates a [RequestEmailVerificationTimedOut].
  const RequestEmailVerificationTimedOut();

  @override
  String toString() => 'RequestEmailVerificationTimedOut()';
}

/// The account is blocked.
final class RequestEmailVerificationBlocked
    extends RequestEmailVerificationException {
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
    extends RequestEmailVerificationException {
  /// Creates a [RequestEmailVerificationNotSignedIn].
  const RequestEmailVerificationNotSignedIn();

  @override
  String toString() => 'RequestEmailVerificationNotSignedIn()';
}

/// Too many requests: try again later.
final class RequestEmailVerificationRateLimited
    extends RequestEmailVerificationException {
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

/// Anything else, including a lost connection.
final class RequestEmailVerificationUnexpected
    extends RequestEmailVerificationException {
  /// Creates a [RequestEmailVerificationUnexpected].
  const RequestEmailVerificationUnexpected(this.error, this.stackTrace);

  /// The original error.
  final Object error;

  /// The stack trace of the original error.
  final StackTrace stackTrace;

  @override
  String toString() => 'RequestEmailVerificationUnexpected($error)';
}

/// The ways verifying the email with a code or a link can fail.
sealed class ConfirmEmailVerificationException implements Exception {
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
    _ => ConfirmEmailVerificationUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or no answer in time. Nothing says whether the request got
/// through.
final class ConfirmEmailVerificationNoConnection
    extends ConfirmEmailVerificationException {
  /// Creates a [ConfirmEmailVerificationNoConnection].
  const ConfirmEmailVerificationNoConnection();

  @override
  String toString() => 'ConfirmEmailVerificationNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class ConfirmEmailVerificationTimedOut
    extends ConfirmEmailVerificationException {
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
    extends ConfirmEmailVerificationException {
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

/// Anything else, including a lost connection.
final class ConfirmEmailVerificationUnexpected
    extends ConfirmEmailVerificationException {
  /// Creates a [ConfirmEmailVerificationUnexpected].
  const ConfirmEmailVerificationUnexpected(this.error, this.stackTrace);

  /// The original error.
  final Object error;

  /// The stack trace of the original error.
  final StackTrace stackTrace;

  @override
  String toString() => 'ConfirmEmailVerificationUnexpected($error)';
}

/// The ways asking for a code or a link that resets the password can fail.
///
/// An email nobody registered is not one of them: the server answers the same
/// as for a registered one, so as not to reveal which emails have accounts.
sealed class RequestRecoveryException implements Exception {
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
    _ => RequestRecoveryUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or no answer in time. Nothing says whether the request got
/// through.
final class RequestRecoveryNoConnection extends RequestRecoveryException {
  /// Creates a [RequestRecoveryNoConnection].
  const RequestRecoveryNoConnection();

  @override
  String toString() => 'RequestRecoveryNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class RequestRecoveryTimedOut extends RequestRecoveryException {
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
final class RequestRecoveryRateLimited extends RequestRecoveryException {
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

/// Anything else, including a lost connection.
final class RequestRecoveryUnexpected extends RequestRecoveryException {
  /// Creates a [RequestRecoveryUnexpected].
  const RequestRecoveryUnexpected(this.error, this.stackTrace);

  /// The original error.
  final Object error;

  /// The stack trace of the original error.
  final StackTrace stackTrace;

  @override
  String toString() => 'RequestRecoveryUnexpected($error)';
}

/// The ways setting a new password with a code or a link can fail.
sealed class ConfirmRecoveryException implements Exception {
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
    _ => ConfirmRecoveryUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or no answer in time. Nothing says whether the request got
/// through.
final class ConfirmRecoveryNoConnection extends ConfirmRecoveryException {
  /// Creates a [ConfirmRecoveryNoConnection].
  const ConfirmRecoveryNoConnection();

  @override
  String toString() => 'ConfirmRecoveryNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class ConfirmRecoveryTimedOut extends ConfirmRecoveryException {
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
final class ConfirmRecoveryRateLimited extends ConfirmRecoveryException {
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

/// Anything else, including a lost connection.
final class ConfirmRecoveryUnexpected extends ConfirmRecoveryException {
  /// Creates a [ConfirmRecoveryUnexpected].
  const ConfirmRecoveryUnexpected(this.error, this.stackTrace);

  /// The original error.
  final Object error;

  /// The stack trace of the original error.
  final StackTrace stackTrace;

  @override
  String toString() => 'ConfirmRecoveryUnexpected($error)';
}

/// The ways asking for a code or a link that signs in can fail.
sealed class RequestSignInException implements Exception {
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
    _ => RequestSignInUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or no answer in time. Nothing says whether the request got
/// through.
final class RequestSignInNoConnection extends RequestSignInException {
  /// Creates a [RequestSignInNoConnection].
  const RequestSignInNoConnection();

  @override
  String toString() => 'RequestSignInNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class RequestSignInTimedOut extends RequestSignInException {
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
final class RequestSignInRateLimited extends RequestSignInException {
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

/// Anything else, including a lost connection.
final class RequestSignInUnexpected extends RequestSignInException {
  /// Creates a [RequestSignInUnexpected].
  const RequestSignInUnexpected(this.error, this.stackTrace);

  /// The original error.
  final Object error;

  /// The stack trace of the original error.
  final StackTrace stackTrace;

  @override
  String toString() => 'RequestSignInUnexpected($error)';
}

/// The ways asking for a code that verifies the phone can fail.
sealed class RequestPhoneVerificationException implements Exception {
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
    _ => RequestPhoneVerificationUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or no answer in time. Nothing says whether the request got
/// through.
final class RequestPhoneVerificationNoConnection
    extends RequestPhoneVerificationException {
  /// Creates a [RequestPhoneVerificationNoConnection].
  const RequestPhoneVerificationNoConnection();

  @override
  String toString() => 'RequestPhoneVerificationNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class RequestPhoneVerificationTimedOut
    extends RequestPhoneVerificationException {
  /// Creates a [RequestPhoneVerificationTimedOut].
  const RequestPhoneVerificationTimedOut();

  @override
  String toString() => 'RequestPhoneVerificationTimedOut()';
}

/// The account is blocked.
final class RequestPhoneVerificationBlocked
    extends RequestPhoneVerificationException {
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
    extends RequestPhoneVerificationException {
  /// Creates a [RequestPhoneVerificationNotSignedIn].
  const RequestPhoneVerificationNotSignedIn();

  @override
  String toString() => 'RequestPhoneVerificationNotSignedIn()';
}

/// Too many requests: try again later.
final class RequestPhoneVerificationRateLimited
    extends RequestPhoneVerificationException {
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

/// Anything else, including a lost connection.
final class RequestPhoneVerificationUnexpected
    extends RequestPhoneVerificationException {
  /// Creates a [RequestPhoneVerificationUnexpected].
  const RequestPhoneVerificationUnexpected(this.error, this.stackTrace);

  /// The original error.
  final Object error;

  /// The stack trace of the original error.
  final StackTrace stackTrace;

  @override
  String toString() => 'RequestPhoneVerificationUnexpected($error)';
}

/// The ways verifying the phone with a code can fail.
sealed class ConfirmPhoneVerificationException implements Exception {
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
    _ => ConfirmPhoneVerificationUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or no answer in time. Nothing says whether the request got
/// through.
final class ConfirmPhoneVerificationNoConnection
    extends ConfirmPhoneVerificationException {
  /// Creates a [ConfirmPhoneVerificationNoConnection].
  const ConfirmPhoneVerificationNoConnection();

  @override
  String toString() => 'ConfirmPhoneVerificationNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class ConfirmPhoneVerificationTimedOut
    extends ConfirmPhoneVerificationException {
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
    extends ConfirmPhoneVerificationException {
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

/// Anything else, including a lost connection.
final class ConfirmPhoneVerificationUnexpected
    extends ConfirmPhoneVerificationException {
  /// Creates a [ConfirmPhoneVerificationUnexpected].
  const ConfirmPhoneVerificationUnexpected(this.error, this.stackTrace);

  /// The original error.
  final Object error;

  /// The stack trace of the original error.
  final StackTrace stackTrace;

  @override
  String toString() => 'ConfirmPhoneVerificationUnexpected($error)';
}
