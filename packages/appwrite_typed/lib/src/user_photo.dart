import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// Builds the direct link to the photo of a user: an address that can be
/// handed to `Image.network`.
///
/// Nothing is requested: the link is put together from the endpoint and the
/// project of [client]. The link carries no session, and the server gives the
/// photo of any user of the project to whoever asks by id.
///
/// The server picks the photo itself: the photo of an OAuth provider the
/// user signed in through, then Gravatar, then Libravatar, then the initials
/// of the name, then a placeholder. It tells browsers not to cache it.
Uri userPhotoUrl({
  required Client client,
  required String userId,
  UserPhoto photo = const UserPhoto(),
}) => userPhotoUri(
  endpoint: Uri.parse(client.endPoint),
  project: client.config['project'] ?? '',
  userId: userId,
  photo: photo,
);

/// What an error thrown by reading the photo of a user means.
GetUserPhotoException getUserPhotoExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetUserPhotoNoConnection(),
  AppwriteException(code: 404) => const GetUserPhotoNotFound(),
  AppwriteException(code: 401 || 403) => const GetUserPhotoForbidden(),
  AppwriteException(code: 429) => const GetUserPhotoRateLimited(),
  AppwriteException(code: 400, :final message) => GetUserPhotoRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => GetUserPhotoServerError(
    code,
  ),
  _ => GetUserPhotoUnexpected(error, stackTrace),
};

/// The largest photo the server takes, in bytes: 5 MiB.
const int maximumPhotoBytes = 5 * 1024 * 1024;

/// The ways putting a photo on the signed-in account can fail.
sealed class UpdatePhotoException implements ClientFailure {
  const UpdatePhotoException();

