import 'package:appwrite_typed_server/src/connection.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_core/internal.dart';
import 'package:fpdart/fpdart.dart';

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

/// Runs one function of the project and reads its executions: what every
/// generated client of a function stands on.
final class FunctionExecutions {
  /// Creates [FunctionExecutions] of the function [functionId].
  FunctionExecutions(this._functions, {required this.functionId});

  final Functions _functions;

  /// The id of the function on the server.
  final String functionId;

  /// Runs the function and waits for its answer: a request with [method]
  /// to [path], with [body] and [headers]. The body goes as JSON unless
  /// [headers] give its `content-type`.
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
          headers: {
            for (final header in execution.responseHeaders)
              header.name.toLowerCase(): header.value,
          },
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
  /// [at], the function runs once at that time, rounded up to a whole
  /// minute; the server refuses a time less than a minute from now.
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
  /// in [where]: all of them, whoever started them.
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
        getExecutionsExceptionOf,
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
    getExecutionExceptionOf,
  );

  /// Deletes the execution [executionId] of the function, with what the
  /// server keeps of it: its state, status code and logs.
  TaskEither<DeleteExecutionException, Unit> delete(ExecutionId executionId) =>
      TaskEither.tryCatch(() async {
        await _functions.deleteExecution(
          functionId: functionId,
          executionId: executionId.value,
        );
        return unit;
      }, deleteExecutionExceptionOf);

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
        // A body is JSON unless the caller says what else it is.
        if (body.isSome() &&
            !headers.keys.any((name) => name.toLowerCase() == 'content-type'))
          'content-type': 'application/json',
      }.nonEmpty,
      scheduledAt: at.map(scheduledExecutionTime).toNullable(),
    ),
    executionFailureOf,
  );
}

extension on Map<String, String> {
  /// The map, or null when it is empty: the SDK then sends no headers.
  Map<String, String>? get nonEmpty => isEmpty ? null : this;
}

/// What an error thrown by running a function means.
ExecutionFailure executionFailureOf(Object error, StackTrace stackTrace) =>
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

/// What an error thrown by reading an execution means.
GetExecutionException getExecutionExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetExecutionNoConnection(),
  AppwriteException(type: 'execution_not_found' || 'function_not_found') =>
    const GetExecutionNotFound(),
  AppwriteException(code: 401 || 403) => const GetExecutionForbidden(),
  AppwriteException(code: 429) => const GetExecutionRateLimited(),
  AppwriteException(serverErrorCode: final code?) => GetExecutionServerError(
    code,
  ),
  _ => GetExecutionUnexpected(error, stackTrace),
};

/// What an error thrown by reading a page of executions means.
GetExecutionsException getExecutionsExceptionOf(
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

/// What an error thrown by deleting an execution means.
DeleteExecutionException deleteExecutionExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteExecutionNoConnection(),
  AppwriteException(type: 'execution_not_found' || 'function_not_found') =>
    const DeleteExecutionNotFound(),
  AppwriteException(code: 401 || 403) => const DeleteExecutionForbidden(),
  AppwriteException(code: 429) => const DeleteExecutionRateLimited(),
  AppwriteException(code: 400, :final message) => DeleteExecutionRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => DeleteExecutionServerError(
    code,
  ),
  _ => DeleteExecutionUnexpected(error, stackTrace),
};

/// The ways deleting an execution can fail.
sealed class DeleteExecutionException implements ClientFailure {
  const DeleteExecutionException();

  @override
  FailureKind get kind => switch (this) {
    DeleteExecutionNoConnection() => FailureKind.noConnection,
    DeleteExecutionTimedOut() => FailureKind.timedOut,
    DeleteExecutionNotFound() => FailureKind.notFound,
    DeleteExecutionRejected() => FailureKind.rejected,
    DeleteExecutionForbidden() => FailureKind.forbidden,
    DeleteExecutionRateLimited() => FailureKind.rateLimited,
    DeleteExecutionServerError() => FailureKind.serverError,
    DeleteExecutionUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteExecutionNoConnection extends DeleteExecutionException
    implements NoConnectionFailure {
  /// Creates a [DeleteExecutionNoConnection].
  const DeleteExecutionNoConnection();

  @override
  String toString() => 'DeleteExecutionNoConnection()';
}

/// No answer came within the time limit of the client.
final class DeleteExecutionTimedOut extends DeleteExecutionException
    implements TimedOutFailure {
  /// Creates a [DeleteExecutionTimedOut].
  const DeleteExecutionTimedOut();

  @override
  String toString() => 'DeleteExecutionTimedOut()';
}

/// The function or its execution is not there.
final class DeleteExecutionNotFound extends DeleteExecutionException
    implements NotFoundFailure {
  /// Creates a [DeleteExecutionNotFound].
  const DeleteExecutionNotFound();

  @override
  String toString() => 'DeleteExecutionNotFound()';
}

/// The server refused the request, as for an execution that is still
/// running.
final class DeleteExecutionRejected extends DeleteExecutionException {
  /// Creates a [DeleteExecutionRejected].
  const DeleteExecutionRejected(this.message);

  /// The reason reported by the server.
  final Option<String> message;

  @override
  String toString() => 'DeleteExecutionRejected(message: $message)';
}

/// The API key has no scope for this: `execution.write`.
final class DeleteExecutionForbidden extends DeleteExecutionException
    implements ForbiddenFailure {
  /// Creates a [DeleteExecutionForbidden].
  const DeleteExecutionForbidden();

  @override
  String toString() => 'DeleteExecutionForbidden()';
}

/// Too many requests.
final class DeleteExecutionRateLimited extends DeleteExecutionException
    implements RateLimitedFailure {
  /// Creates a [DeleteExecutionRateLimited].
  const DeleteExecutionRateLimited();

  @override
  String toString() => 'DeleteExecutionRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501.
final class DeleteExecutionServerError extends DeleteExecutionException
    implements ServerErrorFailure {
  /// Creates a [DeleteExecutionServerError].
  const DeleteExecutionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteExecutionServerError(statusCode: $statusCode)';
}

/// Anything else.
final class DeleteExecutionUnexpected extends DeleteExecutionException
    implements UnexpectedFailure {
  /// Creates a [DeleteExecutionUnexpected].
  const DeleteExecutionUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteExecutionUnexpected(error: $error)';
}
