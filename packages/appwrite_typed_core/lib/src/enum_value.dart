import 'package:dart_mappable/dart_mappable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';

/// An enum generated from the values the server allows in a column or in a
/// preference of an account.
///
/// Only an enum can implement it. Its constants are the values this build of
/// the application knows: the server may have been given more since.
abstract interface class ServerEnum implements Enum {
  /// The value stored on the server.
  String get value;
}

/// What a read gives for a value of the enum [E]: one of the constants this
/// build knows, or a value the server has that this build does not.
///
/// The set of values on the server can grow after an application is
/// released. A row that holds a newer value is still read, with the value
/// as [UnknownValue]; what to do with it is the choice of the caller:
///
/// ```dart
/// final label = switch (post.type) {
///   KnownValue(value: PostType.text) => 'Text',
///   KnownValue(value: PostType.image) => 'Image',
///   UnknownValue() => 'Something newer',
/// };
/// ```
///
/// Such a `switch` has to name every constant and [UnknownValue]: when the
/// package is generated again after the server got a value, the code stops
/// compiling where the new constant has to be handled.
///
/// A write takes the enum itself, not this type: a value this build does
/// not know cannot be sent by mistake. The exception is what is written
/// whole, such as an array of an enum: there the values read with it have to
/// be sent back, or the write would erase them.
///
/// [E] is a generated enum, a [ServerEnum], or an enum of the application
/// the spec names under `enums` of a table. The type does not say so because `dart_mappable` reads and writes a generic type with a bound only
/// when the bound is a type it knows by itself.
@immutable
sealed class EnumValue<E> {
  const EnumValue();

  /// Reads [raw] as one of [values], or as an [UnknownValue] when it is
  /// none of them.
  static EnumValue<E> parse<E extends ServerEnum>(String raw, List<E> values) =>
      values
          .where((value) => value.value == raw)
          .firstOption
          .match(() => UnknownValue(raw), KnownValue.new);

  /// The constant, when this build knows the value.
  Option<E> get known;
}

/// A value this build knows.
final class KnownValue<E> extends EnumValue<E> {
  /// Creates a [KnownValue].
  const KnownValue(this.value);

  /// The constant.
  final E value;

  @override
  Option<E> get known => Option.of(value);

  // Two values are the same only when they are values of the same enum,
  // whichever of them is asked.
  @override
  bool operator ==(Object other) =>
      other is KnownValue<Object?> &&
      other.runtimeType == runtimeType &&
      other.value == value;

  @override
  int get hashCode => Object.hash(runtimeType, value);

  @override
  String toString() => 'KnownValue($value)';
}

/// A value the server has and this build does not know: it was added to the
/// server after the package was generated.
final class UnknownValue<E> extends EnumValue<E> {
  /// Creates an [UnknownValue]. A read creates it; application code needs
  /// it in tests, and for a preference to keep a value it was read with.
  const UnknownValue(this.raw);

  /// The value as it is stored on the server.
  final String raw;

  @override
  Option<E> get known => const Option.none();

  @override
  bool operator ==(Object other) =>
      other is UnknownValue<Object?> &&
      other.runtimeType == runtimeType &&
      other.raw == raw;

  @override
  int get hashCode => Object.hash(runtimeType, raw);

  @override
  String toString() => 'UnknownValue($raw)';
}

/// The text of a value, whether this build knows it or not.
extension EnumValueRaw<E extends ServerEnum> on EnumValue<E> {
  /// The value as it is stored on the server.
  String get raw => switch (this) {
    KnownValue(:final value) => value.value,
    UnknownValue(:final raw) => raw,
  };
}

/// Teaches `dart_mappable` the constants of the generated enum [E].
///
/// A generated model lists one for every enum it reads, with the type
/// written out: `ServerEnumMapper<PostType>(PostType.values)`. That is what
/// [EnumValueMapper] finds the constants of the enum by.
class ServerEnumMapper<E extends ServerEnum> extends SimpleMapper<E> {
  /// Creates a [ServerEnumMapper] of the constants [values].
  const ServerEnumMapper(this.values);

  /// The constants of the enum.
  final List<E> values;

  /// Reads [raw] as a constant of the enum, or as a value it does not have.
  EnumValue<E> parse(String raw) => EnumValue.parse(raw, values);

  @override
  E decode(Object value) => switch (value) {
    final String raw => switch (parse(raw)) {
      KnownValue(:final value) => value,
      UnknownValue() => throw MapperException.unknownEnumValue(raw),
    },
    _ => throw MapperException.unexpectedType(value.runtimeType, 'String'),
  };

  @override
  Object encode(E self) => self.value;
}

/// Teaches `dart_mappable` to read and write [EnumValue] fields.
///
/// Reading: text becomes the constant it names, or an [UnknownValue] with
/// the text. Anything but text is not a value of an enum, and fails the
/// row as before.
///
/// Writing: the value as the server stores it. For an [UnknownValue] that is
/// the text it was read with, so a model read and written back, as the
/// preferences of an account are, keeps what it does not know.
class EnumValueMapper extends SimpleMapper1<EnumValue<dynamic>> {
  /// Creates an [EnumValueMapper].
  const EnumValueMapper();

  @override
  EnumValue<A> decode<A>(Object value) => switch (value) {
    // An `OwnEnumHook` of the field has read it.
    final EnumValue<A> value => value,
    final String raw => switch (MapperContainer.globals.get<Object>(A)) {
      // A generated model lists the mapper of every enum it reads next to
      // this one, and the mapper found for `A` holds constants of `A` only.
      final ServerEnumMapper<ServerEnum> mapper => switch (mapper.parse(raw)) {
        KnownValue(:final A value) => KnownValue(value),
        KnownValue() => throw MapperException.unknownType(A),
        UnknownValue(:final raw) => UnknownValue(raw),
      },
      _ => throw MapperException.unknownType(A),
    },
    _ => throw MapperException.unexpectedType(value.runtimeType, 'String'),
  };

  @override
  Object encode<A>(EnumValue<A> self) => switch (self) {
    KnownValue(:final ServerEnum value) => value.value,
    KnownValue() => throw MapperException.unknownType(A),
    UnknownValue(:final raw) => raw,
  };

  @override
  Function get typeFactory =>
      <T>(Object? Function<V>() f) => f<EnumValue<T>>();
}
