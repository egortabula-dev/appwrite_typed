import 'package:appwrite_typed_core/src/column_operators.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';

/// What the schema says about the values of a column: how long a text may
/// be, between which bounds a number lies, in which format an address is
/// written.
///
/// The server checks the same on every write. A rule answers without a
/// request, so a form can say what is wrong while it is being filled in.
///
/// A rule refuses only what the server refuses for sure. Where the two could
/// differ it lets the value through, and the server has the last word.
@immutable
sealed class ColumnRule {
  const ColumnRule();

  /// What is wrong with [value], given as the server takes it: text or a
  /// number. `None` when the rule has nothing against it, and for null.
  Option<ValueProblem> check(Object? value);
}

/// The rule of a column whose values are not checked before a request.
final class NoRule extends ColumnRule {
  /// Creates a [NoRule].
  const NoRule();

  @override
  Option<ValueProblem> check(Object? value) => const None();
}

/// A text is at most [maxLength] characters long.
///
/// The server counts Unicode code points, and so does this: a letter of any
/// alphabet and a simple emoji are one each, an emoji joined from several is
/// as many as it is joined from. `String.length` counts some of them twice.
final class LengthRule extends ColumnRule {
  /// Creates a [LengthRule].
  const LengthRule(this.maxLength);

  /// The greatest length, in code points.
  final int maxLength;

  @override
  Option<ValueProblem> check(Object? value) {
    // A text is never shorter in code units than in code points.
    if (value is! String || value.length <= maxLength) return const None();
    final length = value.runes.length;
    return length <= maxLength
        ? const None()
        : Some(ValueTooLong(length: length, maxLength: maxLength));
  }
}

/// A number is not below [min] and not above [max]; both are allowed.
final class RangeRule extends ColumnRule {
  /// Creates a [RangeRule].
  const RangeRule({this.min = const None(), this.max = const None()});

  /// The least value, when it is limited.
  final Option<num> min;

  /// The greatest value, when it is limited.
  final Option<num> max;

  @override
  Option<ValueProblem> check(Object? value) {
    if (value is! num) return const None();
    // Written so that NaN, which loses every comparison, is refused too.
    final fits =
        min.match(() => true, (min) => value >= min) &&
        max.match(() => true, (max) => value <= max);
    return fits ? const None() : Some(ValueOutOfRange(min: min, max: max));
  }
}

/// A text is written in [format].
final class FormatRule extends ColumnRule {
  /// Creates a [FormatRule].
  const FormatRule(this.format);

  /// The format of the column.
  final ColumnFormat format;

  @override
  Option<ValueProblem> check(Object? value) {
    if (value is! String) return const None();
    final length = value.runes.length;
    if (format.maxLength case Some(
      value: final maxLength,
    ) when length > maxLength) {
      return Some(ValueTooLong(length: length, maxLength: maxLength));
    }
    final fits = switch (format) {
      ColumnFormat.email => _canBeEmail(value),
      ColumnFormat.url => _canBeUrl(value),
      ColumnFormat.ip => _isIpv4(value) || _isIpv6(value),
    };
    return fits ? const None() : Some(ValueMalformed(format));
  }
}

/// A format the server checks the text of a column against.
///
/// None of them takes an empty text: leave an optional column without a
/// value instead.
enum ColumnFormat {
  /// An email address, in Latin letters: `user@example.com`. At most 254
  /// characters.
  email(Some(254)),

  /// An address with its scheme: `https://example.com/path`. At most 2000
  /// characters. Spaces, and a domain in other letters than Latin, have to
  /// be encoded.
  url(Some(2000)),

  /// An IPv4 or IPv6 address.
  ip(None());

  const ColumnFormat(this.maxLength);

  /// The greatest length of the text, when the format limits it.
  final Option<int> maxLength;
}

/// Why the server would refuse a value.
///
/// It says what the column allows and not what the value was, so it is safe
/// to log.
@immutable
sealed class ValueProblem {
  const ValueProblem();
}

/// The text is longer than the column holds.
final class ValueTooLong extends ValueProblem {
  /// Creates a [ValueTooLong].
  const ValueTooLong({required this.length, required this.maxLength});

