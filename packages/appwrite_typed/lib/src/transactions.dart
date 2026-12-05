import 'dart:math';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/call_retry.dart';
import 'package:appwrite_typed/src/call_timeout.dart';
import 'package:appwrite_typed/src/column_operators.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed/src/failures.dart';
import 'package:appwrite_typed/src/observer.dart';
import 'package:fpdart/fpdart.dart';

/// The id of a transaction that is still open.
///
/// Passed to the staged operations of the generated clients.
extension type const TransactionId(String value) implements Object {}

/// The ways opening or committing a transaction can fail.
sealed class TransactionException implements Exception {
  const TransactionException();

  /// Classifies an error thrown by the SDK call.
  static TransactionException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const TransactionNoConnection(),
        AppwriteException(type: 'transaction_conflict') =>
          const TransactionConflict(),
        AppwriteException(type: 'transaction_expired') =>
          const TransactionExpired(),
        AppwriteException(type: 'transaction_limit_exceeded') =>
          const TransactionLimitExceeded(),
        AppwriteException(code: 401 || 403) => const TransactionForbidden(),
        AppwriteException(code: 429) => const TransactionRateLimited(),
        AppwriteException(code: 400, :final message) ||
        AppwriteException(
          type: 'row_not_found',
          :final message,
        ) => TransactionRejected(Option.fromNullable(message)),
        AppwriteException(serverErrorCode: final code?) =>
          TransactionServerError(code),
        _ => TransactionUnexpected(error, stackTrace),
      };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time.
///
/// From a commit this means nothing was applied: when the answer to a
/// commit is lost, the client asks the server how the transaction ended,
/// and a write that went through is a success. When even that cannot be
/// known, the failure is [TransactionUnconfirmed].
final class TransactionNoConnection extends TransactionException
    implements NoConnectionFailure {
  /// Creates a [TransactionNoConnection].
  const TransactionNoConnection();

  @override
  String toString() => 'TransactionNoConnection()';
}

/// No answer came within the time limit of the client.
///
/// From a commit this means nothing was applied, as with
/// [TransactionNoConnection].
final class TransactionTimedOut extends TransactionException
    implements TimedOutFailure {
  /// Creates a [TransactionTimedOut].
  const TransactionTimedOut();

  @override
  String toString() => 'TransactionTimedOut()';
}

/// The staged operations no longer fit the data: a row they touch was
/// changed outside the transaction after it was staged, or a staged row has
/// an id that is already taken. Nothing was applied.
final class TransactionConflict extends TransactionException {
  /// Creates a [TransactionConflict].
  const TransactionConflict();

  @override
  String toString() => 'TransactionConflict()';
}

/// The transaction lived longer than it is allowed to. Nothing was applied.
final class TransactionExpired extends TransactionException {
  /// Creates a [TransactionExpired].
  const TransactionExpired();

  @override
  String toString() => 'TransactionExpired()';
}

/// The transaction holds more operations than the plan allows.
final class TransactionLimitExceeded extends TransactionException {
  /// Creates a [TransactionLimitExceeded].
  const TransactionLimitExceeded();

  @override
  String toString() => 'TransactionLimitExceeded()';
}

