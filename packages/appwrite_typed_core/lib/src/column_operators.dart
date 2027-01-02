import 'package:appwrite_typed_core/src/wire.dart';
import 'package:appwrite_typed_core/src/query.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';

/// A change of one column that the server makes itself, from the value the
/// row has at that moment: two such changes made at once both count.
///
/// Built by the operators of a column, such as `PostOperators.views`, and
/// passed to `update` or `upsert` next to the payload:
///
/// ```dart
/// posts.updatePost(
///   postId: id,
///   operators: [
///     PostOperators.views.increment(),
///     PostOperators.tags.append(['dart']),
///   ],
/// );
/// ```
///
/// A builder never throws: a wrong argument, such as a division by zero,
/// gives an operator that carries its [OperatorProblem], and the call it is
/// passed to fails with it before any request.
@immutable
final class ColumnOperator<R> {
  const ColumnOperator._(this.column, this._wire);

  /// The key of the column the operator changes.
  final String column;

  final Either<OperatorProblem, String> _wire;

  /// Whether the operator has an argument the server would refuse.
  Option<OperatorProblem> get problem => _wire.getLeft();

  /// [data] with every one of [operators] added under the key of its column.
  ///
  /// Fails with the problem of the first operator that has one, with
  /// [OperatorColumnRepeated] when two operators change one column, and,
  /// unless [replacesData], with [OperatorColumnAlsoSet] when an operator
  /// changes a column [data] already sets. An upsert passes [replacesData]:
  /// its payload holds every required column, and the operator takes the
  /// place of the value there.
  static Either<OperatorProblem, Map<String, dynamic>> merged<R>(
    Map<String, dynamic> data,
    List<ColumnOperator<R>> operators, {
    required bool replacesData,
  }) {
    if (operators.isEmpty) return Right(data);
    final merged = {...data};
    final seen = <String>{};
    for (final operator in operators) {
      final column = operator.column;
      switch (operator._wire) {
        case Left(:final value):
          return Left(value);
        case Right(:final value):
          if (!seen.add(column)) return Left(OperatorColumnRepeated(column));
          if (!replacesData && data.containsKey(column)) {
            return Left(OperatorColumnAlsoSet(column));
          }
          merged[column] = value;
      }
    }
    return Right(merged);
  }

  @override
  bool operator ==(Object other) =>
      other is ColumnOperator && column == other.column && _wire == other._wire;

  @override
  int get hashCode => Object.hash(column, _wire);

  @override
  String toString() => _wire.match(
    (problem) => 'ColumnOperator($column, $problem)',
    (wire) => 'ColumnOperator($column, $wire)',
  );
}

/// What is wrong with the argument of a [ColumnOperator]: the server would
/// refuse it, or it makes the change meaningless.
@immutable
sealed class OperatorProblem {
  const OperatorProblem(this.column);

  /// The key of the column the operator changes.
  final String column;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is OperatorProblem &&
      column == other.column;

  @override
  int get hashCode => Object.hash(runtimeType, column);

  @override
  String toString() => '$_kind($column)';

  String get _kind;
}

/// A number is not finite: NaN or infinity.
final class OperatorNotFinite extends OperatorProblem {
  /// Creates an [OperatorNotFinite].
  const OperatorNotFinite(super.column);

  @override
  String get _kind => 'OperatorNotFinite';
}

/// A division or a modulo by zero.
final class OperatorZeroDivisor extends OperatorProblem {
  /// Creates an [OperatorZeroDivisor].
  const OperatorZeroDivisor(super.column);

  @override
  String get _kind => 'OperatorZeroDivisor';
}

/// A negative amount in `increment` or `decrement`: the other one is meant,
/// and the bound would guard the wrong side.
final class OperatorNegativeAmount extends OperatorProblem {
  /// Creates an [OperatorNegativeAmount].
  const OperatorNegativeAmount(super.column);

  @override
  String get _kind => 'OperatorNegativeAmount';
}

/// A negative position in `insert`.
final class OperatorNegativeIndex extends OperatorProblem {
  /// Creates an [OperatorNegativeIndex].
  const OperatorNegativeIndex(super.column);

  @override
  String get _kind => 'OperatorNegativeIndex';
}

/// An empty list of values, which changes nothing or, in `intersect`, clears
/// the array.
final class OperatorEmptyValues extends OperatorProblem {
  /// Creates an [OperatorEmptyValues].
  const OperatorEmptyValues(super.column);

  @override
  String get _kind => 'OperatorEmptyValues';
}

/// An empty text to search for in `replace`.
final class OperatorEmptySearch extends OperatorProblem {
  /// Creates an [OperatorEmptySearch].
  const OperatorEmptySearch(super.column);

  @override
  String get _kind => 'OperatorEmptySearch';
}

