import 'package:appwrite_typed_core/src/enum_value.dart';
import 'package:dart_mappable/dart_mappable.dart';
import 'package:fpdart/fpdart.dart';

/// Reads and writes a column of an enum as [E], an enum the application
/// declares itself: the `enums` key of a table in the spec.
///
/// The generated models and payloads put it on the field of the column. It is
/// a hook of the field and not a mapper of the enum on purpose:
/// `dart_mappable` keeps one mapper for a type in the whole application, and
/// the application may have one for its enum, with values of its own.
///
/// Reading: text becomes the constant it stands for, or an [UnknownValue]
/// with the text, in a column of one value and in an array alike. Writing:
/// the value as the server stores it. `None` and `Some(None)` mean in a
/// payload what they mean in every other column.
class OwnEnumHook<E extends Enum> extends MappingHook {
  /// Creates an [OwnEnumHook] of the constants [values], each stored on the
  /// server as what [valueOf] gives for it.
  const OwnEnumHook(this.values, this.valueOf);

  /// The constants of the enum.
  final List<E> values;

  /// The value of a constant on the server.
  final String Function(E value) valueOf;

  // `dart_mappable` names a generic type by the types it knows, and nothing
  // else tells it of this one.
  static final _known = <Type>{};

  void _introduce() {
    if (_known.add(E)) MapperBase.addType<E>();
  }

  @override
  Object? beforeDecode(Object? value) {
    _introduce();
    return switch (value) {
      final String raw =>
        values
            .where((value) => valueOf(value) == raw)
            .firstOption
            .match(() => UnknownValue<E>(raw), KnownValue<E>.new),
      final List<dynamic> list => [for (final item in list) beforeDecode(item)],
      _ => value,
    };
  }

  @override
  Object? beforeEncode(Object? value) {
    _introduce();
    return switch (value) {
      final E value => valueOf(value),
      KnownValue(value: final E value) => valueOf(value),
      UnknownValue<E>(:final raw) => raw,
      Some(value: None()) => null,
      Some(:final Object value) => beforeEncode(value),
      final List<dynamic> list => [for (final item in list) beforeEncode(item)],
      _ => value,
    };
  }
}
