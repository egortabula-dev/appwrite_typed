import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

/// A transaction as the server describes it, with [status].
models.Transaction _transaction(String status) => models.Transaction.fromMap({
  r'$id': 't1',
  r'$createdAt': '2026-12-09T00:00:00.000+00:00',
  r'$updatedAt': '2026-12-09T00:00:00.000+00:00',
  'status': status,
  'operations': 0,
  'expiresAt': '2026-12-09T00:05:00.000+00:00',
});

/// The TablesDB of dart_appwrite with the calls of a transaction written
/// down, and a commit that fails with [commitError] when it is given.
class _FakeTablesDB implements TablesDB {
  _FakeTablesDB({this.commitError, this.error});

  final Object? commitError;

  /// What listing and deleting throw, when it is given.
  final Object? error;
  final calls = <String>[];
  List<String>? queries;

  @override
  Future<models.TransactionList> listTransactions({
    List<String>? queries,
    bool? total,
  }) async {
    calls.add('list total=$total');
    this.queries = queries;
    if (error case final error?) throw error;
    return models.TransactionList(
      total: 2,
      transactions: [
        _transaction('rolled_back'),
        models.Transaction.fromMap({
          ..._transaction('pending').toMap(),
          r'$id': 't2',
          'expiresAt': 'not a date',
        }),
      ],
    );
  }

  @override
  Future<dynamic> deleteTransaction({required String transactionId}) async {
    calls.add('delete $transactionId');
    if (error case final error?) throw error;
  }

  @override
  Future<models.Transaction> createTransaction({int? ttl}) async {
    calls.add('open ttl=$ttl');
    return _transaction('pending');
  }

  @override
  Future<models.Transaction> createOperations({
    required String transactionId,
    // The SDK declares it so.
    // ignore: strict_raw_type
    List<Map>? operations,
  }) async {
    calls.add(
      'stage $transactionId '
      '${operations!.map((operation) => operation['action']).join(',')}',
    );
    return _transaction('pending');
  }

  @override
  Future<models.Transaction> updateTransaction({
    required String transactionId,
    bool? commit,
    bool? rollback,
  }) async {
    calls.add('${commit ?? false ? 'commit' : 'rollback'} $transactionId');
    if (commit ?? false) {
      if (commitError case final error?) throw error;
    }
    return _transaction(commit ?? false ? 'committed' : 'rolled_back');
  }

