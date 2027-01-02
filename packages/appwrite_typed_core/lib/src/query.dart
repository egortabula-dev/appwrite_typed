import 'package:appwrite_typed_core/src/column_conversions.dart';
import 'package:appwrite_typed_core/src/column_rules.dart';
import 'package:appwrite_typed_core/src/enum_value.dart';
import 'package:appwrite_typed_core/src/geometry.dart';
import 'package:appwrite_typed_core/src/wire.dart';
import 'package:fpdart/fpdart.dart';

/// A typed filter over the rows of the table modelled by [R].
///
/// Filters are only produced by column references, so a filter for one table
/// cannot be passed to the client of another.
///
/// There are three kinds, each a subtype of the previous one:
///
/// * [Filter] — anything a read accepts, including a filter by a column of a
///   related row;
/// * [ColumnFilter] — a filter on the columns of the row itself, which can
///   also go inside [Filter.or] and [Filter.and];
/// * [EventFilter] — a filter realtime understands too.
base class Filter<R> {
  const Filter._(this._build);

  /// Matches rows that satisfy at least one of [filters].
  ///
  /// A group of one filter is that filter, and an empty group matches every
  /// row: the server takes `or` of two filters or more, so a group whose
  /// filters were left out (for example, by a parameter not given) still
  /// reads. A filter that matches every row makes the whole group match
  /// every row.
  ///
  /// A filter by a column of a related row cannot be one of them: the server
  /// refuses it inside a group. Put it next to the group instead.
  static ColumnFilter<R> or<R>(List<ColumnFilter<R>> filters) =>
      // The client can check a group of filters it can check.
      filters.every((filter) => filter is EventFilter<R>)
      ? EventFilter.or(filters.cast())
      : ColumnFilter._(_join(filters, isOr: true));

  /// Matches rows that satisfy every one of [filters].
  ///
  /// A group of one filter is that filter, and an empty group matches every
  /// row. A filter that matches every row is left out of the group.
  ///
  /// A filter by a column of a related row cannot be one of them: the server
  /// refuses it inside a group. Put it next to the group instead.
  static ColumnFilter<R> and<R>(List<ColumnFilter<R>> filters) =>
      filters.every((filter) => filter is EventFilter<R>)
      ? EventFilter.and(filters.cast())
      : ColumnFilter._(_join(filters, isOr: false));

  /// Builds the query under a prefix, or is null when the filter matches
  /// every row and sends nothing.
  final _Build? _build;

  /// The Appwrite query string, with column keys under [prefix], or `None`
  /// when the filter matches every row: nothing is sent for it.
  Option<String> toQuery([String prefix = '']) =>
      Option.fromNullable(_build).map((build) => build(prefix));
}

typedef _Build = String Function(String prefix);

/// The query of [filters] joined by `or` when [isOr], else by `and`: the
/// only one left as it is,
/// none as a filter that matches every row.
_Build? _join<R>(List<Filter<R>> filters, {required bool isOr}) {
  if (isOr && filters.any((filter) => filter._build == null)) return null;
  final builds = [for (final filter in filters) ?filter._build];
  return switch (builds) {
    [] => null,
    [final only] => only,
    _ => (prefix) {
      final queries = [for (final build in builds) build(prefix)];
      return isOr ? WireQuery.or(queries) : WireQuery.and(queries);
    },
  };
}

/// The query strings of [filters], without the ones that match every row.
List<String> filterQueries<R>(Iterable<Filter<R>> filters) => [
  for (final filter in filters)
    if (filter._build case final build?) build(''),
];

/// A filter on the columns of the row itself, not on a related row.
///
/// Only these can be joined with [Filter.or] and [Filter.and].
base class ColumnFilter<R> extends Filter<R> {
  const ColumnFilter._(super._build) : super._();
}

/// A filter that can also narrow a realtime subscription.
///
/// Realtime understands fewer filters than a read does: comparisons with a
/// value, checks for null, and `or` and `and` over those. Filters by text
/// (`startsWith`, `contains`, `search`), `between`, filters over arrays and
/// filters by a related row are not among them: the server refuses the first
/// kinds and never matches the last, so a stream of row events does not
/// accept them.
///
/// The client can check such a filter on a row by itself: see [matches].
final class EventFilter<R> extends ColumnFilter<R> {
  const EventFilter._(super._build, this._test, {bool isExact = true})
    : _isExact = isExact,
      super._();

  /// Matches when at least one of [filters] matches.
  ///
  /// Groups are reduced as in [Filter.or].
  factory EventFilter.or(List<EventFilter<R>> filters) => EventFilter._(
    _join(filters, isOr: true),
    (row) => filters.isEmpty || filters.any((filter) => filter._test(row)),
    isExact: filters.every((filter) => filter._isExact),
  );