/// Two operators of one call change the same column.
final class OperatorColumnRepeated extends OperatorProblem {
  /// Creates an [OperatorColumnRepeated].
  const OperatorColumnRepeated(super.column);

  @override
  String get _kind => 'OperatorColumnRepeated';
}

/// An operator of an update changes a column its payload also sets.
final class OperatorColumnAlsoSet extends OperatorProblem {
  /// Creates an [OperatorColumnAlsoSet].
  const OperatorColumnAlsoSet(super.column);

  @override
  String get _kind => 'OperatorColumnAlsoSet';
}

ColumnOperator<R> _ok<R>(String column, String wire) =>
    ColumnOperator._(column, Right(wire));

ColumnOperator<R> _bad<R>(OperatorProblem problem) =>
    ColumnOperator._(problem.column, Left(problem));

bool _finite(num value) => value.isFinite;

/// The operators of a number column of rows [R], with values of [V].
///
/// The bounds of the column, [min] and [max], come from the schema. The
/// server does not check them for the result of an operator, so the
/// operators send them as their own bound: [increment], [multiply] and
/// [power] send [max], [decrement] and [divide] send [min], or the bound of
/// the call when it is tighter.
///
/// **A bound skips, it does not fail.** When the result would go past the
/// bound, the server leaves the column as it was, and the call succeeds.
/// The bound itself can be reached. To fail instead, use the `increment` and
/// `decrement` methods of the client.
///
/// An empty cell counts as 0, and the server does not know the column was
/// empty: an [increment] by 5 gives 5 in a column whose lowest value is 12,
/// and a change skipped at its bound leaves 0 there. This happens to an
/// optional column with no value and to every column of a row an upsert
/// creates.
///
/// On an integer column [divide] drops the fraction: 100 divided by 3 is 33.
@immutable
final class NumOperators<R, V extends num> {
  /// Creates the operators of the column stored under [key].
  const NumOperators(
    this.key, {
    this.min = const Option.none(),
    this.max = const Option.none(),
  });

  /// The column key on the server.
  final String key;

  /// The lowest value the schema allows.
  final Option<V> min;

  /// The highest value the schema allows.
  final Option<V> max;

  Option<V> _tighter(Option<V> call, Option<V> column, {required bool upper}) =>
      switch ((call, column)) {
        (Some(value: final a), Some(value: final b)) => Some(
          upper ? (a < b ? a : b) : (a > b ? a : b),
        ),
        (Some(), None()) => call,
        _ => column,
      };

  /// The bound of the call is checked apart from the tighter one: a NaN in
  /// it would lose every comparison and leave the bound of the column.
  Option<OperatorProblem> _check(List<num> values, List<Option<V>> bounds) =>
      values.every(_finite) &&
          bounds.every((bound) => bound.match(() => true, _finite))
      ? const None()
      : Some(OperatorNotFinite(key));

  /// Adds [by] to the column; skipped when the result would pass
  /// [onlyUpTo] or the highest value of the column.
  ColumnOperator<R> increment({
    V? by,
    Option<V> onlyUpTo = const Option.none(),
  }) {
    final amount = by ?? 1;
    final bound = _tighter(onlyUpTo, max, upper: true);
    if (_check([amount], [onlyUpTo, bound]) case Some(:final value)) {
      return _bad(value);
    }
    if (amount < 0) return _bad(OperatorNegativeAmount(key));
    return _ok(key, WireOperator.increment(amount, bound.toNullable()));
  }

  /// Subtracts [by] from the column; skipped when the result would go below
  /// [onlyDownTo] or the lowest value of the column.
  ColumnOperator<R> decrement({
    V? by,
    Option<V> onlyDownTo = const Option.none(),
  }) {
    final amount = by ?? 1;
    final bound = _tighter(onlyDownTo, min, upper: false);
    if (_check([amount], [onlyDownTo, bound]) case Some(:final value)) {
      return _bad(value);
    }
    if (amount < 0) return _bad(OperatorNegativeAmount(key));
    return _ok(key, WireOperator.decrement(amount, bound.toNullable()));
  }

  /// Multiplies the column by [factor]; skipped when the result would pass
  /// [onlyUpTo] or the highest value of the column.
  ///
  /// The lowest value is not guarded: a negative [factor] can take the
  /// column below it.
  ColumnOperator<R> multiply(
    V factor, {
    Option<V> onlyUpTo = const Option.none(),
  }) {
    final bound = _tighter(onlyUpTo, max, upper: true);
    if (_check([factor], [onlyUpTo, bound]) case Some(:final value)) {
      return _bad(value);
    }
    return _ok(key, WireOperator.multiply(factor, bound.toNullable()));
  }