/// The current user is not allowed to do what the transaction staged.
final class TransactionForbidden extends TransactionException
    implements ForbiddenFailure {
  /// Creates a [TransactionForbidden].
  const TransactionForbidden();

  @override
  String toString() => 'TransactionForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class TransactionRateLimited extends TransactionException
    implements RateLimitedFailure {
  /// Creates a [TransactionRateLimited].
  const TransactionRateLimited();

  @override
  String toString() => 'TransactionRateLimited()';
}

/// The server refused an operation: a value is out of range or malformed,
/// a counter would pass its bound, or a row to change or delete is not
/// there. Nothing was applied.
///
/// Staged data is checked when the transaction is committed, not when the
/// operation is staged, so this is where such a mistake surfaces.
///
/// `commit` refuses with it before any request too: an update that changes
/// nothing, an `idempotentBy` that is not one of its creations, and an
/// operation whose [RowOperation.problem] says an operator is wrong. The
/// message then names the operation and the problem.
final class TransactionRejected extends TransactionException {
  /// Creates a [TransactionRejected].
  const TransactionRejected(this.message);

  /// The reason reported by the server.
  final Option<String> message;

  @override
  String toString() => 'TransactionRejected(message: $message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class TransactionServerError extends TransactionException
    implements ServerErrorFailure {
  /// Creates a [TransactionServerError].
  const TransactionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'TransactionServerError(statusCode: $statusCode)';
}

/// The answer to the commit was lost, and so was every attempt to learn
/// from the server how the transaction ended. The write may have gone
/// through or not.
///
/// It is safe to repeat a `commit` given `idempotentBy` with the same row
/// ids: it tells a write that is already there from a new one. Anything
/// else repeated may be applied twice, so this is not a failure that code
/// repeating calls on a bad connection would repeat.
final class TransactionUnconfirmed extends TransactionException {
  /// Creates a [TransactionUnconfirmed].
  const TransactionUnconfirmed(this.transactionId);

  /// The transaction whose end is not known.
  final TransactionId transactionId;

  @override
  String toString() => 'TransactionUnconfirmed(transactionId: $transactionId)';
}

/// Unexpected error catch-all.
final class TransactionUnexpected extends TransactionException
    implements UnexpectedFailure {
  /// Creates a [TransactionUnexpected].
  const TransactionUnexpected(this.error, this.stackTrace);

  /// The original error object.
  @override
  final Object error;

  /// The stack trace of the error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'TransactionUnexpected(error: $error)';
}

/// One write to a row, described and not sent.
///
/// The generated clients build them through their `operations`, and
/// [TransactionsClient.commit] sends a list of them in one request. The
/// text of an operation names what it does and to which row, without the
/// values, so it is safe to log.
final class RowOperation {
  /// Creates the row [rowId] from [data], with [permissions].
  ///
  /// A row created this way gets no permissions but these: the server does
  /// not give its creator any, as it does for a row created one by one.
  RowOperation.create({
    required String databaseId,
    required String tableId,
    required String rowId,
    required Map<String, dynamic> data,
    required List<String> permissions,
  }) : this._(
         'create',
         databaseId,
         tableId,
         rowId,
         Map.unmodifiable(data),
         Option.of(permissions),
         const Option.none(),
       );

  /// Changes the columns in [data] of the row [rowId], and its permissions
  /// when [permissions] is given. The permissions it already has are kept
  /// otherwise.
  ///
  /// [operators] change more columns on the server, from the values the row
  /// has when the transaction is committed. A column [data] sets cannot have
  /// an operator too.
  factory RowOperation.update({
    required String databaseId,
    required String tableId,
    required String rowId,
    required Map<String, dynamic> data,
    Option<List<String>> permissions = const Option.none(),
    List<ColumnOperator<Object?>> operators = const [],
  }) => RowOperation._withOperators(
    'update',
    databaseId,
    tableId,
    rowId,
    data,
    permissions,
    operators,
  );

  /// Creates the row [rowId] from [data], or replaces its columns when it
  /// exists. Its permissions become [permissions] either way.
  ///
  /// An operator of [operators] takes the place of the value [data] has for
  /// its column. On a new row it starts from an empty cell: an increment by
  /// 5 gives 5.
  factory RowOperation.upsert({
    required String databaseId,
    required String tableId,
    required String rowId,
    required Map<String, dynamic> data,
    required List<String> permissions,
    List<ColumnOperator<Object?>> operators = const [],
  }) => RowOperation._withOperators(
    'upsert',
    databaseId,
    tableId,
    rowId,
    data,
    Option.of(permissions),
    operators,
  );

  factory RowOperation._withOperators(
    String action,
    String databaseId,
    String tableId,
    String rowId,
    Map<String, dynamic> data,
    Option<List<String>> permissions,
    List<ColumnOperator<Object?>> operators,
  ) {
    final merged = ColumnOperator.merged(
      data,
      operators,
      replacesData: action == 'upsert',
    );
    return RowOperation._(
      action,
      databaseId,
      tableId,
      rowId,
      Map.unmodifiable(merged.getOrElse((_) => data)),
      permissions,
      merged.getLeft(),
    );
  }

  /// Adds [by] to [column] of the row [rowId], not past [max].
  RowOperation.increment({
    required String databaseId,
    required String tableId,
    required String rowId,
    required String column,
    required num by,
    Option<num> max = const Option.none(),
  }) : this._(
         'increment',
         databaseId,
         tableId,
         rowId,
         {
           'column': column,
           'value': by,
           if (max case Some(:final value)) 'max': value,
         },
         const Option.none(),
         const Option.none(),
       );

  /// Subtracts [by] from [column] of the row [rowId], not below [min].
  RowOperation.decrement({
    required String databaseId,
    required String tableId,
    required String rowId,
    required String column,
    required num by,
    Option<num> min = const Option.none(),
  }) : this._(
         'decrement',
         databaseId,
         tableId,
         rowId,
         {
           'column': column,
           'value': by,
           if (min case Some(:final value)) 'min': value,
         },
         const Option.none(),
         const Option.none(),
       );

  /// Deletes the row [rowId].
  const RowOperation.delete({
    required String databaseId,
    required String tableId,
    required String rowId,
  }) : this._(
         'delete',
         databaseId,
         tableId,
         rowId,
         const {},
         const Option.none(),
         const Option.none(),
       );

  const RowOperation._(
    this.action,
    this.databaseId,
    this.tableId,
    this.rowId,
    this._data,
    this._permissions,
    this.problem,
  );

  /// What the operation does: `create`, `update`, `upsert`, `increment`,
  /// `decrement` or `delete`.
  final String action;

  /// The database of the row.
  final String databaseId;

  /// The table of the row.
  final String tableId;

  /// The id of the row.
  final String rowId;

  final Map<String, dynamic> _data;
  final Option<List<String>> _permissions;

  /// What is wrong with an operator of an update or an upsert.
  /// [TransactionsClient.commit] refuses the operation then, before any
  /// request.
  final Option<OperatorProblem> problem;

  /// Whether the operation changes nothing: an update with no columns and
  /// no permissions.
  bool get isEmpty =>
      action == 'update' && _data.isEmpty && _permissions.isNone();

  /// The operation as the server takes it.
  ///
  /// An update or an upsert with a [problem] leaves its operators out: it is
  /// not meant to be sent, and `commit` refuses it.
  Map<String, dynamic> toMap() => {
    'action': action,
    'databaseId': databaseId,
    'tableId': tableId,
    'rowId': rowId,
    if (action != 'delete')
      'data': {
        ..._data,
        if (_permissions case Some(:final value)) r'$permissions': value,
      },
  };

  @override
  String toString() => '$action $tableId/$rowId';
}

/// Runs operations of several clients as one transaction.
///
/// A transaction belongs to the repository layer: it ties together writes
/// that different clients know nothing about. The clients give the pieces
/// and this class runs them, in one of two ways:
///
/// - [commit] sends the `operations` of the clients in one request. Three
///   requests make the whole write, however many rows it has.
/// - [run] lets the `staged` operations of the clients be called one by
///   one, with a failure of each and any logic between them.
class TransactionsClient {
  /// Creates a [TransactionsClient].
  ///
  /// `observer` hears about the opening, the commit and the rollback of
  /// every transaction. `timeout` is how long each of them waits for the
  /// server before it fails with [TransactionTimedOut]; `None` waits for
  /// ever. The operations staged in between are calls of the clients, with
  /// the observer and the limit of those clients.
  ///
  /// `retry` repeats what is safe to repeat when the server cannot be
  /// reached: opening a transaction, a whole [commit] whose operations were
  /// not committed, and asking the server how a commit ended. A commit is
  /// sent again only when the server says the transaction is still open.
  /// Without a policy, a lost answer to a commit is still checked once.
  const TransactionsClient({
    required this._tablesDB,
    this._observer = const Option.none(),
    this._timeout = const Some(defaultCallTimeout),
    this._retry = const Option.none(),
  });

  final TablesDB _tablesDB;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final Option<RetryPolicy> _retry;

  ClientCall _call(String method, String target) => ClientCall(
    client: 'TransactionsClient',
    method: method,
    targetKind: CallTargetKind.transaction,
    target: target,
  );

  /// Applies [operations] together, or none of them.
  ///
  /// A transaction is opened, the operations are sent to it in one request,
  /// and it is committed. An empty list is a success with no request. An
  /// update that changes nothing fails with [TransactionRejected] before
  /// anything is sent.
  ///
  /// [idempotentBy] makes the write safe to repeat. It is one of the
  /// creations in [operations], of a row whose id the app made for this
  /// write. When the commit meets a conflict, that row is read: if it is
  /// there, this write was already applied before and the result is a
  /// success. Two things make it right: the id is made once per write and
  /// kept for its repeats, not built from data someone else could use, and
  /// the user may read that row.
  ///
  /// The server checks the values and the permissions of the rows when it
  /// takes the operations and when it commits; either way nothing is
  /// applied when it refuses.
  TaskEither<TransactionException, Unit> commit(
    List<RowOperation> operations, {
    Option<RowOperation> idempotentBy = const Option.none(),
    Option<Duration> timeToLive = const Option.none(),
  }) {
    if (idempotentBy case Some(value: final marker)
        when marker.action != 'create' ||
            !operations.any(
              (operation) =>
                  operation.action == 'create' &&
                  operation.databaseId == marker.databaseId &&
                  operation.tableId == marker.tableId &&
                  operation.rowId == marker.rowId,
            )) {
      // A row that is not created by this write could be there without
      // it, and a conflict would be taken for a success.
      return TaskEither.left(
        TransactionRejected(
          Some('idempotentBy is not a creation of the commit: $marker'),
        ),
      );
    }
    if (operations.isEmpty) return TaskEither.of(unit);
    for (final operation in operations) {
      if (operation.problem case Some(:final value)) {
        return TaskEither.left(
          TransactionRejected(Some('Invalid operator: $value in $operation')),
        );
      }
      if (operation.isEmpty) {
        return TaskEither.left(
          TransactionRejected(Some('Nothing to update: $operation')),
        );
      }
    }
    final prepared = _opened(timeToLive).flatMap(
      (transactionId) => _stage(transactionId, operations)
          .orElse(
            (failure) => _rollBack(transactionId)
                .toTaskEither<TransactionException>()
                .flatMap(
                  (_) => TaskEither<TransactionException, Unit>.left(failure),
                ),
          )
          .map((_) => transactionId),
    );
    return prepared
        // Each try is a transaction of its own, told as its own calls; the
        // observer hears of a new one as a repeat of the opening.
        .retried(_retry, _observer, _call('open', 'new'))
        .flatMap(_settle)
        // A repeat of a write that was applied meets what that write left:
        // a taken id, a row deleted or a counter moved. Whatever the
        // server refuses, the row of idempotentBy tells if it was this.
        .orElse((failure) => _confirm(failure, idempotentBy));
  }

  /// Opens a transaction, runs [body] with its id, and commits when [body]
  /// succeeds.
  ///
  /// When [body] fails, the transaction is rolled back and the failure of
  /// [body] is returned as it is. When opening or committing fails, nothing
  /// is applied and the failure goes through [onException], so the caller
  /// keeps one failure type.
  ///
  /// The operations staged in [body] are applied only by the commit. The
  /// server checks staged data at that moment too, so a wrong value fails
  /// the commit, not the staged call.
  TaskEither<L, A> run<L, A>({
    required TaskEither<L, A> Function(TransactionId transactionId) body,
    required L Function(TransactionException exception) onException,
    Option<Duration> timeToLive = const Option.none(),
  }) => _open(timeToLive)
      .retried(_retry, _observer, _call('open', 'new'))
      .observed(_observer, _call('open', 'new'))
      .mapLeft(onException)
      .flatMap(
        (transactionId) => body(transactionId)
            .orElse(
              (failure) => _rollBack(transactionId).toTaskEither<L>().flatMap(
                (_) => TaskEither<L, A>.left(failure),
              ),
            )
            .flatMap(
              (value) => _settle(
                transactionId,
              ).mapLeft(onException).map((_) => value),
            ),
      );

  TaskEither<TransactionException, TransactionId> _open(
    Option<Duration> timeToLive,
  ) =>
      TaskEither.tryCatch(
            () => _tablesDB.createTransaction(
              ttl: timeToLive
                  .map((duration) => duration.inSeconds)
                  .toNullable(),
            ),
            TransactionException.fromError,
          )
          .map((transaction) => TransactionId(transaction.$id))
          .timedOut(_timeout, TransactionTimedOut.new);

  TaskEither<TransactionException, TransactionId> _opened(
    Option<Duration> timeToLive,
  ) => _open(timeToLive).observed(_observer, _call('open', 'new'));

  TaskEither<TransactionException, Unit> _stage(
    TransactionId transactionId,
    List<RowOperation> operations,
  ) =>
      TaskEither.tryCatch(() async {
            await _tablesDB.createOperations(
              transactionId: transactionId.value,
              operations: [
                for (final operation in operations) operation.toMap(),
              ],
            );
            return unit;
          }, TransactionException.fromError)
          .timedOut(_timeout, TransactionTimedOut.new)
          .observed(_observer, _call('stage', transactionId.value));

  /// Rolls back, as far as it can: a rollback that fails leaves the
  /// transaction to expire, and the failure before it is what counts.
  Task<Unit> _rollBack(TransactionId transactionId) =>
      TaskEither.tryCatch(() async {
            await _tablesDB.updateTransaction(
              transactionId: transactionId.value,
              rollback: true,
            );
            return unit;
          }, TransactionException.fromError)
          .timedOut(_timeout, TransactionTimedOut.new)
          .observed(_observer, _call('rollback', transactionId.value))
          .match((_) => unit, (_) => unit);

  /// Commits, and learns from the server how the commit ended when its
  /// answer is not clear.
  ///
  /// A commit is sent again only when the server says the transaction is
  /// still open: twice in all without a policy, and as many times as the
  /// policy tries reads with one.
  TaskEither<TransactionException, Unit> _settle(
    TransactionId transactionId,
  ) => TaskEither(() async {
    final polls = _retry.match(() => 1, (policy) => policy.attempts);
    final commits = max(2, polls);
    Duration pause(int attempt) => _retry
        .map(
          (policy) => policy.pauseAfter(attempt, random: _random.nextDouble()),
        )
        .getOrElse(() => Duration.zero);
    for (var attempt = 1; ; attempt++) {
      var notReady = false;
      final committed =
          await TaskEither<TransactionException, Unit>.tryCatch(
                () async {
                  await _tablesDB.updateTransaction(
                    transactionId: transactionId.value,
                    commit: true,
                  );
                  return unit;
                },
                (error, stackTrace) {
                  // The answer to a commit of a transaction that has
                  // ended, either way: the status tells which.
                  notReady =
                      error is AppwriteException &&
                      error.type == 'transaction_not_ready';
                  return TransactionException.fromError(error, stackTrace);
                },
              )
              .timedOut(_timeout, TransactionTimedOut.new)
              .observed(_observer, _call('commit', transactionId.value))
              .run();
      switch (committed) {
        case Right():
          return committed;
        case Left(:final value) when !notReady && !_isUnclear(value):
          return committed;
        case Left():
      }
      for (var poll = 1; ; poll++) {
        final status = await _status(transactionId).run();
        switch (status) {
          case Left():
            return Left(TransactionUnconfirmed(transactionId));
          case Right(value: 'committed'):
            return const Right(unit);
          case Right(value: 'failed' || 'rolled_back'):
            return const Left(TransactionRejected(None()));
          case Right(value: 'pending'):
            // Still open: the commit has not been applied. A commit that
            // timed out may still be on its way, so the next one waits;
            // the server takes only one of them, and answers the other
            // that the transaction is not ready.
            if (attempt >= commits) {
              return Left(TransactionUnconfirmed(transactionId));
            }
            await Future<void>.delayed(pause(attempt));
          case Right():
            // Committing, or a status this client does not know: asked
            // again.
            if (poll >= polls) {
              return Left(TransactionUnconfirmed(transactionId));
            }
            await Future<void>.delayed(pause(poll));
            continue;
        }
        break;
      }
    }
  });

  /// Whether a commit that failed so may still have been applied.
  static bool _isUnclear(TransactionException failure) => switch (failure) {
    TransactionNoConnection() ||
    TransactionTimedOut() ||
    TransactionServerError() ||
    TransactionUnexpected() => true,
    _ => false,
  };

  /// The status of the transaction, as the server tells it.
  TaskEither<TransactionException, String> _status(
    TransactionId transactionId,
  ) =>
      TaskEither.tryCatch(
            () => _tablesDB.getTransaction(transactionId: transactionId.value),
            TransactionException.fromError,
          )
          .map((transaction) => transaction.status)
          .timedOut(_timeout, TransactionTimedOut.new)
          .retried(_retry, _observer, _call('status', transactionId.value))
          .observed(_observer, _call('status', transactionId.value));

  /// Tells a write that was applied before from a refusal, by the row
  /// [idempotentBy] creates.
  ///
  /// When the row cannot be read because the server is away, that is the
  /// failure: the write may well be there. Any other failure to read it
  /// leaves [failure] as it was.
  TaskEither<TransactionException, Unit> _confirm(
    TransactionException failure,
    Option<RowOperation> idempotentBy,
  ) => switch ((failure, idempotentBy)) {
    (
      TransactionConflict() || TransactionRejected(),
      Some(value: final marker),
    ) =>
      TaskEither<TransactionException, Unit>.tryCatch(() async {
            await _tablesDB.getRow(
              databaseId: marker.databaseId,
              tableId: marker.tableId,
              rowId: marker.rowId,
            );
            return unit;
          }, TransactionException.fromError)
          .timedOut(_timeout, TransactionTimedOut.new)
          .retried(_retry, _observer, _call('confirm', '$marker'))
          .observed(_observer, _call('confirm', '$marker'))
          .mapLeft(
            (readFailure) => switch (readFailure) {
              TransactionNoConnection() || TransactionTimedOut() => readFailure,
              _ => failure,
            },
          ),
    _ => TaskEither.left(failure),
  };
}

final _random = Random();