  /// Matches when every one of [filters] matches.
  ///
  /// Groups are reduced as in [Filter.and].
  factory EventFilter.and(List<EventFilter<R>> filters) => EventFilter._(
    _join(filters, isOr: false),
    (row) => filters.every((filter) => filter._test(row)),
    isExact: filters.every((filter) => filter._isExact),
  );

  final _Test _test;

  /// Whether [matches] says of the row of an event what the database would:
  /// see [rowTestOf].
  final bool _isExact;

  /// Whether [row], a row as the server sends it, matches the filter.
  ///
  /// A column without a value matches only `isNull`, and a column that is not
  /// in [row] counts as one without a value. Text is compared character by
  /// character, whatever rules the database has.
  bool matches(Map<String, dynamic> row) => _test(row);
}

typedef _Test = bool Function(Map<String, dynamic> row);

/// How to check [filter] on a row of an event as the database would, or null
/// when the client cannot and has to ask the server.
///
/// It cannot check a filter that is not an [EventFilter]; the order of text,
/// which the database compares by its collation; and `$updatedAt`, because
/// the event of an increment carries the time of the write before it.
bool Function(Map<String, dynamic> row)? rowTestOf<R>(Filter<R> filter) =>
    switch (filter) {
      Filter(_build: null) => (_) => true,
      EventFilter(_isExact: true, :final _test) => _test,
      _ => null,
    };

/// Checks with [test] the value a row has under [key], when it has one.
_Test _hasValue(String key, bool Function(Object value) test) =>
    (row) => switch (row[key]) {
      final Object value => test(value),
      null => false,
    };

/// A typed sort order over the rows of the table modelled by [R].
final class Sort<R> {
  const Sort._(this._build, [this._key]);

  /// Random order.
  factory Sort.random() => Sort._((_) => WireQuery.orderRandom());

  /// What the order is by, or null when it is not by a column of the row.
  final SortKey? _key;

  /// Builds the query with the column key under a prefix.
  final _Build _build;

  /// The Appwrite query string.
  String toQuery() => _build('');
}

/// A column rows are sorted by, and how the client compares its values.
final class SortKey {
  const SortKey._(this.key, this._read, {required this.isDescending});

  /// The key of the column.
  final String key;

  /// Whether the greatest value comes first.
  final bool isDescending;

  final Comparable<Object>? Function(Object raw)? _read;

  /// Whether the client puts values in the order the database does.
  bool get isComparable => _read != null;

  /// What to compare [row], a row as the server sends it, by; null when the
  /// column is empty there, or the client cannot compare it.
  Comparable<Object>? valueOf(Map<String, dynamic> row) => switch (row[key]) {
    final Object raw => _read?.call(raw),
    null => null,
  };
}

/// The column [sort] is by, or null when it is a random order or one by a
/// column of a joined row.
SortKey? sortKeyOf<R>(Sort<R> sort) => sort._key;

Comparable<Object>? _readNumber(Object raw) => raw is num ? raw : null;

Comparable<Object>? _readMoment(Object raw) =>
    raw is String ? DateTime.tryParse(raw)?.millisecondsSinceEpoch : null;

Comparable<Object>? _readBool(Object raw) => raw is bool ? (raw ? 1 : 0) : null;

/// The time of the last write of a row. The event of an increment carries
/// the time of the write before it, so the client does not judge by it.
const _updatedAtKey = r'$updatedAt';

