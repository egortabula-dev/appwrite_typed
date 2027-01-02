import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockTablesDB extends Mock implements TablesDB {}

Transaction _transaction(String status) => Transaction(
  $id: 'tx-1',
  $createdAt: '',
  $updatedAt: '',
  status: status,
  operations: 0,
  expiresAt: '',
);

void main() {
  late _MockTablesDB tablesDB;
  late TransactionsClient transactions;

  setUp(() {
    tablesDB = _MockTablesDB();
    transactions = TransactionsClient(tablesDB: tablesDB);
    when(
      () => tablesDB.createTransaction(ttl: any(named: 'ttl')),
    ).thenAnswer((_) async => _transaction('pending'));
    when(
      () => tablesDB.updateTransaction(
        transactionId: any(named: 'transactionId'),
        commit: any(named: 'commit'),
        rollback: any(named: 'rollback'),
      ),
    ).thenAnswer((_) async => _transaction('committed'));
  });

  TaskEither<String, int> run(
    TaskEither<String, int> Function(TransactionId) body,
  ) => transactions.run(body: body, onException: (e) => 'transaction: $e');

  group('TransactionsClient.run', () {
    test('commits when the body succeeds and returns its value', () async {
      // Act
      final result = await run((tx) => TaskEither.of(tx.value.length)).run();

      // Assert
      expect(result, const Right<String, int>(4));
      verify(
        () => tablesDB.updateTransaction(transactionId: 'tx-1', commit: true),
      ).called(1);
    });

    test('rolls back and keeps the failure when the body fails', () async {
      // Act
      final result = await run((_) => TaskEither.left('no stock')).run();

      // Assert
      expect(result, const Left<String, int>('no stock'));
      verify(
        () => tablesDB.updateTransaction(transactionId: 'tx-1', rollback: true),
      ).called(1);
      verifyNever(
        () => tablesDB.updateTransaction(
          transactionId: any(named: 'transactionId'),
          commit: true,
        ),
      );
    });

    test('keeps the failure of the body when the rollback fails too', () async {
      // Arrange
      when(
        () => tablesDB.updateTransaction(transactionId: 'tx-1', rollback: true),
      ).thenThrow(AppwriteException('', 500));

      // Act
      final result = await run((_) => TaskEither.left('no stock')).run();

      // Assert
      expect(result, const Left<String, int>('no stock'));
    });

    test('does not run the body when the transaction cannot open', () async {
      // Arrange
      when(
        () => tablesDB.createTransaction(ttl: any(named: 'ttl')),
      ).thenThrow(AppwriteException('', 401));
      var ran = false;

      // Act
      final result = await run((_) {
        ran = true;
        return TaskEither.of(1);
      }).run();

      // Assert
      expect(
        result,
        const Left<String, int>(
          'transaction: '
          'TransactionForbidden()',
        ),
      );
      expect(ran, isFalse);
    });

    test('passes the time to live in seconds', () async {
      // Act
      await transactions
          .run<String, int>(
            body: (_) => TaskEither.of(1),
            onException: (e) => '$e',
            timeToLive: const Option.of(Duration(minutes: 2)),
          )
          .run();

      // Assert
      verify(() => tablesDB.createTransaction(ttl: 120)).called(1);
    });

    test('opens a new transaction on every run', () async {
      // Arrange
      final task = run((_) => TaskEither.of(1));

      // Act
      await task.run();
      await task.run();

      // Assert
      verify(
        () => tablesDB.createTransaction(ttl: any(named: 'ttl')),
      ).called(2);
    });
  });

  group('a commit that fails', () {
    Future<Either<String, int>> commitFailing(AppwriteException error) {
      when(
        () => tablesDB.updateTransaction(transactionId: 'tx-1', commit: true),
      ).thenThrow(error);
      return run((_) => TaskEither.of(1)).run();
    }

    test('is a conflict when a row changed outside', () async {
      expect(
        await commitFailing(AppwriteException('', 409, 'transaction_conflict')),
        const Left<String, int>('transaction: TransactionConflict()'),
      );
    });

    test('is a rejection when staged data is wrong', () async {
      expect(
        await commitFailing(
          AppwriteException('bad views', 400, 'document_invalid_structure'),
        ),
        const Left<String, int>(
          'transaction: TransactionRejected(message: Some(bad views))',
        ),
      );
    });

    test('is expired when the transaction outlived its time', () async {
      expect(
        await commitFailing(AppwriteException('', 410, 'transaction_expired')),
        const Left<String, int>('transaction: TransactionExpired()'),
      );
    });
  });

  group('TransactionsClient limits and observer', () {
    test('fails with TimedOut when the server does not answer', () async {
      // Arrange
      when(
        () => tablesDB.createTransaction(ttl: any(named: 'ttl')),
      ).thenAnswer(
        (_) => Future.delayed(
          const Duration(seconds: 5),
          () => _transaction('pending'),
        ),
      );
      final limited = TransactionsClient(
        tablesDB: tablesDB,
        timeout: const Some(Duration(milliseconds: 20)),
      );

      // Act
      final result = await limited
          .run<TransactionException, int>(
            body: (_) => TaskEither.of(1),
            onException: (exception) => exception,
          )
          .run();

      // Assert
      expect(
        result.getLeft().toNullable(),
        isA<TransactionTimedOut>(),
      );
    });

    test('tells the observer about the opening and the commit', () async {
      // Arrange
      final lines = <String>[];
      final observed = TransactionsClient(
        tablesDB: tablesDB,
        observer: Some(LineObserver(lines.add)),
      );

      // Act
      await observed
          .run<String, int>(
            body: (_) => TaskEither.of(1),
            onException: (exception) => '$exception',
          )
          .run();

      // Assert
      expect(lines.where((line) => line.startsWith('→')), [
        '→ TransactionsClient.open(transaction new)',
        '→ TransactionsClient.commit(transaction tx-1)',
      ]);
    });
  });

  group('TransactionsClient.commit', () {
    final lost = AppwriteException('Connection refused');
    final message = RowOperation.create(
      databaseId: 'db',
      tableId: 'messages',
      rowId: 'm-1',
      data: const {'text': 'hi'},
      permissions: const ['read("any")'],
    );
    final preview = RowOperation.update(
      databaseId: 'db',
      tableId: 'chats',
      rowId: 'c-1',
      data: const {'last': 'hi'},
    );

    void stage() => when(
      () => tablesDB.createOperations(
        transactionId: any(named: 'transactionId'),
        operations: any(named: 'operations'),
      ),
    ).thenAnswer((_) async => _transaction('pending'));

    void commitThrows(List<Exception> errors) {
      final queue = [...errors];
      when(
        () => tablesDB.updateTransaction(transactionId: 'tx-1', commit: true),
      ).thenAnswer((_) async {
        if (queue.isEmpty) return _transaction('committed');
        throw queue.removeAt(0);
      });
    }

    void status(List<Object> answers) {
      final queue = [...answers];
      when(
        () => tablesDB.getTransaction(transactionId: 'tx-1'),
      ).thenAnswer((_) async {
        final answer = queue.length > 1 ? queue.removeAt(0) : queue.first;
        if (answer is String) return _transaction(answer);
        throw answer as Exception;
      });
    }

    void markerRow({Exception? error}) =>
        when(
          () => tablesDB.getRow(
            databaseId: 'db',
            tableId: 'messages',
            rowId: 'm-1',
          ),
        ).thenAnswer((_) async {
          if (error != null) throw error;
          return Row(
            $id: 'm-1',
            $sequence: '1',
            $tableId: 'messages',
            $databaseId: 'db',
            $createdAt: '',
            $updatedAt: '',
            $permissions: const [],
            data: const {},
          );
        });

    setUp(stage);

    Future<Either<TransactionException, Unit>> commit({
      TransactionsClient? client,
      bool idempotent = false,
    }) => (client ?? transactions).commit(
      [message, preview],
      idempotentBy: idempotent ? Some(message) : const None(),
    ).run();

    void expectCommits(int times) => verify(
      () => tablesDB.updateTransaction(transactionId: 'tx-1', commit: true),
    ).called(times);

    test('sends every operation in one request and commits', () async {
      // Act
      final result = await commit();

      // Assert
      expect(result, const Right<TransactionException, Unit>(unit));
      final sent =
          verify(
                () => tablesDB.createOperations(
                  transactionId: 'tx-1',
                  operations: captureAny(named: 'operations'),
                ),
              ).captured.single
              as List<Map<dynamic, dynamic>>;
      expect(sent, [
        {
          'action': 'create',
          'databaseId': 'db',
          'tableId': 'messages',
          'rowId': 'm-1',
          'data': {
            'text': 'hi',
            r'$permissions': ['read("any")'],
          },
        },
        {
          'action': 'update',
          'databaseId': 'db',
          'tableId': 'chats',
          'rowId': 'c-1',
          'data': {'last': 'hi'},
        },
      ]);
      expectCommits(1);
    });

    test('sends nothing for no operations', () async {
      // Act
      final result = await transactions.commit(const []).run();

      // Assert
      expect(result, const Right<TransactionException, Unit>(unit));
      verifyNever(() => tablesDB.createTransaction(ttl: any(named: 'ttl')));
    });

    test('refuses an invalid operator before sending', () async {
      // Act
      final result = await transactions.commit([
        RowOperation.update(
          databaseId: 'db',
          tableId: 'chats',
          rowId: 'c-1',
          data: const {},
          operators: [
            const NumOperators<Object, int>('unread').divide(0),
          ],
        ),
      ]).run();

      // Assert
      expect(
        result.getLeft().toNullable().toString(),
        'TransactionRejected(message: Some(Invalid operator: '
        'OperatorZeroDivisor(unread) in update chats/c-1))',
      );
      verifyNever(() => tablesDB.createTransaction(ttl: any(named: 'ttl')));
    });

    test('refuses a value the server would refuse before sending', () async {
      // Act
      final result = await transactions.commit([
        RowOperation.create(
          databaseId: 'db',
          tableId: 'chats',
          rowId: 'c-1',
          data: const {'title': 'long'},
          permissions: const [],
          invalidValues: const [
            InvalidValue('title', ValueTooLong(length: 4, maxLength: 3)),
          ],
        ),
      ]).run();

      // Assert
      expect(
        result.getLeft().toNullable().toString(),
        allOf(
          startsWith('TransactionRejected(message: Some(Invalid value: title'),
          endsWith('in create chats/c-1))'),
        ),
      );
      verifyNever(() => tablesDB.createTransaction(ttl: any(named: 'ttl')));
    });

    test('refuses an update that changes nothing before sending', () async {
      // Act
      final result = await transactions.commit([
        RowOperation.update(
          databaseId: 'db',
          tableId: 'chats',
          rowId: 'c-1',
          data: const {},
        ),
      ]).run();

      // Assert
      expect(
        result.getLeft().toNullable().toString(),
        'TransactionRejected(message: Some(Nothing to update: '
        'update chats/c-1))',
      );
      verifyNever(() => tablesDB.createTransaction(ttl: any(named: 'ttl')));
    });

    test('rolls back when the server refuses the operations', () async {
      // Arrange
      when(
        () => tablesDB.createOperations(
          transactionId: any(named: 'transactionId'),
          operations: any(named: 'operations'),
        ),
      ).thenThrow(
        AppwriteException('', 400, 'transaction_limit_exceeded'),
      );

      // Act
      final result = await commit();

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionLimitExceeded>());
      verify(
        () => tablesDB.updateTransaction(transactionId: 'tx-1', rollback: true),
      ).called(1);
      verifyNever(
        () => tablesDB.updateTransaction(transactionId: 'tx-1', commit: true),
      );
    });

    test('starts over in a new transaction when the operations got no '
        'answer and a policy is given', () async {
      // Arrange
      var calls = 0;
      when(
        () => tablesDB.createOperations(
          transactionId: any(named: 'transactionId'),
          operations: any(named: 'operations'),
        ),
      ).thenAnswer((_) async {
        if (calls++ == 0) throw lost;
        return _transaction('pending');
      });
      final retrying = TransactionsClient(
        tablesDB: tablesDB,
        retry: const Some(RetryPolicy(firstPause: Duration.zero)),
      );

      // Act
      final result = await commit(client: retrying);

      // Assert
      expect(result, const Right<TransactionException, Unit>(unit));
      verify(
        () => tablesDB.createTransaction(ttl: any(named: 'ttl')),
      ).called(2);
      expectCommits(1);
    });

    test('is a conflict without idempotentBy', () async {
      // Arrange
      commitThrows([AppwriteException('', 409, 'transaction_conflict')]);

      // Act
      final result = await commit();

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionConflict>());
      verifyNever(
        () => tablesDB.getRow(
          databaseId: any(named: 'databaseId'),
          tableId: any(named: 'tableId'),
          rowId: any(named: 'rowId'),
        ),
      );
    });

    test('is a success when the conflict is the write done before', () async {
      // Arrange
      commitThrows([AppwriteException('', 409, 'transaction_conflict')]);
      markerRow();

      // Act
      final result = await commit(idempotent: true);

      // Assert
      expect(result, const Right<TransactionException, Unit>(unit));
    });

    test('is a conflict when the row of idempotentBy is not there', () async {
      // Arrange
      commitThrows([AppwriteException('', 409, 'transaction_conflict')]);
      markerRow(error: AppwriteException('', 404, 'row_not_found'));

      // Act
      final result = await commit(idempotent: true);

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionConflict>());
    });

    test('says the server is away when the row of idempotentBy cannot be '
        'read', () async {
      // Arrange
      commitThrows([AppwriteException('', 409, 'transaction_conflict')]);
      markerRow(error: lost);

      // Act
      final result = await commit(idempotent: true);

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionNoConnection>());
    });

    test('is a success when the lost commit went through', () async {
      // Arrange
      commitThrows([lost]);
      status(['committed']);

      // Act
      final result = await commit();

      // Assert
      expect(result, const Right<TransactionException, Unit>(unit));
      expectCommits(1);
    });

    test('reads the status when the server says the transaction is not '
        'ready', () async {
      // Arrange
      commitThrows([
        AppwriteException('', 400, 'transaction_not_ready'),
      ]);
      status(['committed']);

      // Act
      final result = await commit();

      // Assert
      expect(result, const Right<TransactionException, Unit>(unit));
    });

    test(
      'commits again when the lost commit did not reach the server',
      () async {
        // Arrange
        commitThrows([lost]);
        status(['pending']);

        // Act
        final result = await commit();

        // Assert
        expect(result, const Right<TransactionException, Unit>(unit));
        expectCommits(2);
      },
    );

    test('is unconfirmed when the commit is lost again', () async {
      // Arrange
      commitThrows([lost, lost]);
      status(['pending']);

      // Act
      final result = await commit();

      // Assert
      expect(
        result.getLeft().toNullable(),
        isA<TransactionUnconfirmed>().having(
          (failure) => failure.transactionId,
          'transactionId',
          const TransactionId('tx-1'),
        ),
      );
      expectCommits(2);
    });

    test('is unconfirmed when the server is still committing', () async {
      // Arrange
      commitThrows([lost]);
      status(['committing']);

      // Act
      final result = await commit();

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionUnconfirmed>());
      expectCommits(1);
    });

    test('waits for a commit in progress when a policy is given', () async {
      // Arrange
      commitThrows([lost]);
      status(['committing', 'committed']);
      final retrying = TransactionsClient(
        tablesDB: tablesDB,
        retry: const Some(RetryPolicy(firstPause: Duration.zero)),
      );

      // Act
      final result = await commit(client: retrying);

      // Assert
      expect(result, const Right<TransactionException, Unit>(unit));
      expectCommits(1);
    });

    test('is unconfirmed when the status cannot be read', () async {
      // Arrange
      commitThrows([lost]);
      status([lost]);

      // Act
      final result = await commit();

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionUnconfirmed>());
    });

    test('is rejected without a reason when the lost commit failed', () async {
      // Arrange
      commitThrows([lost]);
      status(['failed']);

      // Act
      final result = await commit();

      // Assert
      expect(
        result.getLeft().toNullable().toString(),
        'TransactionRejected(message: None)',
      );
    });

    test('is a success when the lost commit failed on the write done '
        'before', () async {
      // Arrange
      commitThrows([lost]);
      status(['failed']);
      markerRow();

      // Act
      final result = await commit(idempotent: true);

      // Assert
      expect(result, const Right<TransactionException, Unit>(unit));
    });

    test('is expired when the transaction ended before the second '
        'commit', () async {
      // Arrange
      commitThrows([
        lost,
        AppwriteException('', 410, 'transaction_expired'),
      ]);
      status(['pending']);

      // Act
      final result = await commit();

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionExpired>());
    });

    test('does not read the status when the server refused the data', () async {
      // Arrange
      commitThrows([
        AppwriteException('too big', 400, 'attribute_limit_exceeded'),
      ]);

      // Act
      final result = await commit();

      // Assert
      expect(
        result.getLeft().toNullable().toString(),
        'TransactionRejected(message: Some(too big))',
      );
      verifyNever(
        () => tablesDB.getTransaction(
          transactionId: any(named: 'transactionId'),
        ),
      );
    });

    test('tells the observer about every step', () async {
      // Arrange
      commitThrows([lost]);
      status(['committed']);
      final lines = <String>[];
      final observed = TransactionsClient(
        tablesDB: tablesDB,
        observer: Some(LineObserver(lines.add)),
      );

      // Act
      await commit(client: observed);

      // Assert
      expect(lines.where((line) => line.startsWith('→')), [
        '→ TransactionsClient.open(transaction new)',
        '→ TransactionsClient.stage(transaction tx-1)',
        '→ TransactionsClient.commit(transaction tx-1)',
        '→ TransactionsClient.status(transaction tx-1)',
      ]);
    });

    test('a repeat that meets a deleted row is a success when the row of '
        'idempotentBy is there', () async {
      // Arrange
      when(
        () => tablesDB.createOperations(
          transactionId: any(named: 'transactionId'),
          operations: any(named: 'operations'),
        ),
      ).thenThrow(AppwriteException('gone', 404, 'row_not_found'));
      markerRow();

      // Act
      final result = await commit(idempotent: true);

      // Assert
      expect(result, const Right<TransactionException, Unit>(unit));
    });

    test('a refusal with a reason is checked by the row of idempotentBy '
        'too', () async {
      // Arrange
      commitThrows([
        AppwriteException('too big', 400, 'attribute_limit_exceeded'),
      ]);
      markerRow(error: AppwriteException('', 404, 'row_not_found'));

      // Act
      final result = await commit(idempotent: true);

      // Assert
      expect(
        result.getLeft().toNullable().toString(),
        'TransactionRejected(message: Some(too big))',
      );
    });

    test('keeps the refusal when the row of idempotentBy is not '
        'allowed', () async {
      // Arrange
      commitThrows([AppwriteException('', 409, 'transaction_conflict')]);
      markerRow(error: AppwriteException('', 403, 'user_unauthorized'));

      // Act
      final result = await commit(idempotent: true);

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionConflict>());
    });

    test('refuses idempotentBy that is not a creation of the commit', () async {
      // Act
      final result = await transactions.commit([
        message,
        preview,
      ], idempotentBy: Some(preview)).run();

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionRejected>());
      verifyNever(() => tablesDB.createTransaction(ttl: any(named: 'ttl')));
    });

    test('rolls back and says so when the operations got no answer', () async {
      // Arrange
      when(
        () => tablesDB.createOperations(
          transactionId: any(named: 'transactionId'),
          operations: any(named: 'operations'),
        ),
      ).thenThrow(lost);

      // Act
      final result = await commit();

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionNoConnection>());
      verify(
        () => tablesDB.updateTransaction(transactionId: 'tx-1', rollback: true),
      ).called(1);
    });

    test('reads the status after an error of the server', () async {
      // Arrange
      commitThrows([AppwriteException('', 500, 'general_server_error')]);
      status(['committed']);

      // Act
      final result = await commit();

      // Assert
      expect(result, const Right<TransactionException, Unit>(unit));
    });

    test('commits again when the server says not ready and the status is '
        'pending', () async {
      // Arrange
      commitThrows([AppwriteException('', 400, 'transaction_not_ready')]);
      status(['pending']);

      // Act
      final result = await commit();

      // Assert
      expect(result, const Right<TransactionException, Unit>(unit));
      expectCommits(2);
    });

    test('is unconfirmed when the status is refused', () async {
      // Arrange
      commitThrows([lost]);
      status([AppwriteException('', 401, 'user_unauthorized')]);

      // Act
      final result = await commit();

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionUnconfirmed>());
    });

    test('is unconfirmed when the status is one it does not know', () async {
      // Arrange
      commitThrows([lost]);
      status(['archived']);

      // Act
      final result = await commit();

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionUnconfirmed>());
    });

    test('commits as many times as the policy tries', () async {
      // Arrange
      commitThrows([lost, lost, lost, lost]);
      status(['pending']);
      final retrying = TransactionsClient(
        tablesDB: tablesDB,
        retry: const Some(RetryPolicy(firstPause: Duration.zero)),
      );

      // Act
      final result = await commit(client: retrying);

      // Assert
      expect(result.getLeft().toNullable(), isA<TransactionUnconfirmed>());
      expectCommits(3);
    });

    test('tells the observer of a new transaction as a repeat of the '
        'opening', () async {
      // Arrange
      var calls = 0;
      when(
        () => tablesDB.createOperations(
          transactionId: any(named: 'transactionId'),
          operations: any(named: 'operations'),
        ),
      ).thenAnswer((_) async {
        if (calls++ == 0) throw lost;
        return _transaction('pending');
      });
      final lines = <String>[];
      final retrying = TransactionsClient(
        tablesDB: tablesDB,
        observer: Some(LineObserver(lines.add)),
        retry: const Some(RetryPolicy(firstPause: Duration.zero)),
      );

      // Act
      await commit(client: retrying);

      // Assert
      expect(lines.where((line) => line.startsWith('↻')), hasLength(1));
      expect(
        lines.firstWhere((line) => line.startsWith('↻')),
        contains('TransactionsClient.open(transaction new)'),
      );
    });

    test('tells of the opening once in run, however many tries', () async {
      // Arrange
      var calls = 0;
      when(
        () => tablesDB.createTransaction(ttl: any(named: 'ttl')),
      ).thenAnswer((_) async {
        if (calls++ == 0) throw lost;
        return _transaction('pending');
      });
      final lines = <String>[];
      final retrying = TransactionsClient(
        tablesDB: tablesDB,
        observer: Some(LineObserver(lines.add)),
        retry: const Some(RetryPolicy(firstPause: Duration.zero)),
      );

      // Act
      final result = await retrying
          .run<String, int>(
            body: (_) => TaskEither.of(1),
            onException: (exception) => '$exception',
          )
          .run();

      // Assert
      expect(result, const Right<String, int>(1));
      expect(
        lines.where((line) => line.startsWith('→ TransactionsClient.open')),
        hasLength(1),
      );
      expect(lines.where((line) => line.startsWith('↻')), hasLength(1));
    });

    test('is not a failure that repeating on a bad connection would '
        'repeat', () {
      expect(
        RetryPolicy.isPassing(const TransactionUnconfirmed(TransactionId('t'))),
        isFalse,
      );
    });

    test('lets run learn how a lost commit ended too', () async {
      // Arrange
      commitThrows([lost]);
      status(['committed']);

      // Act
      final result = await run((_) => TaskEither.of(7)).run();

      // Assert
      expect(result, const Right<String, int>(7));
    });
  });

  group('RowOperation', () {
    test('sends a counter by the name of its column', () {
      expect(
        RowOperation.increment(
          databaseId: 'db',
          tableId: 'posts',
          rowId: 'p-1',
          column: 'views',
          by: 2,
          max: const Some(10),
        ).toMap(),
        {
          'action': 'increment',
          'databaseId': 'db',
          'tableId': 'posts',
          'rowId': 'p-1',
          'data': {'column': 'views', 'value': 2, 'max': 10},
        },
      );
      expect(
        RowOperation.decrement(
          databaseId: 'db',
          tableId: 'posts',
          rowId: 'p-1',
          column: 'views',
          by: 1,
          min: const Some(0),
        ).toMap()['data'],
        {'column': 'views', 'value': 1, 'min': 0},
      );
    });

    test('sends a deletion without data', () {
      expect(
        const RowOperation.delete(
          databaseId: 'db',
          tableId: 'posts',
          rowId: 'p-1',
        ).toMap(),
        {
          'action': 'delete',
          'databaseId': 'db',
          'tableId': 'posts',
          'rowId': 'p-1',
        },
      );
    });

    test('sends the operators of an update and an upsert in data', () {
      const views = NumOperators<Object, int>('views');
      const tags = ListOperators<Object, String>('tags');
      expect(
        RowOperation.update(
          databaseId: 'db',
          tableId: 'posts',
          rowId: 'p-1',
          data: {'title': 'T'},
          operators: [
            views.increment(),
            tags.append(['a']),
          ],
        ).toMap()['data'],
        {
          'title': 'T',
          'views': Operator.increment(),
          'tags': Operator.arrayAppend(['a']),
        },
      );
      final upsert = RowOperation.upsert(
        databaseId: 'db',
        tableId: 'posts',
        rowId: 'p-1',
        data: {'views': 0},
        permissions: const [],
        operators: [views.increment(by: 5)],
      );
      expect(upsert.toMap()['data'], {
        'views': Operator.increment(5),
        r'$permissions': <String>[],
      });
      expect(upsert.problem, const None());
    });

    test('keeps the problem of an operator', () {
      const views = NumOperators<Object, int>('views');
      final update = RowOperation.update(
        databaseId: 'db',
        tableId: 'posts',
        rowId: 'p-1',
        data: {'views': 1},
        operators: [views.increment()],
      );
      expect(update.problem, const Some(OperatorColumnAlsoSet('views')));
    });

    test('changes the permissions of an update only when given', () {
      expect(
        RowOperation.update(
          databaseId: 'db',
          tableId: 'posts',
          rowId: 'p-1',
          data: const {},
          permissions: const Some([]),
        ).toMap()['data'],
        {r'$permissions': <String>[]},
      );
    });

    test('keeps the data it was made with', () {
      // Arrange
      final data = <String, dynamic>{'title': 'first'};
      final operation = RowOperation.create(
        databaseId: 'db',
        tableId: 'posts',
        rowId: 'p-1',
        data: data,
        permissions: const [],
      );

      // Act
      data['title'] = 'changed';

      // Assert
      expect((operation.toMap()['data'] as Map)['title'], 'first');
    });

    test('shows no values in its text', () {
      expect(
        RowOperation.upsert(
          databaseId: 'db',
          tableId: 'posts',
          rowId: 'p-1',
          data: const {'title': 'secret'},
          permissions: const [],
        ).toString(),
        'upsert posts/p-1',
      );
    });
  });

  test('a row that is not there is a rejection with the text of the '
      'server', () {
    expect(
      transactionExceptionOf(
        AppwriteException('Row not found', 404, 'row_not_found'),
        StackTrace.empty,
      ).toString(),
      'TransactionRejected(message: Some(Row not found))',
    );
  });

  group('TransactionsClient.list and delete', () {
    test('reads a page of the transactions of the user', () async {
      // Arrange
      when(
        () => tablesDB.listTransactions(
          queries: any(named: 'queries'),
          total: any(named: 'total'),
        ),
      ).thenAnswer(
        (_) async => TransactionList(
          total: 1,
          transactions: [
            Transaction(
              $id: 'tx-1',
              $createdAt: '2026-12-10T07:45:06.654+00:00',
              $updatedAt: '2026-12-10T07:45:06.654+00:00',
              status: 'committed',
              operations: 2,
              expiresAt: '2026-12-10T07:47:06.652+00:00',
            ),
          ],
        ),
      );

      // Act
      final result = await transactions
          .list(
            where: [TransactionFields.id.equal(const TransactionId('tx-1'))],
          )
          .run();

      // Assert
      final page = result.getOrElse((failure) => fail('$failure'));
      expect(page.items.single.state, TransactionState.committed);
      expect(page.items.single.operations, 2);
      verify(
        () => tablesDB.listTransactions(
          queries: [Query.equal(r'$id', 'tx-1'), Query.limit(25)],
          total: true,
        ),
      ).called(1);
    });

    test('a transaction that is not there is not found', () async {
      // Arrange
      when(
        () => tablesDB.deleteTransaction(
          transactionId: any(named: 'transactionId'),
        ),
      ).thenThrow(AppwriteException('No', 404, 'transaction_not_found'));

      // Act
      final result = await transactions
          .delete(const TransactionId('tx-1'))
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isA<DeleteTransactionNotFound>());
    });
  });
}