  /// The length of the text, in code points.
  final int length;

  /// The greatest length the column allows.
  final int maxLength;

  @override
  bool operator ==(Object other) =>
      other is ValueTooLong &&
      other.length == length &&
      other.maxLength == maxLength;

  @override
  int get hashCode => Object.hash(length, maxLength);

  @override
  String toString() => 'ValueTooLong($length of $maxLength characters)';
}

/// The number is below [min], above [max], or not a number at all.
final class ValueOutOfRange extends ValueProblem {
  /// Creates a [ValueOutOfRange].
  const ValueOutOfRange({this.min = const None(), this.max = const None()});

  /// The least value the column allows, when it is limited.
  final Option<num> min;

  /// The greatest value the column allows, when it is limited.
  final Option<num> max;

  @override
  bool operator ==(Object other) =>
      other is ValueOutOfRange && other.min == min && other.max == max;

  @override
  int get hashCode => Object.hash(min, max);

  @override
  String toString() {
    final bounds = [
      if (min case Some(:final value)) 'min $value',
      if (max case Some(:final value)) 'max $value',
    ];
    return 'ValueOutOfRange(${bounds.join(', ')})';
  }
}

/// The text is not in the [format] of the column.
final class ValueMalformed extends ValueProblem {
  /// Creates a [ValueMalformed].
  const ValueMalformed(this.format);

  /// The format of the column.
  final ColumnFormat format;

  @override
  bool operator ==(Object other) =>
      other is ValueMalformed && other.format == format;

  @override
  int get hashCode => format.hashCode;

  @override
  String toString() => 'ValueMalformed(${format.name})';
}

/// A reference to a column that knows the [rule] of its values.
abstract interface class RuledColumn {
  /// The column key on the server.
  String get key;

  /// What the schema says about the values of the column.
  ColumnRule get rule;
}

/// A value the server would refuse: the [column] it is for, and why.
@immutable
final class InvalidValue {
  /// Creates an [InvalidValue].
  const InvalidValue(this.column, this.problem);

  /// The key of the column on the server. For a row created together with
  /// another it starts with the relationship: `comments.text`.
  final String column;

  /// What is wrong with the value.
  final ValueProblem problem;

  /// What is wrong in [data], the columns of a row as a request sends them:
  /// at most one value for each of [columns], in their order. A list is
  /// refused for its first wrong element.
  static List<InvalidValue> of(
    Map<String, dynamic> data,
    List<RuledColumn> columns,
  ) => [
    for (final column in columns)
      if (_problemOf(data[column.key], column.rule) case Some(:final value))
        InvalidValue(column.key, value),
  ];

  static Option<ValueProblem> _problemOf(Object? value, ColumnRule rule) {
    if (value is! List) return rule.check(value);
    for (final item in value) {
      if (rule.check(item) case final Some<ValueProblem> problem) {
        return problem;
      }
    }
    return const None();
  }

  /// The step before a write of many rows that stops it when a value of one
  /// of them is wrong: fails with what [onInvalid] makes of the first value
  /// of [rows], the wrong values of each row, and the place of its row.
  static TaskEither<L, Unit> refuseRows<L>(
    List<List<InvalidValue>> rows,
    L Function(int index, String column, ValueProblem problem) onInvalid,
  ) {
    final index = rows.indexWhere((values) => values.isNotEmpty);
    if (index < 0) return TaskEither.of(unit);
    final InvalidValue(:column, :problem) = rows[index].first;
    return TaskEither.left(onInvalid(index, column, problem));
  }

  /// The same value of a row that is created with another, whose
  /// [relationship] leads to it.
  InvalidValue under(String relationship) =>
      InvalidValue('$relationship.$column', problem);

  @override
  bool operator ==(Object other) =>
      other is InvalidValue &&
      other.column == column &&
      other.problem == problem;

  @override
  int get hashCode => Object.hash(column, problem);

  @override
  String toString() => 'InvalidValue($column: $problem)';
}