/// A reference to a column of the table modelled by [R] holding values of [V].
base class Column<R, V extends Object> implements RuledColumn {
  /// Creates a reference to the column stored under [key], whose values the
  /// schema limits by [rule].
  const Column(this.key, {this.rule = const NoRule()});

  /// The column key on the server.
  @override
  final String key;

  @override
  final ColumnRule rule;

  /// Why the server would refuse [value] in this column, found without a
  /// request. `None` when nothing speaks against it.
  Option<ValueProblem> check(V value) => rule.check(encode(value));

  /// Converts a Dart value to the form Appwrite expects in a query.
  Object encode(V value) => value;

  /// How to read a value for [SortKey], or null when the database orders the
  /// values by rules the client does not know, as it does text.
  Comparable<Object>? Function(Object raw)? get _forOrder => null;

  /// Whether the client compares the values as the database does.
  bool get _isExact => key != _updatedAtKey;

  /// Whether [raw], as the server sends it, is [value].
  bool _isSame(Object raw, V value) => raw == encode(value);

  /// Rows where the column equals [value].
  EventFilter<R> equal(V value) => EventFilter._(
    (p) => WireQuery.equal('$p$key', encode(value)),
    _hasValue(key, (raw) => _isSame(raw, value)),
    isExact: _isExact,
  );

  /// Rows where the column differs from [value].
  EventFilter<R> notEqual(V value) => EventFilter._(
    (p) => WireQuery.notEqual('$p$key', encode(value)),
    _hasValue(key, (raw) => !_isSame(raw, value)),
    isExact: _isExact,
  );

  /// Rows where the column equals any of [values].
  EventFilter<R> isIn(List<V> values) => EventFilter._(
    (p) => WireQuery.equal('$p$key', values.map(encode).toList()),
    _hasValue(key, (raw) => values.any((value) => _isSame(raw, value))),
    isExact: _isExact,
  );

  /// Rows where the column differs from every one of [values].
  ///
  /// The server takes one value in `notEqual`, so this is `notEqual` for
  /// each value joined by `and`, sent as one query. A query is at most 4096
  /// characters long, which fits some 60 ids of 20 characters; a longer one
  /// the server refuses. An empty list matches every row.
  EventFilter<R> isNotIn(List<V> values) =>
      EventFilter.and([for (final value in values) notEqual(value)]);

  /// Rows where the column has no value.
  EventFilter<R> isNull() => EventFilter._(
    (p) => WireQuery.isNull('$p$key'),
    (row) => row[key] == null,
  );

  /// Rows where the column has a value.
  EventFilter<R> isNotNull() => EventFilter._(
    (p) => WireQuery.isNotNull('$p$key'),
    (row) => row[key] != null,
  );

  /// Ascending order by this column.
  Sort<R> get asc => Sort._(
    (p) => WireQuery.orderAsc('$p$key'),
    SortKey._(key, _forOrder, isDescending: false),
  );

  /// Descending order by this column.
  Sort<R> get desc => Sort._(
    (p) => WireQuery.orderDesc('$p$key'),
    SortKey._(key, _forOrder, isDescending: true),
  );
}

/// A column whose values can be compared: numbers, dates and text.
///
/// Text is compared as the database orders it.
base class ComparableColumn<R, V extends Object> extends Column<R, V> {
  /// Creates a reference to the column stored under [key].
  const ComparableColumn(super.key, {super.rule});

  /// How [raw], as the server sends it, stands to [value]: below zero when it
  /// is less, above when it is greater, null when they cannot be compared.
  int? _order(Object raw, V value) => switch ((raw, encode(value))) {
    (final num raw, final num value) => raw.compareTo(value),
    (final String raw, final String value) => raw.compareTo(value),
    _ => null,
  };

  /// Whether the client knows which of two values is greater as the database
  /// does: not of text.
  bool get _ordersExactly => _forOrder != null;

  _Test _ordered(V value, bool Function(int order) test) =>
      _hasValue(key, (raw) {
        final order = _order(raw, value);
        return order != null && test(order);
      });

  /// Rows where the column is greater than [value].
  EventFilter<R> greaterThan(V value) => EventFilter._(
    (p) => WireQuery.greaterThan('$p$key', encode(value)),
    _ordered(value, (order) => order > 0),
    isExact: _ordersExactly,
  );

  /// Rows where the column is greater than or equal to [value].
  EventFilter<R> greaterThanEqual(V value) => EventFilter._(
    (p) => WireQuery.greaterThanEqual('$p$key', encode(value)),
    _ordered(value, (order) => order >= 0),
    isExact: _ordersExactly,
  );

  /// Rows where the column is less than [value].
  EventFilter<R> lessThan(V value) => EventFilter._(
    (p) => WireQuery.lessThan('$p$key', encode(value)),
    _ordered(value, (order) => order < 0),
    isExact: _ordersExactly,
  );

  /// Rows where the column is less than or equal to [value].
  EventFilter<R> lessThanEqual(V value) => EventFilter._(
    (p) => WireQuery.lessThanEqual('$p$key', encode(value)),
    _ordered(value, (order) => order <= 0),
    isExact: _ordersExactly,
  );

  /// Rows where the column lies between [start] and [end], inclusive.
  ColumnFilter<R> between(V start, V end) => ColumnFilter._(
    (p) => WireQuery.between('$p$key', encode(start), encode(end)),
  );

  /// Rows where the column lies outside [start] and [end].
  ColumnFilter<R> notBetween(V start, V end) => ColumnFilter._(
    (p) => WireQuery.notBetween('$p$key', encode(start), encode(end)),
  );
}

/// An integer or floating-point column.
final class NumColumn<R, V extends num> extends ComparableColumn<R, V> {
  /// Creates a reference to the column stored under [key].
  const NumColumn(super.key, {super.rule});

  /// The least value the column takes, when the schema limits it.
  Option<V> get min => switch (rule) {
    RangeRule(:final min) => min.map((value) => value as V),
    _ => const None(),
  };

