import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';

/// The ways reading a message can fail.
sealed class GetProjectMessageException implements ClientFailure {
  const GetProjectMessageException();

  @override
  FailureKind get kind => switch (this) {
    GetProjectMessageNoConnection() => FailureKind.noConnection,
    GetProjectMessageTimedOut() => FailureKind.timedOut,
    GetProjectMessageNotFound() => FailureKind.notFound,
    GetProjectMessageMalformed() => FailureKind.malformed,
    GetProjectMessageForbidden() => FailureKind.forbidden,
    GetProjectMessageRateLimited() => FailureKind.rateLimited,
    GetProjectMessageServerError() => FailureKind.serverError,
    GetProjectMessageUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetProjectMessageNoConnection extends GetProjectMessageException
    implements NoConnectionFailure {
  /// Creates a [GetProjectMessageNoConnection].
  const GetProjectMessageNoConnection();

  @override
  String toString() => 'GetProjectMessageNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class GetProjectMessageTimedOut extends GetProjectMessageException
    implements TimedOutFailure {
  /// Creates a [GetProjectMessageTimedOut].
  const GetProjectMessageTimedOut();

  @override
  String toString() => 'GetProjectMessageTimedOut()';
}

/// There is no message with this id.
final class GetProjectMessageNotFound extends GetProjectMessageException
    implements NotFoundFailure {
  /// Creates a [GetProjectMessageNotFound].
  const GetProjectMessageNotFound();

  @override
  String toString() => 'GetProjectMessageNotFound()';
}

/// The server answered with something that could not be read.
final class GetProjectMessageMalformed extends GetProjectMessageException
    implements MalformedFailure {
  /// Creates a [GetProjectMessageMalformed].
  const GetProjectMessageMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetProjectMessageMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class GetProjectMessageForbidden extends GetProjectMessageException
    implements ForbiddenFailure {
  /// Creates a [GetProjectMessageForbidden].
  const GetProjectMessageForbidden();

  @override
  String toString() => 'GetProjectMessageForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class GetProjectMessageRateLimited extends GetProjectMessageException
    implements RateLimitedFailure {
  /// Creates a [GetProjectMessageRateLimited].
  const GetProjectMessageRateLimited();

  @override
  String toString() => 'GetProjectMessageRateLimited()';
}

/// The server failed with a status of 500 or more.
final class GetProjectMessageServerError extends GetProjectMessageException
    implements ServerErrorFailure {
  /// Creates a [GetProjectMessageServerError].
  const GetProjectMessageServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetProjectMessageServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class GetProjectMessageUnexpected extends GetProjectMessageException
    implements UnexpectedFailure {
  /// Creates a [GetProjectMessageUnexpected].
  const GetProjectMessageUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetProjectMessageUnexpected($error)';
}

/// What an error thrown by reading a message means.
GetProjectMessageException getProjectMessageExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetProjectMessageNoConnection(),
  AppwriteException(type: 'message_not_found') =>
    const GetProjectMessageNotFound(),
  AppwriteException(code: 401 || 403) => const GetProjectMessageForbidden(),
  AppwriteException(code: 429) => const GetProjectMessageRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    GetProjectMessageServerError(code),
  _ => GetProjectMessageUnexpected(error, stackTrace),
};

/// The ways reading a page of messages can fail.
sealed class ListProjectMessagesException implements ClientFailure {
  const ListProjectMessagesException();

  @override
  FailureKind get kind => switch (this) {
    ListProjectMessagesNoConnection() => FailureKind.noConnection,
    ListProjectMessagesTimedOut() => FailureKind.timedOut,
    ListProjectMessagesRejected() => FailureKind.rejected,
    ListProjectMessagesForbidden() => FailureKind.forbidden,
    ListProjectMessagesRateLimited() => FailureKind.rateLimited,
    ListProjectMessagesServerError() => FailureKind.serverError,
    ListProjectMessagesUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ListProjectMessagesNoConnection extends ListProjectMessagesException
    implements NoConnectionFailure {
  /// Creates a [ListProjectMessagesNoConnection].
  const ListProjectMessagesNoConnection();

  @override
  String toString() => 'ListProjectMessagesNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class ListProjectMessagesTimedOut extends ListProjectMessagesException
    implements TimedOutFailure {
  /// Creates a [ListProjectMessagesTimedOut].
  const ListProjectMessagesTimedOut();

  @override
  String toString() => 'ListProjectMessagesTimedOut()';
}

/// The server refused the request as invalid, such as a date in the past
/// or an unknown query.
final class ListProjectMessagesRejected extends ListProjectMessagesException {
  /// Creates a [ListProjectMessagesRejected].
  const ListProjectMessagesRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'ListProjectMessagesRejected($message)';
}

/// The API key has no scope for this.
final class ListProjectMessagesForbidden extends ListProjectMessagesException
    implements ForbiddenFailure {
  /// Creates a [ListProjectMessagesForbidden].
  const ListProjectMessagesForbidden();

  @override
  String toString() => 'ListProjectMessagesForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class ListProjectMessagesRateLimited extends ListProjectMessagesException
    implements RateLimitedFailure {
  /// Creates a [ListProjectMessagesRateLimited].
  const ListProjectMessagesRateLimited();

  @override
  String toString() => 'ListProjectMessagesRateLimited()';
}

/// The server failed with a status of 500 or more.
final class ListProjectMessagesServerError extends ListProjectMessagesException
    implements ServerErrorFailure {
  /// Creates a [ListProjectMessagesServerError].
  const ListProjectMessagesServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'ListProjectMessagesServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class ListProjectMessagesUnexpected extends ListProjectMessagesException
    implements UnexpectedFailure {
  /// Creates a [ListProjectMessagesUnexpected].
  const ListProjectMessagesUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ListProjectMessagesUnexpected($error)';
}

/// What an error thrown by reading a page of messages means.
ListProjectMessagesException listProjectMessagesExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const ListProjectMessagesNoConnection(),
  AppwriteException(code: 401 || 403) => const ListProjectMessagesForbidden(),
  AppwriteException(code: 429) => const ListProjectMessagesRateLimited(),
  AppwriteException(code: 400, :final message) => ListProjectMessagesRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    ListProjectMessagesServerError(code),
  _ => ListProjectMessagesUnexpected(error, stackTrace),
};

/// The ways making a message can fail.
sealed class SendProjectMessageException implements ClientFailure {
  const SendProjectMessageException();

  @override
  FailureKind get kind => switch (this) {
    SendProjectMessageNoConnection() => FailureKind.noConnection,
    SendProjectMessageTimedOut() => FailureKind.timedOut,
    SendProjectMessageNotFound() => FailureKind.notFound,
    SendProjectMessageAlreadyExists() => FailureKind.alreadyExists,
    SendProjectMessageRejected() => FailureKind.rejected,
    SendProjectMessageMalformed() => FailureKind.malformed,
    SendProjectMessageForbidden() => FailureKind.forbidden,
    SendProjectMessageRateLimited() => FailureKind.rateLimited,
    SendProjectMessageServerError() => FailureKind.serverError,
    SendProjectMessageUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class SendProjectMessageNoConnection extends SendProjectMessageException
    implements NoConnectionFailure {
  /// Creates a [SendProjectMessageNoConnection].
  const SendProjectMessageNoConnection();

  @override
  String toString() => 'SendProjectMessageNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class SendProjectMessageTimedOut extends SendProjectMessageException
    implements TimedOutFailure {
  /// Creates a [SendProjectMessageTimedOut].
  const SendProjectMessageTimedOut();

  @override
  String toString() => 'SendProjectMessageTimedOut()';
}

/// A user, a target or a topic the message goes to is not there.
final class SendProjectMessageNotFound extends SendProjectMessageException
    implements NotFoundFailure {
  /// Creates a [SendProjectMessageNotFound].
  const SendProjectMessageNotFound();

  @override
  String toString() => 'SendProjectMessageNotFound()';
}

/// A message with this id already exists.
final class SendProjectMessageAlreadyExists extends SendProjectMessageException
    implements AlreadyExistsFailure {
  /// Creates a [SendProjectMessageAlreadyExists].
  const SendProjectMessageAlreadyExists();

  @override
  String toString() => 'SendProjectMessageAlreadyExists()';
}

/// The server refused the request as invalid, such as a date in the past
/// or an unknown query.
final class SendProjectMessageRejected extends SendProjectMessageException {
  /// Creates a [SendProjectMessageRejected].
  const SendProjectMessageRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'SendProjectMessageRejected($message)';
}

/// The server answered with something that could not be read.
final class SendProjectMessageMalformed extends SendProjectMessageException
    implements MalformedFailure {
  /// Creates a [SendProjectMessageMalformed].
  const SendProjectMessageMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'SendProjectMessageMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class SendProjectMessageForbidden extends SendProjectMessageException
    implements ForbiddenFailure {
  /// Creates a [SendProjectMessageForbidden].
  const SendProjectMessageForbidden();

  @override
  String toString() => 'SendProjectMessageForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class SendProjectMessageRateLimited extends SendProjectMessageException
    implements RateLimitedFailure {
  /// Creates a [SendProjectMessageRateLimited].
  const SendProjectMessageRateLimited();

  @override
  String toString() => 'SendProjectMessageRateLimited()';
}

/// The server failed with a status of 500 or more.
final class SendProjectMessageServerError extends SendProjectMessageException
    implements ServerErrorFailure {
  /// Creates a [SendProjectMessageServerError].
  const SendProjectMessageServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'SendProjectMessageServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class SendProjectMessageUnexpected extends SendProjectMessageException
    implements UnexpectedFailure {
  /// Creates a [SendProjectMessageUnexpected].
  const SendProjectMessageUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'SendProjectMessageUnexpected($error)';
}

/// What an error thrown by making a message means.
SendProjectMessageException sendProjectMessageExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const SendProjectMessageNoConnection(),
  AppwriteException(
    type: 'user_not_found' || 'user_target_not_found' || 'topic_not_found',
  ) =>
    const SendProjectMessageNotFound(),
  AppwriteException(type: 'message_already_exists') =>
    const SendProjectMessageAlreadyExists(),
  AppwriteException(code: 401 || 403) => const SendProjectMessageForbidden(),
  AppwriteException(code: 429) => const SendProjectMessageRateLimited(),
  AppwriteException(code: 400, :final message) => SendProjectMessageRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    SendProjectMessageServerError(code),
  _ => SendProjectMessageUnexpected(error, stackTrace),
};

/// The ways changing a message can fail.
sealed class UpdateProjectMessageException implements ClientFailure {
  const UpdateProjectMessageException();

  @override
  FailureKind get kind => switch (this) {
    UpdateProjectMessageNoConnection() => FailureKind.noConnection,
    UpdateProjectMessageTimedOut() => FailureKind.timedOut,
    UpdateProjectMessageNotFound() => FailureKind.notFound,
    UpdateProjectMessageRejected() => FailureKind.rejected,
    UpdateProjectMessageMalformed() => FailureKind.malformed,
    UpdateProjectMessageForbidden() => FailureKind.forbidden,
    UpdateProjectMessageRateLimited() => FailureKind.rateLimited,
    UpdateProjectMessageServerError() => FailureKind.serverError,
    UpdateProjectMessageUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateProjectMessageNoConnection
    extends UpdateProjectMessageException
    implements NoConnectionFailure {
  /// Creates an [UpdateProjectMessageNoConnection].
  const UpdateProjectMessageNoConnection();

  @override
  String toString() => 'UpdateProjectMessageNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class UpdateProjectMessageTimedOut extends UpdateProjectMessageException
    implements TimedOutFailure {
  /// Creates an [UpdateProjectMessageTimedOut].
  const UpdateProjectMessageTimedOut();

  @override
  String toString() => 'UpdateProjectMessageTimedOut()';
}

/// There is no message of this kind with this id: changing an SMS as an email does not find it.
final class UpdateProjectMessageNotFound extends UpdateProjectMessageException
    implements NotFoundFailure {
  /// Creates an [UpdateProjectMessageNotFound].
  const UpdateProjectMessageNotFound();

  @override
  String toString() => 'UpdateProjectMessageNotFound()';
}

/// The server refused the request as invalid, such as a date in the past
/// or an unknown query.
final class UpdateProjectMessageRejected extends UpdateProjectMessageException {
  /// Creates an [UpdateProjectMessageRejected].
  const UpdateProjectMessageRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'UpdateProjectMessageRejected($message)';
}

/// The server answered with something that could not be read.
final class UpdateProjectMessageMalformed extends UpdateProjectMessageException
    implements MalformedFailure {
  /// Creates an [UpdateProjectMessageMalformed].
  const UpdateProjectMessageMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() =>
      'UpdateProjectMessageMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class UpdateProjectMessageForbidden extends UpdateProjectMessageException
    implements ForbiddenFailure {
  /// Creates an [UpdateProjectMessageForbidden].
  const UpdateProjectMessageForbidden();

  @override
  String toString() => 'UpdateProjectMessageForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class UpdateProjectMessageRateLimited
    extends UpdateProjectMessageException
    implements RateLimitedFailure {
  /// Creates an [UpdateProjectMessageRateLimited].
  const UpdateProjectMessageRateLimited();

  @override
  String toString() => 'UpdateProjectMessageRateLimited()';
}

/// The server failed with a status of 500 or more.
final class UpdateProjectMessageServerError
    extends UpdateProjectMessageException
    implements ServerErrorFailure {
  /// Creates an [UpdateProjectMessageServerError].
  const UpdateProjectMessageServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'UpdateProjectMessageServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class UpdateProjectMessageUnexpected extends UpdateProjectMessageException
    implements UnexpectedFailure {
  /// Creates an [UpdateProjectMessageUnexpected].
  const UpdateProjectMessageUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateProjectMessageUnexpected($error)';
}

/// What an error thrown by changing a message means.
UpdateProjectMessageException updateProjectMessageExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const UpdateProjectMessageNoConnection(),
  AppwriteException(type: 'message_not_found') =>
    const UpdateProjectMessageNotFound(),
  AppwriteException(code: 401 || 403) => const UpdateProjectMessageForbidden(),
  AppwriteException(code: 429) => const UpdateProjectMessageRateLimited(),
  AppwriteException(code: 400, :final message) => UpdateProjectMessageRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    UpdateProjectMessageServerError(code),
  _ => UpdateProjectMessageUnexpected(error, stackTrace),
};

/// The ways deleting a message can fail.
sealed class DeleteProjectMessageException implements ClientFailure {
  const DeleteProjectMessageException();

  @override
  FailureKind get kind => switch (this) {
    DeleteProjectMessageNoConnection() => FailureKind.noConnection,
    DeleteProjectMessageTimedOut() => FailureKind.timedOut,
    DeleteProjectMessageNotFound() => FailureKind.notFound,
    DeleteProjectMessageScheduled() => FailureKind.conflict,
    DeleteProjectMessageForbidden() => FailureKind.forbidden,
    DeleteProjectMessageRateLimited() => FailureKind.rateLimited,
    DeleteProjectMessageServerError() => FailureKind.serverError,
    DeleteProjectMessageUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteProjectMessageNoConnection
    extends DeleteProjectMessageException
    implements NoConnectionFailure {
  /// Creates a [DeleteProjectMessageNoConnection].
  const DeleteProjectMessageNoConnection();

  @override
  String toString() => 'DeleteProjectMessageNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class DeleteProjectMessageTimedOut extends DeleteProjectMessageException
    implements TimedOutFailure {
  /// Creates a [DeleteProjectMessageTimedOut].
  const DeleteProjectMessageTimedOut();

  @override
  String toString() => 'DeleteProjectMessageTimedOut()';
}

/// There is no message with this id.
final class DeleteProjectMessageNotFound extends DeleteProjectMessageException
    implements NotFoundFailure {
  /// Creates a [DeleteProjectMessageNotFound].
  const DeleteProjectMessageNotFound();

  @override
  String toString() => 'DeleteProjectMessageNotFound()';
}

/// The time of the scheduled message has come: it is going out, and the
/// server no longer deletes it. On Appwrite 2.7, which read the time of a
/// scheduled message back empty, every scheduled message was refused so:
/// make it a draft first with the `update` of its kind and
/// `MessageDelivery.draft()`.
final class DeleteProjectMessageScheduled
    extends DeleteProjectMessageException {
  /// Creates a [DeleteProjectMessageScheduled].
  const DeleteProjectMessageScheduled();

  @override
  String toString() => 'DeleteProjectMessageScheduled()';
}

/// The API key has no scope for this.
final class DeleteProjectMessageForbidden extends DeleteProjectMessageException
    implements ForbiddenFailure {
  /// Creates a [DeleteProjectMessageForbidden].
  const DeleteProjectMessageForbidden();

  @override
  String toString() => 'DeleteProjectMessageForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class DeleteProjectMessageRateLimited
    extends DeleteProjectMessageException
    implements RateLimitedFailure {
  /// Creates a [DeleteProjectMessageRateLimited].
  const DeleteProjectMessageRateLimited();

  @override
  String toString() => 'DeleteProjectMessageRateLimited()';
}

/// The server failed with a status of 500 or more.
final class DeleteProjectMessageServerError
    extends DeleteProjectMessageException
    implements ServerErrorFailure {
  /// Creates a [DeleteProjectMessageServerError].
  const DeleteProjectMessageServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'DeleteProjectMessageServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class DeleteProjectMessageUnexpected extends DeleteProjectMessageException
    implements UnexpectedFailure {
  /// Creates a [DeleteProjectMessageUnexpected].
  const DeleteProjectMessageUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteProjectMessageUnexpected($error)';
}

/// What an error thrown by deleting a message means.
DeleteProjectMessageException deleteProjectMessageExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteProjectMessageNoConnection(),
  AppwriteException(type: 'message_not_found') =>
    const DeleteProjectMessageNotFound(),
  AppwriteException(type: 'message_already_scheduled') =>
    const DeleteProjectMessageScheduled(),
  AppwriteException(code: 401 || 403) => const DeleteProjectMessageForbidden(),
  AppwriteException(code: 429) => const DeleteProjectMessageRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    DeleteProjectMessageServerError(code),
  _ => DeleteProjectMessageUnexpected(error, stackTrace),
};

/// The ways reading a topic or one of its subscribers can fail.
sealed class GetProjectTopicException implements ClientFailure {
  const GetProjectTopicException();

  @override
  FailureKind get kind => switch (this) {
    GetProjectTopicNoConnection() => FailureKind.noConnection,
    GetProjectTopicTimedOut() => FailureKind.timedOut,
    GetProjectTopicNotFound() => FailureKind.notFound,
    GetProjectTopicMalformed() => FailureKind.malformed,
    GetProjectTopicForbidden() => FailureKind.forbidden,
    GetProjectTopicRateLimited() => FailureKind.rateLimited,
    GetProjectTopicServerError() => FailureKind.serverError,
    GetProjectTopicUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetProjectTopicNoConnection extends GetProjectTopicException
    implements NoConnectionFailure {
  /// Creates a [GetProjectTopicNoConnection].
  const GetProjectTopicNoConnection();

  @override
  String toString() => 'GetProjectTopicNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class GetProjectTopicTimedOut extends GetProjectTopicException
    implements TimedOutFailure {
  /// Creates a [GetProjectTopicTimedOut].
  const GetProjectTopicTimedOut();

  @override
  String toString() => 'GetProjectTopicTimedOut()';
}

/// There is no topic with this id, or no subscriber with this id on it.
final class GetProjectTopicNotFound extends GetProjectTopicException
    implements NotFoundFailure {
  /// Creates a [GetProjectTopicNotFound].
  const GetProjectTopicNotFound();

  @override
  String toString() => 'GetProjectTopicNotFound()';
}

/// The server answered with something that could not be read.
final class GetProjectTopicMalformed extends GetProjectTopicException
    implements MalformedFailure {
  /// Creates a [GetProjectTopicMalformed].
  const GetProjectTopicMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetProjectTopicMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class GetProjectTopicForbidden extends GetProjectTopicException
    implements ForbiddenFailure {
  /// Creates a [GetProjectTopicForbidden].
  const GetProjectTopicForbidden();

  @override
  String toString() => 'GetProjectTopicForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class GetProjectTopicRateLimited extends GetProjectTopicException
    implements RateLimitedFailure {
  /// Creates a [GetProjectTopicRateLimited].
  const GetProjectTopicRateLimited();

  @override
  String toString() => 'GetProjectTopicRateLimited()';
}

/// The server failed with a status of 500 or more.
final class GetProjectTopicServerError extends GetProjectTopicException
    implements ServerErrorFailure {
  /// Creates a [GetProjectTopicServerError].
  const GetProjectTopicServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetProjectTopicServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class GetProjectTopicUnexpected extends GetProjectTopicException
    implements UnexpectedFailure {
  /// Creates a [GetProjectTopicUnexpected].
  const GetProjectTopicUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetProjectTopicUnexpected($error)';
}

/// What an error thrown by reading a topic or one of its subscribers means.
GetProjectTopicException getProjectTopicExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetProjectTopicNoConnection(),
  AppwriteException(type: 'topic_not_found' || 'subscriber_not_found') =>
    const GetProjectTopicNotFound(),
  AppwriteException(code: 401 || 403) => const GetProjectTopicForbidden(),
  AppwriteException(code: 429) => const GetProjectTopicRateLimited(),
  AppwriteException(serverErrorCode: final code?) => GetProjectTopicServerError(
    code,
  ),
  _ => GetProjectTopicUnexpected(error, stackTrace),
};

/// The ways reading a page of topics or of subscribers can fail.
sealed class ListProjectTopicsException implements ClientFailure {
  const ListProjectTopicsException();

  @override
  FailureKind get kind => switch (this) {
    ListProjectTopicsNoConnection() => FailureKind.noConnection,
    ListProjectTopicsTimedOut() => FailureKind.timedOut,
    ListProjectTopicsNotFound() => FailureKind.notFound,
    ListProjectTopicsRejected() => FailureKind.rejected,
    ListProjectTopicsForbidden() => FailureKind.forbidden,
    ListProjectTopicsRateLimited() => FailureKind.rateLimited,
    ListProjectTopicsServerError() => FailureKind.serverError,
    ListProjectTopicsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ListProjectTopicsNoConnection extends ListProjectTopicsException
    implements NoConnectionFailure {
  /// Creates a [ListProjectTopicsNoConnection].
  const ListProjectTopicsNoConnection();

  @override
  String toString() => 'ListProjectTopicsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class ListProjectTopicsTimedOut extends ListProjectTopicsException
    implements TimedOutFailure {
  /// Creates a [ListProjectTopicsTimedOut].
  const ListProjectTopicsTimedOut();

  @override
  String toString() => 'ListProjectTopicsTimedOut()';
}

/// There is no topic with this id.
final class ListProjectTopicsNotFound extends ListProjectTopicsException
    implements NotFoundFailure {
  /// Creates a [ListProjectTopicsNotFound].
  const ListProjectTopicsNotFound();

  @override
  String toString() => 'ListProjectTopicsNotFound()';
}

/// The server refused the request as invalid, such as a date in the past
/// or an unknown query.
final class ListProjectTopicsRejected extends ListProjectTopicsException {
  /// Creates a [ListProjectTopicsRejected].
  const ListProjectTopicsRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'ListProjectTopicsRejected($message)';
}

/// The API key has no scope for this.
final class ListProjectTopicsForbidden extends ListProjectTopicsException
    implements ForbiddenFailure {
  /// Creates a [ListProjectTopicsForbidden].
  const ListProjectTopicsForbidden();

  @override
  String toString() => 'ListProjectTopicsForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class ListProjectTopicsRateLimited extends ListProjectTopicsException
    implements RateLimitedFailure {
  /// Creates a [ListProjectTopicsRateLimited].
  const ListProjectTopicsRateLimited();

  @override
  String toString() => 'ListProjectTopicsRateLimited()';
}

/// The server failed with a status of 500 or more.
final class ListProjectTopicsServerError extends ListProjectTopicsException
    implements ServerErrorFailure {
  /// Creates a [ListProjectTopicsServerError].
  const ListProjectTopicsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ListProjectTopicsServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class ListProjectTopicsUnexpected extends ListProjectTopicsException
    implements UnexpectedFailure {
  /// Creates a [ListProjectTopicsUnexpected].
  const ListProjectTopicsUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ListProjectTopicsUnexpected($error)';
}

/// What an error thrown by reading a page of topics or of subscribers means.
ListProjectTopicsException listProjectTopicsExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const ListProjectTopicsNoConnection(),
  AppwriteException(type: 'topic_not_found') =>
    const ListProjectTopicsNotFound(),
  AppwriteException(code: 401 || 403) => const ListProjectTopicsForbidden(),
  AppwriteException(code: 429) => const ListProjectTopicsRateLimited(),
  AppwriteException(code: 400, :final message) => ListProjectTopicsRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    ListProjectTopicsServerError(code),
  _ => ListProjectTopicsUnexpected(error, stackTrace),
};

/// The ways making a topic can fail.
sealed class CreateProjectTopicException implements ClientFailure {
  const CreateProjectTopicException();

  @override
  FailureKind get kind => switch (this) {
    CreateProjectTopicNoConnection() => FailureKind.noConnection,
    CreateProjectTopicTimedOut() => FailureKind.timedOut,
    CreateProjectTopicAlreadyExists() => FailureKind.alreadyExists,
    CreateProjectTopicRejected() => FailureKind.rejected,
    CreateProjectTopicMalformed() => FailureKind.malformed,
    CreateProjectTopicForbidden() => FailureKind.forbidden,
    CreateProjectTopicRateLimited() => FailureKind.rateLimited,
    CreateProjectTopicServerError() => FailureKind.serverError,
    CreateProjectTopicUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class CreateProjectTopicNoConnection extends CreateProjectTopicException
    implements NoConnectionFailure {
  /// Creates a [CreateProjectTopicNoConnection].
  const CreateProjectTopicNoConnection();

  @override
  String toString() => 'CreateProjectTopicNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class CreateProjectTopicTimedOut extends CreateProjectTopicException
    implements TimedOutFailure {
  /// Creates a [CreateProjectTopicTimedOut].
  const CreateProjectTopicTimedOut();

  @override
  String toString() => 'CreateProjectTopicTimedOut()';
}

/// A topic with this id already exists.
final class CreateProjectTopicAlreadyExists extends CreateProjectTopicException
    implements AlreadyExistsFailure {
  /// Creates a [CreateProjectTopicAlreadyExists].
  const CreateProjectTopicAlreadyExists();

  @override
  String toString() => 'CreateProjectTopicAlreadyExists()';
}

/// The server refused the request as invalid, such as a date in the past
/// or an unknown query.
final class CreateProjectTopicRejected extends CreateProjectTopicException {
  /// Creates a [CreateProjectTopicRejected].
  const CreateProjectTopicRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'CreateProjectTopicRejected($message)';
}

/// The server answered with something that could not be read.
final class CreateProjectTopicMalformed extends CreateProjectTopicException
    implements MalformedFailure {
  /// Creates a [CreateProjectTopicMalformed].
  const CreateProjectTopicMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'CreateProjectTopicMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class CreateProjectTopicForbidden extends CreateProjectTopicException
    implements ForbiddenFailure {
  /// Creates a [CreateProjectTopicForbidden].
  const CreateProjectTopicForbidden();

  @override
  String toString() => 'CreateProjectTopicForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class CreateProjectTopicRateLimited extends CreateProjectTopicException
    implements RateLimitedFailure {
  /// Creates a [CreateProjectTopicRateLimited].
  const CreateProjectTopicRateLimited();

  @override
  String toString() => 'CreateProjectTopicRateLimited()';
}

/// The server failed with a status of 500 or more.
final class CreateProjectTopicServerError extends CreateProjectTopicException
    implements ServerErrorFailure {
  /// Creates a [CreateProjectTopicServerError].
  const CreateProjectTopicServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'CreateProjectTopicServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class CreateProjectTopicUnexpected extends CreateProjectTopicException
    implements UnexpectedFailure {
  /// Creates a [CreateProjectTopicUnexpected].
  const CreateProjectTopicUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'CreateProjectTopicUnexpected($error)';
}

/// What an error thrown by making a topic means.
CreateProjectTopicException createProjectTopicExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const CreateProjectTopicNoConnection(),
  AppwriteException(type: 'topic_already_exists') =>
    const CreateProjectTopicAlreadyExists(),
  AppwriteException(code: 401 || 403) => const CreateProjectTopicForbidden(),
  AppwriteException(code: 429) => const CreateProjectTopicRateLimited(),
  AppwriteException(code: 400, :final message) => CreateProjectTopicRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    CreateProjectTopicServerError(code),
  _ => CreateProjectTopicUnexpected(error, stackTrace),
};

/// The ways changing a topic or its subscribers can fail.
sealed class UpdateProjectTopicException implements ClientFailure {
  const UpdateProjectTopicException();

  @override
  FailureKind get kind => switch (this) {
    UpdateProjectTopicNoConnection() => FailureKind.noConnection,
    UpdateProjectTopicTimedOut() => FailureKind.timedOut,
    UpdateProjectTopicNotFound() => FailureKind.notFound,
    UpdateProjectTopicAlreadyExists() => FailureKind.alreadyExists,
    UpdateProjectTopicRejected() => FailureKind.rejected,
    UpdateProjectTopicMalformed() => FailureKind.malformed,
    UpdateProjectTopicForbidden() => FailureKind.forbidden,
    UpdateProjectTopicRateLimited() => FailureKind.rateLimited,
    UpdateProjectTopicServerError() => FailureKind.serverError,
    UpdateProjectTopicUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateProjectTopicNoConnection extends UpdateProjectTopicException
    implements NoConnectionFailure {
  /// Creates an [UpdateProjectTopicNoConnection].
  const UpdateProjectTopicNoConnection();

  @override
  String toString() => 'UpdateProjectTopicNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class UpdateProjectTopicTimedOut extends UpdateProjectTopicException
    implements TimedOutFailure {
  /// Creates an [UpdateProjectTopicTimedOut].
  const UpdateProjectTopicTimedOut();

  @override
  String toString() => 'UpdateProjectTopicTimedOut()';
}

/// There is no such topic, target or subscriber.
final class UpdateProjectTopicNotFound extends UpdateProjectTopicException
    implements NotFoundFailure {
  /// Creates an [UpdateProjectTopicNotFound].
  const UpdateProjectTopicNotFound();

  @override
  String toString() => 'UpdateProjectTopicNotFound()';
}

/// The target is already subscribed to the topic, or the subscriber id is taken.
final class UpdateProjectTopicAlreadyExists extends UpdateProjectTopicException
    implements AlreadyExistsFailure {
  /// Creates an [UpdateProjectTopicAlreadyExists].
  const UpdateProjectTopicAlreadyExists();

  @override
  String toString() => 'UpdateProjectTopicAlreadyExists()';
}

/// The server refused the request as invalid, such as a date in the past
/// or an unknown query.
final class UpdateProjectTopicRejected extends UpdateProjectTopicException {
  /// Creates an [UpdateProjectTopicRejected].
  const UpdateProjectTopicRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'UpdateProjectTopicRejected($message)';
}

/// The server answered with something that could not be read.
final class UpdateProjectTopicMalformed extends UpdateProjectTopicException
    implements MalformedFailure {
  /// Creates an [UpdateProjectTopicMalformed].
  const UpdateProjectTopicMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateProjectTopicMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class UpdateProjectTopicForbidden extends UpdateProjectTopicException
    implements ForbiddenFailure {
  /// Creates an [UpdateProjectTopicForbidden].
  const UpdateProjectTopicForbidden();

  @override
  String toString() => 'UpdateProjectTopicForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class UpdateProjectTopicRateLimited extends UpdateProjectTopicException
    implements RateLimitedFailure {
  /// Creates an [UpdateProjectTopicRateLimited].
  const UpdateProjectTopicRateLimited();

  @override
  String toString() => 'UpdateProjectTopicRateLimited()';
}

/// The server failed with a status of 500 or more.
final class UpdateProjectTopicServerError extends UpdateProjectTopicException
    implements ServerErrorFailure {
  /// Creates an [UpdateProjectTopicServerError].
  const UpdateProjectTopicServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdateProjectTopicServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class UpdateProjectTopicUnexpected extends UpdateProjectTopicException
    implements UnexpectedFailure {
  /// Creates an [UpdateProjectTopicUnexpected].
  const UpdateProjectTopicUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateProjectTopicUnexpected($error)';
}

/// What an error thrown by changing a topic or its subscribers means.
UpdateProjectTopicException updateProjectTopicExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const UpdateProjectTopicNoConnection(),
  AppwriteException(
    type: 'topic_not_found' ||
        'user_target_not_found' ||
        'subscriber_not_found',
  ) =>
    const UpdateProjectTopicNotFound(),
  AppwriteException(type: 'subscriber_already_exists') =>
    const UpdateProjectTopicAlreadyExists(),
  AppwriteException(code: 401 || 403) => const UpdateProjectTopicForbidden(),
  AppwriteException(code: 429) => const UpdateProjectTopicRateLimited(),
  AppwriteException(code: 400, :final message) => UpdateProjectTopicRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    UpdateProjectTopicServerError(code),
  _ => UpdateProjectTopicUnexpected(error, stackTrace),
};

/// The ways deleting a topic or one of its subscribers can fail.
sealed class DeleteProjectTopicException implements ClientFailure {
  const DeleteProjectTopicException();

  @override
  FailureKind get kind => switch (this) {
    DeleteProjectTopicNoConnection() => FailureKind.noConnection,
    DeleteProjectTopicTimedOut() => FailureKind.timedOut,
    DeleteProjectTopicNotFound() => FailureKind.notFound,
    DeleteProjectTopicForbidden() => FailureKind.forbidden,
    DeleteProjectTopicRateLimited() => FailureKind.rateLimited,
    DeleteProjectTopicServerError() => FailureKind.serverError,
    DeleteProjectTopicUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteProjectTopicNoConnection extends DeleteProjectTopicException
    implements NoConnectionFailure {
  /// Creates a [DeleteProjectTopicNoConnection].
  const DeleteProjectTopicNoConnection();

  @override
  String toString() => 'DeleteProjectTopicNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class DeleteProjectTopicTimedOut extends DeleteProjectTopicException
    implements TimedOutFailure {
  /// Creates a [DeleteProjectTopicTimedOut].
  const DeleteProjectTopicTimedOut();

  @override
  String toString() => 'DeleteProjectTopicTimedOut()';
}

/// There is no topic with this id, or no subscriber with this id on it.
final class DeleteProjectTopicNotFound extends DeleteProjectTopicException
    implements NotFoundFailure {
  /// Creates a [DeleteProjectTopicNotFound].
  const DeleteProjectTopicNotFound();

  @override
  String toString() => 'DeleteProjectTopicNotFound()';
}

/// The API key has no scope for this.
final class DeleteProjectTopicForbidden extends DeleteProjectTopicException
    implements ForbiddenFailure {
  /// Creates a [DeleteProjectTopicForbidden].
  const DeleteProjectTopicForbidden();

  @override
  String toString() => 'DeleteProjectTopicForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class DeleteProjectTopicRateLimited extends DeleteProjectTopicException
    implements RateLimitedFailure {
  /// Creates a [DeleteProjectTopicRateLimited].
  const DeleteProjectTopicRateLimited();

  @override
  String toString() => 'DeleteProjectTopicRateLimited()';
}

/// The server failed with a status of 500 or more.
final class DeleteProjectTopicServerError extends DeleteProjectTopicException
    implements ServerErrorFailure {
  /// Creates a [DeleteProjectTopicServerError].
  const DeleteProjectTopicServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteProjectTopicServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class DeleteProjectTopicUnexpected extends DeleteProjectTopicException
    implements UnexpectedFailure {
  /// Creates a [DeleteProjectTopicUnexpected].
  const DeleteProjectTopicUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteProjectTopicUnexpected($error)';
}

/// What an error thrown by deleting a topic or one of its subscribers means.
DeleteProjectTopicException deleteProjectTopicExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteProjectTopicNoConnection(),
  AppwriteException(type: 'topic_not_found' || 'subscriber_not_found') =>
    const DeleteProjectTopicNotFound(),
  AppwriteException(code: 401 || 403) => const DeleteProjectTopicForbidden(),
  AppwriteException(code: 429) => const DeleteProjectTopicRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    DeleteProjectTopicServerError(code),
  _ => DeleteProjectTopicUnexpected(error, stackTrace),
};