/// The step before a write that stops it when a value is wrong.
extension InvalidValuesCheck on Iterable<InvalidValue> {
  /// Fails with what [onInvalid] makes of the first value, and does nothing
  /// when there is none.
  TaskEither<L, Unit> refuse<L>(
    L Function(String column, ValueProblem problem) onInvalid,
  ) => isEmpty
      ? TaskEither.of(unit)
      : TaskEither.left(onInvalid(first.column, first.problem));

  /// These without the ones of the columns [operators] change: an upsert
  /// sends the operator in place of the value, which is never written.
  Iterable<InvalidValue> notReplacedBy(
    List<ColumnOperator<Object?>> operators,
  ) {
    final replaced = {for (final operator in operators) operator.column};
    return where((value) => !replaced.contains(value.column));
  }
}

// What the formats take was compared with the server 2.8.2, on the values of
// test/fixtures/server_formats.json.

/// A space, a control character or one that is not ASCII.
final _notPlainAscii = RegExp(r'[^\x21-\x7E]');
final _emailName = RegExp(
  r"^[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+(?:\.[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+)*$",
);
final _hostLabel = RegExp(r'^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$');
final _startsWithLetter = RegExp('^[A-Za-z]');

bool _canBeEmail(String value) {
  final at = value.lastIndexOf('@');
  if (at < 1) return false;
  final name = value.substring(0, at);
  final domain = value.substring(at + 1);
  // A quoted name and an address in brackets have rules of their own: the
  // server tells.
  if (name.contains('"') || domain.startsWith('[')) return true;
  if (name.length > 64 || !_emailName.hasMatch(name)) return false;
  final labels = domain.split('.');
  return labels.length > 1 &&
      labels.every(_hostLabel.hasMatch) &&
      _startsWithLetter.hasMatch(labels.last);
}

final _spaceOrControl = RegExp(r'[\x00-\x20\x7F]');
final _scheme = RegExp(r'^([A-Za-z0-9.+-]+):');
final _authority = RegExp('^//([^/?#]+)');
final _port = RegExp(r':([^:\]]*)$');
final _portNumber = RegExp(r'^\+?[0-9]*$');

bool _canBeUrl(String value) {
  if (_spaceOrControl.hasMatch(value)) return false;
  final scheme = _scheme.firstMatch(value);
  if (scheme == null) return false;
  final name = scheme[1]!.toLowerCase();
  // These need no host.
  if (const {'mailto', 'news', 'file'}.contains(name)) return true;
  final authority = _authority.firstMatch(value.substring(scheme.end))?[1];
  if (authority == null) return false;
  if (name != 'http' && name != 'https') return true;
  var host = authority.substring(authority.lastIndexOf('@') + 1);
  if (_port.firstMatch(host) case final port?) {
    final number = port[1]!;
    if (!_portNumber.hasMatch(number)) return false;
    if ((int.tryParse(number) ?? 0) > 65535) return false;
    host = host.substring(0, port.start);
  }
  // An IPv6 address: the server tells.
  if (host.startsWith('[')) return true;
  if (host.endsWith('.')) host = host.substring(0, host.length - 1);
  return host.length <= 253 && host.split('.').every(_hostLabel.hasMatch);
}

final _byte = RegExp(r'^(?:0|[1-9][0-9]{0,2})$');
final _hextet = RegExp(r'^[0-9A-Fa-f]{1,4}$');

bool _isIpv4(String value) {
  final parts = value.split('.');
  return parts.length == 4 &&
      parts.every((part) => _byte.hasMatch(part) && int.parse(part) < 256);
}

bool _isIpv6(String value) {
  if (_notPlainAscii.hasMatch(value)) return false;
  final sides = value.split('::');
  if (sides.length > 2) return false;
  final groups = [
    for (final side in sides)
      if (side.isNotEmpty) ...side.split(':'),
  ];
  var count = groups.length;
  // The last four bytes can be written as an IPv4 address.
  if (groups.isNotEmpty && groups.last.contains('.')) {
    if (value.endsWith('::') || !_isIpv4(groups.removeLast())) return false;
    count++;
  }
  return groups.every(_hextet.hasMatch) &&
      (sides.length == 2 ? count < 8 : count == 8);
}
