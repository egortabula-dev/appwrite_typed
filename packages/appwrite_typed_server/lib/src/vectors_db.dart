import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_core/internal.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:appwrite_typed_server/src/transactions.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';

/// What an error thrown by reading a document of VectorsDB means.
GetVectorException getVectorExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetVectorNoConnection(),
  AppwriteException(type: 'document_not_found') => const GetVectorNotFound(),
  AppwriteException(code: 401 || 403) => const GetVectorForbidden(),
  AppwriteException(code: 429) => const GetVectorRateLimited(),
  AppwriteException(serverErrorCode: final code?) => GetVectorServerError(code),
  _ => GetVectorUnexpected(error, stackTrace),
};

/// What an error thrown by reading documents of VectorsDB means.
ListVectorsException listVectorsExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const ListVectorsNoConnection(),
  AppwriteException(code: 401 || 403) => const ListVectorsForbidden(),
  AppwriteException(code: 429) => const ListVectorsRateLimited(),
  AppwriteException(code: 400, :final message) => ListVectorsRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => ListVectorsServerError(
    code,
  ),
  _ => ListVectorsUnexpected(error, stackTrace),
};

/// What an error thrown by writing a document of VectorsDB means.
WriteVectorException writeVectorExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const WriteVectorNoConnection(),
  AppwriteException(type: 'document_not_found') => const WriteVectorNotFound(),
  AppwriteException(type: 'document_already_exists') =>
    const WriteVectorAlreadyExists(),
  AppwriteException(code: 401 || 403) => const WriteVectorForbidden(),
  AppwriteException(code: 429) => const WriteVectorRateLimited(),
  AppwriteException(code: 400, :final message) => WriteVectorRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => WriteVectorServerError(
    code,
  ),
  _ => WriteVectorUnexpected(error, stackTrace),
};

/// What an error thrown by deleting a document of VectorsDB means.
DeleteVectorException deleteVectorExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteVectorNoConnection(),
  AppwriteException(type: 'document_not_found') => const DeleteVectorNotFound(),
  AppwriteException(code: 401 || 403) => const DeleteVectorForbidden(),
  AppwriteException(code: 429) => const DeleteVectorRateLimited(),
  AppwriteException(code: 400, :final message) => DeleteVectorRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => DeleteVectorServerError(
    code,
  ),
  _ => DeleteVectorUnexpected(error, stackTrace),
};

/// The documents of VectorsDB through the `VectorsDB` of the SDK: what a
/// [VectorCollection] works on, and its [VectorBulk] with a key.
final class VectorsDBStore implements BulkVectorStore {
  /// Creates a [VectorsDBStore] over [_vectorsDB].
  const VectorsDBStore(this._vectorsDB);

  final VectorsDB _vectorsDB;

  @override
  Future<Map<String, dynamic>> get(
    String databaseId,
    String collectionId,
    String documentId,
  ) async => (await _vectorsDB.getDocument(
    databaseId: databaseId,
    collectionId: collectionId,
    documentId: documentId,
  )).data;

  @override
  Future<({int total, List<Map<String, dynamic>> documents})> list(
    String databaseId,
    String collectionId,
    List<String> queries, {
    required bool total,
  }) async {
    final page = await _vectorsDB.createQuery(
      databaseId: databaseId,
      collectionId: collectionId,
      queries: queries,
      total: total,
    );
    return (
      total: page.total,
      documents: [for (final document in page.documents) document.data],
    );
  }

  @override
  Future<Map<String, dynamic>> create(
    String databaseId,
    String collectionId,
    String documentId,
    Map<String, dynamic> data, {
    List<String>? permissions,
    String? transactionId,
  }) async => (await _vectorsDB.createDocument(
    databaseId: databaseId,
    collectionId: collectionId,
    documentId: documentId,
    data: data,
    permissions: permissions,
    transactionId: transactionId,
  )).data;

  @override
  Future<Map<String, dynamic>> update(
    String databaseId,
    String collectionId,
    String documentId,
    Map<String, dynamic> data, {
    List<String>? permissions,
    String? transactionId,
  }) async => (await _vectorsDB.updateDocument(
    databaseId: databaseId,
    collectionId: collectionId,
    documentId: documentId,
    data: data,
    permissions: permissions,
    transactionId: transactionId,
  )).data;

  @override
  Future<Map<String, dynamic>> upsert(
    String databaseId,
    String collectionId,
    String documentId,
    Map<String, dynamic> data, {
    List<String>? permissions,
    String? transactionId,
  }) async => (await _vectorsDB.upsertDocument(
    databaseId: databaseId,
    collectionId: collectionId,
    documentId: documentId,
    data: data,
    permissions: permissions,
    transactionId: transactionId,
  )).data;

  @override
  Future<void> delete(
    String databaseId,
    String collectionId,
    String documentId, {
    String? transactionId,
  }) => _vectorsDB.deleteDocument(
    databaseId: databaseId,
    collectionId: collectionId,
    documentId: documentId,
    transactionId: transactionId,
  );

  @override
  Future<List<Map<String, dynamic>>> createMany(
    String databaseId,
    String collectionId,
    List<Map<String, dynamic>> documents,
  ) async => [
    for (final document in (await _vectorsDB.createDocuments(
      databaseId: databaseId,
      collectionId: collectionId,
      documents: documents,
    )).documents)
      document.data,
  ];

