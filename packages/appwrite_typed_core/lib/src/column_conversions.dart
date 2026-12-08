import 'package:dart_mappable/dart_mappable.dart';

/// Teaches `dart_mappable` to read and write a [Uri] kept as text.
///
/// The text is read with [Uri.parse], which takes nearly any text: a word
/// is a relative address to it. Only what it refuses, such as an unclosed
/// bracket of a host, throws, and the row is then reported as one that did
/// not decode.
///
/// `dart_mappable` keeps one mapper for a type in the whole application. An
/// application that registers a mapper of its own for [Uri] changes how the
/// generated models read and write it.
class UriMapper extends SimpleMapper<Uri> {
  /// Creates a [UriMapper].
  const UriMapper();

  @override
  Uri decode(Object value) => Uri.parse(value as String);

  @override
  Object? encode(Uri self) => self.toString();
}

/// What one unit of a whole-number column that holds a length of time
/// stands for.
enum DurationUnit {
  /// The column counts milliseconds.
  milliseconds(Duration(milliseconds: 1)),

  /// The column counts seconds.
  seconds(Duration(seconds: 1)),

  /// The column counts minutes.
  minutes(Duration(minutes: 1)),

  /// The column counts hours.
  hours(Duration(hours: 1)),

  /// The column counts days.
  days(Duration(days: 1));

  const DurationUnit(this.span);

  /// The length of time one unit stands for.
  final Duration span;

  /// How many whole units [duration] holds. What is left over, less than
  /// one unit, is dropped, as `Duration.inSeconds` drops it.
  int count(Duration duration) =>
      duration.inMicroseconds ~/ span.inMicroseconds;
}

/// Teaches `dart_mappable` to read and write a [Duration] as a count of
/// microseconds.
///
/// A column counts in a unit of its own, which a mapper cannot know: there
/// is one mapper for a type in the whole application. [DurationHook] on the
/// field converts between the unit of the column and microseconds, so every
/// field that uses this mapper uses the hook as well. An application that
/// registers a mapper of its own for [Duration] changes how the generated
/// models read and write it.
class DurationMapper extends SimpleMapper<Duration> {
  /// Creates a [DurationMapper].
  const DurationMapper();

  @override
  Duration decode(Object value) => Duration(microseconds: value as int);

  @override
  Object? encode(Duration self) => self.inMicroseconds;
}

/// Converts the number of a column that counts in [unit] to the
/// microseconds [DurationMapper] reads, and back.
///
/// The count is read the way a whole-number column is: the server may send
/// it as a number with a fraction of zero, or as text of digits. A number
/// that is not whole, and text that is not one, throws on the way in, so the
/// row is reported as one that did not decode. On the way out what is less
/// than one unit is dropped. No value, and the mark of a field that is left
/// out, pass as they are.
class DurationHook extends MappingHook {
  /// Creates a [DurationHook] for a column that counts in [unit].
  const DurationHook(this.unit);

  /// What one unit of the column stands for.
  final DurationUnit unit;

  @override
  Object? beforeDecode(Object? value) => switch (value) {
    final int count => count * unit.span.inMicroseconds,
    final double count when count == count.truncateToDouble() =>
      count.toInt() * unit.span.inMicroseconds,
    final num count => throw FormatException('$count is not a whole number'),
    final String text => int.parse(text) * unit.span.inMicroseconds,
    _ => value,
  };

  @override
  Object? afterEncode(Object? value) => switch (value) {
    final int microseconds => microseconds ~/ unit.span.inMicroseconds,
    _ => value,
  };
}
