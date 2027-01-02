import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';

/// The ways opening or reading the device of account switching can fail.
sealed class GetDeviceException implements ClientFailure {
  const GetDeviceException();

  /// Classifies an error thrown by the SDK call.
  static GetDeviceException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const GetDeviceNoConnection(),
        AppwriteException(type: 'user_device_not_found') =>
          const GetDeviceNotFound(),
        AppwriteException(code: 429) => const GetDeviceRateLimited(),
        AppwriteException(serverErrorCode: final code?) => GetDeviceServerError(
          code,
        ),
        _ => GetDeviceUnexpected(error, stackTrace),
      };

  @override
  FailureKind get kind => switch (this) {
    GetDeviceNoConnection() => FailureKind.noConnection,
    GetDeviceTimedOut() => FailureKind.timedOut,
    GetDeviceNotFound() => FailureKind.notFound,
    GetDeviceMalformedDevice() => FailureKind.malformed,
    GetDeviceRateLimited() => FailureKind.rateLimited,
    GetDeviceServerError() => FailureKind.serverError,
    GetDeviceUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetDeviceNoConnection extends GetDeviceException
    implements NoConnectionFailure {
  /// Creates a [GetDeviceNoConnection].
  const GetDeviceNoConnection();

  @override
  String toString() => 'GetDeviceNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetDeviceTimedOut extends GetDeviceException
    implements TimedOutFailure {
  /// Creates a [GetDeviceTimedOut].
  const GetDeviceTimedOut();

  @override
  String toString() => 'GetDeviceTimedOut()';
}

/// This app install has no device yet, or it ended: open one with
/// `openDevice`.
final class GetDeviceNotFound extends GetDeviceException
    implements NotFoundFailure {
  /// Creates a [GetDeviceNotFound].
  const GetDeviceNotFound();

  @override
  String toString() => 'GetDeviceNotFound()';
}

/// The server answered, but the device it described could not be read.
final class GetDeviceMalformedDevice extends GetDeviceException
    implements MalformedFailure {
  /// Creates a [GetDeviceMalformedDevice].
  const GetDeviceMalformedDevice(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetDeviceMalformedDevice($failure)';
}

/// Too many requests: try again later.
final class GetDeviceRateLimited extends GetDeviceException
    implements RateLimitedFailure {
  /// Creates a [GetDeviceRateLimited].
  const GetDeviceRateLimited();

  @override
  String toString() => 'GetDeviceRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetDeviceServerError extends GetDeviceException
    implements ServerErrorFailure {
  /// Creates a [GetDeviceServerError].
  const GetDeviceServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetDeviceServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetDeviceUnexpected extends GetDeviceException
    implements UnexpectedFailure {
  /// Creates a [GetDeviceUnexpected].
  const GetDeviceUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetDeviceUnexpected($error)';
}

/// The ways switching to another account of the device can fail.
sealed class SwitchAccountException implements ClientFailure {
  const SwitchAccountException();

  /// Classifies an error thrown by the SDK call.
  static SwitchAccountException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const SwitchAccountNoConnection(),
    AppwriteException(type: 'user_device_not_found') =>
      const SwitchAccountDeviceNotFound(),
    AppwriteException(type: 'user_device_session_not_found') =>
      const SwitchAccountSessionNotFound(),
    AppwriteException(type: 'user_blocked') => const SwitchAccountBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const SwitchAccountMfaRequired({}),
    AppwriteException(code: 429) => const SwitchAccountRateLimited(),
    AppwriteException(serverErrorCode: final code?) => SwitchAccountServerError(
      code,
    ),
    _ => SwitchAccountUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    SwitchAccountNoConnection() => FailureKind.noConnection,
    SwitchAccountTimedOut() => FailureKind.timedOut,
    SwitchAccountDeviceNotFound() => FailureKind.notFound,
    SwitchAccountSessionNotFound() => FailureKind.notFound,
    SwitchAccountBlocked() => FailureKind.blocked,
    SwitchAccountMfaRequired() => FailureKind.mfaRequired,
    SwitchAccountMalformedUser() => FailureKind.malformed,
    SwitchAccountRateLimited() => FailureKind.rateLimited,
    SwitchAccountServerError() => FailureKind.serverError,
    SwitchAccountUnexpected() => FailureKind.unexpected,
  };

  // These answer the read of the account, which follows the write.
  @override
  bool get mayHaveBeenApplied => switch (this) {
    SwitchAccountMfaRequired() => true,
    _ => kind.canFollowAppliedWrite,
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class SwitchAccountNoConnection extends SwitchAccountException
    implements NoConnectionFailure {
  /// Creates a [SwitchAccountNoConnection].
  const SwitchAccountNoConnection();

  @override
  String toString() => 'SwitchAccountNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class SwitchAccountTimedOut extends SwitchAccountException
    implements TimedOutFailure {
  /// Creates a [SwitchAccountTimedOut].
  const SwitchAccountTimedOut();

  @override
  String toString() => 'SwitchAccountTimedOut()';
}

/// This app install has no device of account switching, or it ended.
final class SwitchAccountDeviceNotFound extends SwitchAccountException
    implements NotFoundFailure {
  /// Creates a [SwitchAccountDeviceNotFound].
  const SwitchAccountDeviceNotFound();

  @override
  String toString() => 'SwitchAccountDeviceNotFound()';
}

/// The device holds no such session: the account signed out of it, or the
/// session ended.
final class SwitchAccountSessionNotFound extends SwitchAccountException
    implements NotFoundFailure {
  /// Creates a [SwitchAccountSessionNotFound].
  const SwitchAccountSessionNotFound();

  @override
  String toString() => 'SwitchAccountSessionNotFound()';
}

/// The account is blocked.
final class SwitchAccountBlocked extends SwitchAccountException
    implements BlockedFailure {
  /// Creates a [SwitchAccountBlocked].
  const SwitchAccountBlocked();

  @override
  String toString() => 'SwitchAccountBlocked()';
}

/// The account switched to still has to pass a second factor; the state is
/// `MfaRequired`.
final class SwitchAccountMfaRequired extends SwitchAccountException {
  /// Creates a [SwitchAccountMfaRequired].
  const SwitchAccountMfaRequired(this.factors);

  /// The second factors the account can use.
  final Set<MfaFactor> factors;

  @override
  String toString() => 'SwitchAccountMfaRequired($factors)';
}

/// The server answered, but the account it described could not be read.
final class SwitchAccountMalformedUser extends SwitchAccountException
    implements MalformedFailure {
  /// Creates a [SwitchAccountMalformedUser].
  const SwitchAccountMalformedUser(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'SwitchAccountMalformedUser($failure)';
}

/// Too many requests: try again later.
final class SwitchAccountRateLimited extends SwitchAccountException
    implements RateLimitedFailure {
  /// Creates a [SwitchAccountRateLimited].
  const SwitchAccountRateLimited();

  @override
  String toString() => 'SwitchAccountRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class SwitchAccountServerError extends SwitchAccountException
    implements ServerErrorFailure {
  /// Creates a [SwitchAccountServerError].
  const SwitchAccountServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'SwitchAccountServerError(statusCode: $statusCode)';
}

/// Anything else.
final class SwitchAccountUnexpected extends SwitchAccountException
    implements UnexpectedFailure {
  /// Creates a [SwitchAccountUnexpected].
  const SwitchAccountUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'SwitchAccountUnexpected($error)';
}
