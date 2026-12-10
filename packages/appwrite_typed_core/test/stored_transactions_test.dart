import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:test/test.dart';

Map<String, dynamic> _map(String status) => {
  r'$id': 't1',
  r'$createdAt': '2026-12-10T07:45:06.654+00:00',
  r'$updatedAt': '2026-12-10T07:45:07.000+00:00',
  'status': status,
  'operations': 3,
  'expiresAt': '2026-12-10T07:47:06.652+00:00',
};

void main() {
  test('a transaction is read from the map of the SDK model', () {
    // Act
    final transaction = StoredTransaction.fromMap(_map('pending'));

    // Assert
    expect(
      transaction,
      StoredTransaction(
        id: const TransactionId('t1'),
        state: TransactionState.pending,
        operations: 3,
        expiresAt: DateTime.parse('2026-12-10T07:47:06.652+00:00'),
        createdAt: DateTime.parse('2026-12-10T07:45:06.654+00:00'),
        updatedAt: DateTime.parse('2026-12-10T07:45:07.000+00:00'),
      ),
    );
  });

  test('every state of the server is read, and an unknown one is other', () {
    // Act
    final states = [
      for (final status in [
        'pending',
        'committing',
        'committed',
        'rolled_back',
        'failed',
        'archived',
      ])
        StoredTransaction.fromMap(_map(status)).state,
    ];

    // Assert
    expect(states, [
      TransactionState.pending,
      TransactionState.committing,
      TransactionState.committed,
      TransactionState.rolledBack,
      TransactionState.failed,
      TransactionState.other,
    ]);
  });

  test('a state is filtered by the name the server gives it', () {
    // Assert
    expect(TransactionState.values.map((state) => state.value), [
      'pending',
      'committing',
      'committed',
      'rolled_back',
      'failed',
      'other',
    ]);
  });
}
