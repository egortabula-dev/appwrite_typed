import 'dart:convert';

import 'package:appwrite_typed_core/src/failures.dart';
import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';

/// How long a call of a generated client of a function waits unless the
/// client is told otherwise.
///
/// The server gives a synchronous execution 30 seconds and then answers that
/// it did not finish. The limit of the client is longer, so that this answer
/// has the time to arrive.
const defaultExecutionTimeout = Duration(seconds: 40);

/// The id of one execution of a function.
extension type const ExecutionId(String value) implements Object {}

/// [path], percent-encoded already, with the parameters of [query].
///
/// Everything but letters, digits and `-_.!~*'()` is encoded, a space as
/// `%20`, which every function reads alike.
String pathWithQuery(String path, Map<String, String> query) => query.isEmpty
    ? path
    : '$path?${[for (final MapEntry(:key, :value) in query.entries) '${Uri.encodeComponent(key)}=${Uri.encodeComponent(value)}'].join('&')}';

/// Where an execution of a function is.
enum ExecutionState {
  /// In the queue, not started yet.
  waiting,

  /// Running.
  processing,

  /// The function answered. Its answer may still be a refusal: see the
  /// status code.
  completed,

  /// The function did not answer, as when it threw or ran out of its
  /// time, or it answered with a status of 500 or above: the status code
  /// tells which.
  failed,

  /// Waits for the time it was scheduled at.
  scheduled,
}

/// What a function answered to a synchronous execution.
final class FunctionResponse {
  /// Creates a [FunctionResponse].
  const FunctionResponse({
    required this.executionId,
    required this.statusCode,
    required this.body,
    this.finished = true,
    this.headers = const {},
  });

  /// The execution that gave the answer.
  final ExecutionId executionId;

  /// Whether the function answered at all. When it threw, or ran out of its
  /// time, it did not: the status code and the body are then the server's,
  /// not the function's.
  final bool finished;

  /// Whether this is the refusal `appwrite_functions_router` gives a path
  /// none of the routes of the function takes: a 404 whose body has
  /// `"type": "route_not_found"`. The deployed function does not have the
  /// route, which is not the refusal of a route that it has.
  bool get routeNotFound =>
      statusCode == 404 &&
      switch (Either.tryCatch(() => jsonDecode(body), (_, _) => null)) {
        Right(value: {'type': 'route_not_found'}) => true,
        _ => false,
      };

  /// The status code of the answer.
  final int statusCode;

  /// The body of the answer as it came.
  final String body;

  /// The headers of the answer that the server kept, by their names in
  /// lower case.
  final Map<String, String> headers;

  /// Where a redirect sends the caller: the `location` header read as a
  /// [Uri], or null when there is none or it does not read.
  Uri? get location => switch (headers['location']) {
    final value? => Uri.tryParse(value),
    null => null,
  };

  /// The body read as JSON by [read]. What does not read is a
  /// [MappingFailure] named by the execution.
  Either<MappingFailure, T> decode<T>(T Function(Object? json) read) =>
      Either.tryCatch(
        () => read(jsonDecode(body)),
        (error, stackTrace) => MappingFailure(
          itemId: executionId.value,
          error: error,
          stackTrace: stackTrace,
        ),
      );

  @override
  String toString() =>
      'FunctionResponse(executionId: ${executionId.value}, '
      'statusCode: $statusCode, finished: $finished)';
}

/// Why the server did not run a function: what an execution of any
/// function can meet before the function itself has a say.
///
/// A generated client turns it into the failure of its own operation.
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into it, and into the failures of reading executions.
sealed class ExecutionFailure implements ClientFailure {
  const ExecutionFailure();

