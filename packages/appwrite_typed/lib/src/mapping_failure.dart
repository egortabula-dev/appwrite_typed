/// A row that arrived from the server but could not be decoded into a model.
///
/// Carries only the row id, never the raw row: the object travels to error
/// reporting as is, and row data may contain personal information.
final class MappingFailure {
  /// Creates a [MappingFailure].
  const MappingFailure({
    required this.itemId,
    required this.error,
    required this.stackTrace,
  });

  /// The id of the row that failed to decode.
  final String itemId;

  /// The original decoding error.
  final Object error;

  /// The stack trace of the decoding error.
  final StackTrace stackTrace;

  @override
  String toString() => 'MappingFailure(itemId: $itemId, error: $error)';
}
