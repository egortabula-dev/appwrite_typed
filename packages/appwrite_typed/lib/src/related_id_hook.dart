import 'package:dart_mappable/dart_mappable.dart';

/// Reads a relationship as the id of the related row, or the ids of the
/// related rows.
///
/// The server sends a relationship in different shapes: the bare id when the
/// related row was not asked for, an object when it was, and always an
/// object in the response to a write. This hook reduces all of them to the
/// id, so a field declared as an id decodes from any of them.
class RelatedIdHook extends MappingHook {
  /// Creates a [RelatedIdHook].
  const RelatedIdHook();

  @override
  Object? beforeDecode(Object? value) => switch (value) {
    {r'$id': final Object id} => id,
    final List<dynamic> list => [for (final item in list) beforeDecode(item)],
    _ => value,
  };
}
