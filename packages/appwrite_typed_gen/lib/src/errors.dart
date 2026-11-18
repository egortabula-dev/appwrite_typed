/// A problem in the spec or the schema that makes generation impossible.
class GenerationException implements Exception {
  /// Creates a [GenerationException].
  const GenerationException(this.message);

  /// What is wrong and where.
  final String message;

  @override
  String toString() => message;
}