  /// The greatest value the column takes, when the schema limits it.
  Option<V> get max => switch (rule) {
    RangeRule(:final max) => max.map((value) => value as V),
    _ => const None(),
  };

  @override
  Comparable<Object>? Function(Object raw) get _forOrder => _readNumber;
}

/// A date and time column.
final class DateTimeColumn<R> extends ComparableColumn<R, DateTime> {
  /// Creates a reference to the column stored under [key].
  const DateTimeColumn(super.key);

  @override
  Comparable<Object>? Function(Object raw)? get _forOrder =>
      _isExact ? _readMoment : null;

  @override
  Object encode(DateTime value) => _encodeDate(value);

  // As moments: a server may write one with another offset.
  @override
  bool _isSame(Object raw, DateTime value) => _order(raw, value) == 0;

  @override
  int? _order(Object raw, DateTime value) => raw is String
      ? DateTime.tryParse(raw)?.compareTo(_keptDate(value))
      : null;
}

/// [value] as the server keeps it: in UTC, to the millisecond.
DateTime _keptDate(DateTime value) => value.toUtc().copyWith(microsecond: 0);

/// The form in which the server writes a date: `+00:00` at the end, not `Z`.
///
/// A read takes either. Realtime compares a filter with the row of an event as
/// text, so there the same moment written otherwise is another value.
String _encodeDate(DateTime value) =>
    _keptDate(value).toIso8601String().replaceFirst('Z', '+00:00');

/// The filters that read a column as text: by a part of it, by a pattern,
/// by a full-text search.
base mixin TextFilters<R, V extends Object> on Column<R, V> {
  /// Rows where the column starts with [value].
  ColumnFilter<R> startsWith(String value) =>
      ColumnFilter._((p) => WireQuery.startsWith('$p$key', value));

  /// Rows where the column ends with [value].
  ColumnFilter<R> endsWith(String value) =>
      ColumnFilter._((p) => WireQuery.endsWith('$p$key', value));

  /// Rows where the column contains [value] as a substring.
  ColumnFilter<R> contains(String value) =>
      ColumnFilter._((p) => WireQuery.contains('$p$key', value));

  /// Rows where the column does not start with [value].
  ColumnFilter<R> notStartsWith(String value) =>
      ColumnFilter._((p) => WireQuery.notStartsWith('$p$key', value));

  /// Rows where the column does not end with [value].
  ColumnFilter<R> notEndsWith(String value) =>
      ColumnFilter._((p) => WireQuery.notEndsWith('$p$key', value));

  /// Rows where the column does not contain [value] as a substring.
  ColumnFilter<R> notContains(String value) =>
      ColumnFilter._((p) => WireQuery.notContains('$p$key', value));

  /// Rows where the column matches the regular expression [pattern].
  ColumnFilter<R> regex(String pattern) =>
      ColumnFilter._((p) => WireQuery.regex('$p$key', pattern));

  /// Rows matching a full-text search for [value].
  ///
  /// Requires a full-text index on the column.
  ColumnFilter<R> search(String value) =>
      ColumnFilter._((p) => WireQuery.search('$p$key', value));

  /// Rows not matching a full-text search for [value].
  ///
  /// Requires a full-text index on the column.
  ColumnFilter<R> notSearch(String value) =>
      ColumnFilter._((p) => WireQuery.notSearch('$p$key', value));
}

/// A text column.
final class StringColumn<R> extends ComparableColumn<R, String>
    with TextFilters<R, String> {
  /// Creates a reference to the column stored under [key].
  const StringColumn(super.key, {super.rule});

  /// The greatest length of the text, in code points, when the schema limits
  /// it: see [LengthRule].
  Option<int> get maxLength => switch (rule) {
    LengthRule(:final maxLength) => Some(maxLength),
    FormatRule(:final format) => format.maxLength,
    _ => const None(),
  };
}

/// A text column read as a [Uri]. It is compared with an address, and
/// searched as the text it is kept as.
final class UriColumn<R> extends Column<R, Uri> with TextFilters<R, Uri> {
  /// Creates a reference to the column stored under [key].
  const UriColumn(super.key, {super.rule});

  @override
  Object encode(Uri value) => value.toString();
}

/// A whole-number column read as a [Duration].
final class DurationColumn<R> extends ComparableColumn<R, Duration> {
  /// Creates a reference to the column stored under [key], which counts in
  /// [unit].
  const DurationColumn(super.key, this.unit, {super.rule});

  @override
  Comparable<Object>? Function(Object raw) get _forOrder => _readNumber;

  /// What one unit of the column stands for.
  final DurationUnit unit;

