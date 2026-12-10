// Lists and deletes transactions of the test server with an API key, over
// dart_appwrite.
//
// Skipped unless APPWRITE_API_KEY is set. The transactions the test opens
// hold no operations, so they change no row; it deletes each of them.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

/// The failure of [task], or a failed test with its value.
Future<E> _failure<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).fold((failure) => failure, (value) => fail('$value'));

void main() {
  late TablesDB tablesDB;
  late TransactionsClient transactions;
  final made = <TransactionId>[];

  setUpAll(() {
    if (_key == null) return;
    tablesDB = TablesDB(
      AppwriteServer.connect(
        endpoint: _endpoint,
        project: _project,
        apiKey: _key!,
      ).client,
    );
    transactions = TransactionsClient(tablesDB: tablesDB);
  });

  tearDownAll(() async {
    for (final id in made) {
      await transactions.delete(id).run();
    }
  });

  /// The transaction [id] as a page of the server shows it.
  Future<StoredTransaction> find(TransactionId id) async {
    final page = await _value(
      transactions.list(where: [TransactionFields.id.equal(id)]),
    );
    expect(page.failures, isEmpty);
    return page.items.single;
  }

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    late TransactionId committed;

    test('finds an open transaction in a page, and then committed', () async {
      // Act
      final seenOpen = await _value(
        transactions.run(
          body: (id) {
            committed = id;
            made.add(id);
            return TaskEither.tryCatch(
              () => find(id),
              (error, _) => fail('$error'),
            );
          },
          onException: (exception) => fail('$exception'),
        ),
      );
      final seenAfter = await find(committed);

      // Assert
      expect(seenOpen.state, TransactionState.pending);
      expect(seenOpen.operations, 0);
      expect(seenOpen.expiresAt.isAfter(seenOpen.createdAt), isTrue);
      expect(seenAfter.state, TransactionState.committed);
    });

    test('filters by state and sorts by when it was opened', () async {
      // Arrange
      final open = TransactionId(
        (await tablesDB.createTransaction(ttl: 60)).$id,
      );
      made.add(open);

      // Act
      final pending = await _value(
        transactions.list(
          where: [TransactionFields.state.equal(TransactionState.pending)],
        ),
      );
      final newest = await _value(
        transactions.list(orderBy: [TransactionFields.createdAt.desc]),
      );
      final second = await _value(
        transactions.list(
          orderBy: [TransactionFields.createdAt.desc],
          limit: 1,
          offset: const Some(1),
        ),
      );

      // Assert
      expect(pending.items.map((item) => item.id), contains(open));
      expect(pending.items.map((item) => item.id), isNot(contains(committed)));
      expect(newest.items.first.id, open);
      expect(second.items.single.id, newest.items[1].id);
      expect(newest.total.toNullable(), greaterThanOrEqualTo(2));
    });

    test(
      'deletes a transaction, open or ended; then it is not there',
      () async {
        // Act
        for (final id in [...made]) {
          await _value(transactions.delete(id));
          made.remove(id);
        }
        final again = await _failure(transactions.delete(committed));
        final page = await _value(
          transactions.list(where: [TransactionFields.id.equal(committed)]),
        );

        // Assert
        expect(again, isA<DeleteTransactionNotFound>());
        expect(page.items, isEmpty);
      },
    );
  });
}
