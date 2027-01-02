import 'dart:math';

import 'package:appwrite_typed_core/src/call_retry.dart';
import 'package:appwrite_typed_core/src/call_timeout.dart';
import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:appwrite_typed_core/src/observer.dart';
import 'package:appwrite_typed_core/src/partial_list.dart';
import 'package:appwrite_typed_core/src/query.dart';
import 'package:appwrite_typed_core/src/stored_transactions.dart';
import 'package:appwrite_typed_core/src/transactions.dart';
import 'package:appwrite_typed_core/src/wire.dart';
import 'package:fpdart/fpdart.dart';

/// What a transaction asks of the server, through the `TablesDB` of one
/// SDK. Each package of an SDK implements it over its own `TablesDB`; the
/// steps and what they mean are the same in both.
abstract interface class TransactionServer {
  /// Opens a transaction that lives [timeToLiveSeconds], or as long as the
  /// server allows, and returns its id.
  Future<String> open(int? timeToLiveSeconds);

  /// Adds [operations], as [RowOperation.toMap] gives them, to the
  /// transaction [transactionId].
  Future<void> stage(
    String transactionId,
    List<Map<String, dynamic>> operations,
  );

  /// Commits the transaction [transactionId].
  Future<void> commit(String transactionId);

  /// Rolls the transaction [transactionId] back.
  Future<void> rollBack(String transactionId);

  /// The status of the transaction [transactionId]: `pending`,
  /// `committing`, `committed`, `rolled_back` or `failed`.
  Future<String> status(String transactionId);

  /// Reads the row [rowId]; throws when it cannot.
  Future<void> readRow(String databaseId, String tableId, String rowId);

  /// A page of the transactions that match [queries], as the `Transaction`
  /// models of the SDK give them with `toMap`, and how many match.
  Future<({int total, List<Map<String, dynamic>> transactions})> list(
    List<String> queries, {
    required bool total,
  });

  /// Deletes the transaction [transactionId].
  Future<void> delete(String transactionId);

  /// What [error], thrown by a method here, means.
  TransactionException failure(Object error, StackTrace stackTrace);

  /// What [error], thrown by [list], means.
  ListTransactionsException listFailure(Object error, StackTrace stackTrace);

  /// What [error], thrown by [delete], means.
  DeleteTransactionException deleteFailure(Object error, StackTrace stackTrace);

  /// Whether [error] is the answer to a commit of a transaction that has
  /// ended already, either way.
  bool isNotReady(Object error);
}

/// Runs transactions on a [TransactionServer]: what `TransactionsClient`
/// of `appwrite_typed` and of `appwrite_typed_server` do, written once.
final class TransactionEngine {
  /// Creates a [TransactionEngine]; the arguments are those of
  /// `TransactionsClient`.
  const TransactionEngine(
    this._server, {
    Option<ClientObserver> observer = const Option.none(),
    Option<Duration> timeout = const Some(defaultCallTimeout),
    Option<RetryPolicy> retry = const Option.none(),
  }) : _observer = observer,
       _timeout = timeout,
       _retry = retry;

  final TransactionServer _server;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final Option<RetryPolicy> _retry;

  ClientCall _call(String method, String target) => ClientCall(
    client: 'TransactionsClient',
    method: method,
    targetKind: CallTargetKind.transaction,
    target: target,
  );

  /// As `TransactionsClient.list`.
  TaskEither<ListTransactionsException, PartialList<StoredTransaction>> list({
    List<Filter<StoredTransaction>> where = const [],
    List<Sort<StoredTransaction>> orderBy = const [],
    int limit = 25,
    Option<int> offset = const Option.none(),
    bool countTotal = true,
  }) =>
      TaskEither.tryCatch(
            () => _server.list([
              ...filterQueries(where),
              for (final sort in orderBy) sort.toQuery(),
              WireQuery.limit(limit),
              if (offset case Some(:final value)) WireQuery.offset(value),
            ], total: countTotal),
            _server.listFailure,
          )
          .timedOut(_timeout, ListTransactionsTimedOut.new)
          .retried(_retry, _observer, _call('list', 'all'))
          .observed(_observer, _call('list', 'all'))
          .map(
            (page) =>
                [
                  for (final map in page.transactions)
                    Either.tryCatch(
                      () => StoredTransaction.fromMap(map),
                      (error, stackTrace) => MappingFailure(
                        itemId: '${map[r'$id']}',
                        error: error,
                        stackTrace: stackTrace,
                      ),
                    ),
                ].toPartialList(
                  total: countTotal ? Option.of(page.total) : const None(),
                ),
          );

