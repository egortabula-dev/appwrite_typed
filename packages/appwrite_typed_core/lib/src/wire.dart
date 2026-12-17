/// The strings Appwrite reads as queries and as operators of a column.
///
/// The SDKs build them with `Query` and `Operator`, which differ from SDK
/// to SDK only in the package they come from. The core of the typed clients
/// depends on no SDK, so it builds the same strings itself. Every package
/// that uses an SDK has a test that compares these strings with the ones
/// its SDK builds.
library;

import 'dart:convert';

/// `{"method": …, "attribute": …, "values": […]}` as the SDKs write it:
/// no attribute when there is none, no values when there are none, and a
/// single value as a list of one.
String _wire(String method, [String? attribute, Object? values]) => jsonEncode({
  'method': method,
  'attribute': ?attribute,
  if (values != null) 'values': values is List ? values : [values],
});

/// The queries of rows the typed clients send, as the SDK `Query` builds
/// them.
abstract final class WireQuery {
  /// `equal`: [value] or, for a list, any of its items.
  static String equal(String attribute, Object? value) =>
      _wire('equal', attribute, value);

  /// `notEqual`.
  static String notEqual(String attribute, Object? value) =>
      _wire('notEqual', attribute, value);

  /// `regex`.
  static String regex(String attribute, String pattern) =>
      _wire('regex', attribute, pattern);

  /// `lessThan`.
  static String lessThan(String attribute, Object? value) =>
      _wire('lessThan', attribute, value);

  /// `lessThanEqual`.
  static String lessThanEqual(String attribute, Object? value) =>
      _wire('lessThanEqual', attribute, value);

  /// `greaterThan`.
  static String greaterThan(String attribute, Object? value) =>
      _wire('greaterThan', attribute, value);

  /// `greaterThanEqual`.
  static String greaterThanEqual(String attribute, Object? value) =>
      _wire('greaterThanEqual', attribute, value);

  /// `search`.
  static String search(String attribute, String value) =>
      _wire('search', attribute, value);

  /// `notSearch`.
  static String notSearch(String attribute, String value) =>
      _wire('notSearch', attribute, value);

  /// `isNull`.
  static String isNull(String attribute) => _wire('isNull', attribute);

  /// `isNotNull`.
  static String isNotNull(String attribute) => _wire('isNotNull', attribute);

  /// `between`, both ends included.
  static String between(String attribute, Object? start, Object? end) =>
      _wire('between', attribute, [start, end]);

  /// `notBetween`.
  static String notBetween(String attribute, Object? start, Object? end) =>
      _wire('notBetween', attribute, [start, end]);

  /// `startsWith`.
  static String startsWith(String attribute, String value) =>
      _wire('startsWith', attribute, value);

  /// `notStartsWith`.
  static String notStartsWith(String attribute, String value) =>
      _wire('notStartsWith', attribute, value);

  /// `endsWith`.
  static String endsWith(String attribute, String value) =>
      _wire('endsWith', attribute, value);

  /// `notEndsWith`.
  static String notEndsWith(String attribute, String value) =>
      _wire('notEndsWith', attribute, value);

  /// `contains`.
  static String contains(String attribute, Object? value) =>
      _wire('contains', attribute, value);

  /// `notContains`.
  static String notContains(String attribute, Object? value) =>
      _wire('notContains', attribute, value);

  /// `containsAny`.
  static String containsAny(String attribute, List<Object?> values) =>
      _wire('containsAny', attribute, values);

  /// `containsAll`.
  static String containsAll(String attribute, List<Object?> values) =>
      _wire('containsAll', attribute, values);

  /// `vectorDot`: the rows nearest to [vector] by dot product.
  static String vectorDot(String attribute, List<num> vector) =>
      _wire('vectorDot', attribute, [vector]);

  /// `vectorCosine`: the rows nearest to [vector] by cosine similarity.
  static String vectorCosine(String attribute, List<num> vector) =>
      _wire('vectorCosine', attribute, [vector]);

  /// `vectorEuclidean`: the rows nearest to [vector] by Euclidean distance.
  static String vectorEuclidean(String attribute, List<num> vector) =>
      _wire('vectorEuclidean', attribute, [vector]);

  /// `or` of [queries], each a query string.
  static String or(List<String> queries) =>
      _wire('or', null, queries.map(jsonDecode).toList());

  /// `and` of [queries], each a query string.
  static String and(List<String> queries) =>
      _wire('and', null, queries.map(jsonDecode).toList());

