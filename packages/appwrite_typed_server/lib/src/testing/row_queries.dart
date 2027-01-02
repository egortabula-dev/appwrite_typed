import 'dart:convert';

import 'package:appwrite_typed_server/src/testing/fake_service.dart';

/// A row or a file as the server sends it.
typedef Json = Map<String, dynamic>;

/// What the server does with the queries of a list, done on rows in memory.
///
/// Every query it does not know how to answer as the server does fails
/// loudly: a test must not pass because a filter was ignored.
final class RowQueries {
  /// Reads [queries], in the form the SDK sends them.
  RowQueries(List<String>? queries)
    : _queries = [
        for (final query in queries ?? const <String>[])
          jsonDecode(query) as Json,
      ];

  /// What the fakes answer a query by, by what it does.
  static const filters = {
    'equal', 'notEqual', 'lessThan', 'lessThanEqual', 'greaterThan', //
    'greaterThanEqual', 'between', 'notBetween', 'isNull', 'isNotNull',
    'startsWith', 'notStartsWith', 'endsWith', 'notEndsWith', 'contains',
    'notContains', 'containsAny', 'containsAll', 'or', 'and',
  };

  /// The queries that are not filters and are answered.
  static const others = {
    'orderAsc', 'orderDesc', 'limit', 'offset', 'cursorAfter', //
    'cursorBefore', 'select',
  };

  final List<Json> _queries;

  /// The size of a page when the queries do not say it.
  static const defaultLimit = 25;

  /// The rows every filter matches, in the order [rows] has them.
  List<Json> matching(Iterable<Json> rows) {
    final conditions = [
      for (final query in _queries)
        if (!others.contains(query['method'])) query,
    ];
    return [
      for (final row in rows)
        if (conditions.every((query) => _matches(row, query))) row,
    ];
  }

  /// The page of [rows], already filtered: sorted, cut and with the chosen
  /// columns. [limit] is the size of the page when the queries do not say
  /// it, or null for every row.
  List<Json> page(List<Json> rows, {int? limit = defaultLimit}) {
    final sorted = _sorted(rows);
    final size = _single('limit') as int? ?? limit ?? sorted.length;
    if (size < 1) {
      throw _invalid('Invalid limit: Value must be a valid range');
    }
    final offset = _single('offset') as int? ?? 0;
    final after = _single('cursorAfter') as String?;
    final before = _single('cursorBefore') as String?;
    var found = sorted;
    if (after != null) {
      found = found.sublist(_indexOf(found, after) + 1);
    } else if (before != null) {
      found = found.sublist(0, _indexOf(found, before));
      final start = found.length - offset - size;
      return found
          .sublist(start < 0 ? 0 : start, _atMost(found.length - offset, found))
          .map(chosen)
          .toList();
    }
    return found.skip(offset).take(size).map(chosen).toList();
  }

  static int _atMost(int end, List<Json> rows) => end.clamp(0, rows.length);

  /// [row] with the columns `select` names and the fields of the system. A
  /// column of a related row keeps the relationship as it is stored.
  Json chosen(Json row) {
    final names = {
      for (final query in _queries)
        if (query['method'] == 'select')
          for (final name in _values(query).cast<String>())
            name.split('.').first,
    };
    if (names.isEmpty || names.contains('*')) return row;
    return {
      for (final MapEntry(:key, :value) in row.entries)
        if (key.startsWith(r'$') || names.contains(key)) key: value,
    };
  }

  Object? _single(String method) {
    for (final query in _queries) {
      if (query['method'] == method) return _values(query).single;
    }
    return null;
  }

  static int _indexOf(List<Json> rows, String id) {
    final index = rows.indexWhere((row) => row[r'$id'] == id);
    if (index < 0) {
      throw appwriteError(
        400,
        'general_cursor_not_found',
        message: "Row '$id' for the 'cursor' value not found.",
      );
    }
    return index;
  }

  List<Json> _sorted(List<Json> rows) {
    final orders = [
      for (final query in _queries)
        if (query['method'] case 'orderAsc' || 'orderDesc')
          (_attribute(query), isDescending: query['method'] == 'orderDesc'),
    ];
    if (orders.isEmpty) return rows;
    final numbered = rows.indexed.toList()
      ..sort((a, b) {
        for (final (key, :isDescending) in orders) {
          final order = _compareCells(a.$2[key], b.$2[key]);
          if (order != 0) return isDescending ? -order : order;
        }
        return a.$1.compareTo(b.$1);
      });
    return [for (final (_, row) in numbered) row];
  }

  /// An empty cell is greater than any other, as in the database.
  static int _compareCells(Object? a, Object? b) => switch ((a, b)) {
    (null, null) => 0,
    (null, _) => 1,
    (_, null) => -1,
    (final Object a, final Object b) => compareValues(a, b) ?? 0,
  };