  /// The whole units of [value]: what is less than one unit is dropped.
  @override
  Object encode(Duration value) => unit.count(value);
}

/// A text column that holds JSON.
///
/// The server keeps it as text and cannot look inside, and comparing or
/// sorting by the text of a JSON value means nothing, so all that can be
/// asked is whether the column has a value.
final class JsonColumn<R> implements RuledColumn {
  /// Creates a reference to the column stored under [key], whose text the
  /// schema limits by [rule].
  const JsonColumn(this.key, {this.rule = const NoRule()});

  /// The column key on the server.
  @override
  final String key;

  @override
  final ColumnRule rule;

  /// Rows where the column has no value.
  EventFilter<R> isNull() => EventFilter._(
    (p) => WireQuery.isNull('$p$key'),
    (row) => row[key] == null,
  );

  /// Rows where the column has a value.
  EventFilter<R> isNotNull() => EventFilter._(
    (p) => WireQuery.isNotNull('$p$key'),
    (row) => row[key] != null,
  );
}

/// A geometry column: points, lines or polygons, as [G] says.
///
/// Every filter takes any [Geometry] to compare with: a point column can be
/// asked for the rows within a polygon, a polygon column for the rows that
/// cover a point. The server needs no index for them.
///
/// Realtime does not take these filters, and rows cannot be sorted by a
/// geometry: only [isNull] and [isNotNull] go into a stream.
final class GeometryColumn<R, G extends Geometry> {
  /// Creates a reference to the column stored under [key].
  const GeometryColumn(this.key);

  /// The column key on the server.
  final String key;

  /// Rows whose geometry is closer to [from] than [meters].
  ///
  /// The distance is along the surface of the Earth, between the nearest
  /// points of the two geometries.
  ColumnFilter<R> distanceLessThan(Geometry from, num meters) => ColumnFilter._(
    (p) => WireQuery.distanceLessThan('$p$key', from.toJson(), meters),
  );

  /// Rows whose geometry is farther from [from] than [meters].
  ColumnFilter<R> distanceGreaterThan(Geometry from, num meters) =>
      ColumnFilter._(
        (p) => WireQuery.distanceGreaterThan('$p$key', from.toJson(), meters),
      );

  /// Rows whose geometry is exactly [meters] from [from].
  ColumnFilter<R> distanceEqual(Geometry from, num meters) => ColumnFilter._(
    (p) => WireQuery.distanceEqual('$p$key', from.toJson(), meters),
  );

  /// Rows whose geometry is not exactly [meters] from [from].
  ColumnFilter<R> distanceNotEqual(Geometry from, num meters) => ColumnFilter._(
    (p) => WireQuery.distanceNotEqual('$p$key', from.toJson(), meters),
  );

  /// Rows whose geometry shares at least one point with [other].
  ColumnFilter<R> intersects(Geometry other) =>
      ColumnFilter._((p) => WireQuery.intersects('$p$key', other.toJson()));

  /// Rows whose geometry shares no point with [other].
  ColumnFilter<R> notIntersects(Geometry other) =>
      ColumnFilter._((p) => WireQuery.notIntersects('$p$key', other.toJson()));

  /// Rows whose geometry crosses [other]: they share some inner points, but
  /// not all.
  ColumnFilter<R> crosses(Geometry other) =>
      ColumnFilter._((p) => WireQuery.crosses('$p$key', other.toJson()));

  /// Rows whose geometry does not cross [other].
  ColumnFilter<R> notCrosses(Geometry other) =>
      ColumnFilter._((p) => WireQuery.notCrosses('$p$key', other.toJson()));

  /// Rows whose geometry overlaps [other]: of the same dimension, sharing
  /// part of it, neither holding the other whole.
  ColumnFilter<R> overlaps(Geometry other) =>
      ColumnFilter._((p) => WireQuery.overlaps('$p$key', other.toJson()));

  /// Rows whose geometry does not overlap [other].
  ColumnFilter<R> notOverlaps(Geometry other) =>
      ColumnFilter._((p) => WireQuery.notOverlaps('$p$key', other.toJson()));

  /// Rows whose geometry touches [other]: their borders meet, their insides
  /// do not.
  ColumnFilter<R> touches(Geometry other) =>
      ColumnFilter._((p) => WireQuery.touches('$p$key', other.toJson()));

  /// Rows whose geometry does not touch [other].
  ColumnFilter<R> notTouches(Geometry other) =>
      ColumnFilter._((p) => WireQuery.notTouches('$p$key', other.toJson()));

  /// Rows whose geometry covers [other]: no point of [other] lies outside
  /// it. A delivery area that covers the address of an order.
  ColumnFilter<R> covers(Geometry other) =>
      ColumnFilter._((p) => WireQuery.covers('$p$key', other.toJson()));