  /// `relationship`: what to read of the related rows under [attribute].
  static String relationship(String attribute, List<String> queries) =>
      _wire('relationship', attribute, queries.map(jsonDecode).toList());

  /// `select`.
  static String select(List<String> attributes) =>
      _wire('select', null, attributes);

  /// `orderAsc`.
  static String orderAsc(String attribute) => _wire('orderAsc', attribute);

  /// `orderDesc`.
  static String orderDesc(String attribute) => _wire('orderDesc', attribute);

  /// `on`: the column [left] of the rows read equals [right], a column of
  /// a joined table.
  static String on(String left, String right) =>
      _wire('on', null, [left, '=', right]);

  /// A join of [table] under [alias], by [method] (`join`, `leftJoin`),
  /// matching rows by [on], each a query of [WireQuery.on].
  static String join(
    String method,
    String table,
    String alias,
    List<String> on,
  ) => _wire(method, table, [alias, ...on.map(jsonDecode)]);

  /// `orderRandom`.
  static String orderRandom() => _wire('orderRandom');

  /// `cursorBefore`.
  static String cursorBefore(String id) => _wire('cursorBefore', null, id);

  /// `cursorAfter`.
  static String cursorAfter(String id) => _wire('cursorAfter', null, id);

  /// `limit`.
  static String limit(int limit) => _wire('limit', null, limit);

  /// `offset`.
  static String offset(int offset) => _wire('offset', null, offset);

  /// [method] of the distance from [geometry], in its wire form: in meters
  /// when [meters], else in the degrees of the coordinates.
  static String _distance(
    String method,
    String attribute,
    Object geometry,
    num distance, {
    required bool meters,
  }) => _wire(method, attribute, [
    [geometry, distance, meters],
  ]);

  /// `distanceEqual`.
  static String distanceEqual(
    String attribute,
    Object geometry,
    num distance, {
    bool meters = true,
  }) =>
      _distance('distanceEqual', attribute, geometry, distance, meters: meters);

  /// `distanceNotEqual`.
  static String distanceNotEqual(
    String attribute,
    Object geometry,
    num distance, {
    bool meters = true,
  }) => _distance(
    'distanceNotEqual',
    attribute,
    geometry,
    distance,
    meters: meters,
  );

  /// `distanceGreaterThan`.
  static String distanceGreaterThan(
    String attribute,
    Object geometry,
    num distance, {
    bool meters = true,
  }) => _distance(
    'distanceGreaterThan',
    attribute,
    geometry,
    distance,
    meters: meters,
  );

  /// `distanceLessThan`.
  static String distanceLessThan(
    String attribute,
    Object geometry,
    num distance, {
    bool meters = true,
  }) => _distance(
    'distanceLessThan',
    attribute,
    geometry,
    distance,
    meters: meters,
  );

  /// `intersects`, with [geometry] in its wire form.
  static String intersects(String attribute, Object geometry) =>
      _wire('intersects', attribute, [geometry]);

  /// `notIntersects`, with [geometry] in its wire form.
  static String notIntersects(String attribute, Object geometry) =>
      _wire('notIntersects', attribute, [geometry]);

  /// `crosses`, with [geometry] in its wire form.
  static String crosses(String attribute, Object geometry) =>
      _wire('crosses', attribute, [geometry]);

  /// `notCrosses`, with [geometry] in its wire form.
  static String notCrosses(String attribute, Object geometry) =>
      _wire('notCrosses', attribute, [geometry]);

  /// `overlaps`, with [geometry] in its wire form.
  static String overlaps(String attribute, Object geometry) =>
      _wire('overlaps', attribute, [geometry]);

  /// `notOverlaps`, with [geometry] in its wire form.
  static String notOverlaps(String attribute, Object geometry) =>
      _wire('notOverlaps', attribute, [geometry]);

  /// `touches`, with [geometry] in its wire form.
  static String touches(String attribute, Object geometry) =>
      _wire('touches', attribute, [geometry]);

  /// `notTouches`, with [geometry] in its wire form.
  static String notTouches(String attribute, Object geometry) =>
      _wire('notTouches', attribute, [geometry]);

  /// `covers`, with [geometry] in its wire form.
  static String covers(String attribute, Object geometry) =>
      _wire('covers', attribute, [geometry]);

  /// `notCovers`, with [geometry] in its wire form.
  static String notCovers(String attribute, Object geometry) =>
      _wire('notCovers', attribute, [geometry]);

  /// `spatialEquals`, with [geometry] in its wire form.
  static String spatialEquals(String attribute, Object geometry) =>
      _wire('spatialEquals', attribute, [geometry]);

