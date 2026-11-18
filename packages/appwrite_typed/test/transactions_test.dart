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
}
