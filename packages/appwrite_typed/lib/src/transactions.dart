import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/call_timeout.dart';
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
        AppwriteException(code: 400, :final message) => TransactionRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) =>
          TransactionServerError(code),
        _ => TransactionUnexpected(error, stackTrace),
      };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class TransactionNoConnection extends TransactionException
    implements NoConnectionFailure {
  /// Creates a [TransactionNoConnection].
  const TransactionNoConnection();

  @override
  String toString() => 'TransactionNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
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

/// The server refused a staged operation when it applied it: a value is out
/// of range or malformed. Nothing was applied.
///
/// Staged data is checked when the transaction is committed, not when the
/// operation is staged, so this is where such a mistake surfaces.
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

/// Runs operations of several clients as one transaction.
///
/// A transaction belongs to the repository layer: it ties together writes
/// that different clients know nothing about. The clients give the pieces,
/// their `staged` operations, and this class runs them.
class TransactionsClient {
  /// Creates a [TransactionsClient].
  ///
  /// `observer` hears about the opening, the commit and the rollback of
  /// every transaction. `timeout` is how long each of them waits for the
  /// server before it fails with [TransactionTimedOut]; `None` waits for
  /// ever. The operations staged in between are calls of the clients, with
  /// the observer and the limit of those clients.
  const TransactionsClient({
    required this._tablesDB,
    this._observer = const Option.none(),
    this._timeout = const Some(defaultCallTimeout),
  });

  final TablesDB _tablesDB;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;

  ClientCall _call(String method, String target) => ClientCall(
    client: 'TransactionsClient',
    method: method,
    targetKind: CallTargetKind.transaction,
    target: target,
  );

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
      .mapLeft(onException)
      .flatMap(
        (transactionId) => body(transactionId)
            .orElse(
              (failure) => _close(transactionId, commit: false)
                  // The failure of the body is what the caller needs to see.
                  // A rollback that fails leaves the transaction to expire.
                  .match((_) => unit, (_) => unit)
                  .toTaskEither<L>()
                  .flatMap((_) => TaskEither<L, A>.left(failure)),
            )
            .flatMap(
              (value) => _close(
                transactionId,
                commit: true,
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
          .timedOut(_timeout, TransactionTimedOut.new)
          .observed(_observer, _call('open', 'new'));

  TaskEither<TransactionException, Unit> _close(
    TransactionId transactionId, {
    required bool commit,
  }) =>
      TaskEither.tryCatch(
            () async {
              await _tablesDB.updateTransaction(
                transactionId: transactionId.value,
                commit: commit ? true : null,
                rollback: commit ? null : true,
              );
              return unit;
            },
            TransactionException.fromError,
          )
          .timedOut(_timeout, TransactionTimedOut.new)
          .observed(
            _observer,
            _call(commit ? 'commit' : 'rollback', transactionId.value),
          );
}
