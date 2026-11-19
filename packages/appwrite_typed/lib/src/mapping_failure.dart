/// A row that arrived from the server but could not be decoded into a model.
///
/// Carries only the row id, never the raw row: the object travels to error
/// reporting as is, and row data may contain personal information.
///
/// Written as text, it names the row and the kind of the error and leaves
/// the message of the error out: a decoder says what it could not read by
/// quoting it, so the message can hold the value of a column.
final class MappingFailure {
  /// Creates a [MappingFailure].
  const MappingFailure({
    required this.itemId,
    required this.error,
    required this.stackTrace,
  });

  /// The id of the row that failed to decode.
  final String itemId;

  /// The original decoding error. Its message may quote the value that
  /// could not be decoded: do not write it to a log as it is.
  final Object error;

  /// The stack trace of the decoding error.
  final StackTrace stackTrace;

  @override
  String toString() =>
      'MappingFailure(itemId: $itemId, error: ${error.runtimeType})';
}