  /// Classifies an error thrown by the SDK call.
  static UpdatePhotoException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const UpdatePhotoNoConnection(),
        // The SDK sends a file over the limit in parts, which the server
        // does not take for a photo.
        AppwriteException(
          type: 'storage_invalid_file_size' || 'storage_invalid_content_range',
        ) =>
          const UpdatePhotoTooLarge(),
        AppwriteException(type: 'storage_file_type_unsupported') =>
          const UpdatePhotoUnsupportedType(),
        AppwriteException(type: 'user_blocked') => const UpdatePhotoBlocked(),
        AppwriteException(code: 401) => const UpdatePhotoNotSignedIn(),
        AppwriteException(code: 429) => const UpdatePhotoRateLimited(),
        AppwriteException(code: 400, :final message) => UpdatePhotoRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) =>
          UpdatePhotoServerError(code),
        _ => UpdatePhotoUnexpected(error, stackTrace),
      };

  @override
  FailureKind get kind => switch (this) {
    UpdatePhotoNoConnection() => FailureKind.noConnection,
    UpdatePhotoTimedOut() => FailureKind.timedOut,
    UpdatePhotoTooLarge() => FailureKind.rejected,
    UpdatePhotoUnsupportedType() => FailureKind.rejected,
    UpdatePhotoNotSignedIn() => FailureKind.notSignedIn,
    UpdatePhotoBlocked() => FailureKind.blocked,
    UpdatePhotoRateLimited() => FailureKind.rateLimited,
    UpdatePhotoRejected() => FailureKind.rejected,
    UpdatePhotoServerError() => FailureKind.serverError,
    UpdatePhotoUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdatePhotoNoConnection extends UpdatePhotoException
    implements NoConnectionFailure {
  /// Creates a [UpdatePhotoNoConnection].
  const UpdatePhotoNoConnection();

  @override
  String toString() => 'UpdatePhotoNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: the photo may
/// have changed.
final class UpdatePhotoTimedOut extends UpdatePhotoException
    implements TimedOutFailure {
  /// Creates a [UpdatePhotoTimedOut].
  const UpdatePhotoTimedOut();

  @override
  String toString() => 'UpdatePhotoTimedOut()';
}

/// The file is larger than [maximumPhotoBytes].
final class UpdatePhotoTooLarge extends UpdatePhotoException {
  /// Creates an [UpdatePhotoTooLarge].
  const UpdatePhotoTooLarge();

  @override
  String toString() => 'UpdatePhotoTooLarge()';
}

/// The file is not a PNG, JPEG or WebP image, by its name or by what it
/// holds.
final class UpdatePhotoUnsupportedType extends UpdatePhotoException {
  /// Creates an [UpdatePhotoUnsupportedType].
  const UpdatePhotoUnsupportedType();

  @override
  String toString() => 'UpdatePhotoUnsupportedType()';
}

/// Nobody is signed in: only the signed-in user changes their photo.
final class UpdatePhotoNotSignedIn extends UpdatePhotoException
    implements NotSignedInFailure {
  /// Creates a [UpdatePhotoNotSignedIn].
  const UpdatePhotoNotSignedIn();

  @override
  String toString() => 'UpdatePhotoNotSignedIn()';
}

/// The account is blocked.
final class UpdatePhotoBlocked extends UpdatePhotoException
    implements BlockedFailure {
  /// Creates a [UpdatePhotoBlocked].
  const UpdatePhotoBlocked();

  @override
  String toString() => 'UpdatePhotoBlocked()';
}

/// Too many requests: try again later.
final class UpdatePhotoRateLimited extends UpdatePhotoException
    implements RateLimitedFailure {
  /// Creates a [UpdatePhotoRateLimited].
  const UpdatePhotoRateLimited();

  @override
  String toString() => 'UpdatePhotoRateLimited()';
}

/// The server refused the request as invalid.
final class UpdatePhotoRejected extends UpdatePhotoException {
  /// Creates a [UpdatePhotoRejected].
  const UpdatePhotoRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'UpdatePhotoRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class UpdatePhotoServerError extends UpdatePhotoException
    implements ServerErrorFailure {
  /// Creates a [UpdatePhotoServerError].
  const UpdatePhotoServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdatePhotoServerError(statusCode: $statusCode)';
}

/// Anything else.
final class UpdatePhotoUnexpected extends UpdatePhotoException
    implements UnexpectedFailure {
  /// Creates a [UpdatePhotoUnexpected].
  const UpdatePhotoUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdatePhotoUnexpected($error)';
}

/// The ways removing the photo of the signed-in account can fail.
sealed class DeletePhotoException implements ClientFailure {
  const DeletePhotoException();

  /// Classifies an error thrown by the SDK call.
  static DeletePhotoException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const DeletePhotoNoConnection(),
        AppwriteException(type: 'user_blocked') => const DeletePhotoBlocked(),
        AppwriteException(code: 401) => const DeletePhotoNotSignedIn(),
        AppwriteException(code: 429) => const DeletePhotoRateLimited(),
        AppwriteException(code: 400, :final message) => DeletePhotoRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) =>
          DeletePhotoServerError(code),
        _ => DeletePhotoUnexpected(error, stackTrace),
      };

  @override
  FailureKind get kind => switch (this) {
    DeletePhotoNoConnection() => FailureKind.noConnection,
    DeletePhotoTimedOut() => FailureKind.timedOut,
    DeletePhotoNotSignedIn() => FailureKind.notSignedIn,
    DeletePhotoBlocked() => FailureKind.blocked,
    DeletePhotoRateLimited() => FailureKind.rateLimited,
    DeletePhotoRejected() => FailureKind.rejected,
    DeletePhotoServerError() => FailureKind.serverError,
    DeletePhotoUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeletePhotoNoConnection extends DeletePhotoException
    implements NoConnectionFailure {
  /// Creates a [DeletePhotoNoConnection].
  const DeletePhotoNoConnection();

  @override
  String toString() => 'DeletePhotoNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: the photo may
/// have changed.
final class DeletePhotoTimedOut extends DeletePhotoException
    implements TimedOutFailure {
  /// Creates a [DeletePhotoTimedOut].
  const DeletePhotoTimedOut();

  @override
  String toString() => 'DeletePhotoTimedOut()';
}

/// Nobody is signed in: only the signed-in user changes their photo.
final class DeletePhotoNotSignedIn extends DeletePhotoException
    implements NotSignedInFailure {
  /// Creates a [DeletePhotoNotSignedIn].
  const DeletePhotoNotSignedIn();

  @override
  String toString() => 'DeletePhotoNotSignedIn()';
}

/// The account is blocked.
final class DeletePhotoBlocked extends DeletePhotoException
    implements BlockedFailure {
  /// Creates a [DeletePhotoBlocked].
  const DeletePhotoBlocked();

  @override
  String toString() => 'DeletePhotoBlocked()';
}

/// Too many requests: try again later.
final class DeletePhotoRateLimited extends DeletePhotoException
    implements RateLimitedFailure {
  /// Creates a [DeletePhotoRateLimited].
  const DeletePhotoRateLimited();

  @override
  String toString() => 'DeletePhotoRateLimited()';
}

/// The server refused the request as invalid.
final class DeletePhotoRejected extends DeletePhotoException {
  /// Creates a [DeletePhotoRejected].
  const DeletePhotoRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'DeletePhotoRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class DeletePhotoServerError extends DeletePhotoException
    implements ServerErrorFailure {
  /// Creates a [DeletePhotoServerError].
  const DeletePhotoServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeletePhotoServerError(statusCode: $statusCode)';
}

/// Anything else.
final class DeletePhotoUnexpected extends DeletePhotoException
    implements UnexpectedFailure {
  /// Creates a [DeletePhotoUnexpected].
  const DeletePhotoUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeletePhotoUnexpected($error)';
}