  /// Rows whose geometry does not cover [other].
  ColumnFilter<R> notCovers(Geometry other) =>
      ColumnFilter._((p) => WireQuery.notCovers('$p$key', other.toJson()));

  /// Rows whose geometry is the same shape as [other].
  ColumnFilter<R> spatialEquals(Geometry other) =>
      ColumnFilter._((p) => WireQuery.spatialEquals('$p$key', other.toJson()));

  /// Rows whose geometry is not the same shape as [other].
  ColumnFilter<R> notSpatialEquals(Geometry other) => ColumnFilter._(
    (p) => WireQuery.notSpatialEquals('$p$key', other.toJson()),
  );

  /// Rows where the column has no value.
  EventFilter<R> isNull() => EventFilter._(
    (p) => WireQuery.isNull('$p$key'),
    (row) => row[key] == null,
  );

  /// Rows where the column has a value.
  EventFilter<R> isNotNull() => EventFilter._(
    (p) => WireQuery.isNotNull('$p$key'),
    (row) => row[key] != null,
  );
}

/// A boolean column.
final class BoolColumn<R> extends Column<R, bool> {
  /// Creates a reference to the column stored under [key].
  const BoolColumn(super.key);

  @override
  Comparable<Object>? Function(Object raw) get _forOrder => _readBool;
}

/// An enum column.
final class EnumColumn<R, E extends Enum> extends Column<R, E> {
  /// Creates a reference to the column stored under [key].
  ///
  /// The second argument converts an enum constant to its value on the
  /// server.
  const EnumColumn(super.key, this._toValue);

  final String Function(E value) _toValue;

  @override
  Object encode(E value) => _toValue(value);
}

/// The row id column.
final class IdColumn<R, I extends Object> extends Column<R, I> {
  /// Creates a reference to the `$id` column.
  const IdColumn() : super(r'$id');
}

/// The virtual folder of a file, as text or as the folder type [F] the spec
/// gives the bucket.
///
/// The server keeps a folder with a slash at the end and compares it as
/// text. A folder may be given here without the slash: it is added. The
/// empty one is the root of the bucket.
final class FolderColumn<R, F extends String> extends Column<R, F> {
  /// Creates a reference to the column stored under [key].
  const FolderColumn(super.key);

  @override
  String encode(F value) =>
      value.isEmpty || value.endsWith('/') ? value : '$value/';

  /// Files in [folder] and in every folder inside it, at any depth. The
  /// root matches every file.
  ///
  /// To leave out the folders inside, use [equal].
  ColumnFilter<R> within(F folder) => ColumnFilter._(
    folder.isEmpty
        ? null
        : (p) => WireQuery.startsWith('$p$key', encode(folder)),
  );
}

/// An array column holding elements of [V].
final class ListColumn<R, V extends Object> implements RuledColumn {
  /// Creates a reference to the column stored under [key].
  ///
  /// The second argument converts an element to its value on the server,
  /// for an enum the application declares itself.
  const ListColumn(this.key, [this._toValue]) : rule = const NoRule();

  /// Creates a reference to the column stored under [key], each element of
  /// which the schema limits by [rule].
  const ListColumn.ruled(this.key, this.rule) : _toValue = null;

  /// The column key on the server.
  @override
  final String key;

  /// What the schema says about each element.
  @override
  final ColumnRule rule;

  /// Why the server would refuse [value] as an element of the list, found
  /// without a request. `None` when nothing speaks against it.
  Option<ValueProblem> check(V value) => rule.check(encode(value));

  final Object Function(V value)? _toValue;

  /// Converts an element to the form Appwrite expects in a query.
  Object encode(V value) =>
      _toValue?.call(value) ??
      switch (value) {
        DateTime() => _encodeDate(value),
        ServerEnum() => value.value,
        _ => value,
      };

  /// Rows where the array has no value.
  ColumnFilter<R> isNull() => ColumnFilter._((p) => WireQuery.isNull('$p$key'));

  /// Rows where the array has a value.
  ColumnFilter<R> isNotNull() =>
      ColumnFilter._((p) => WireQuery.isNotNull('$p$key'));

  /// Rows whose array contains [value].
  ColumnFilter<R> contains(V value) =>
      ColumnFilter._((p) => WireQuery.containsAny('$p$key', [encode(value)]));

  /// Rows whose array does not contain [value].
  ColumnFilter<R> notContains(V value) =>
      ColumnFilter._((p) => WireQuery.notContains('$p$key', encode(value)));

  /// Rows whose array contains at least one of [values].
  ColumnFilter<R> containsAny(List<V> values) => ColumnFilter._(
    (p) => WireQuery.containsAny('$p$key', values.map(encode).toList()),
  );

