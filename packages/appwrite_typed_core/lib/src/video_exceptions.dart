import 'package:appwrite_typed_core/src/failures.dart';
import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';

/// The ways making a video from a file can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class CreateVideoException implements ClientFailure {
  const CreateVideoException();

  @override
  FailureKind get kind => switch (this) {
    CreateVideoNoConnection() => FailureKind.noConnection,
    CreateVideoTimedOut() => FailureKind.timedOut,
    CreateVideoAlreadyExists() => FailureKind.alreadyExists,
    CreateVideoSourceNotFound() => FailureKind.notFound,
    CreateVideoNotAVideo() => FailureKind.rejected,
    CreateVideoMalformedVideo() => FailureKind.malformed,
    CreateVideoForbidden() => FailureKind.forbidden,
    CreateVideoRateLimited() => FailureKind.rateLimited,
    CreateVideoRejected() => FailureKind.rejected,
    CreateVideoServerError() => FailureKind.serverError,
    CreateVideoUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class CreateVideoNoConnection extends CreateVideoException
    implements NoConnectionFailure {
  /// Creates a [CreateVideoNoConnection].
  const CreateVideoNoConnection();

  @override
  String toString() => 'CreateVideoNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class CreateVideoTimedOut extends CreateVideoException
    implements TimedOutFailure {
  /// Creates a [CreateVideoTimedOut].
  const CreateVideoTimedOut();

  @override
  String toString() => 'CreateVideoTimedOut()';
}

/// A video with this id already exists.
final class CreateVideoAlreadyExists extends CreateVideoException
    implements AlreadyExistsFailure {
  /// Creates a [CreateVideoAlreadyExists].
  const CreateVideoAlreadyExists();

  @override
  String toString() => 'CreateVideoAlreadyExists()';
}

/// The bucket or the file the video is made from was not found, or the
/// current user cannot read it.
final class CreateVideoSourceNotFound extends CreateVideoException
    implements NotFoundFailure {
  /// Creates a [CreateVideoSourceNotFound].
  const CreateVideoSourceNotFound();

  @override
  String toString() => 'CreateVideoSourceNotFound()';
}

/// The file is not a video or an audio file.
final class CreateVideoNotAVideo extends CreateVideoException {
  /// Creates a [CreateVideoNotAVideo].
  const CreateVideoNotAVideo();

  @override
  String toString() => 'CreateVideoNotAVideo()';
}

/// The server answered, but the video could not be read.
final class CreateVideoMalformedVideo extends CreateVideoException
    implements MalformedFailure {
  /// Creates a [CreateVideoMalformedVideo].
  const CreateVideoMalformedVideo(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'CreateVideoMalformedVideo($failure)';
}

/// The current user is not allowed to do this.
final class CreateVideoForbidden extends CreateVideoException
    implements ForbiddenFailure {
  /// Creates a [CreateVideoForbidden].
  const CreateVideoForbidden();

  @override
  String toString() => 'CreateVideoForbidden()';
}

/// Too many requests: try again later.
final class CreateVideoRateLimited extends CreateVideoException
    implements RateLimitedFailure {
  /// Creates a [CreateVideoRateLimited].
  const CreateVideoRateLimited();

  @override
  String toString() => 'CreateVideoRateLimited()';
}

/// The server refused the request as invalid.
final class CreateVideoRejected extends CreateVideoException {
  /// Creates a [CreateVideoRejected].
  const CreateVideoRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'CreateVideoRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class CreateVideoServerError extends CreateVideoException
    implements ServerErrorFailure {
  /// Creates a [CreateVideoServerError].
  const CreateVideoServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'CreateVideoServerError(statusCode: $statusCode)';
}

/// Anything else.
final class CreateVideoUnexpected extends CreateVideoException
    implements UnexpectedFailure {
  /// Creates a [CreateVideoUnexpected].
  const CreateVideoUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'CreateVideoUnexpected($error)';
}

/// The ways reading a video can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetVideoException implements ClientFailure {
  const GetVideoException();

  @override
  FailureKind get kind => switch (this) {
    GetVideoNoConnection() => FailureKind.noConnection,
    GetVideoTimedOut() => FailureKind.timedOut,
    GetVideoNotFound() => FailureKind.notFound,
    GetVideoMalformedVideo() => FailureKind.malformed,
    GetVideoForbidden() => FailureKind.forbidden,
    GetVideoRateLimited() => FailureKind.rateLimited,
    GetVideoServerError() => FailureKind.serverError,
    GetVideoUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetVideoNoConnection extends GetVideoException
    implements NoConnectionFailure {
  /// Creates a [GetVideoNoConnection].
  const GetVideoNoConnection();

  @override
  String toString() => 'GetVideoNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetVideoTimedOut extends GetVideoException
    implements TimedOutFailure {
  /// Creates a [GetVideoTimedOut].
  const GetVideoTimedOut();

  @override
  String toString() => 'GetVideoTimedOut()';
}

/// No video with this id, or the current user cannot read it.
final class GetVideoNotFound extends GetVideoException
    implements NotFoundFailure {
  /// Creates a [GetVideoNotFound].
  const GetVideoNotFound();

  @override
  String toString() => 'GetVideoNotFound()';
}

/// The server answered, but the video could not be read.
final class GetVideoMalformedVideo extends GetVideoException
    implements MalformedFailure {
  /// Creates a [GetVideoMalformedVideo].
  const GetVideoMalformedVideo(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetVideoMalformedVideo($failure)';
}

/// The current user is not allowed to do this.
final class GetVideoForbidden extends GetVideoException
    implements ForbiddenFailure {
  /// Creates a [GetVideoForbidden].
  const GetVideoForbidden();

  @override
  String toString() => 'GetVideoForbidden()';
}

/// Too many requests: try again later.
final class GetVideoRateLimited extends GetVideoException
    implements RateLimitedFailure {
  /// Creates a [GetVideoRateLimited].
  const GetVideoRateLimited();

  @override
  String toString() => 'GetVideoRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetVideoServerError extends GetVideoException
    implements ServerErrorFailure {
  /// Creates a [GetVideoServerError].
  const GetVideoServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetVideoServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetVideoUnexpected extends GetVideoException
    implements UnexpectedFailure {
  /// Creates a [GetVideoUnexpected].
  const GetVideoUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetVideoUnexpected($error)';
}

/// The ways reading a page of videos can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetVideosException implements ClientFailure {
  const GetVideosException();

  @override
  FailureKind get kind => switch (this) {
    GetVideosNoConnection() => FailureKind.noConnection,
    GetVideosTimedOut() => FailureKind.timedOut,
    GetVideosForbidden() => FailureKind.forbidden,
    GetVideosRateLimited() => FailureKind.rateLimited,
    GetVideosRejected() => FailureKind.rejected,
    GetVideosServerError() => FailureKind.serverError,
    GetVideosUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetVideosNoConnection extends GetVideosException
    implements NoConnectionFailure {
  /// Creates a [GetVideosNoConnection].
  const GetVideosNoConnection();

  @override
  String toString() => 'GetVideosNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetVideosTimedOut extends GetVideosException
    implements TimedOutFailure {
  /// Creates a [GetVideosTimedOut].
  const GetVideosTimedOut();

  @override
  String toString() => 'GetVideosTimedOut()';
}

/// The current user is not allowed to do this.
final class GetVideosForbidden extends GetVideosException
    implements ForbiddenFailure {
  /// Creates a [GetVideosForbidden].
  const GetVideosForbidden();

  @override
  String toString() => 'GetVideosForbidden()';
}

/// Too many requests: try again later.
final class GetVideosRateLimited extends GetVideosException
    implements RateLimitedFailure {
  /// Creates a [GetVideosRateLimited].
  const GetVideosRateLimited();

  @override
  String toString() => 'GetVideosRateLimited()';
}

/// The server refused the request as invalid: a cursor that is not
/// there, or a limit out of range.
final class GetVideosRejected extends GetVideosException {
  /// Creates a [GetVideosRejected].
  const GetVideosRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'GetVideosRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetVideosServerError extends GetVideosException
    implements ServerErrorFailure {
  /// Creates a [GetVideosServerError].
  const GetVideosServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetVideosServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetVideosUnexpected extends GetVideosException
    implements UnexpectedFailure {
  /// Creates a [GetVideosUnexpected].
  const GetVideosUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetVideosUnexpected($error)';
}

/// The ways renaming a video or replacing its permissions can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class UpdateVideoException implements ClientFailure {
  const UpdateVideoException();

  @override
  FailureKind get kind => switch (this) {
    UpdateVideoNoConnection() => FailureKind.noConnection,
    UpdateVideoTimedOut() => FailureKind.timedOut,
    UpdateVideoNotFound() => FailureKind.notFound,
    UpdateVideoNothingToUpdate() => FailureKind.rejected,
    UpdateVideoMalformedVideo() => FailureKind.malformed,
    UpdateVideoForbidden() => FailureKind.forbidden,
    UpdateVideoRateLimited() => FailureKind.rateLimited,
    UpdateVideoRejected() => FailureKind.rejected,
    UpdateVideoServerError() => FailureKind.serverError,
    UpdateVideoUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateVideoNoConnection extends UpdateVideoException
    implements NoConnectionFailure {
  /// Creates an [UpdateVideoNoConnection].
  const UpdateVideoNoConnection();

  @override
  String toString() => 'UpdateVideoNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class UpdateVideoTimedOut extends UpdateVideoException
    implements TimedOutFailure {
  /// Creates an [UpdateVideoTimedOut].
  const UpdateVideoTimedOut();

  @override
  String toString() => 'UpdateVideoTimedOut()';
}

/// No video with this id, or the current user cannot read it.
final class UpdateVideoNotFound extends UpdateVideoException
    implements NotFoundFailure {
  /// Creates an [UpdateVideoNotFound].
  const UpdateVideoNotFound();

  @override
  String toString() => 'UpdateVideoNotFound()';
}

/// Neither a new name nor new permissions were given: there is nothing to
/// send.
final class UpdateVideoNothingToUpdate extends UpdateVideoException {
  /// Creates an [UpdateVideoNothingToUpdate].
  const UpdateVideoNothingToUpdate();

  @override
  String toString() => 'UpdateVideoNothingToUpdate()';
}

/// The server answered, but the video could not be read.
final class UpdateVideoMalformedVideo extends UpdateVideoException
    implements MalformedFailure {
  /// Creates an [UpdateVideoMalformedVideo].
  const UpdateVideoMalformedVideo(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateVideoMalformedVideo($failure)';
}

/// The current user is not allowed to do this.
final class UpdateVideoForbidden extends UpdateVideoException
    implements ForbiddenFailure {
  /// Creates an [UpdateVideoForbidden].
  const UpdateVideoForbidden();

  @override
  String toString() => 'UpdateVideoForbidden()';
}

/// Too many requests: try again later.
final class UpdateVideoRateLimited extends UpdateVideoException
    implements RateLimitedFailure {
  /// Creates an [UpdateVideoRateLimited].
  const UpdateVideoRateLimited();

  @override
  String toString() => 'UpdateVideoRateLimited()';
}

/// The server refused the request as invalid.
final class UpdateVideoRejected extends UpdateVideoException {
  /// Creates an [UpdateVideoRejected].
  const UpdateVideoRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'UpdateVideoRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class UpdateVideoServerError extends UpdateVideoException
    implements ServerErrorFailure {
  /// Creates an [UpdateVideoServerError].
  const UpdateVideoServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdateVideoServerError(statusCode: $statusCode)';
}

/// Anything else.
final class UpdateVideoUnexpected extends UpdateVideoException
    implements UnexpectedFailure {
  /// Creates an [UpdateVideoUnexpected].
  const UpdateVideoUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateVideoUnexpected($error)';
}

/// The ways deleting a video can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class DeleteVideoException implements ClientFailure {
  const DeleteVideoException();

  @override
  FailureKind get kind => switch (this) {
    DeleteVideoNoConnection() => FailureKind.noConnection,
    DeleteVideoTimedOut() => FailureKind.timedOut,
    DeleteVideoNotFound() => FailureKind.notFound,
    DeleteVideoInProgress() => FailureKind.conflict,
    DeleteVideoForbidden() => FailureKind.forbidden,
    DeleteVideoRateLimited() => FailureKind.rateLimited,
    DeleteVideoServerError() => FailureKind.serverError,
    DeleteVideoUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteVideoNoConnection extends DeleteVideoException
    implements NoConnectionFailure {
  /// Creates a [DeleteVideoNoConnection].
  const DeleteVideoNoConnection();

  @override
  String toString() => 'DeleteVideoNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class DeleteVideoTimedOut extends DeleteVideoException
    implements TimedOutFailure {
  /// Creates a [DeleteVideoTimedOut].
  const DeleteVideoTimedOut();

  @override
  String toString() => 'DeleteVideoTimedOut()';
}

/// No video with this id, or the current user cannot read it.
final class DeleteVideoNotFound extends DeleteVideoException
    implements NotFoundFailure {
  /// Creates a [DeleteVideoNotFound].
  const DeleteVideoNotFound();

  @override
  String toString() => 'DeleteVideoNotFound()';
}

/// The server is still making a rendition or the timeline of the video.
/// Try again when it is done.
final class DeleteVideoInProgress extends DeleteVideoException {
  /// Creates a [DeleteVideoInProgress].
  const DeleteVideoInProgress();

  @override
  String toString() => 'DeleteVideoInProgress()';
}

/// The current user is not allowed to do this.
final class DeleteVideoForbidden extends DeleteVideoException
    implements ForbiddenFailure {
  /// Creates a [DeleteVideoForbidden].
  const DeleteVideoForbidden();

  @override
  String toString() => 'DeleteVideoForbidden()';
}

/// Too many requests: try again later.
final class DeleteVideoRateLimited extends DeleteVideoException
    implements RateLimitedFailure {
  /// Creates a [DeleteVideoRateLimited].
  const DeleteVideoRateLimited();

  @override
  String toString() => 'DeleteVideoRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class DeleteVideoServerError extends DeleteVideoException
    implements ServerErrorFailure {
  /// Creates a [DeleteVideoServerError].
  const DeleteVideoServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteVideoServerError(statusCode: $statusCode)';
}

/// Anything else.
final class DeleteVideoUnexpected extends DeleteVideoException
    implements UnexpectedFailure {
  /// Creates a [DeleteVideoUnexpected].
  const DeleteVideoUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteVideoUnexpected($error)';
}

/// The ways reading the codecs of the server can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetVideoCodecsException implements ClientFailure {
  const GetVideoCodecsException();

  @override
  FailureKind get kind => switch (this) {
    GetVideoCodecsNoConnection() => FailureKind.noConnection,
    GetVideoCodecsTimedOut() => FailureKind.timedOut,
    GetVideoCodecsMalformedCodecs() => FailureKind.malformed,
    GetVideoCodecsForbidden() => FailureKind.forbidden,
    GetVideoCodecsRateLimited() => FailureKind.rateLimited,
    GetVideoCodecsServerError() => FailureKind.serverError,
    GetVideoCodecsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetVideoCodecsNoConnection extends GetVideoCodecsException
    implements NoConnectionFailure {
  /// Creates a [GetVideoCodecsNoConnection].
  const GetVideoCodecsNoConnection();

  @override
  String toString() => 'GetVideoCodecsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetVideoCodecsTimedOut extends GetVideoCodecsException
    implements TimedOutFailure {
  /// Creates a [GetVideoCodecsTimedOut].
  const GetVideoCodecsTimedOut();

  @override
  String toString() => 'GetVideoCodecsTimedOut()';
}

/// The server answered, but the list of codecs could not be read.
final class GetVideoCodecsMalformedCodecs extends GetVideoCodecsException
    implements MalformedFailure {
  /// Creates a [GetVideoCodecsMalformedCodecs].
  const GetVideoCodecsMalformedCodecs(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetVideoCodecsMalformedCodecs($failure)';
}

/// The current user is not allowed to do this.
final class GetVideoCodecsForbidden extends GetVideoCodecsException
    implements ForbiddenFailure {
  /// Creates a [GetVideoCodecsForbidden].
  const GetVideoCodecsForbidden();

  @override
  String toString() => 'GetVideoCodecsForbidden()';
}

/// Too many requests: try again later.
final class GetVideoCodecsRateLimited extends GetVideoCodecsException
    implements RateLimitedFailure {
  /// Creates a [GetVideoCodecsRateLimited].
  const GetVideoCodecsRateLimited();

  @override
  String toString() => 'GetVideoCodecsRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetVideoCodecsServerError extends GetVideoCodecsException
    implements ServerErrorFailure {
  /// Creates a [GetVideoCodecsServerError].
  const GetVideoCodecsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetVideoCodecsServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetVideoCodecsUnexpected extends GetVideoCodecsException
    implements UnexpectedFailure {
  /// Creates a [GetVideoCodecsUnexpected].
  const GetVideoCodecsUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetVideoCodecsUnexpected($error)';
}

/// The ways reading the renditions of a video can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetVideoRenditionsException implements ClientFailure {
  const GetVideoRenditionsException();

  @override
  FailureKind get kind => switch (this) {
    GetVideoRenditionsNoConnection() => FailureKind.noConnection,
    GetVideoRenditionsTimedOut() => FailureKind.timedOut,
    GetVideoRenditionsNotFound() => FailureKind.notFound,
    GetVideoRenditionsForbidden() => FailureKind.forbidden,
    GetVideoRenditionsRateLimited() => FailureKind.rateLimited,
    GetVideoRenditionsRejected() => FailureKind.rejected,
    GetVideoRenditionsServerError() => FailureKind.serverError,
    GetVideoRenditionsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetVideoRenditionsNoConnection extends GetVideoRenditionsException
    implements NoConnectionFailure {
  /// Creates a [GetVideoRenditionsNoConnection].
  const GetVideoRenditionsNoConnection();

  @override
  String toString() => 'GetVideoRenditionsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetVideoRenditionsTimedOut extends GetVideoRenditionsException
    implements TimedOutFailure {
  /// Creates a [GetVideoRenditionsTimedOut].
  const GetVideoRenditionsTimedOut();

  @override
  String toString() => 'GetVideoRenditionsTimedOut()';
}

/// No video with this id, or the current user cannot read it.
final class GetVideoRenditionsNotFound extends GetVideoRenditionsException
    implements NotFoundFailure {
  /// Creates a [GetVideoRenditionsNotFound].
  const GetVideoRenditionsNotFound();

  @override
  String toString() => 'GetVideoRenditionsNotFound()';
}

/// The current user is not allowed to do this.
final class GetVideoRenditionsForbidden extends GetVideoRenditionsException
    implements ForbiddenFailure {
  /// Creates a [GetVideoRenditionsForbidden].
  const GetVideoRenditionsForbidden();

  @override
  String toString() => 'GetVideoRenditionsForbidden()';
}

/// Too many requests: try again later.
final class GetVideoRenditionsRateLimited extends GetVideoRenditionsException
    implements RateLimitedFailure {
  /// Creates a [GetVideoRenditionsRateLimited].
  const GetVideoRenditionsRateLimited();

  @override
  String toString() => 'GetVideoRenditionsRateLimited()';
}

/// The server refused the request as invalid.
final class GetVideoRenditionsRejected extends GetVideoRenditionsException {
  /// Creates a [GetVideoRenditionsRejected].
  const GetVideoRenditionsRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'GetVideoRenditionsRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetVideoRenditionsServerError extends GetVideoRenditionsException
    implements ServerErrorFailure {
  /// Creates a [GetVideoRenditionsServerError].
  const GetVideoRenditionsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetVideoRenditionsServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetVideoRenditionsUnexpected extends GetVideoRenditionsException
    implements UnexpectedFailure {
  /// Creates a [GetVideoRenditionsUnexpected].
  const GetVideoRenditionsUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetVideoRenditionsUnexpected($error)';
}

/// The ways reading a rendition of a video can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetVideoRenditionException implements ClientFailure {
  const GetVideoRenditionException();

  @override
  FailureKind get kind => switch (this) {
    GetVideoRenditionNoConnection() => FailureKind.noConnection,
    GetVideoRenditionTimedOut() => FailureKind.timedOut,
    GetVideoRenditionNotFound() => FailureKind.notFound,
    GetVideoRenditionMalformedRendition() => FailureKind.malformed,
    GetVideoRenditionForbidden() => FailureKind.forbidden,
    GetVideoRenditionRateLimited() => FailureKind.rateLimited,
    GetVideoRenditionServerError() => FailureKind.serverError,
    GetVideoRenditionUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetVideoRenditionNoConnection extends GetVideoRenditionException
    implements NoConnectionFailure {
  /// Creates a [GetVideoRenditionNoConnection].
  const GetVideoRenditionNoConnection();

  @override
  String toString() => 'GetVideoRenditionNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetVideoRenditionTimedOut extends GetVideoRenditionException
    implements TimedOutFailure {
  /// Creates a [GetVideoRenditionTimedOut].
  const GetVideoRenditionTimedOut();

  @override
  String toString() => 'GetVideoRenditionTimedOut()';
}

/// No video or no rendition of it with this id, or the current user
/// cannot read the video.
final class GetVideoRenditionNotFound extends GetVideoRenditionException
    implements NotFoundFailure {
  /// Creates a [GetVideoRenditionNotFound].
  const GetVideoRenditionNotFound();

  @override
  String toString() => 'GetVideoRenditionNotFound()';
}

/// The server answered, but the rendition could not be read.
final class GetVideoRenditionMalformedRendition
    extends GetVideoRenditionException
    implements MalformedFailure {
  /// Creates a [GetVideoRenditionMalformedRendition].
  const GetVideoRenditionMalformedRendition(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetVideoRenditionMalformedRendition($failure)';
}

/// The current user is not allowed to do this.
final class GetVideoRenditionForbidden extends GetVideoRenditionException
    implements ForbiddenFailure {
  /// Creates a [GetVideoRenditionForbidden].
  const GetVideoRenditionForbidden();

  @override
  String toString() => 'GetVideoRenditionForbidden()';
}

/// Too many requests: try again later.
final class GetVideoRenditionRateLimited extends GetVideoRenditionException
    implements RateLimitedFailure {
  /// Creates a [GetVideoRenditionRateLimited].
  const GetVideoRenditionRateLimited();

  @override
  String toString() => 'GetVideoRenditionRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetVideoRenditionServerError extends GetVideoRenditionException
    implements ServerErrorFailure {
  /// Creates a [GetVideoRenditionServerError].
  const GetVideoRenditionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetVideoRenditionServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetVideoRenditionUnexpected extends GetVideoRenditionException
    implements UnexpectedFailure {
  /// Creates a [GetVideoRenditionUnexpected].
  const GetVideoRenditionUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetVideoRenditionUnexpected($error)';
}

/// The ways deleting a rendition of a video can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class DeleteVideoRenditionException implements ClientFailure {
  const DeleteVideoRenditionException();

  @override
  FailureKind get kind => switch (this) {
    DeleteVideoRenditionNoConnection() => FailureKind.noConnection,
    DeleteVideoRenditionTimedOut() => FailureKind.timedOut,
    DeleteVideoRenditionNotFound() => FailureKind.notFound,
    DeleteVideoRenditionInProgress() => FailureKind.conflict,
    DeleteVideoRenditionForbidden() => FailureKind.forbidden,
    DeleteVideoRenditionRateLimited() => FailureKind.rateLimited,
    DeleteVideoRenditionServerError() => FailureKind.serverError,
    DeleteVideoRenditionUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteVideoRenditionNoConnection
    extends DeleteVideoRenditionException
    implements NoConnectionFailure {
  /// Creates a [DeleteVideoRenditionNoConnection].
  const DeleteVideoRenditionNoConnection();

  @override
  String toString() => 'DeleteVideoRenditionNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class DeleteVideoRenditionTimedOut extends DeleteVideoRenditionException
    implements TimedOutFailure {
  /// Creates a [DeleteVideoRenditionTimedOut].
  const DeleteVideoRenditionTimedOut();

  @override
  String toString() => 'DeleteVideoRenditionTimedOut()';
}

/// No video or no rendition of it with this id, or the current user
/// cannot read the video.
final class DeleteVideoRenditionNotFound extends DeleteVideoRenditionException
    implements NotFoundFailure {
  /// Creates a [DeleteVideoRenditionNotFound].
  const DeleteVideoRenditionNotFound();

  @override
  String toString() => 'DeleteVideoRenditionNotFound()';
}

/// The rendition is still being made. Try again when it is done.
final class DeleteVideoRenditionInProgress
    extends DeleteVideoRenditionException {
  /// Creates a [DeleteVideoRenditionInProgress].
  const DeleteVideoRenditionInProgress();

  @override
  String toString() => 'DeleteVideoRenditionInProgress()';
}

/// The current user is not allowed to do this.
final class DeleteVideoRenditionForbidden extends DeleteVideoRenditionException
    implements ForbiddenFailure {
  /// Creates a [DeleteVideoRenditionForbidden].
  const DeleteVideoRenditionForbidden();

  @override
  String toString() => 'DeleteVideoRenditionForbidden()';
}

/// Too many requests: try again later.
final class DeleteVideoRenditionRateLimited
    extends DeleteVideoRenditionException
    implements RateLimitedFailure {
  /// Creates a [DeleteVideoRenditionRateLimited].
  const DeleteVideoRenditionRateLimited();

  @override
  String toString() => 'DeleteVideoRenditionRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class DeleteVideoRenditionServerError
    extends DeleteVideoRenditionException
    implements ServerErrorFailure {
  /// Creates a [DeleteVideoRenditionServerError].
  const DeleteVideoRenditionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'DeleteVideoRenditionServerError(statusCode: $statusCode)';
}

/// Anything else.
final class DeleteVideoRenditionUnexpected extends DeleteVideoRenditionException
    implements UnexpectedFailure {
  /// Creates a [DeleteVideoRenditionUnexpected].
  const DeleteVideoRenditionUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteVideoRenditionUnexpected($error)';
}

/// The ways ordering a rendition of a video, with a key can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class CreateVideoRenditionException implements ClientFailure {
  const CreateVideoRenditionException();

  @override
  FailureKind get kind => switch (this) {
    CreateVideoRenditionNoConnection() => FailureKind.noConnection,
    CreateVideoRenditionTimedOut() => FailureKind.timedOut,
    CreateVideoRenditionVideoNotFound() => FailureKind.notFound,
    CreateVideoRenditionProfileNotFound() => FailureKind.notFound,
    CreateVideoRenditionAlreadyExists() => FailureKind.alreadyExists,
    CreateVideoRenditionUnsupported() => FailureKind.unavailable,
    CreateVideoRenditionMalformedRendition() => FailureKind.malformed,
    CreateVideoRenditionForbidden() => FailureKind.forbidden,
    CreateVideoRenditionRateLimited() => FailureKind.rateLimited,
    CreateVideoRenditionRejected() => FailureKind.rejected,
    CreateVideoRenditionServerError() => FailureKind.serverError,
    CreateVideoRenditionUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class CreateVideoRenditionNoConnection
    extends CreateVideoRenditionException
    implements NoConnectionFailure {
  /// Creates a [CreateVideoRenditionNoConnection].
  const CreateVideoRenditionNoConnection();

  @override
  String toString() => 'CreateVideoRenditionNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class CreateVideoRenditionTimedOut extends CreateVideoRenditionException
    implements TimedOutFailure {
  /// Creates a [CreateVideoRenditionTimedOut].
  const CreateVideoRenditionTimedOut();

  @override
  String toString() => 'CreateVideoRenditionTimedOut()';
}

/// No video with this id.
final class CreateVideoRenditionVideoNotFound
    extends CreateVideoRenditionException
    implements NotFoundFailure {
  /// Creates a [CreateVideoRenditionVideoNotFound].
  const CreateVideoRenditionVideoNotFound();

  @override
  String toString() => 'CreateVideoRenditionVideoNotFound()';
}

/// No video profile with this id in the project.
final class CreateVideoRenditionProfileNotFound
    extends CreateVideoRenditionException
    implements NotFoundFailure {
  /// Creates a [CreateVideoRenditionProfileNotFound].
  const CreateVideoRenditionProfileNotFound();

  @override
  String toString() => 'CreateVideoRenditionProfileNotFound()';
}

/// The video already has a rendition of this profile in this output.
final class CreateVideoRenditionAlreadyExists
    extends CreateVideoRenditionException
    implements AlreadyExistsFailure {
  /// Creates a [CreateVideoRenditionAlreadyExists].
  const CreateVideoRenditionAlreadyExists();

  @override
  String toString() => 'CreateVideoRenditionAlreadyExists()';
}

/// The codec of the profile is turned off on the server, or it cannot be
/// packed into this output.
final class CreateVideoRenditionUnsupported
    extends CreateVideoRenditionException {
  /// Creates a [CreateVideoRenditionUnsupported].
  const CreateVideoRenditionUnsupported();

  @override
  String toString() => 'CreateVideoRenditionUnsupported()';
}

/// The server answered, but the rendition could not be read.
final class CreateVideoRenditionMalformedRendition
    extends CreateVideoRenditionException
    implements MalformedFailure {
  /// Creates a [CreateVideoRenditionMalformedRendition].
  const CreateVideoRenditionMalformedRendition(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'CreateVideoRenditionMalformedRendition($failure)';
}

/// The current user is not allowed to do this.
final class CreateVideoRenditionForbidden extends CreateVideoRenditionException
    implements ForbiddenFailure {
  /// Creates a [CreateVideoRenditionForbidden].
  const CreateVideoRenditionForbidden();

  @override
  String toString() => 'CreateVideoRenditionForbidden()';
}

/// Too many requests: try again later.
final class CreateVideoRenditionRateLimited
    extends CreateVideoRenditionException
    implements RateLimitedFailure {
  /// Creates a [CreateVideoRenditionRateLimited].
  const CreateVideoRenditionRateLimited();

  @override
  String toString() => 'CreateVideoRenditionRateLimited()';
}

/// The server refused the request as invalid.
final class CreateVideoRenditionRejected extends CreateVideoRenditionException {
  /// Creates a [CreateVideoRenditionRejected].
  const CreateVideoRenditionRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'CreateVideoRenditionRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class CreateVideoRenditionServerError
    extends CreateVideoRenditionException
    implements ServerErrorFailure {
  /// Creates a [CreateVideoRenditionServerError].
  const CreateVideoRenditionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'CreateVideoRenditionServerError(statusCode: $statusCode)';
}

/// Anything else.
final class CreateVideoRenditionUnexpected extends CreateVideoRenditionException
    implements UnexpectedFailure {
  /// Creates a [CreateVideoRenditionUnexpected].
  const CreateVideoRenditionUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'CreateVideoRenditionUnexpected($error)';
}

/// The ways adding a caption track to a video can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class CreateVideoCaptionException implements ClientFailure {
  const CreateVideoCaptionException();

  @override
  FailureKind get kind => switch (this) {
    CreateVideoCaptionNoConnection() => FailureKind.noConnection,
    CreateVideoCaptionTimedOut() => FailureKind.timedOut,
    CreateVideoCaptionVideoNotFound() => FailureKind.notFound,
    CreateVideoCaptionSourceNotFound() => FailureKind.notFound,
    CreateVideoCaptionNotACaption() => FailureKind.rejected,
    CreateVideoCaptionMalformedCaption() => FailureKind.malformed,
    CreateVideoCaptionForbidden() => FailureKind.forbidden,
    CreateVideoCaptionRateLimited() => FailureKind.rateLimited,
    CreateVideoCaptionRejected() => FailureKind.rejected,
    CreateVideoCaptionServerError() => FailureKind.serverError,
    CreateVideoCaptionUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class CreateVideoCaptionNoConnection extends CreateVideoCaptionException
    implements NoConnectionFailure {
  /// Creates a [CreateVideoCaptionNoConnection].
  const CreateVideoCaptionNoConnection();

  @override
  String toString() => 'CreateVideoCaptionNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class CreateVideoCaptionTimedOut extends CreateVideoCaptionException
    implements TimedOutFailure {
  /// Creates a [CreateVideoCaptionTimedOut].
  const CreateVideoCaptionTimedOut();

  @override
  String toString() => 'CreateVideoCaptionTimedOut()';
}

/// No video with this id, or the current user cannot read it.
final class CreateVideoCaptionVideoNotFound extends CreateVideoCaptionException
    implements NotFoundFailure {
  /// Creates a [CreateVideoCaptionVideoNotFound].
  const CreateVideoCaptionVideoNotFound();

  @override
  String toString() => 'CreateVideoCaptionVideoNotFound()';
}

/// The bucket or the file of the captions was not found, or the current
/// user cannot read it.
final class CreateVideoCaptionSourceNotFound extends CreateVideoCaptionException
    implements NotFoundFailure {
  /// Creates a [CreateVideoCaptionSourceNotFound].
  const CreateVideoCaptionSourceNotFound();

  @override
  String toString() => 'CreateVideoCaptionSourceNotFound()';
}

/// The file is not a WebVTT or SubRip file.
final class CreateVideoCaptionNotACaption extends CreateVideoCaptionException {
  /// Creates a [CreateVideoCaptionNotACaption].
  const CreateVideoCaptionNotACaption();

  @override
  String toString() => 'CreateVideoCaptionNotACaption()';
}

/// The server answered, but the caption track could not be read.
final class CreateVideoCaptionMalformedCaption
    extends CreateVideoCaptionException
    implements MalformedFailure {
  /// Creates a [CreateVideoCaptionMalformedCaption].
  const CreateVideoCaptionMalformedCaption(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'CreateVideoCaptionMalformedCaption($failure)';
}

/// The current user is not allowed to do this.
final class CreateVideoCaptionForbidden extends CreateVideoCaptionException
    implements ForbiddenFailure {
  /// Creates a [CreateVideoCaptionForbidden].
  const CreateVideoCaptionForbidden();

  @override
  String toString() => 'CreateVideoCaptionForbidden()';
}

/// Too many requests: try again later.
final class CreateVideoCaptionRateLimited extends CreateVideoCaptionException
    implements RateLimitedFailure {
  /// Creates a [CreateVideoCaptionRateLimited].
  const CreateVideoCaptionRateLimited();

  @override
  String toString() => 'CreateVideoCaptionRateLimited()';
}

/// The server refused the request as invalid: a language code it does
/// not know, or a name too long.
final class CreateVideoCaptionRejected extends CreateVideoCaptionException {
  /// Creates a [CreateVideoCaptionRejected].
  const CreateVideoCaptionRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'CreateVideoCaptionRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class CreateVideoCaptionServerError extends CreateVideoCaptionException
    implements ServerErrorFailure {
  /// Creates a [CreateVideoCaptionServerError].
  const CreateVideoCaptionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'CreateVideoCaptionServerError(statusCode: $statusCode)';
}

/// Anything else.
final class CreateVideoCaptionUnexpected extends CreateVideoCaptionException
    implements UnexpectedFailure {
  /// Creates a [CreateVideoCaptionUnexpected].
  const CreateVideoCaptionUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'CreateVideoCaptionUnexpected($error)';
}

/// The ways reading the caption tracks of a video can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetVideoCaptionsException implements ClientFailure {
  const GetVideoCaptionsException();

  @override
  FailureKind get kind => switch (this) {
    GetVideoCaptionsNoConnection() => FailureKind.noConnection,
    GetVideoCaptionsTimedOut() => FailureKind.timedOut,
    GetVideoCaptionsNotFound() => FailureKind.notFound,
    GetVideoCaptionsForbidden() => FailureKind.forbidden,
    GetVideoCaptionsRateLimited() => FailureKind.rateLimited,
    GetVideoCaptionsRejected() => FailureKind.rejected,
    GetVideoCaptionsServerError() => FailureKind.serverError,
    GetVideoCaptionsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetVideoCaptionsNoConnection extends GetVideoCaptionsException
    implements NoConnectionFailure {
  /// Creates a [GetVideoCaptionsNoConnection].
  const GetVideoCaptionsNoConnection();

  @override
  String toString() => 'GetVideoCaptionsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetVideoCaptionsTimedOut extends GetVideoCaptionsException
    implements TimedOutFailure {
  /// Creates a [GetVideoCaptionsTimedOut].
  const GetVideoCaptionsTimedOut();

  @override
  String toString() => 'GetVideoCaptionsTimedOut()';
}

/// No video with this id, or the current user cannot read it.
final class GetVideoCaptionsNotFound extends GetVideoCaptionsException
    implements NotFoundFailure {
  /// Creates a [GetVideoCaptionsNotFound].
  const GetVideoCaptionsNotFound();

  @override
  String toString() => 'GetVideoCaptionsNotFound()';
}

/// The current user is not allowed to do this.
final class GetVideoCaptionsForbidden extends GetVideoCaptionsException
    implements ForbiddenFailure {
  /// Creates a [GetVideoCaptionsForbidden].
  const GetVideoCaptionsForbidden();

  @override
  String toString() => 'GetVideoCaptionsForbidden()';
}

/// Too many requests: try again later.
final class GetVideoCaptionsRateLimited extends GetVideoCaptionsException
    implements RateLimitedFailure {
  /// Creates a [GetVideoCaptionsRateLimited].
  const GetVideoCaptionsRateLimited();

  @override
  String toString() => 'GetVideoCaptionsRateLimited()';
}

/// The server refused the request as invalid.
final class GetVideoCaptionsRejected extends GetVideoCaptionsException {
  /// Creates a [GetVideoCaptionsRejected].
  const GetVideoCaptionsRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'GetVideoCaptionsRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetVideoCaptionsServerError extends GetVideoCaptionsException
    implements ServerErrorFailure {
  /// Creates a [GetVideoCaptionsServerError].
  const GetVideoCaptionsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetVideoCaptionsServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetVideoCaptionsUnexpected extends GetVideoCaptionsException
    implements UnexpectedFailure {
  /// Creates a [GetVideoCaptionsUnexpected].
  const GetVideoCaptionsUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetVideoCaptionsUnexpected($error)';
}

/// The ways changing a caption track can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class UpdateVideoCaptionException implements ClientFailure {
  const UpdateVideoCaptionException();

  @override
  FailureKind get kind => switch (this) {
    UpdateVideoCaptionNoConnection() => FailureKind.noConnection,
    UpdateVideoCaptionTimedOut() => FailureKind.timedOut,
    UpdateVideoCaptionNotFound() => FailureKind.notFound,
    UpdateVideoCaptionSourceNotFound() => FailureKind.notFound,
    UpdateVideoCaptionNotACaption() => FailureKind.rejected,
    UpdateVideoCaptionNothingToUpdate() => FailureKind.rejected,
    UpdateVideoCaptionMalformedCaption() => FailureKind.malformed,
    UpdateVideoCaptionForbidden() => FailureKind.forbidden,
    UpdateVideoCaptionRateLimited() => FailureKind.rateLimited,
    UpdateVideoCaptionRejected() => FailureKind.rejected,
    UpdateVideoCaptionServerError() => FailureKind.serverError,
    UpdateVideoCaptionUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateVideoCaptionNoConnection extends UpdateVideoCaptionException
    implements NoConnectionFailure {
  /// Creates an [UpdateVideoCaptionNoConnection].
  const UpdateVideoCaptionNoConnection();

  @override
  String toString() => 'UpdateVideoCaptionNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class UpdateVideoCaptionTimedOut extends UpdateVideoCaptionException
    implements TimedOutFailure {
  /// Creates an [UpdateVideoCaptionTimedOut].
  const UpdateVideoCaptionTimedOut();

  @override
  String toString() => 'UpdateVideoCaptionTimedOut()';
}

/// No video or no caption track of it with this id, or the current user
/// cannot read the video.
final class UpdateVideoCaptionNotFound extends UpdateVideoCaptionException
    implements NotFoundFailure {
  /// Creates an [UpdateVideoCaptionNotFound].
  const UpdateVideoCaptionNotFound();

  @override
  String toString() => 'UpdateVideoCaptionNotFound()';
}

/// The bucket or the new file of the captions was not found, or the
/// current user cannot read it.
final class UpdateVideoCaptionSourceNotFound extends UpdateVideoCaptionException
    implements NotFoundFailure {
  /// Creates an [UpdateVideoCaptionSourceNotFound].
  const UpdateVideoCaptionSourceNotFound();

  @override
  String toString() => 'UpdateVideoCaptionSourceNotFound()';
}

/// The new file is not a WebVTT or SubRip file.
final class UpdateVideoCaptionNotACaption extends UpdateVideoCaptionException {
  /// Creates an [UpdateVideoCaptionNotACaption].
  const UpdateVideoCaptionNotACaption();

  @override
  String toString() => 'UpdateVideoCaptionNotACaption()';
}

/// Nothing to change was given: there is nothing to send.
final class UpdateVideoCaptionNothingToUpdate
    extends UpdateVideoCaptionException {
  /// Creates an [UpdateVideoCaptionNothingToUpdate].
  const UpdateVideoCaptionNothingToUpdate();

  @override
  String toString() => 'UpdateVideoCaptionNothingToUpdate()';
}

/// The server answered, but the caption track could not be read.
final class UpdateVideoCaptionMalformedCaption
    extends UpdateVideoCaptionException
    implements MalformedFailure {
  /// Creates an [UpdateVideoCaptionMalformedCaption].
  const UpdateVideoCaptionMalformedCaption(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateVideoCaptionMalformedCaption($failure)';
}

/// The current user is not allowed to do this.
final class UpdateVideoCaptionForbidden extends UpdateVideoCaptionException
    implements ForbiddenFailure {
  /// Creates an [UpdateVideoCaptionForbidden].
  const UpdateVideoCaptionForbidden();

  @override
  String toString() => 'UpdateVideoCaptionForbidden()';
}

/// Too many requests: try again later.
final class UpdateVideoCaptionRateLimited extends UpdateVideoCaptionException
    implements RateLimitedFailure {
  /// Creates an [UpdateVideoCaptionRateLimited].
  const UpdateVideoCaptionRateLimited();

  @override
  String toString() => 'UpdateVideoCaptionRateLimited()';
}

/// The server refused the request as invalid.
final class UpdateVideoCaptionRejected extends UpdateVideoCaptionException {
  /// Creates an [UpdateVideoCaptionRejected].
  const UpdateVideoCaptionRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'UpdateVideoCaptionRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class UpdateVideoCaptionServerError extends UpdateVideoCaptionException
    implements ServerErrorFailure {
  /// Creates an [UpdateVideoCaptionServerError].
  const UpdateVideoCaptionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdateVideoCaptionServerError(statusCode: $statusCode)';
}

/// Anything else.
final class UpdateVideoCaptionUnexpected extends UpdateVideoCaptionException
    implements UnexpectedFailure {
  /// Creates an [UpdateVideoCaptionUnexpected].
  const UpdateVideoCaptionUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateVideoCaptionUnexpected($error)';
}

/// The ways deleting a caption track can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class DeleteVideoCaptionException implements ClientFailure {
  const DeleteVideoCaptionException();

  @override
  FailureKind get kind => switch (this) {
    DeleteVideoCaptionNoConnection() => FailureKind.noConnection,
    DeleteVideoCaptionTimedOut() => FailureKind.timedOut,
    DeleteVideoCaptionNotFound() => FailureKind.notFound,
    DeleteVideoCaptionInProgress() => FailureKind.conflict,
    DeleteVideoCaptionForbidden() => FailureKind.forbidden,
    DeleteVideoCaptionRateLimited() => FailureKind.rateLimited,
    DeleteVideoCaptionServerError() => FailureKind.serverError,
    DeleteVideoCaptionUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteVideoCaptionNoConnection extends DeleteVideoCaptionException
    implements NoConnectionFailure {
  /// Creates a [DeleteVideoCaptionNoConnection].
  const DeleteVideoCaptionNoConnection();

  @override
  String toString() => 'DeleteVideoCaptionNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class DeleteVideoCaptionTimedOut extends DeleteVideoCaptionException
    implements TimedOutFailure {
  /// Creates a [DeleteVideoCaptionTimedOut].
  const DeleteVideoCaptionTimedOut();

  @override
  String toString() => 'DeleteVideoCaptionTimedOut()';
}

/// No video or no caption track of it with this id, or the current user
/// cannot read the video.
final class DeleteVideoCaptionNotFound extends DeleteVideoCaptionException
    implements NotFoundFailure {
  /// Creates a [DeleteVideoCaptionNotFound].
  const DeleteVideoCaptionNotFound();

  @override
  String toString() => 'DeleteVideoCaptionNotFound()';
}

/// The caption track is still being made. Try again when it is done.
final class DeleteVideoCaptionInProgress extends DeleteVideoCaptionException {
  /// Creates a [DeleteVideoCaptionInProgress].
  const DeleteVideoCaptionInProgress();

  @override
  String toString() => 'DeleteVideoCaptionInProgress()';
}

/// The current user is not allowed to do this.
final class DeleteVideoCaptionForbidden extends DeleteVideoCaptionException
    implements ForbiddenFailure {
  /// Creates a [DeleteVideoCaptionForbidden].
  const DeleteVideoCaptionForbidden();

  @override
  String toString() => 'DeleteVideoCaptionForbidden()';
}

/// Too many requests: try again later.
final class DeleteVideoCaptionRateLimited extends DeleteVideoCaptionException
    implements RateLimitedFailure {
  /// Creates a [DeleteVideoCaptionRateLimited].
  const DeleteVideoCaptionRateLimited();

  @override
  String toString() => 'DeleteVideoCaptionRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class DeleteVideoCaptionServerError extends DeleteVideoCaptionException
    implements ServerErrorFailure {
  /// Creates a [DeleteVideoCaptionServerError].
  const DeleteVideoCaptionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteVideoCaptionServerError(statusCode: $statusCode)';
}

/// Anything else.
final class DeleteVideoCaptionUnexpected extends DeleteVideoCaptionException
    implements UnexpectedFailure {
  /// Creates a [DeleteVideoCaptionUnexpected].
  const DeleteVideoCaptionUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteVideoCaptionUnexpected($error)';
}

/// The ways reading a manifest, a thumbnail or the timeline of a video can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class ReadVideoException implements ClientFailure {
  const ReadVideoException();

  @override
  FailureKind get kind => switch (this) {
    ReadVideoNoConnection() => FailureKind.noConnection,
    ReadVideoTimedOut() => FailureKind.timedOut,
    ReadVideoNotFound() => FailureKind.notFound,
    ReadVideoForbidden() => FailureKind.forbidden,
    ReadVideoRateLimited() => FailureKind.rateLimited,
    ReadVideoRejected() => FailureKind.rejected,
    ReadVideoServerError() => FailureKind.serverError,
    ReadVideoUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ReadVideoNoConnection extends ReadVideoException
    implements NoConnectionFailure {
  /// Creates a [ReadVideoNoConnection].
  const ReadVideoNoConnection();

  @override
  String toString() => 'ReadVideoNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class ReadVideoTimedOut extends ReadVideoException
    implements TimedOutFailure {
  /// Creates a [ReadVideoTimedOut].
  const ReadVideoTimedOut();

  @override
  String toString() => 'ReadVideoTimedOut()';
}

/// Nothing to read: no video with this id, no rendition of it in this
/// output, no caption track, or no thumbnail or timeline yet.
final class ReadVideoNotFound extends ReadVideoException
    implements NotFoundFailure {
  /// Creates a [ReadVideoNotFound].
  const ReadVideoNotFound();

  @override
  String toString() => 'ReadVideoNotFound()';
}

/// The current user is not allowed to do this.
final class ReadVideoForbidden extends ReadVideoException
    implements ForbiddenFailure {
  /// Creates a [ReadVideoForbidden].
  const ReadVideoForbidden();

  @override
  String toString() => 'ReadVideoForbidden()';
}

/// Too many requests: try again later.
final class ReadVideoRateLimited extends ReadVideoException
    implements RateLimitedFailure {
  /// Creates a [ReadVideoRateLimited].
  const ReadVideoRateLimited();

  @override
  String toString() => 'ReadVideoRateLimited()';
}

/// The server refused the request as invalid: a size of a thumbnail out
/// of range, or a format it cannot make.
final class ReadVideoRejected extends ReadVideoException {
  /// Creates a [ReadVideoRejected].
  const ReadVideoRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'ReadVideoRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class ReadVideoServerError extends ReadVideoException
    implements ServerErrorFailure {
  /// Creates a [ReadVideoServerError].
  const ReadVideoServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ReadVideoServerError(statusCode: $statusCode)';
}

/// Anything else.
final class ReadVideoUnexpected extends ReadVideoException
    implements UnexpectedFailure {
  /// Creates a [ReadVideoUnexpected].
  const ReadVideoUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ReadVideoUnexpected($error)';
}
