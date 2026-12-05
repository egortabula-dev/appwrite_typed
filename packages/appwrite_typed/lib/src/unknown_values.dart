import 'package:meta/meta.dart';

/// Where an enum is declared, which says who checked its values.
enum EnumOrigin {
  /// A column of a table: the server checked the value against the schema.
  column,

  /// A field of a struct of the spec: JSON in a text column or passed to a
  /// function. The server checks nothing in it.
  struct,

  /// A preference of the account. The client writes it, and the server
  /// checks nothing in it.
  preference,
}

/// A value of an enum that this build does not know, found in what a call
/// read.
@immutable
final class UnknownEnumValue {
  /// Creates an [UnknownEnumValue].
  const UnknownEnumValue({
    required this.source,
    required this.raw,
    required this.origin,
  });

  /// Where the enum is declared, in the terms of the server: `posts.type`
  /// for a column, `LeadContact.type` for a field of a struct,
  /// `account.prefs.theme` for a preference. A column of a related row is
  /// named by its own table: `users.gender`.
  final String source;

  /// The value as it is stored.
  ///
  /// Only for a [EnumOrigin.column] did the server check it. Any other was
  /// written by a client and may hold anything, personal data included: it
  /// is not to be logged as it is.
  final String raw;

  /// Where the enum is declared.
  final EnumOrigin origin;

  /// Whether the server checked [raw] against a schema, which makes it a
  /// name the schema declares and nothing else.
  ///
  /// It is known when the package is generated: if the column has since
  /// stopped being an enum on the server, an older build still takes what it
  /// holds for a checked value.
  bool get isSchemaValue => origin == EnumOrigin.column;

  @override
  bool operator ==(Object other) =>
      other is UnknownEnumValue &&
      other.source == source &&
      other.raw == raw &&
      other.origin == origin;

  @override
  int get hashCode => Object.hash(source, raw, origin);

  /// `posts.type = audio`. A value nobody checked is not shown:
  /// `account.prefs.theme (value not shown)`.
  @override
  String toString() =>
      isSchemaValue ? '$source = $raw' : '$source (value not shown)';
}

/// What a read gives that can hold values of enums this build does not
/// know: the models of rows, structs, aggregates and preferences that have
/// an enum somewhere in them.
abstract interface class ReportsUnknownValues {
  /// The values of enums in this object, and in the objects it holds, that
  /// this build does not know. Empty when there are none.
  Iterable<UnknownEnumValue> get unknownValues;
}