  /// Rows whose array contains every one of [values].
  ColumnFilter<R> containsAll(List<V> values) => ColumnFilter._(
    (p) => WireQuery.containsAll('$p$key', values.map(encode).toList()),
  );
}

/// A relationship column pointing at the table modelled by [T].
final class RelationColumn<R, T> {
  /// Creates a reference to the relationship stored under [key].
  const RelationColumn(this.key);

  /// The column key on the server.
  final String key;

  /// Rows whose related row satisfies [filter].
  Filter<R> where(Filter<T> filter) => Filter._(switch (filter._build) {
    null => null,
    final build => (p) => build('$p$key.'),
  });

  /// Rows that have no related row.
  ColumnFilter<R> isNull() => ColumnFilter._((p) => WireQuery.isNull('$p$key'));

  /// Rows that have a related row.
  ColumnFilter<R> isNotNull() =>
      ColumnFilter._((p) => WireQuery.isNotNull('$p$key'));

  /// The select expression that loads the related row with all its columns.
  String get selectAll => '$key.*';

  /// Which of the related rows a read loads: those that match every filter
  /// of [where], sorted by [orderBy], at most [limit] of them. The server
  /// applies them to the rows of each row read, in lists only.
  ///
  /// The read has to load the relationship too, by its `select`: these say
  /// which rows, not which columns.
  ///
  /// For a relationship to many rows only. When no row of a relationship to
  /// one passes, the server 2.7.3 sends an object without an id in its place.
  RelatedRows<R> rows({
    List<Filter<T>> where = const [],
    List<Sort<T>> orderBy = const [],
    Option<int> limit = const Option.none(),
  }) {
    final queries = [
      ...filterQueries(where),
      for (final sort in orderBy) sort.toQuery(),
      if (limit case Some(:final value)) WireQuery.limit(value),
    ];
    // The server refuses a relationship query without queries in it.
    return RelatedRows._(
      queries.isEmpty ? null : WireQuery.relationship(key, queries),
    );
  }
}

/// Which of the rows a relationship relates a read loads: see
/// [RelationColumn.rows].
final class RelatedRows<R> {
  const RelatedRows._(this._query);

  /// The query sent, or null when nothing narrows the rows.
  final String? _query;
}

/// How a [Join] keeps the rows of the table it reads: only those with a
/// matching row in the joined table, or all of them.
enum JoinKind {
  /// Only the rows with a matching row in the joined table: `join`.
  inner('join'),

  /// Every row, with the columns of the joined table empty where no row
  /// matched: `leftJoin`.
  left('leftJoin');

  const JoinKind(this.method);

  /// The method of the query on the server.
  final String method;
}

/// Another table joined to the reads of the table modelled by [R], under
/// [alias]: the rows of [table], modelled by [T], whose columns match the
/// columns of the row read, as [on] pairs them.
///
/// A read that sends [toQuery] can filter and sort by the columns of the
/// joined row, through [where] and [sort]. The server applies the
/// permissions of the joined table too: with [JoinKind.inner] a row whose
/// joined row the caller cannot read is left out.
///
/// When several rows of [table] match one row, the read returns that row
/// once for each of them.
final class Join<R, T> {
  /// Joins [table] under [alias], matching each pair of [on]: the key of a
  /// column of the row read, or of a table joined before as
  /// `<alias>.<key>`, and the key of a column of [table].
  const Join({
    required this.table,
    required this.alias,
    required this.on,
    this.kind = JoinKind.inner,
  });

  /// The id of the joined table.
  final String table;

  /// The name the columns of the joined row go under: `<alias>.<key>`.
  final String alias;

  /// The pairs of columns that must be equal: a column of the row read and
  /// a column of the joined table.
  final List<(String, String)> on;

  /// Whether rows without a matching row are kept.
  final JoinKind kind;

  /// Rows whose joined row satisfies [filter].
  ColumnFilter<R> where(Filter<T> filter) =>
      ColumnFilter._(switch (filter._build) {
        null => null,
        final build => (p) => build('$p$alias.'),
      });

  /// [sort] by the column of the joined row.
  Sort<R> sort(Sort<T> sort) => Sort._((p) => sort._build('$p$alias.'));

  /// The Appwrite query string of the join.
  String toQuery() => WireQuery.join(kind.method, table, alias, [
    for (final (left, right) in on) WireQuery.on(left, '$alias.$right'),
  ]);
}