  /// `notSpatialEquals`, with [geometry] in its wire form.
  static String notSpatialEquals(String attribute, Object geometry) =>
      _wire('notSpatialEquals', attribute, [geometry]);
}

/// What `arrayFilter` keeps, as the SDK `Condition` names it.
enum WireCondition {
  /// `equal`.
  equal('equal'),

  /// `notEqual`.
  notEqual('notEqual'),

  /// `greaterThan`.
  greaterThan('greaterThan'),

  /// `greaterThanEqual`.
  greaterThanEqual('greaterThanEqual'),

  /// `lessThan`.
  lessThan('lessThan'),

  /// `lessThanEqual`.
  lessThanEqual('lessThanEqual'),

  /// `contains`.
  contains('contains'),

  /// `isNull`.
  isNull('isNull'),

  /// `isNotNull`.
  isNotNull('isNotNull');

  const WireCondition(this.value);

  /// The name the server reads.
  final String value;

  @override
  String toString() => value;
}

/// The operators of a column the typed clients send, as the SDK `Operator`
/// builds them, with the same checks of the numbers.
abstract final class WireOperator {
  static String _op(String method, List<Object?> values) =>
      jsonEncode({'method': method, 'values': values});

  static void _finite(num? value, String what) {
    if (value != null && (value.toDouble().isNaN || value.isInfinite)) {
      throw ArgumentError('$what cannot be NaN or Infinity');
    }
  }

  static String _bounded(
    String method,
    (num, String) value,
    (num?, String) bound,
  ) {
    _finite(value.$1, value.$2);
    _finite(bound.$1, bound.$2);
    return _op(method, [value.$1, ?bound.$1]);
  }

  /// `increment` by [value], up to [max].
  static String increment([num value = 1, num? max]) =>
      _bounded('increment', (value, 'Value'), (max, 'Max'));

  /// `decrement` by [value], down to [min].
  static String decrement([num value = 1, num? min]) =>
      _bounded('decrement', (value, 'Value'), (min, 'Min'));

  /// `multiply` by [factor], up to [max].
  static String multiply(num factor, [num? max]) =>
      _bounded('multiply', (factor, 'Factor'), (max, 'Max'));

  /// `divide` by [divisor], down to [min].
  static String divide(num divisor, [num? min]) {
    _finite(divisor, 'Divisor');
    _finite(min, 'Min');
    if (divisor == 0) throw ArgumentError('Divisor cannot be zero');
    return _op('divide', [divisor, ?min]);
  }

  /// `modulo` by [divisor].
  static String modulo(num divisor) {
    _finite(divisor, 'Divisor');
    if (divisor == 0) throw ArgumentError('Divisor cannot be zero');
    return _op('modulo', [divisor]);
  }

  /// `power` of [exponent], up to [max].
  static String power(num exponent, [num? max]) =>
      _bounded('power', (exponent, 'Exponent'), (max, 'Max'));

  /// `arrayAppend`.
  static String arrayAppend(List<Object?> values) => _op('arrayAppend', values);

  /// `arrayPrepend`.
  static String arrayPrepend(List<Object?> values) =>
      _op('arrayPrepend', values);

  /// `arrayInsert` of [value] at [index].
  static String arrayInsert(int index, Object? value) =>
      _op('arrayInsert', [index, value]);

  /// `arrayRemove`.
  static String arrayRemove(Object? value) => _op('arrayRemove', [value]);

  /// `arrayUnique`.
  static String arrayUnique() => _op('arrayUnique', []);

  /// `arrayIntersect`.
  static String arrayIntersect(List<Object?> values) =>
      _op('arrayIntersect', values);

  /// `arrayDiff`.
  static String arrayDiff(List<Object?> values) => _op('arrayDiff', values);

  /// `arrayFilter`: keeps the items [condition] holds for.
  static String arrayFilter(WireCondition condition, [Object? value]) =>
      _op('arrayFilter', [condition.value, value]);

  /// `stringConcat`.
  static String stringConcat(Object? value) => _op('stringConcat', [value]);

  /// `stringReplace`.
  static String stringReplace(String search, String replace) =>
      _op('stringReplace', [search, replace]);

  /// `toggle`.
  static String toggle() => _op('toggle', []);

  /// `dateAddDays`.
  static String dateAddDays(int days) => _op('dateAddDays', [days]);

  /// `dateSubDays`.
  static String dateSubDays(int days) => _op('dateSubDays', [days]);

  /// `dateSetNow`.
  static String dateSetNow() => _op('dateSetNow', []);
}