  @override
  FailureKind get kind => switch (this) {
    ExecutionNoConnection() => FailureKind.noConnection,
    ExecutionTimedOut() => FailureKind.timedOut,
    ExecutionUnavailable() => FailureKind.unavailable,
    ExecutionForbidden() => FailureKind.forbidden,
    ExecutionRateLimited() => FailureKind.rateLimited,
    ExecutionRejected() => FailureKind.rejected,
    ExecutionServerError() => FailureKind.serverError,
    ExecutionUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached.
final class ExecutionNoConnection extends ExecutionFailure {
  /// Creates an [ExecutionNoConnection].
  const ExecutionNoConnection();
}

/// The function did not answer in the time the server gives a synchronous
/// execution. It may have done its work, or a part of it.
final class ExecutionTimedOut extends ExecutionFailure {
  /// Creates an [ExecutionTimedOut].
  const ExecutionTimedOut();
}

/// The function is not there to run: there is no such function, it is
/// turned off, or it has no build ready, as while it is being deployed.
final class ExecutionUnavailable extends ExecutionFailure {
  /// Creates an [ExecutionUnavailable].
  const ExecutionUnavailable();
}

/// The user may not run the function: the roles that may execute it do not
/// include the user, or a guest.
final class ExecutionForbidden extends ExecutionFailure {
  /// Creates an [ExecutionForbidden].
  const ExecutionForbidden();
}

/// Too many requests.
final class ExecutionRateLimited extends ExecutionFailure {
  /// Creates an [ExecutionRateLimited].
  const ExecutionRateLimited();
}

/// The server refused the request as malformed, before the function saw
/// it.
final class ExecutionRejected extends ExecutionFailure {
  /// Creates an [ExecutionRejected].
  const ExecutionRejected(this.message);

  /// The reason reported by the server.
  final Option<String> message;
}

/// The server answered that it failed.
final class ExecutionServerError extends ExecutionFailure {
  /// Creates an [ExecutionServerError].
  const ExecutionServerError(this.statusCode);

  /// The status code of the answer.
  final int statusCode;
}

/// Anything else.
final class ExecutionUnexpected extends ExecutionFailure {
  /// Creates an [ExecutionUnexpected].
  const ExecutionUnexpected(this.error, this.stackTrace);

  /// The original error object.
  final Object error;

  /// The stack trace of the error.
  final StackTrace stackTrace;
}

/// The ways reading an execution can fail.
sealed class GetExecutionException implements ClientFailure {
  const GetExecutionException();

  @override
  FailureKind get kind => switch (this) {
    GetExecutionNoConnection() => FailureKind.noConnection,
    GetExecutionTimedOut() => FailureKind.timedOut,
    GetExecutionNotFound() => FailureKind.notFound,
    GetExecutionForbidden() => FailureKind.forbidden,
    GetExecutionRateLimited() => FailureKind.rateLimited,
    GetExecutionServerError() => FailureKind.serverError,
    GetExecutionUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time.
final class GetExecutionNoConnection extends GetExecutionException
    implements NoConnectionFailure {
  /// Creates a [GetExecutionNoConnection].
  const GetExecutionNoConnection();

  @override
  String toString() => 'GetExecutionNoConnection()';
}

/// No answer came within the time limit of the client.
final class GetExecutionTimedOut extends GetExecutionException
    implements TimedOutFailure {
  /// Creates a [GetExecutionTimedOut].
  const GetExecutionTimedOut();

  @override
  String toString() => 'GetExecutionTimedOut()';
}

/// The server has no such execution of the function, or does not show it
/// to the user: an execution is seen by the one who made it.
final class GetExecutionNotFound extends GetExecutionException
    implements NotFoundFailure {
  /// Creates a [GetExecutionNotFound].
  const GetExecutionNotFound();

  @override
  String toString() => 'GetExecutionNotFound()';
}

/// The user may not read the executions of the function.
final class GetExecutionForbidden extends GetExecutionException
    implements ForbiddenFailure {
  /// Creates a [GetExecutionForbidden].
  const GetExecutionForbidden();

  @override
  String toString() => 'GetExecutionForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class GetExecutionRateLimited extends GetExecutionException
    implements RateLimitedFailure {
  /// Creates a [GetExecutionRateLimited].
  const GetExecutionRateLimited();

  @override
  String toString() => 'GetExecutionRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501.
final class GetExecutionServerError extends GetExecutionException
    implements ServerErrorFailure {
  /// Creates a [GetExecutionServerError].
  const GetExecutionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetExecutionServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetExecutionUnexpected extends GetExecutionException
    implements UnexpectedFailure {
  /// Creates a [GetExecutionUnexpected].
  const GetExecutionUnexpected(this.error, this.stackTrace);

  /// The original error object.
  @override
  final Object error;

  /// The stack trace of the error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetExecutionUnexpected(error: $error)';
}

/// The ways reading a page of the executions of a function can fail.
sealed class GetExecutionsException implements ClientFailure {
  const GetExecutionsException();

  @override
  FailureKind get kind => switch (this) {
    GetExecutionsNoConnection() => FailureKind.noConnection,
    GetExecutionsTimedOut() => FailureKind.timedOut,
    GetExecutionsForbidden() => FailureKind.forbidden,
    GetExecutionsRateLimited() => FailureKind.rateLimited,
    GetExecutionsRejected() => FailureKind.rejected,
    GetExecutionsServerError() => FailureKind.serverError,
    GetExecutionsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time.
final class GetExecutionsNoConnection extends GetExecutionsException
    implements NoConnectionFailure {
  /// Creates a [GetExecutionsNoConnection].
  const GetExecutionsNoConnection();

  @override
  String toString() => 'GetExecutionsNoConnection()';
}

/// No answer came within the time limit of the client.
final class GetExecutionsTimedOut extends GetExecutionsException
    implements TimedOutFailure {
  /// Creates a [GetExecutionsTimedOut].
  const GetExecutionsTimedOut();

  @override
  String toString() => 'GetExecutionsTimedOut()';
}

/// The user may not read the executions of the function.
final class GetExecutionsForbidden extends GetExecutionsException
    implements ForbiddenFailure {
  /// Creates a [GetExecutionsForbidden].
  const GetExecutionsForbidden();

  @override
  String toString() => 'GetExecutionsForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class GetExecutionsRateLimited extends GetExecutionsException
    implements RateLimitedFailure {
  /// Creates a [GetExecutionsRateLimited].
  const GetExecutionsRateLimited();

  @override
  String toString() => 'GetExecutionsRateLimited()';
}

/// The server refused the request: a filter on a field it does not query,
/// or a cursor of an execution there is not.
final class GetExecutionsRejected extends GetExecutionsException {
  /// Creates a [GetExecutionsRejected].
  const GetExecutionsRejected(this.message);

  /// The reason reported by the server.
  final Option<String> message;

  @override
  String toString() => 'GetExecutionsRejected(message: $message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501.
final class GetExecutionsServerError extends GetExecutionsException
    implements ServerErrorFailure {
  /// Creates a [GetExecutionsServerError].
  const GetExecutionsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetExecutionsServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetExecutionsUnexpected extends GetExecutionsException
    implements UnexpectedFailure {
  /// Creates a [GetExecutionsUnexpected].
  const GetExecutionsUnexpected(this.error, this.stackTrace);

  /// The original error object.
  @override
  final Object error;

  /// The stack trace of the error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetExecutionsUnexpected(error: $error)';
}