  /// As `TransactionsClient.delete`.
  TaskEither<DeleteTransactionException, Unit> delete(
    TransactionId transactionId,
  ) =>
      TaskEither.tryCatch(() async {
            await _server.delete(transactionId.value);
            return unit;
          }, _server.deleteFailure)
          .timedOut(_timeout, DeleteTransactionTimedOut.new)
          .observed(_observer, _call('delete', transactionId.value));

  /// As `TransactionsClient.commit`.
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
      if (operation.invalidValue case Some(:final value)) {
        return TaskEither.left(
          TransactionRejected(
            Some(
              'Invalid value: ${value.column}, ${value.problem} in $operation',
            ),
          ),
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

  /// As `TransactionsClient.run`.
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
              (value) =>
                  _settle(transactionId).mapLeft(onException).map((_) => value),
            ),
      );

  TaskEither<TransactionException, TransactionId> _open(
    Option<Duration> timeToLive,
  ) => TaskEither.tryCatch(
    () => _server.open(
      timeToLive.map((duration) => duration.inSeconds).toNullable(),
    ),
    _server.failure,
  ).map(TransactionId.new).timedOut(_timeout, TransactionTimedOut.new);

  TaskEither<TransactionException, TransactionId> _opened(
    Option<Duration> timeToLive,
  ) => _open(timeToLive).observed(_observer, _call('open', 'new'));

  TaskEither<TransactionException, Unit> _stage(
    TransactionId transactionId,
    List<RowOperation> operations,
  ) =>
      TaskEither.tryCatch(() async {
            await _server.stage(transactionId.value, [
              for (final operation in operations) operation.toMap(),
            ]);
            return unit;
          }, _server.failure)
          .timedOut(_timeout, TransactionTimedOut.new)
          .observed(_observer, _call('stage', transactionId.value));

  /// Rolls back, as far as it can: a rollback that fails leaves the
  /// transaction to expire, and the failure before it is what counts.
  Task<Unit> _rollBack(TransactionId transactionId) =>
      TaskEither.tryCatch(() async {
            await _server.rollBack(transactionId.value);
            return unit;
          }, _server.failure)
          .timedOut(_timeout, TransactionTimedOut.new)
          .observed(_observer, _call('rollback', transactionId.value))
          .match((_) => unit, (_) => unit);

  /// Commits, and learns from the server how the commit ended when its
  /// answer is not clear.
  ///
  /// A commit is sent again only when the server says the transaction is
  /// still open: twice in all without a policy, and as many times as the
  /// policy tries reads with one.
  TaskEither<TransactionException, Unit> _settle(TransactionId transactionId) =>
      TaskEither(() async {
        final polls = _retry.match(() => 1, (policy) => policy.attempts);
        final commits = max(2, polls);
        Duration pause(int attempt) => _retry
            .map(
              (policy) =>
                  policy.pauseAfter(attempt, random: _random.nextDouble()),
            )
            .getOrElse(() => Duration.zero);
        for (var attempt = 1; ; attempt++) {
          var notReady = false;
          final committed =
              await TaskEither<TransactionException, Unit>.tryCatch(
                    () async {
                      await _server.commit(transactionId.value);
                      return unit;
                    },
                    (error, stackTrace) {
                      // The answer to a commit of a transaction that has
                      // ended, either way: the status tells which.
                      notReady = _server.isNotReady(error);
                      return _server.failure(error, stackTrace);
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
            () => _server.status(transactionId.value),
            _server.failure,
          )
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
            await _server.readRow(
              marker.databaseId,
              marker.tableId,
              marker.rowId,
            );
            return unit;
          }, _server.failure)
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
