import 'package:appwrite_typed_core/src/failures.dart';
import 'package:fpdart/fpdart.dart';

/// The format of a user photo.
enum PhotoFormat {
  /// PNG, what the server sends when nothing is asked.
  png,

  /// JPEG.
  jpg,

  /// WebP.
  webp,
}

/// The strictest rating of a Gravatar or Libravatar image the server may
/// send.
enum PhotoRating {
  /// Suitable for everybody, what the server uses when nothing is asked.
  g,

  /// May hold rude gestures or mild violence.
  pg,

  /// May hold harsh profanity, violence or nudity.
  r,

  /// May hold anything.
  x,
}

/// How the server renders the photo of a user.
///
/// Everything left unset keeps what the server does by itself: a PNG of 256
/// by 256 pixels.
final class UserPhoto {
  /// Creates a [UserPhoto].
  const UserPhoto({
    this.width = const Option.none(),
    this.height = const Option.none(),
    this.quality = const Option.none(),
    this.output = const Option.none(),
    this.rating = const Option.none(),
  });

  /// A square photo with a side of [size] pixels.
  UserPhoto.square(int size) : this(width: Some(size), height: Some(size));

  /// The widest photo the server renders.
  static const maximumSize = 2000;

  /// The width in pixels, 0 to [maximumSize].
  final Option<int> width;

  /// The height in pixels, 0 to [maximumSize].
  final Option<int> height;

  /// The quality of the result, 0 to 100.
  final Option<int> quality;

  /// The format of the result.
  final Option<PhotoFormat> output;

  /// The strictest rating of an image from Gravatar or Libravatar.
  final Option<PhotoRating> rating;

  /// The settings as the query parameters of a photo request.
  Map<String, String> toParameters() => {
    if (width case Some(:final value)) 'width': '$value',
    if (height case Some(:final value)) 'height': '$value',
    if (quality case Some(:final value)) 'quality': '$value',
    if (output case Some(:final value)) 'output': value.name,
    if (rating case Some(:final value)) 'rating': value.name,
  };
}

/// The direct link to the photo of [userId] on the server at [endpoint], in
/// the project [project]: what `userPhotoUrl` of `appwrite_typed` and
/// `AvatarsClient.userPhotoUrl` of `appwrite_typed_server` give.
Uri userPhotoUri({
  required Uri endpoint,
  required String project,
  required String userId,
  UserPhoto photo = const UserPhoto(),
}) => endpoint.replace(
  pathSegments: [
    ...endpoint.pathSegments.where((segment) => segment.isNotEmpty),
    'avatars',
    'photo',
  ],
  queryParameters: {
    'project': project,
    'userId': userId,
    ...photo.toParameters(),
  },
);

/// The ways reading the photo of a user can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetUserPhotoException implements ClientFailure {
  const GetUserPhotoException();

  @override
  FailureKind get kind => switch (this) {
    GetUserPhotoNoConnection() => FailureKind.noConnection,
    GetUserPhotoTimedOut() => FailureKind.timedOut,
    GetUserPhotoForbidden() => FailureKind.forbidden,
    GetUserPhotoNotFound() => FailureKind.notFound,
    GetUserPhotoRateLimited() => FailureKind.rateLimited,
    GetUserPhotoRejected() => FailureKind.rejected,
    GetUserPhotoServerError() => FailureKind.serverError,
    GetUserPhotoUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetUserPhotoNoConnection extends GetUserPhotoException
    implements NoConnectionFailure {
  /// Creates a [GetUserPhotoNoConnection].
  const GetUserPhotoNoConnection();

  @override
  String toString() => 'GetUserPhotoNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetUserPhotoTimedOut extends GetUserPhotoException
    implements TimedOutFailure {
  /// Creates a [GetUserPhotoTimedOut].
  const GetUserPhotoTimedOut();

  @override
  String toString() => 'GetUserPhotoTimedOut()';
}

/// The caller may not read it: an API key without the `avatars.read`
/// scope.
final class GetUserPhotoForbidden extends GetUserPhotoException
    implements ForbiddenFailure {
  /// Creates a [GetUserPhotoForbidden].
  const GetUserPhotoForbidden();

  @override
  String toString() => 'GetUserPhotoForbidden()';
}

/// There is no user with this id.
final class GetUserPhotoNotFound extends GetUserPhotoException
    implements NotFoundFailure {
  /// Creates a [GetUserPhotoNotFound].
  const GetUserPhotoNotFound();

  @override
  String toString() => 'GetUserPhotoNotFound()';
}

/// Too many requests: try again later.
final class GetUserPhotoRateLimited extends GetUserPhotoException
    implements RateLimitedFailure {
  /// Creates a [GetUserPhotoRateLimited].
  const GetUserPhotoRateLimited();

  @override
  String toString() => 'GetUserPhotoRateLimited()';
}

/// The server refused the request as invalid, for example a size above
/// [UserPhoto.maximumSize].
final class GetUserPhotoRejected extends GetUserPhotoException {
  /// Creates a [GetUserPhotoRejected].
  const GetUserPhotoRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'GetUserPhotoRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetUserPhotoServerError extends GetUserPhotoException
    implements ServerErrorFailure {
  /// Creates a [GetUserPhotoServerError].
  const GetUserPhotoServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetUserPhotoServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetUserPhotoUnexpected extends GetUserPhotoException
    implements UnexpectedFailure {
  /// Creates a [GetUserPhotoUnexpected].
  const GetUserPhotoUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetUserPhotoUnexpected($error)';
}