  @override
  Future<models.Transaction> getTransaction({
    required String transactionId,
  }) async {
    calls.add('status $transactionId');
    return _transaction('committed');
  }

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

const _delete = RowOperation.delete(
  databaseId: 'db',
  tableId: 'products',
  rowId: 'p1',
);

void main() {
  test('commit opens a transaction, stages the operations in one request '
      'and commits', () async {
    // Arrange
    final tablesDB = _FakeTablesDB();

    // Act
    final result = await TransactionsClient(tablesDB: tablesDB).commit([
      _delete,
      _delete,
    ], timeToLive: const Some(Duration(minutes: 1))).run();

    // Assert
    expect(result, const Right<TransactionException, Unit>(unit));
    expect(tablesDB.calls, [
      'open ttl=60',
      'stage t1 delete,delete',
      'commit t1',
    ]);
  });

  test('run rolls back when the body fails, and keeps its failure', () async {
    // Arrange
    final tablesDB = _FakeTablesDB();

    // Act
    final result = await TransactionsClient(tablesDB: tablesDB)
        .run<String, Unit>(
          body: (id) => TaskEither.left('stop ${id.value}'),
          onException: (exception) => '$exception',
        )
        .run();

    // Assert
    expect(result, const Left<String, Unit>('stop t1'));
    expect(tablesDB.calls, ['open ttl=null', 'rollback t1']);
  });

  test('a commit whose answer is lost is confirmed by the status', () async {
    // Arrange: the server is not reached when the commit is answered
    final tablesDB = _FakeTablesDB(
      commitError: AppwriteException('ClientException: Connection reset'),
    );

    // Act
    final result = await TransactionsClient(
      tablesDB: tablesDB,
    ).commit([_delete]).run();

    // Assert
    expect(result, const Right<TransactionException, Unit>(unit));
    expect(tablesDB.calls.last, 'status t1');
  });

  test('the errors of dart_appwrite are read as the failures of a '
      'transaction', () {
    for (final (error, matcher) in [
      (
        AppwriteException('Conflict', 409, 'transaction_conflict'),
        isA<TransactionConflict>(),
      ),
      (
        AppwriteException('Expired', 400, 'transaction_expired'),
        isA<TransactionExpired>(),
      ),
      (
        AppwriteException('No', 401, 'user_unauthorized'),
        isA<TransactionForbidden>(),
      ),
      (
        AppwriteException('Bad', 400, 'general_argument_invalid'),
        isA<TransactionRejected>(),
      ),
      (AppwriteException('Slow', 429), isA<TransactionRateLimited>()),
      (StateError('bug'), isA<TransactionUnexpected>()),
    ]) {
      expect(
        transactionExceptionOf(error, StackTrace.current),
        matcher,
        reason: '$error',
      );
    }
  });

  group('list', () {
    test('asks for a page with the filters, sorts, limit and offset, and '
        'reads each transaction on its own', () async {
      // Arrange
      final tablesDB = _FakeTablesDB();

      // Act
      final page = await TransactionsClient(tablesDB: tablesDB)
          .list(
            where: [TransactionFields.state.equal(TransactionState.rolledBack)],
            orderBy: [TransactionFields.createdAt.desc],
            limit: 2,
            offset: const Some(4),
          )
          .run();

      // Assert
      final list = page.getOrElse((failure) => fail('$failure'));
      expect(tablesDB.queries, [
        Query.equal('status', 'rolled_back'),
        Query.orderDesc(r'$createdAt'),
        Query.limit(2),
        Query.offset(4),
      ]);
      expect(tablesDB.calls, ['list total=true']);
      expect(list.items.single.id, const TransactionId('t1'));
      expect(list.items.single.state, TransactionState.rolledBack);
      expect(list.failures.single.itemId, 't2');
      expect(list.total, const Some(2));
    });

    for (final (error, matcher) in [
      (
        AppwriteException('Bad', 400, 'general_argument_invalid'),
        isA<ListTransactionsRejected>(),
      ),
      (
        AppwriteException('No', 401, 'general_unauthorized_scope'),
        isA<ListTransactionsForbidden>(),
      ),
      (AppwriteException('Slow', 429), isA<ListTransactionsRateLimited>()),
      (
        AppwriteException('Down', 500, 'general_unknown', ''),
        isA<ListTransactionsServerError>(),
      ),
      (
        AppwriteException('SocketException: Connection refused'),
        isA<ListTransactionsNoConnection>(),
      ),
      (StateError('odd'), isA<ListTransactionsUnexpected>()),
    ]) {
      test('makes ${error.runtimeType} '
          '${matcher.describe(StringDescription())}', () async {
        // Act
        final result = await TransactionsClient(
          tablesDB: _FakeTablesDB(error: error),
        ).list().run();

        // Assert
        expect(result.getLeft().toNullable(), matcher);
      });
    }
  });

  group('delete', () {
    test('deletes the transaction', () async {
      // Arrange
      final tablesDB = _FakeTablesDB();

      // Act
      final result = await TransactionsClient(
        tablesDB: tablesDB,
      ).delete(const TransactionId('t1')).run();

      // Assert
      expect(result, const Right<DeleteTransactionException, Unit>(unit));
      expect(tablesDB.calls, ['delete t1']);
    });

    for (final (error, matcher) in [
      (
        AppwriteException('No', 404, 'transaction_not_found'),
        isA<DeleteTransactionNotFound>(),
      ),
      (
        AppwriteException('No', 401, 'general_unauthorized_scope'),
        isA<DeleteTransactionForbidden>(),
      ),
      (AppwriteException('Slow', 429), isA<DeleteTransactionRateLimited>()),
      (
        AppwriteException('Down', 503, '', ''),
        isA<DeleteTransactionServerError>(),
      ),
      (
        AppwriteException('SocketException: Connection refused'),
        isA<DeleteTransactionNoConnection>(),
      ),
      (StateError('odd'), isA<DeleteTransactionUnexpected>()),
    ]) {
      test('makes ${error.runtimeType} '
          '${matcher.describe(StringDescription())}', () async {
        // Act
        final result = await TransactionsClient(
          tablesDB: _FakeTablesDB(error: error),
        ).delete(const TransactionId('t1')).run();

        // Assert
        expect(result.getLeft().toNullable(), matcher);
      });
    }
  });
}
