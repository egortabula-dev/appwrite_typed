import 'package:dart_mappable/dart_mappable.dart';
import 'package:fpdart/fpdart.dart';

/// Stands in an encoded map for an [Option] field holding `None`.
///
/// [OptionHook] removes these entries before the map leaves the class.
final class _Absent {
  const _Absent();
}

/// Teaches `dart_mappable` to read and write fpdart [Option] fields.
///
/// Reading: a present value decodes to `Some`. A missing or `null` value
/// never reaches this mapper: the field falls back to its
/// `const Option.none()` default.
///
/// Writing: `None` means the key is left out of the map, `Some(value)` writes
/// the value. A value that is itself an [Option] can write `null`:
/// `Some(None)`. A write payload relies on this to tell "leave the column
/// alone" from "clear the column"; `dart_mappable` alone either keeps every
/// `null` or drops every `null`.
///
/// Leaving a key out takes two steps, because a field mapper cannot remove
/// its own key: this mapper marks the field, and [OptionHook] on the class
/// drops the marked keys. Every class that uses this mapper must use the
/// hook as well.
///
/// There is one mapper for models and payloads alike on purpose:
/// `dart_mappable` keeps custom mappers in one global registry by type, so a
/// second mapper for [Option] would replace this one.
class OptionMapper extends SimpleMapper1<Option<dynamic>> {
  /// Creates an [OptionMapper].
  const OptionMapper();

  @override
  Option<A> decode<A>(Object value) =>
      Option.of(MapperContainer.globals.fromValue<A>(value));

  @override
  Object? encode<A>(Option<A> self) => switch (self) {
    None() => const _Absent(),
    Some(value: None()) => null,
    // Encoded as what the field is declared to hold. An inner option comes
    // back to this mapper with its own type, so a class inside it is
    // written as that class and not as one of an unknown type.
    Some(:final value) => MapperContainer.globals.toValue<A>(value),
  };

  /// Two options that hold equal lists are equal: `Option` itself compares
  /// what it holds with `==`, and for a list that is whether it is the same
  /// object.
  @override
  bool equals(Option<dynamic> value, Object? other, MappingContext context) =>
      switch ((value, other)) {
        (Some(value: final held), Some(value: final held2)) =>
          context.container.isEqual(held, held2),
        (None(), None()) => true,
        _ => false,
      };

  @override
  int hash(Option<dynamic> value, MappingContext context) => switch (value) {
    Some(:final value) => context.container.hash(value),
    None() => 0,
  };

  @override
  Function get typeFactory =>
      <T>(Object? Function<V>() f) => f<Option<T>>();
}

/// Leaves a field out of the encoded map of its class, which must use
/// [OptionHook].
///
/// A create payload holds the new related rows of a row in fields of their
/// own, and its `toData` writes them into the columns of the relationships.
/// The fields still count in `==`, `copyWith` and `toString`.
class NotAColumnHook extends MappingHook {
  /// Creates a [NotAColumnHook].
  const NotAColumnHook();

  @override
  Object? beforeEncode(Object? value) => const _Absent();
}

/// Drops the keys of `None` fields from the encoded map of a class.
///
/// See [OptionMapper].
class OptionHook extends MappingHook {
  /// Creates an [OptionHook].
  const OptionHook();

  @override
  Object? afterEncode(Object? value) => switch (value) {
    final Map<String, dynamic> map => Map.of(
      map,
    )..removeWhere((_, value) => value is _Absent),
    _ => value,
  };
}