  /// Divides the column by [divisor]; skipped when the result would go below
  /// [onlyDownTo] or the lowest value of the column.
  ///
  /// The highest value is not guarded: a [divisor] between 0 and 1 can take
  /// the column above it.
  ColumnOperator<R> divide(
    V divisor, {
    Option<V> onlyDownTo = const Option.none(),
  }) {
    final bound = _tighter(onlyDownTo, min, upper: false);
    if (_check([divisor], [onlyDownTo, bound]) case Some(:final value)) {
      return _bad(value);
    }
    if (divisor == 0) return _bad(OperatorZeroDivisor(key));
    return _ok(key, WireOperator.divide(divisor, bound.toNullable()));
  }

  /// Replaces the column with the remainder of its division by [divisor].
  ColumnOperator<R> modulo(V divisor) {
    if (_check([divisor], const []) case Some(:final value)) {
      return _bad(value);
    }
    if (divisor == 0) return _bad(OperatorZeroDivisor(key));
    return _ok(key, WireOperator.modulo(divisor));
  }

  /// Raises the column to [exponent]; skipped when the result would pass
  /// [onlyUpTo] or the highest value of the column.
  ColumnOperator<R> power(
    V exponent, {
    Option<V> onlyUpTo = const Option.none(),
  }) {
    final bound = _tighter(onlyUpTo, max, upper: true);
    if (_check([exponent], [onlyUpTo, bound]) case Some(:final value)) {
      return _bad(value);
    }
    return _ok(key, WireOperator.power(exponent, bound.toNullable()));
  }
}

/// The operator of a boolean column of rows [R].
@immutable
final class BoolOperators<R> {
  /// Creates the operator of the column stored under [key].
  const BoolOperators(this.key);

  /// The column key on the server.
  final String key;

  /// Turns `true` into `false` and back; an empty cell becomes `true`.
  ColumnOperator<R> toggle() => _ok(key, WireOperator.toggle());
}

/// The operators of a date column of rows [R].
@immutable
final class DateTimeOperators<R> {
  /// Creates the operators of the column stored under [key].
  const DateTimeOperators(this.key);

  /// The column key on the server.
  final String key;

  /// Moves the date [days] days forward, or back when [days] is negative.
  /// An empty cell stays empty.
  ColumnOperator<R> addDays(int days) =>
      _ok(key, WireOperator.dateAddDays(days));

  /// Moves the date [days] days back, or forward when [days] is negative.
  /// An empty cell stays empty.
  ColumnOperator<R> subtractDays(int days) =>
      _ok(key, WireOperator.dateSubDays(days));

  /// Sets the date to the time of the server when it applies the change.
  ColumnOperator<R> setNow() => _ok(key, WireOperator.dateSetNow());
}

/// The operators of a text column of rows [R].
///
/// Only a column of plain text has them: the result of a change made on the
/// server is not checked against a format, such as an email, or against the
/// values of an enum.
@immutable
final class StringOperators<R> {
  /// Creates the operators of the column stored under [key].
  const StringOperators(this.key);

  /// The column key on the server.
  final String key;

  /// Adds [text] to the end; an empty cell becomes [text]. Fails with the
  /// rejection of the call when the result is longer than the column allows.
  ColumnOperator<R> append(String text) =>
      _ok(key, WireOperator.stringConcat(text));

  /// Replaces every occurrence of [search] with [replacement]. An empty cell
  /// becomes an empty text.
  ColumnOperator<R> replace(String search, String replacement) => search.isEmpty
      ? _bad(OperatorEmptySearch(key))
      : _ok(key, WireOperator.stringReplace(search, replacement));
}

/// An operator of [values], unless one of them is a number that is not
/// finite: JSON has no form for it.
ColumnOperator<R> _finiteOr<R>(
  String key,
  List<Object?> values,
  ColumnOperator<R> Function() build,
) => values.every((value) => value is! num || value.isFinite)
    ? build()
    : _bad(OperatorNotFinite(key));

/// An operator of a list of [values], which must not be empty.
ColumnOperator<R> _listed<R>(
  String key,
  List<Object> values,
  String Function(List<Object> values) wire,
) => values.isEmpty
    ? _bad(OperatorEmptyValues(key))
    : _finiteOr(key, values, () => _ok(key, wire(values)));