/// Builds the `queries` argument of a read call.
///
/// [select] lists the columns and related rows to load, and [related] which
/// of the related rows. The id type [I] must be an extension type over
/// [String].
List<String> rowQueries<R, I extends Object>({
  required List<String> select,
  List<Filter<R>> where = const [],
  List<Sort<R>> orderBy = const [],
  Option<int> limit = const Option.none(),
  Option<int> offset = const Option.none(),
  Option<I> cursorAfter = const Option.none(),
  Option<I> cursorBefore = const Option.none(),
  List<RelatedRows<R>> related = const [],
  List<Join<R, Object?>> joins = const [],
}) => [
  WireQuery.select(select),
  for (final join in joins) join.toQuery(),
  for (final rows in related) ?rows._query,
  ...filterQueries(where),
  for (final sort in orderBy) sort.toQuery(),
  if (limit case Some(:final value)) WireQuery.limit(value),
  if (offset case Some(:final value)) WireQuery.offset(value),
  if (cursorAfter case Some(:final value))
    WireQuery.cursorAfter(value as String),
  if (cursorBefore case Some(:final value))
    WireQuery.cursorBefore(value as String),
];

/// A key of the `metadata` object of the documents of a VectorsDB
/// collection, modelled by [R].
///
/// VectorsDB keeps metadata as one JSON object, and its keys filter less
/// than the columns of a table: equality, text and presence. They cannot be
/// compared by order or sorted by.
base class MetadataField<R> {
  /// Creates a reference to the key [key] of `metadata`.
  const MetadataField(this.key);

  /// The key inside `metadata`.
  final String key;

  /// The path the server reads for this key.
  String get _path => 'metadata.$key';

  /// Documents whose metadata has no value under this key.
  ColumnFilter<R> isNull() =>
      ColumnFilter._((p) => WireQuery.isNull('$p$_path'));

  /// Documents whose metadata has a value under this key.
  ColumnFilter<R> isNotNull() =>
      ColumnFilter._((p) => WireQuery.isNotNull('$p$_path'));
}

/// A key of `metadata` that holds a plain value of [V]: text, a number, a
/// flag or a value of an enum.
///
/// Equality is asked of the whole object, `{key: value}`, the one form the
/// server takes for values other than text. A value of a [ServerEnum] is
/// sent as its [ServerEnum.value].
base class MetadataValue<R, V extends Object> extends MetadataField<R> {
  /// Creates a reference to the key [key] of `metadata`; [encode] gives the
  /// value as JSON keeps it.
  const MetadataValue(super.key, [this._encode]);

  final Object Function(V value)? _encode;

  Object _json(V value) =>
      _encode?.call(value) ??
      switch (value) {
        final ServerEnum value => value.value,
        _ => value,
      };

  /// Documents whose metadata has [value] under this key.
  ColumnFilter<R> equal(V value) => ColumnFilter._(
    (p) => WireQuery.equal('${p}metadata', [
      {key: _json(value)},
    ]),
  );

  /// Documents whose metadata does not have [value] under this key, also
  /// when it has nothing there.
  ColumnFilter<R> notEqual(V value) => ColumnFilter._(
    (p) => WireQuery.notEqual('${p}metadata', {key: _json(value)}),
  );

  /// Documents whose metadata has any of [values] under this key. An empty
  /// list matches no document.
  ColumnFilter<R> isIn(List<V> values) => ColumnFilter._(
    (p) => WireQuery.equal('${p}metadata', [
      for (final value in values) {key: _json(value)},
    ]),
  );
}

/// A key of `metadata` that holds text.
final class MetadataText<R> extends MetadataValue<R, String> {
  /// Creates a reference to the key [key] of `metadata`.
  const MetadataText(super.key);

  /// Documents whose text under this key starts with [prefix].
  ColumnFilter<R> startsWith(String prefix) =>
      ColumnFilter._((p) => WireQuery.startsWith('$p$_path', prefix));

  /// Documents whose text under this key does not start with [prefix].
  ColumnFilter<R> notStartsWith(String prefix) =>
      ColumnFilter._((p) => WireQuery.notStartsWith('$p$_path', prefix));

  /// Documents whose text under this key ends with [suffix].
  ColumnFilter<R> endsWith(String suffix) =>
      ColumnFilter._((p) => WireQuery.endsWith('$p$_path', suffix));

  /// Documents whose text under this key does not end with [suffix].
  ColumnFilter<R> notEndsWith(String suffix) =>
      ColumnFilter._((p) => WireQuery.notEndsWith('$p$_path', suffix));

  /// Documents whose text under this key contains [part].
  ColumnFilter<R> contains(String part) =>
      ColumnFilter._((p) => WireQuery.contains('$p$_path', part));

  /// Documents whose text under this key does not contain [part].
  ColumnFilter<R> notContains(String part) =>
      ColumnFilter._((p) => WireQuery.notContains('$p$_path', part));
}
