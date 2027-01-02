import 'package:appwrite_typed_core/src/column_operators.dart';
import 'package:appwrite_typed_core/src/column_rules.dart';
import 'package:appwrite_typed_core/src/failures.dart';
import 'package:fpdart/fpdart.dart';

/// The id of a transaction that is still open.
///
/// Passed to the staged operations of the generated clients.
extension type const TransactionId(String value) implements Object {}

/// The ways opening or committing a transaction can fail.
/// The SDK packages classify the errors of their SDK into these.
sealed class TransactionException implements ClientFailure {
  const TransactionException();

  @override
  FailureKind get kind => switch (this) {
    TransactionNoConnection() => FailureKind.noConnection,
    TransactionTimedOut() => FailureKind.timedOut,
    TransactionConflict() => FailureKind.conflict,
    TransactionExpired() => FailureKind.conflict,
    TransactionLimitExceeded() => FailureKind.rejected,
    TransactionForbidden() => FailureKind.forbidden,
    TransactionRateLimited() => FailureKind.rateLimited,
    TransactionRejected() => FailureKind.rejected,
    TransactionServerError() => FailureKind.serverError,
    TransactionUnconfirmed() => FailureKind.noConnection,
    TransactionUnexpected() => FailureKind.unexpected,
  };

  // A commit whose answer was lost is settled by asking the server. What
  // stays unknown is the transaction it could not settle, and the row of
  // `idempotentBy` it could not read.
  @override
  bool get mayHaveBeenApplied => switch (this) {
    TransactionUnconfirmed() ||
    TransactionNoConnection() ||
    TransactionTimedOut() => true,
    _ => false,
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time.
///
/// From a commit this means nothing was applied: when the answer to a
/// commit is lost, the client asks the server how the transaction ended,
/// and a write that went through is a success. When even that cannot be
/// known, the failure is [TransactionUnconfirmed].
final class TransactionNoConnection extends TransactionException
    implements NoConnectionFailure {
  /// Creates a [TransactionNoConnection].
  const TransactionNoConnection();

  @override
  String toString() => 'TransactionNoConnection()';
}

/// No answer came within the time limit of the client.
///
/// From a commit this means nothing was applied, as with
/// [TransactionNoConnection].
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

/// The server refused an operation: a value is out of range or malformed,
/// a counter would pass its bound, or a row to change or delete is not
/// there. Nothing was applied.
///
/// Staged data is checked when the transaction is committed, not when the
/// operation is staged, so this is where such a mistake surfaces.
///
/// `commit` refuses with it before any request too: an update that changes
/// nothing, an `idempotentBy` that is not one of its creations, and an
/// operation with a [RowOperation.problem] of an operator or with a
/// [RowOperation.invalidValue]. The message then names the operation and the
/// problem.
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

/// The answer to the commit was lost, and so was every attempt to learn
/// from the server how the transaction ended. The write may have gone
/// through or not.
///
/// It is safe to repeat a `commit` given `idempotentBy` with the same row
/// ids: it tells a write that is already there from a new one. Anything
/// else repeated may be applied twice, so this is not a failure that code
/// repeating calls on a bad connection would repeat.
final class TransactionUnconfirmed extends TransactionException {
  /// Creates a [TransactionUnconfirmed].
  const TransactionUnconfirmed(this.transactionId);

  /// The transaction whose end is not known.
  final TransactionId transactionId;

  @override
  String toString() => 'TransactionUnconfirmed(transactionId: $transactionId)';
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

/// One write to a row, described and not sent.
///
/// The generated clients build them through their `operations`, and
/// [TransactionsClient.commit] sends a list of them in one request. The
/// text of an operation names what it does and to which row, without the
/// values, so it is safe to log.
final class RowOperation {
  /// Creates the row [rowId] from [data], with [permissions].
  ///
  /// A row created this way gets no permissions but these: the server does
  /// not give its creator any, as it does for a row created one by one.
  ///
  /// [invalidValues] are the values of [data] the server would refuse, when
  /// the caller has looked for them: see [invalidValue].
  RowOperation.create({
    required String databaseId,
    required String tableId,
    required String rowId,
    required Map<String, dynamic> data,
    required List<String> permissions,
    Iterable<InvalidValue> invalidValues = const [],
  }) : this._(
         'create',
         databaseId,
         tableId,
         rowId,
         Map.unmodifiable(data),
         Option.of(permissions),
         const Option.none(),
         invalidValues.firstOption,
       );

  /// Changes the columns in [data] of the row [rowId], and its permissions
  /// when [permissions] is given. The permissions it already has are kept
  /// otherwise.
  ///
  /// [operators] change more columns on the server, from the values the row
  /// has when the transaction is committed. A column [data] sets cannot have
  /// an operator too. [invalidValues] are as in [RowOperation.create].
  factory RowOperation.update({
    required String databaseId,
    required String tableId,
    required String rowId,
    required Map<String, dynamic> data,
    Option<List<String>> permissions = const Option.none(),
    List<ColumnOperator<Object?>> operators = const [],
    Iterable<InvalidValue> invalidValues = const [],
  }) => RowOperation._withOperators(
    'update',
    databaseId,
    tableId,
    rowId,
    data,
    permissions,
    operators,
    invalidValues,
  );

  /// Creates the row [rowId] from [data], or replaces its columns when it
  /// exists. Its permissions become [permissions] either way.
  ///
  /// An operator of [operators] takes the place of the value [data] has for
  /// its column. On a new row it starts from an empty cell: an increment by
  /// 5 gives 5. [invalidValues] are as in [RowOperation.create].
  factory RowOperation.upsert({
    required String databaseId,
    required String tableId,
    required String rowId,
    required Map<String, dynamic> data,
    required List<String> permissions,
    List<ColumnOperator<Object?>> operators = const [],
    Iterable<InvalidValue> invalidValues = const [],
  }) => RowOperation._withOperators(
    'upsert',
    databaseId,
    tableId,
    rowId,
    data,
    Option.of(permissions),
    operators,
    invalidValues.notReplacedBy(operators),
  );

  factory RowOperation._withOperators(
    String action,
    String databaseId,
    String tableId,
    String rowId,
    Map<String, dynamic> data,
    Option<List<String>> permissions,
    List<ColumnOperator<Object?>> operators,
    Iterable<InvalidValue> invalidValues,
  ) {
    final merged = ColumnOperator.merged(
      data,
      operators,
      replacesData: action == 'upsert',
    );
    return RowOperation._(
      action,
      databaseId,
      tableId,
      rowId,
      Map.unmodifiable(merged.getOrElse((_) => data)),
      permissions,
      merged.getLeft(),
      invalidValues.firstOption,
    );
  }

  /// Adds [by] to [column] of the row [rowId], not past [max].
  RowOperation.increment({
    required String databaseId,
    required String tableId,
    required String rowId,
    required String column,
    required num by,
    Option<num> max = const Option.none(),
  }) : this._(
         'increment',
         databaseId,
         tableId,
         rowId,
         {
           'column': column,
           'value': by,
           if (max case Some(:final value)) 'max': value,
         },
         const Option.none(),
         const Option.none(),
         const Option.none(),
       );

  /// Subtracts [by] from [column] of the row [rowId], not below [min].
  RowOperation.decrement({
    required String databaseId,
    required String tableId,
    required String rowId,
    required String column,
    required num by,
    Option<num> min = const Option.none(),
  }) : this._(
         'decrement',
         databaseId,
         tableId,
         rowId,
         {
           'column': column,
           'value': by,
           if (min case Some(:final value)) 'min': value,
         },
         const Option.none(),
         const Option.none(),
         const Option.none(),
       );

  /// Deletes the row [rowId].
  const RowOperation.delete({
    required String databaseId,
    required String tableId,
    required String rowId,
  }) : this._(
         'delete',
         databaseId,
         tableId,
         rowId,
         const {},
         const Option.none(),
         const Option.none(),
         const Option.none(),
       );

  const RowOperation._(
    this.action,
    this.databaseId,
    this.tableId,
    this.rowId,
    this._data,
    this._permissions,
    this.problem,
    this.invalidValue,
  );

  /// What the operation does: `create`, `update`, `upsert`, `increment`,
  /// `decrement` or `delete`.
  final String action;

  /// The database of the row.
  final String databaseId;

  /// The table of the row.
  final String tableId;

  /// The id of the row.
  final String rowId;

  final Map<String, dynamic> _data;
  final Option<List<String>> _permissions;

  /// What is wrong with an operator of an update or an upsert.
  /// [TransactionsClient.commit] refuses the operation then, before any
  /// request.
  final Option<OperatorProblem> problem;

  /// The first value the server would refuse, when the operation was made
  /// with a check of its values. [TransactionsClient.commit] refuses it
  /// then, before any request.
  final Option<InvalidValue> invalidValue;

  /// Whether the operation changes nothing: an update with no columns and
  /// no permissions.
  bool get isEmpty =>
      action == 'update' && _data.isEmpty && _permissions.isNone();

  /// The operation as the server takes it.
  ///
  /// An update or an upsert with a [problem] leaves its operators out: it is
  /// not meant to be sent, and `commit` refuses it.
  Map<String, dynamic> toMap() => {
    'action': action,
    'databaseId': databaseId,
    'tableId': tableId,
    'rowId': rowId,
    if (action != 'delete')
      'data': {
        ..._data,
        if (_permissions case Some(:final value)) r'$permissions': value,
      },
  };

  @override
  String toString() => '$action $tableId/$rowId';
}
