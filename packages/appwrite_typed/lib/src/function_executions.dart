import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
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

/// One execution of a function, as the server keeps it.
///
/// The server keeps no answer of the function, only its status code: the
/// body of an answer comes back once, to the synchronous call that made it.
final class FunctionExecution {
  /// Creates a [FunctionExecution].
  const FunctionExecution({
    required this.id,
    required this.state,
    required this.createdAt,
    this.method = const Option.none(),
    this.path = '',
    this.statusCode = const Option.none(),
    this.scheduledAt = const Option.none(),
    this.took = Duration.zero,
  });

  /// Reads [execution] as the SDK gives it.
  factory FunctionExecution.of(models.Execution execution) => FunctionExecution(
    id: ExecutionId(execution.$id),
    state: ExecutionState.values.byName(execution.status.value),
    createdAt: DateTime.parse(execution.$createdAt),
    method: Option.fromNullable(
      ExecutionMethod.values
          .where(
            (known) => known.value == execution.requestMethod.toUpperCase(),
          )
          .firstOrNull,
    ),
    path: execution.requestPath,
    // The server sends 0 until the function has answered.
    statusCode: Option.fromPredicate(
      execution.responseStatusCode,
      (code) => code != 0,
    ),
    scheduledAt: Option.fromNullable(
      execution.scheduledAt,
    ).flatMap((at) => Option.fromNullable(DateTime.tryParse(at))),
    took: Duration(microseconds: (execution.duration * 1e6).round()),
  );

  /// The id of the execution.
  final ExecutionId id;

  /// Where the execution is.
  final ExecutionState state;

  /// When the execution was created.
  final DateTime createdAt;

  /// The method of HTTP the function was called with, such as
  /// [ExecutionMethod.pOST]; none when the server names none, or one this
  /// build does not know.
  final Option<ExecutionMethod> method;

  /// The path the function was called with, with its query, if any.
  final String path;

  /// The status code the function answered with, once it has answered.
  final Option<int> statusCode;

  /// The time the execution waits for, when it was scheduled.
  final Option<DateTime> scheduledAt;

  /// How long the function ran.
  final Duration took;

  @override
  String toString() =>
      'FunctionExecution(id: ${id.value}, state: ${state.name}, '
      '$method $path, statusCode: $statusCode)';
}

/// Typed references to what the executions of a function can be filtered
/// and sorted by: the fields the server lets a list of executions query.
abstract final class ExecutionFields {
  /// The id of the execution.
  static const id = IdColumn<FunctionExecution, ExecutionId>();

  /// When the execution was created.
  static const createdAt = DateTimeColumn<FunctionExecution>(r'$createdAt');

  /// Where the execution is.
  static const state = EnumColumn<FunctionExecution, ExecutionState>(
    'status',
    _stateValue,
  );

  /// The status code the function answered with; 0 until it answers.
  static const statusCode = NumColumn<FunctionExecution, int>(
    'responseStatusCode',
  );

  /// How long the function ran, in seconds.
  static const seconds = NumColumn<FunctionExecution, double>('duration');

  /// The method of HTTP the function was called with, such as `POST`.
  static const method = StringColumn<FunctionExecution>('requestMethod');

  /// The path the function was called with.
  static const path = StringColumn<FunctionExecution>('requestPath');

  static String _stateValue(ExecutionState state) => state.name;
}

/// The cursors of a page of executions, with the type of their ids.
extension ExecutionPageCursors on PartialList<FunctionExecution> {
  /// What to pass as `cursorAfter` for the page after this one, or `None`
  /// when this page came shorter than the limit.
  Option<ExecutionId> get nextCursor => nextRowId.map(ExecutionId.new);

  /// What to pass as `cursorBefore` for the page before this one, while
  /// paging backwards.
  Option<ExecutionId> get previousCursor => previousRowId.map(ExecutionId.new);
}

