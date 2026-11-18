import 'package:appwrite_typed/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';

/// A page of rows where every row was decoded independently.
///
/// Rows that failed to decode do not fail the whole page: they are reported
/// in [failures] next to the successfully decoded [items].
final class PartialList<T> {
  /// Creates a [PartialList].
  const PartialList({
    required this.items,
    required this.failures,
    required this.total,
  });

  /// Successfully decoded items.
  final List<T> items;

  /// Rows that could not be decoded, with their ids and reasons.
  final List<MappingFailure> failures;

  /// How many rows match the request on the server, or `None` when the
  /// request asked the server not to count them.
  final Option<int> total;

  /// Whether every received row was decoded.
  bool get isComplete => failures.isEmpty;

  /// How many rows this page received, decoded and failed together.
  int get received => items.length + failures.length;
}

/// Collects per-row decoding results into a [PartialList].
extension PartialListCollector<T> on Iterable<Either<MappingFailure, T>> {
  /// Splits the results into decoded items and failures.
  PartialList<T> toPartialList({required Option<int> total}) {
    final (failures, items) = partitionEithersEither();
    return PartialList(items: items, failures: failures, total: total);
  }
}
