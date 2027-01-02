import 'package:appwrite_typed_core/src/failures.dart';
import 'package:appwrite_typed_core/src/query.dart';
import 'package:appwrite_typed_core/src/transactions.dart';
import 'package:fpdart/fpdart.dart';

/// Where a transaction is.
enum TransactionState {
  /// Open: it takes operations and waits for a commit or a rollback.
  pending,

  /// Being committed.
  committing,

  /// Committed: its operations are applied.
  committed,

  /// Rolled back on request.
  rolledBack,

  /// Ended without applying anything: its commit failed, it was rolled
  /// back, or it expired. Appwrite 2.7 reports a rollback this way too.
  failed,

  /// A state this package does not know, reported by a newer server.
  other;

  /// The state the server calls [value].
  static TransactionState of(String value) => switch (value) {
    'pending' => pending,
    'committing' => committing,
    'committed' => committed,
    'rolled_back' => rolledBack,
    'failed' => failed,
    _ => other,
  };

  /// What the server calls this state; [other] has no name of its own.
  String get value => switch (this) {
    rolledBack => 'rolled_back',
    _ => name,
  };
}

/// A transaction as the server keeps it, until it is deleted or the server
/// cleans it up after it ends.
final class StoredTransaction {
  /// Creates a [StoredTransaction].
  const StoredTransaction({
    required this.id,
    required this.state,
    required this.operations,
    required this.expiresAt,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Reads a transaction from its map, as the `Transaction` model of an
  /// Appwrite SDK gives it with `toMap`.
  factory StoredTransaction.fromMap(Map<String, dynamic> map) =>
      StoredTransaction(
        id: TransactionId(map[r'$id'] as String),
        state: TransactionState.of(map['status'] as String),
        operations: (map['operations'] as num).toInt(),
        expiresAt: DateTime.parse(map['expiresAt'] as String),
        createdAt: DateTime.parse(map[r'$createdAt'] as String),
        updatedAt: DateTime.parse(map[r'$updatedAt'] as String),
      );

  /// The id of the transaction.
  final TransactionId id;

  /// Where it is.
  final TransactionState state;

  /// How many operations it holds.
  final int operations;

  /// When an open transaction expires: the server rolls it back then.
  final DateTime expiresAt;

  /// When it was opened.
  final DateTime createdAt;

  /// When it changed last.
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      other is StoredTransaction &&
      other.id == id &&
      other.state == state &&
      other.operations == operations &&
      other.expiresAt == expiresAt &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(id, state, operations, expiresAt, createdAt, updatedAt);

  @override
  String toString() =>
      'StoredTransaction(id: ${id.value}, state: ${state.name}, '
      'operations: $operations)';
}

/// The columns transactions can be filtered and sorted by. The server
/// filters neither by the number of operations nor by the state as a
/// range.
abstract final class TransactionFields {
  /// The id of the transaction.
  static const id = IdColumn<StoredTransaction, TransactionId>();

  /// Where the transaction is.
  static const state = EnumColumn<StoredTransaction, TransactionState>(
    'status',
    _stateValue,
  );

  /// When an open transaction expires.
  static const expiresAt = DateTimeColumn<StoredTransaction>('expiresAt');

  /// When the transaction was opened.
  static const createdAt = DateTimeColumn<StoredTransaction>(r'$createdAt');

  /// When the transaction changed last.
  static const updatedAt = DateTimeColumn<StoredTransaction>(r'$updatedAt');

  static String _stateValue(TransactionState state) => state.value;
}

/// The ways reading a page of transactions can fail.
sealed class ListTransactionsException implements ClientFailure {
  const ListTransactionsException();

  @override
  FailureKind get kind => switch (this) {
    ListTransactionsNoConnection() => FailureKind.noConnection,
    ListTransactionsTimedOut() => FailureKind.timedOut,
    ListTransactionsRejected() => FailureKind.rejected,
    ListTransactionsForbidden() => FailureKind.forbidden,
    ListTransactionsRateLimited() => FailureKind.rateLimited,
    ListTransactionsServerError() => FailureKind.serverError,
    ListTransactionsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ListTransactionsNoConnection extends ListTransactionsException
    implements NoConnectionFailure {
  /// Creates a [ListTransactionsNoConnection].
  const ListTransactionsNoConnection();

  @override
  String toString() => 'ListTransactionsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class ListTransactionsTimedOut extends ListTransactionsException
    implements TimedOutFailure {
  /// Creates a [ListTransactionsTimedOut].
  const ListTransactionsTimedOut();

  @override
  String toString() => 'ListTransactionsTimedOut()';
}

/// The server refused the request as invalid, such as a filter on a
/// column it does not filter by.
final class ListTransactionsRejected extends ListTransactionsException {
  /// Creates a [ListTransactionsRejected].
  const ListTransactionsRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'ListTransactionsRejected($message)';
}

/// Not allowed: the API key has no scope for this, `transactions.read`
/// or `transactions.write`.
final class ListTransactionsForbidden extends ListTransactionsException
    implements ForbiddenFailure {
  /// Creates a [ListTransactionsForbidden].
  const ListTransactionsForbidden();

  @override
  String toString() => 'ListTransactionsForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class ListTransactionsRateLimited extends ListTransactionsException
    implements RateLimitedFailure {
  /// Creates a [ListTransactionsRateLimited].
  const ListTransactionsRateLimited();

  @override
  String toString() => 'ListTransactionsRateLimited()';
}

/// The server failed with a status of 500 or more.
final class ListTransactionsServerError extends ListTransactionsException
    implements ServerErrorFailure {
  /// Creates a [ListTransactionsServerError].
  const ListTransactionsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ListTransactionsServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class ListTransactionsUnexpected extends ListTransactionsException
    implements UnexpectedFailure {
  /// Creates a [ListTransactionsUnexpected].
  const ListTransactionsUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ListTransactionsUnexpected($error)';
}

/// The ways deleting a transaction can fail.
sealed class DeleteTransactionException implements ClientFailure {
  const DeleteTransactionException();

  @override
  FailureKind get kind => switch (this) {
    DeleteTransactionNoConnection() => FailureKind.noConnection,
    DeleteTransactionTimedOut() => FailureKind.timedOut,
    DeleteTransactionNotFound() => FailureKind.notFound,
    DeleteTransactionForbidden() => FailureKind.forbidden,
    DeleteTransactionRateLimited() => FailureKind.rateLimited,
    DeleteTransactionServerError() => FailureKind.serverError,
    DeleteTransactionUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteTransactionNoConnection extends DeleteTransactionException
    implements NoConnectionFailure {
  /// Creates a [DeleteTransactionNoConnection].
  const DeleteTransactionNoConnection();

  @override
  String toString() => 'DeleteTransactionNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class DeleteTransactionTimedOut extends DeleteTransactionException
    implements TimedOutFailure {
  /// Creates a [DeleteTransactionTimedOut].
  const DeleteTransactionTimedOut();

  @override
  String toString() => 'DeleteTransactionTimedOut()';
}

/// The transaction is not there, or it is not the user's: a user
/// sees only the transactions they opened.
final class DeleteTransactionNotFound extends DeleteTransactionException
    implements NotFoundFailure {
  /// Creates a [DeleteTransactionNotFound].
  const DeleteTransactionNotFound();

  @override
  String toString() => 'DeleteTransactionNotFound()';
}

/// Not allowed: the API key has no scope for this, `transactions.read`
/// or `transactions.write`.
final class DeleteTransactionForbidden extends DeleteTransactionException
    implements ForbiddenFailure {
  /// Creates a [DeleteTransactionForbidden].
  const DeleteTransactionForbidden();

  @override
  String toString() => 'DeleteTransactionForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class DeleteTransactionRateLimited extends DeleteTransactionException
    implements RateLimitedFailure {
  /// Creates a [DeleteTransactionRateLimited].
  const DeleteTransactionRateLimited();

  @override
  String toString() => 'DeleteTransactionRateLimited()';
}

/// The server failed with a status of 500 or more.
final class DeleteTransactionServerError extends DeleteTransactionException
    implements ServerErrorFailure {
  /// Creates a [DeleteTransactionServerError].
  const DeleteTransactionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteTransactionServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class DeleteTransactionUnexpected extends DeleteTransactionException
    implements UnexpectedFailure {
  /// Creates a [DeleteTransactionUnexpected].
  const DeleteTransactionUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteTransactionUnexpected($error)';
}