/// What a function answered to a synchronous execution.
final class FunctionResponse {
  /// Creates a [FunctionResponse].
  const FunctionResponse({
    required this.executionId,
    required this.statusCode,
    required this.body,
    this.finished = true,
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
sealed class ExecutionFailure {
  const ExecutionFailure();

  /// Classifies an error thrown by the SDK call.
  static ExecutionFailure fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const ExecutionNoConnection(),
        AppwriteException(
          type: 'function_not_found' ||
              'function_runtime_unsupported' ||
              'deployment_not_found' ||
              'build_not_found' ||
              'build_not_ready' ||
              'build_in_progress',
        ) =>
          const ExecutionUnavailable(),
        AppwriteException(type: 'function_synchronous_timeout') =>
          const ExecutionTimedOut(),
        AppwriteException(code: 401 || 403) => const ExecutionForbidden(),
        AppwriteException(code: 429) => const ExecutionRateLimited(),
        AppwriteException(code: 400, :final message) => ExecutionRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) => ExecutionServerError(
          code,
        ),
        _ => ExecutionUnexpected(error, stackTrace),
      };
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
sealed class GetExecutionException implements Exception {
  const GetExecutionException();

  /// Classifies an error thrown by the SDK call.
  static GetExecutionException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const GetExecutionNoConnection(),
        AppwriteException(
          type: 'execution_not_found' || 'function_not_found',
        ) =>
          const GetExecutionNotFound(),
        AppwriteException(code: 401 || 403) => const GetExecutionForbidden(),
        AppwriteException(code: 429) => const GetExecutionRateLimited(),
        AppwriteException(serverErrorCode: final code?) =>
          GetExecutionServerError(code),
        _ => GetExecutionUnexpected(error, stackTrace),
      };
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
final class GetExecutionNotFound extends GetExecutionException {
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
sealed class GetExecutionsException implements Exception {
  const GetExecutionsException();

  /// Classifies an error thrown by the SDK call.
  static GetExecutionsException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const GetExecutionsNoConnection(),
    AppwriteException(code: 401 || 403) => const GetExecutionsForbidden(),
    AppwriteException(code: 429) => const GetExecutionsRateLimited(),
    AppwriteException(code: 400, :final message) => GetExecutionsRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(serverErrorCode: final code?) => GetExecutionsServerError(
      code,
    ),
    _ => GetExecutionsUnexpected(error, stackTrace),
  };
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

/// Runs one function of the project and reads its executions: what every
/// generated client of a function stands on.
final class FunctionExecutions {
  /// Creates [FunctionExecutions] of the function [functionId].
  FunctionExecutions(this._functions, {required this.functionId});

  final Functions _functions;

  /// The id of the function on the server.
  final String functionId;

  /// Runs the function and waits for its answer: a request with [method]
  /// to [path], with [body] as JSON and [headers].
  ///
  /// The answer comes whatever its status: what a status means is the
  /// function's to say. A failure is only what kept the function from
  /// being asked.
  TaskEither<ExecutionFailure, FunctionResponse> call({
    required ExecutionMethod method,
    required String path,
    Option<String> body = const Option.none(),
    Map<String, String> headers = const {},
  }) =>
      _create(
        method: method,
        path: path,
        body: body,
        headers: headers,
        async: false,
      ).map(
        (execution) => FunctionResponse(
          executionId: ExecutionId(execution.$id),
          statusCode: execution.responseStatusCode,
          body: execution.responseBody,
          finished: _answered(execution),
        ),
      );

  /// Whether the function answered [execution].
  ///
  /// The server marks an execution failed both when the function did not
  /// answer and when it answered with a status of 500 or above. In the
  /// first case it gives the execution its own 500 with an empty body
  /// (checked on Appwrite 2.7.3: the function threw, ran out of its time,
  /// exited, or returned nothing), in the second the answer of the
  /// function as it was. A function that itself answers 500 with an empty
  /// body cannot be told from one that did not answer.
  static bool _answered(models.Execution execution) =>
      execution.status != ExecutionStatus.failed ||
      switch (execution.responseStatusCode) {
        0 => false,
        500 => execution.responseBody.isNotEmpty,
        _ => true,
      };

  /// Queues a run of the function and returns at once, with the id of the
  /// execution: a request with [method] to [path], with [body] as JSON. With
  /// [at], the function runs once at that time.
  ///
  /// Nothing the function answers comes back: the server keeps only the
  /// state of the execution and its status code, which [get] reads.
  TaskEither<ExecutionFailure, ExecutionId> start({
    required ExecutionMethod method,
    required String path,
    Option<String> body = const Option.none(),
    Map<String, String> headers = const {},
    Option<DateTime> at = const Option.none(),
  }) => _create(
    method: method,
    path: path,
    body: body,
    headers: headers,
    async: true,
    at: at,
  ).map((execution) => ExecutionId(execution.$id));

  /// Reads a page of the executions of the function matching every filter
  /// in [where]: the ones the user started.
  ///
  /// The server keeps them in its own order; [orderBy] sets another, as
  /// `ExecutionFields.createdAt.desc` for the latest first.
  TaskEither<GetExecutionsException, PartialList<FunctionExecution>> list({
    List<Filter<FunctionExecution>> where = const [],
    List<Sort<FunctionExecution>> orderBy = const [],
    int limit = 25,
    Option<int> offset = const Option.none(),
    Option<ExecutionId> cursorAfter = const Option.none(),
    Option<ExecutionId> cursorBefore = const Option.none(),
    bool countTotal = true,
  }) =>
      TaskEither.tryCatch(
        () => _functions.listExecutions(
          functionId: functionId,
          queries: [
            ...filterQueries(where),
            for (final sort in orderBy) sort.toQuery(),
            Query.limit(limit),
            if (offset case Some(:final value)) Query.offset(value),
            if (cursorAfter case Some(:final value))
              Query.cursorAfter(value.value),
            if (cursorBefore case Some(:final value))
              Query.cursorBefore(value.value),
          ],
          total: countTotal,
        ),
        GetExecutionsException.fromError,
      ).map(
        (list) =>
            [
              // An execution that does not read does not fail the page. A
              // state the SDK does not know fails the SDK first, and the
              // whole page with it.
              for (final execution in list.executions)
                Either.tryCatch(
                  () => FunctionExecution.of(execution),
                  (error, stackTrace) => MappingFailure(
                    itemId: execution.$id,
                    error: error,
                    stackTrace: stackTrace,
                  ),
                ),
            ].toPartialList(
              total: countTotal ? Option.of(list.total) : const Option.none(),
              ids: [for (final execution in list.executions) execution.$id],
              limit: limit,
            ),
      );

  /// Reads the execution [executionId] of the function.
  TaskEither<GetExecutionException, FunctionExecution> get(
    ExecutionId executionId,
  ) => TaskEither.tryCatch(
    // Read inside the task: a state this build does not know throws, and
    // is then a failure like any other.
    () => _functions
        .getExecution(functionId: functionId, executionId: executionId.value)
        .then(FunctionExecution.of),
    GetExecutionException.fromError,
  );

  TaskEither<ExecutionFailure, models.Execution> _create({
    required ExecutionMethod method,
    required String path,
    required Option<String> body,
    required Map<String, String> headers,
    required bool async,
    Option<DateTime> at = const Option.none(),
  }) => TaskEither.tryCatch(
    () => _functions.createExecution(
      functionId: functionId,
      body: body.toNullable(),
      xasync: async,
      path: path,
      method: method,
      headers: {
        ...headers,
        if (body.isSome()) 'content-type': 'application/json',
      }.nonEmpty,
      scheduledAt: at.map((at) => at.toUtc().toIso8601String()).toNullable(),
    ),
    ExecutionFailure.fromError,
  );
}

extension on Map<String, String> {
  /// The map, or null when it is empty: the SDK then sends no headers.
  Map<String, String>? get nonEmpty => isEmpty ? null : this;
}
