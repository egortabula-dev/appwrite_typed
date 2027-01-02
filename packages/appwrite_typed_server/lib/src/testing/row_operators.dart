import 'dart:convert';
import 'dart:math';

import 'package:appwrite_typed_server/src/testing/fake_service.dart';
import 'package:appwrite_typed_server/src/testing/row_queries.dart';

/// The operators the fakes apply.
const operatorMethods = {
  'increment', 'decrement', 'multiply', 'divide', 'modulo', 'power', //
  'arrayAppend', 'arrayPrepend', 'arrayInsert', 'arrayRemove', 'arrayUnique',
  'arrayIntersect', 'arrayDiff', 'arrayFilter', 'stringConcat',
  'stringReplace', 'toggle', 'dateAddDays', 'dateSubDays', 'dateSetNow',
};

/// The value a cell holding [cell] has after [value] is written: [value]
/// itself, or the result when it is an operator.
Object? written(Object? cell, Object? value, {required DateTime now}) {
  if (value is! String || !value.startsWith('{"method":')) return value;
  final Object? operator;
  try {
    operator = jsonDecode(value);
  } on FormatException {
    return value;
  }
  return switch (operator) {
    {'method': final String method, 'values': final List<Object?> values}
        when operatorMethods.contains(method) =>
      _apply(method, cell, values, now),
    _ => value,
  };
}

/// A moment as the server writes it.
String serverDate(DateTime moment) =>
    '${moment.toUtc().toIso8601String().substring(0, 23)}+00:00';

Object? _apply(
  String method,
  Object? cell,
  List<Object?> values,
  DateTime now,
) {
  final list = <Object?>[if (cell is List<Object?>) ...cell];
  bool holds(List<Object?> items, Object? value) =>
      items.any((item) => isSame(item, value));
  return switch (method) {
    'increment' ||
    'decrement' ||
    'multiply' ||
    'divide' ||
    'modulo' ||
    'power' => _number(method, cell, values),
    'arrayAppend' => [...list, ...values],
    'arrayPrepend' => [...values, ...list],
    'arrayInsert' => _insert(list, values),
    'arrayRemove' => [
      for (final item in list)
        if (!isSame(item, values.single)) item,
    ],
    // The database sorts what it leaves.
    'arrayUnique' =>
      {...list}.toList()
        ..sort((a, b) => a == null || b == null ? 0 : compareValues(a, b) ?? 0),
    'arrayIntersect' => [
      for (final item in list)
        if (holds(values, item)) item,
    ],
    'arrayDiff' => [
      for (final item in list)
        if (!holds(values, item)) item,
    ],
    'arrayFilter' => [
      for (final item in list)
        if (_keeps('${values.first}', item, values.elementAtOrNull(1))) item,
    ],
    'stringConcat' => '${cell ?? ''}${values.single}',
    'stringReplace' => '${cell ?? ''}'.replaceAll(
      '${values[0]}',
      '${values[1]}',
    ),
    'toggle' => !(cell as bool? ?? false),
    'dateAddDays' => _addDays(cell, values.single! as int),
    'dateSubDays' => _addDays(cell, -(values.single! as int)),
    'dateSetNow' => serverDate(now),
    _ => throw StateError('not an operator: $method'),
  };
}

String? _addDays(Object? cell, int days) => cell is String
    ? serverDate(DateTime.parse(cell).toUtc().add(Duration(days: days)))
    : null;

List<Object?> _insert(List<Object?> list, List<Object?> values) {
  final index = values[0]! as int;
  if (index > list.length) {
    throw appwriteError(
      400,
      'row_invalid_structure',
      message: 'Cannot insert at index $index: the array is shorter.',
    );
  }
  return list..insert(index, values[1]);
}

bool _keeps(String condition, Object? item, Object? value) =>
    switch (condition) {
      'isNull' => item == null,
      'isNotNull' => item != null,
      'equal' => isSame(item, value),
      'notEqual' => !isSame(item, value),
      _ when item == null || value == null => false,
      'greaterThan' => (compareValues(item, value) ?? 0) > 0,
      'greaterThanEqual' => (compareValues(item, value) ?? -1) >= 0,
      'lessThan' => (compareValues(item, value) ?? 0) < 0,
      'lessThanEqual' => (compareValues(item, value) ?? 1) <= 0,
      _ => throw UnsupportedError('The server takes no filter `$condition`.'),
    };

/// A number operator: past its bound the cell stays as it was, and an empty
/// cell counts as zero.
num _number(String method, Object? cell, List<Object?> values) {
  final current = cell as num? ?? 0;
  final operand = values.first! as num;
  final bound = values.elementAtOrNull(1) as num?;
  final result = switch (method) {
    'increment' => current + operand,
    'decrement' => current - operand,
    'multiply' => current * operand,
    'divide' when current is int => (current / operand).truncate(),
    'divide' => current / operand,
    'modulo' => current.remainder(operand),
    _ => pow(current, operand),
  };
  if (bound == null) return result;
  final isPast = method == 'decrement' || method == 'divide'
      ? result < bound
      : result > bound;
  return isPast ? current : result;
}