  @override
  Future<List<Map<String, dynamic>>> upsertMany(
    String databaseId,
    String collectionId,
    List<Map<String, dynamic>> documents,
  ) async => [
    for (final document in (await _vectorsDB.upsertDocuments(
      databaseId: databaseId,
      collectionId: collectionId,
      documents: documents,
    )).documents)
      document.data,
  ];

  @override
  Future<int> updateWhere(
    String databaseId,
    String collectionId,
    Map<String, dynamic> data,
    List<String> queries,
  ) async => (await _vectorsDB.updateDocuments(
    databaseId: databaseId,
    collectionId: collectionId,
    data: data,
    queries: queries,
  )).total;

  @override
  Future<int> deleteWhere(
    String databaseId,
    String collectionId,
    List<String> queries,
  ) async => (await _vectorsDB.deleteDocuments(
    databaseId: databaseId,
    collectionId: collectionId,
    queries: queries,
  )).total;

  @override
  String uniqueId() => ID.unique();

  @override
  GetVectorException getFailure(Object error, StackTrace stackTrace) =>
      getVectorExceptionOf(error, stackTrace);

  @override
  ListVectorsException listFailure(Object error, StackTrace stackTrace) =>
      listVectorsExceptionOf(error, stackTrace);

  @override
  WriteVectorException writeFailure(Object error, StackTrace stackTrace) =>
      writeVectorExceptionOf(error, stackTrace);

  @override
  DeleteVectorException deleteFailure(Object error, StackTrace stackTrace) =>
      deleteVectorExceptionOf(error, stackTrace);
}

/// Runs operations of the clients of VectorsDB collections as one
/// transaction: what `TransactionsClient` does for tables.
///
/// VectorsDB keeps its own transactions, apart from those of TablesDB: a
/// transaction here takes the `operations` and the `staged` writes of
/// VectorsDB collections only, and a row of a table cannot be written in
/// the same one.
class VectorTransactionsClient {
  /// Creates a [VectorTransactionsClient]; the arguments are those of
  /// `TransactionsClient`.
  const VectorTransactionsClient({
    required VectorsDB vectorsDB,
    Option<ClientObserver> observer = const Option.none(),
    Option<Duration> timeout = const Some(defaultCallTimeout),
    Option<RetryPolicy> retry = const Option.none(),
  }) : _vectorsDB = vectorsDB,
       _observer = observer,
       _timeout = timeout,
       _retry = retry;

  final VectorsDB _vectorsDB;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final Option<RetryPolicy> _retry;

  TransactionEngine get _engine => TransactionEngine(
    _Server(_vectorsDB),
    observer: _observer,
    timeout: _timeout,
    retry: _retry,
  );

  /// Applies [operations] together, or none of them, as
  /// `TransactionsClient.commit` does.
  ///
  /// [idempotentBy] is one of the creations in [operations]: when the commit
  /// meets a conflict, that document is read, and if it is there the write
  /// was applied before.
  TaskEither<TransactionException, Unit> commit(
    List<RowOperation> operations, {
    Option<RowOperation> idempotentBy = const Option.none(),
    Option<Duration> timeToLive = const Option.none(),
  }) => _engine.commit(
    operations,
    idempotentBy: idempotentBy,
    timeToLive: timeToLive,
  );

  /// Reads a page of the transactions of VectorsDB, matching every filter
  /// in [where].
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

  /// Deletes the transaction [transactionId], open or ended.
  TaskEither<DeleteTransactionException, Unit> delete(
    TransactionId transactionId,
  ) => _engine.delete(transactionId);

  /// Opens a transaction, runs [body] with its id, and commits when [body]
  /// succeeds, as `TransactionsClient.run` does.
  TaskEither<L, A> run<L, A>({
    required TaskEither<L, A> Function(TransactionId transactionId) body,
    required L Function(TransactionException exception) onException,
    Option<Duration> timeToLive = const Option.none(),
  }) =>
      _engine.run(body: body, onException: onException, timeToLive: timeToLive);
}

/// The steps of a transaction over [VectorsDB].
final class _Server implements TransactionServer {
  const _Server(this._vectorsDB);

  final VectorsDB _vectorsDB;

  @override
  Future<String> open(int? timeToLiveSeconds) async =>
      (await _vectorsDB.createTransaction(ttl: timeToLiveSeconds)).$id;

  @override
  Future<void> stage(
    String transactionId,
    List<Map<String, dynamic>> operations,
  ) => _vectorsDB.createOperations(
    transactionId: transactionId,
    operations: vectorOperationMaps(operations),
  );

  @override
  Future<void> commit(String transactionId) =>
      _vectorsDB.updateTransaction(transactionId: transactionId, commit: true);

  @override
  Future<void> rollBack(String transactionId) => _vectorsDB.updateTransaction(
    transactionId: transactionId,
    rollback: true,
  );

  @override
  Future<String> status(String transactionId) async =>
      (await _vectorsDB.getTransaction(transactionId: transactionId)).status;

  @override
  Future<void> readRow(String databaseId, String tableId, String rowId) =>
      _vectorsDB.getDocument(
        databaseId: databaseId,
        collectionId: tableId,
        documentId: rowId,
      );

  @override
  Future<({int total, List<Map<String, dynamic>> transactions})> list(
    List<String> queries, {
    required bool total,
  }) async {
    final page = await _vectorsDB.listTransactions(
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
      _vectorsDB.deleteTransaction(transactionId: transactionId);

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