/// The operators that add to an array column of rows [R] and reorder it,
/// with elements of [V].
///
/// An empty cell counts as an empty array.
@immutable
base class ArrayOperators<R, V extends Object> {
  /// Creates the operators of the column stored under [key].
  ///
  /// The second argument converts an element to its value on the server,
  /// for an enum the application declares itself.
  const ArrayOperators(this.key, [this._toValue]);

  /// The column key on the server.
  final String key;

  final Object Function(V value)? _toValue;

  Object _element(V value) => ListColumn<R, V>(key, _toValue).encode(value);

  List<Object> _elements(List<V> values) => values.map(_element).toList();

  /// Adds [values] to the end.
  ///
  /// An empty [values] fails the call with [OperatorEmptyValues] and sends
  /// nothing, the payload included: leave the operator out instead.
  ColumnOperator<R> append(List<V> values) =>
      _listed(key, _elements(values), WireOperator.arrayAppend);

  /// Adds [values] to the start.
  ColumnOperator<R> prepend(List<V> values) =>
      _listed(key, _elements(values), WireOperator.arrayPrepend);

  /// Puts [value] at [index], moving the elements from there on. Fails with
  /// the rejection of the call when [index] is past the end of the array.
  ColumnOperator<R> insert(int index, V value) => index < 0
      ? _bad(OperatorNegativeIndex(key))
      : _finiteOr(key, [
          value,
        ], () => _ok(key, WireOperator.arrayInsert(index, _element(value))));

  /// Leaves one of each equal element. The order of the elements is not
  /// kept: the server may sort them.
  ColumnOperator<R> unique() => _ok(key, WireOperator.arrayUnique());
}

/// The operators of an array column of rows [R] with elements of [V] that
/// the server can compare: besides adding, it removes and keeps elements by
/// their value.
///
/// An array of dates has only the operators of [ArrayOperators]: the server
/// does not find a date in it by its value.
final class ListOperators<R, V extends Object> extends ArrayOperators<R, V> {
  /// Creates the operators of the column stored under [key].
  const ListOperators(super.key, [super._toValue]);

  /// Removes every element equal to [value]. A value the array does not
  /// hold changes nothing.
  ColumnOperator<R> remove(V value) => _finiteOr(key, [
    value,
  ], () => _ok(key, WireOperator.arrayRemove(_element(value))));

  /// Keeps only the elements that [values] holds too.
  ColumnOperator<R> intersect(List<V> values) =>
      _listed(key, _elements(values), WireOperator.arrayIntersect);

  /// Removes the elements that [values] holds.
  ColumnOperator<R> diff(List<V> values) =>
      _listed(key, _elements(values), WireOperator.arrayDiff);

  /// Keeps only the elements that meet [condition].
  ColumnOperator<R> filter(ArrayCondition<V> condition) => _finiteOr(
    key,
    [condition._value.toNullable()],
    () => _ok(
      key,
      WireOperator.arrayFilter(
        condition._condition,
        condition._value.map((value) => _element(value)).toNullable(),
      ),
    ),
  );
}

/// What an element must meet to stay in the array, for
/// [ListOperators.filter].
///
/// The comparisons exist only for numbers. A condition of the SDK that the
/// server does not take, `contains`, is not offered.
@immutable
final class ArrayCondition<V extends Object> {
  const ArrayCondition._(this._condition, this._value);

  /// Elements equal to [value].
  static ArrayCondition<V> equal<V extends Object>(V value) =>
      ArrayCondition._(WireCondition.equal, Some(value));

  /// Elements not equal to [value].
  static ArrayCondition<V> notEqual<V extends Object>(V value) =>
      ArrayCondition._(WireCondition.notEqual, Some(value));

  /// Elements greater than [value].
  static ArrayCondition<V> greaterThan<V extends num>(V value) =>
      ArrayCondition._(WireCondition.greaterThan, Some(value));

  /// Elements greater than or equal to [value].
  static ArrayCondition<V> greaterThanEqual<V extends num>(V value) =>
      ArrayCondition._(WireCondition.greaterThanEqual, Some(value));

  /// Elements less than [value].
  static ArrayCondition<V> lessThan<V extends num>(V value) =>
      ArrayCondition._(WireCondition.lessThan, Some(value));

  /// Elements less than or equal to [value].
  static ArrayCondition<V> lessThanEqual<V extends num>(V value) =>
      ArrayCondition._(WireCondition.lessThanEqual, Some(value));

  /// Elements with no value.
  static ArrayCondition<V> isNull<V extends Object>() =>
      ArrayCondition._(WireCondition.isNull, const None());

  /// Elements with a value.
  static ArrayCondition<V> isNotNull<V extends Object>() =>
      ArrayCondition._(WireCondition.isNotNull, const None());

  final WireCondition _condition;
  final Option<V> _value;

  @override
  bool operator ==(Object other) =>
      other is ArrayCondition<V> &&
      _condition == other._condition &&
      _value == other._value;

  @override
  int get hashCode => Object.hash(_condition, _value);

  @override
  String toString() => _value.match(
    () => 'ArrayCondition(${_condition.value})',
    (value) => 'ArrayCondition(${_condition.value}, $value)',
  );
}
