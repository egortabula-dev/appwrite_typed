/// An Appwrite event name with wildcards, such as
/// `databases.*.tables.orders.rows.*.create`.
///
/// The name is split on dots; `*` stands for any one part, and every other
/// part must be equal. As in the events a function subscribes to, a pattern
/// matches the events it is the beginning of: `users.*` matches
/// `users.u1.create`, and `users.*.update` matches `users.u1.update.email`.
final class EventPattern {
  const EventPattern._(this.source, this._parts);

  /// Parses [pattern]; throws [ArgumentError] when a part is empty.
  factory EventPattern.parse(String pattern) {
    final parts = pattern.split('.');
    if (parts.any((part) => part.isEmpty)) {
      throw ArgumentError.value(pattern, 'pattern', 'has an empty part');
    }
    return EventPattern._(pattern, parts);
  }

  /// The pattern as written.
  final String source;

  final List<String> _parts;

  /// Whether [event] is one this pattern stands for.
  bool matches(String event) {
    final parts = event.split('.');
    if (parts.length < _parts.length) return false;
    for (var i = 0; i < _parts.length; i++) {
      if (_parts[i] != '*' && _parts[i] != parts[i]) return false;
    }
    return true;
  }

  /// Orders patterns that match the same event, the more specific first:
  /// the longer one, then the one with fewer `*`.
  static int bySpecificity(EventPattern a, EventPattern b) {
    final byLength = b._parts.length.compareTo(a._parts.length);
    if (byLength != 0) return byLength;
    int stars(EventPattern p) => p._parts.where((part) => part == '*').length;
    return stars(a).compareTo(stars(b));
  }

  @override
  String toString() => source;
}
