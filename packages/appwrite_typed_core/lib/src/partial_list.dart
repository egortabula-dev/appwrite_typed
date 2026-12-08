import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';

/// A page of rows where every row was decoded independently.
///
/// Rows that failed to decode do not fail the whole page: they are reported
/// in [failures] next to the successfully decoded [items].
///
/// Two pages are equal when they hold equal rows in the same order, and the
/// same of everything else.
@immutable
final class PartialList<T> {
  /// Creates a [PartialList].
  const PartialList({
    required this.items,
    required this.failures,
    required this.total,
    this.nextRowId = const Option.none(),
    this.previousRowId = const Option.none(),
  });

  /// Creates the only page of a table that holds [items]: every row decoded,
  /// [total] is their number, and no page comes before or after it. For what
  /// a client answers in a test.
  PartialList.of(this.items)
    : failures = const [],
      total = Option.of(items.length),
      nextRowId = const Option.none(),
      previousRowId = const Option.none();

  /// Successfully decoded items.
  final List<T> items;

  /// Rows that could not be decoded, with their ids and reasons.
  final List<MappingFailure> failures;

  /// How many rows match the request on the server, or `None` when the
  /// request asked the server not to count them.
  final Option<int> total;

  /// The id of the last row of this page, to ask for the page after it, or
  /// `None` when the page came shorter than the limit: nothing follows it.
  ///
  /// It is the last row the server sent, decoded or not: a row that failed
  /// to decode still moves the page on. The generated packages give it the
  /// id type of the table as `nextCursor`.
  ///
  /// A page of exactly the limit may be the last one; the page after it is
  /// then empty.
  final Option<String> nextRowId;

  /// The id of the first row of this page, to ask for the page before it,
  /// or `None` when the page came shorter than the limit. It means something
  /// while paging backwards, with `cursorBefore`.
  final Option<String> previousRowId;

  /// Whether every received row was decoded.
  bool get isComplete => failures.isEmpty;

  /// How many rows this page received, decoded and failed together.
  int get received => items.length + failures.length;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PartialList<T> &&
          _equal(items, other.items) &&
          _equal(failures, other.failures) &&
          total == other.total &&
          nextRowId == other.nextRowId &&
          previousRowId == other.previousRowId;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(items),
    Object.hashAll(failures),
    total,
    nextRowId,
    previousRowId,
  );

  @override
  String toString() =>
      'PartialList<$T>(items: ${items.length}, failures: $failures, '
      'total: $total)';
}

/// Whether [a] and [b] hold equal items in the same order.
bool _equal<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Collects per-row decoding results into a [PartialList].
extension PartialListCollector<T> on Iterable<Either<MappingFailure, T>> {
  /// Splits the results into decoded items and failures.
  ///
  /// [ids] are the ids of the received rows in the order of the server and
  /// [limit] is how many were asked for: a page that came full gets the
  /// cursors of the pages around it.
  PartialList<T> toPartialList({
    required Option<int> total,
    List<String> ids = const [],
    int limit = 0,
  }) {
    final (failures, items) = partitionEithersEither();
    final isFull = ids.isNotEmpty && ids.length >= limit;
    return PartialList(
      items: items,
      failures: failures,
      total: total,
      nextRowId: isFull ? Option.of(ids.last) : const Option.none(),
      previousRowId: isFull ? Option.of(ids.first) : const Option.none(),
    );
  }
}