  static List<Object?> _values(Json query) => switch (query['values']) {
    final List<Object?> values => values,
    null => const [],
    final Object value => [value],
  };

  static String _attribute(Json query) {
    final attribute = query['attribute'] as String;
    if (attribute.contains('.')) {
      throw UnsupportedError(
        'The fake does not imitate queries by a column of a related row: '
        '`$attribute`.',
      );
    }
    return attribute;
  }

  static bool _matches(Json row, Json query) {
    final method = query['method'] as String;
    if (!filters.contains(method)) {
      throw UnsupportedError(
        'The fake does not imitate the query `$method`. Check it against a '
        'server.',
      );
    }
    final values = _values(query);
    if (method == 'or') {
      return values.any((inner) => _matches(row, inner! as Json));
    }
    if (method == 'and') {
      return values.every((inner) => _matches(row, inner! as Json));
    }
    final key = _attribute(query);
    final Object? cell = row[key];
    if (method == 'isNull') return cell == null;
    if (method == 'isNotNull') return cell != null;
    if (values.isEmpty) {
      throw _invalid('$method queries require at least one value.');
    }
    if (cell == null) return false;
    return cell is List<Object?>
        ? _matchesList(cell, method, values, key)
        : _matchesValue(cell, method, values);
  }

  static bool _matchesList(
    List<Object?> cell,
    String method,
    List<Object?> values,
    String key,
  ) {
    bool holds(Object? value) =>
        cell.any((item) => item != null && isSame(item, value));
    return switch (method) {
      'contains' || 'containsAny' => values.any(holds),
      'containsAll' => values.every(holds),
      'notContains' => !values.any(holds),
      _ => throw _invalid(
        'Cannot query $method on attribute "$key" because it is an array.',
      ),
    };
  }

  static bool _matchesValue(Object cell, String method, List<Object?> values) {
    bool order(bool Function(int order) test) =>
        switch (compareValues(cell, values.first!)) {
          final order? => test(order),
          null => false,
        };
    // The server looks for a part of a text in any case.
    bool text(bool Function(String cell, String part) test) => values.any(
      (value) => test('$cell'.toLowerCase(), '$value'.toLowerCase()),
    );
    return switch (method) {
      'equal' => values.any((value) => isSame(cell, value)),
      'notEqual' => !values.any((value) => isSame(cell, value)),
      'lessThan' => order((order) => order < 0),
      'lessThanEqual' => order((order) => order <= 0),
      'greaterThan' => order((order) => order > 0),
      'greaterThanEqual' => order((order) => order >= 0),
      'between' || 'notBetween' =>
        (compareValues(cell, values[0]!)! >= 0 &&
                compareValues(cell, values[1]!)! <= 0) ==
            (method == 'between'),
      'startsWith' => text((cell, part) => cell.startsWith(part)),
      'notStartsWith' => !text((cell, part) => cell.startsWith(part)),
      'endsWith' => text((cell, part) => cell.endsWith(part)),
      'notEndsWith' => !text((cell, part) => cell.endsWith(part)),
      'contains' || 'containsAny' => text((cell, part) => cell.contains(part)),
      'notContains' => !text((cell, part) => cell.contains(part)),
      _ => throw _invalid('Cannot query $method on a value.'),
    };
  }

  static Exception _invalid(String message) => appwriteError(
    400,
    'general_query_invalid',
    message: 'Invalid query: $message',
  );
}

/// Whether the cell [a] holds [b]: a related row is compared by its id, a
/// date as a moment.
bool isSame(Object? a, Object? b) => switch ((a, b)) {
  ({r'$id': final Object? id}, _) => isSame(id, b),
  (final Object a, final Object b) => a == b || compareValues(a, b) == 0,
  _ => a == b,
};

final _dateTime = RegExp(r'^\d{4}-\d\d-\d\d[T ]\d\d:\d\d');

/// How [a] and [b] are ordered, or null when they cannot be compared.
int? compareValues(Object a, Object b) => switch ((a, b)) {
  (final num a, final num b) => a.compareTo(b),
  (final bool a, final bool b) => (a ? 1 : 0) - (b ? 1 : 0),
  (final String a, final String b) => _compareTexts(a, b),
  _ => null,
};

int _compareTexts(String a, String b) {
  if (_dateTime.hasMatch(a) && _dateTime.hasMatch(b)) {
    if ((DateTime.tryParse(a), DateTime.tryParse(b)) case (
      final a?,
      final b?,
    )) {
      return a.compareTo(b);
    }
  }
  // As the database does for Latin letters: by the letters first, and a
  // small one before the capital.
  final byLetters = a.toLowerCase().compareTo(b.toLowerCase());
  return byLetters != 0 ? byLetters : b.compareTo(a);
}
