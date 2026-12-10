import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_core/internal.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';

/// What an error thrown by a call of a transaction means.
TransactionException transactionExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const TransactionNoConnection(),
  AppwriteException(type: 'transaction_conflict') =>
    const TransactionConflict(),
  AppwriteException(type: 'transaction_expired') => const TransactionExpired(),
  AppwriteException(type: 'transaction_limit_exceeded') =>
    const TransactionLimitExceeded(),
  AppwriteException(code: 401 || 403) => const TransactionForbidden(),
  AppwriteException(code: 429) => const TransactionRateLimited(),
  AppwriteException(code: 400, :final message) ||
  AppwriteException(
    type: 'row_not_found',
    :final message,
  ) => TransactionRejected(Option.fromNullable(message)),
  AppwriteException(serverErrorCode: final code?) => TransactionServerError(
    code,
  ),
  _ => TransactionUnexpected(error, stackTrace),
};

/// What an error thrown by reading a page of transactions means.
ListTransactionsException listTransactionsExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const ListTransactionsNoConnection(),
  AppwriteException(code: 401 || 403) => const ListTransactionsForbidden(),
  AppwriteException(code: 429) => const ListTransactionsRateLimited(),
  AppwriteException(code: 400, :final message) => ListTransactionsRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    ListTransactionsServerError(code),
  _ => ListTransactionsUnexpected(error, stackTrace),
};

/// What an error thrown by deleting a transaction means.
DeleteTransactionException deleteTransactionExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteTransactionNoConnection(),
  AppwriteException(type: 'transaction_not_found') =>
    const DeleteTransactionNotFound(),
  AppwriteException(code: 401 || 403) => const DeleteTransactionForbidden(),
  AppwriteException(code: 429) => const DeleteTransactionRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    DeleteTransactionServerError(code),
  _ => DeleteTransactionUnexpected(error, stackTrace),
};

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
  // Private named parameters are Dart 3.12, newer than a server package.
  const TransactionsClient({
    required TablesDB tablesDB,
    Option<ClientObserver> observer = const Option.none(),
    Option<Duration> timeout = const Some(defaultCallTimeout),
    Option<RetryPolicy> retry = const Option.none(),
  }) : _tablesDB = tablesDB,
       _observer = observer,
       _timeout = timeout,
       _retry = retry;

  final TablesDB _tablesDB;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final Option<RetryPolicy> _retry;

  TransactionEngine get _engine => TransactionEngine(
    _Server(_tablesDB),
    observer: _observer,
    timeout: _timeout,
    retry: _retry,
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
  }) => _engine.commit(
    operations,
    idempotentBy: idempotentBy,
    timeToLive: timeToLive,
  );

  /// Reads a page of every transaction of the project, matching every filter in
  /// [where]: `TransactionFields` names what they can be filtered and sorted
  /// by. The server keeps ended transactions too, until they are deleted.
  ///
  /// A page goes on with [offset]: the server cannot start a page after a
  /// transaction.
  TaskEither<ListTransactionsException, PartialList<StoredTransaction>> list({
    List<Filter<StoredTransaction>> where = const [],
    List<Sort<StoredTransaction>> orderBy = const [],
    int limit = 25,
    Option<int> offset = const Option.none(),
    bool countTotal = true,
  }) => _engine.list(
    where: where,
    orderBy: orderBy,
    limit: limit,
    offset: offset,
    countTotal: countTotal,
  );

  /// Deletes the transaction [transactionId], open or ended. An open one
  /// is dropped with its operations, which are never applied.
  TaskEither<DeleteTransactionException, Unit> delete(
    TransactionId transactionId,
  ) => _engine.delete(transactionId);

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
  }) =>
      _engine.run(body: body, onException: onException, timeToLive: timeToLive);
}

/// The steps of a transaction over [TablesDB].
final class _Server implements TransactionServer {
  const _Server(this._tablesDB);

  final TablesDB _tablesDB;

  @override
  Future<String> open(int? timeToLiveSeconds) async =>
      (await _tablesDB.createTransaction(ttl: timeToLiveSeconds)).$id;

  @override
  Future<void> stage(
    String transactionId,
    List<Map<String, dynamic>> operations,
  ) => _tablesDB.createOperations(
    transactionId: transactionId,
    operations: operations,
  );

  @override
  Future<void> commit(String transactionId) =>
      _tablesDB.updateTransaction(transactionId: transactionId, commit: true);

  @override
  Future<void> rollBack(String transactionId) =>
      _tablesDB.updateTransaction(transactionId: transactionId, rollback: true);

  @override
  Future<String> status(String transactionId) async =>
      (await _tablesDB.getTransaction(transactionId: transactionId)).status;

  @override
  Future<void> readRow(String databaseId, String tableId, String rowId) =>
      _tablesDB.getRow(databaseId: databaseId, tableId: tableId, rowId: rowId);

  @override
  Future<({int total, List<Map<String, dynamic>> transactions})> list(
    List<String> queries, {
    required bool total,
  }) async {
    final page = await _tablesDB.listTransactions(
      queries: queries,
      total: total,
    );
    return (
      total: page.total,
      transactions: [
        for (final transaction in page.transactions) transaction.toMap(),
      ],
    );
  }

  @override
  Future<void> delete(String transactionId) =>
      _tablesDB.deleteTransaction(transactionId: transactionId);

  @override
  TransactionException failure(Object error, StackTrace stackTrace) =>
      transactionExceptionOf(error, stackTrace);

  @override
  ListTransactionsException listFailure(Object error, StackTrace stackTrace) =>
      listTransactionsExceptionOf(error, stackTrace);

  @override
  DeleteTransactionException deleteFailure(
    Object error,
    StackTrace stackTrace,
  ) => deleteTransactionExceptionOf(error, stackTrace);

  @override
  bool isNotReady(Object error) =>
      error is AppwriteException && error.type == 'transaction_not_ready';
}
