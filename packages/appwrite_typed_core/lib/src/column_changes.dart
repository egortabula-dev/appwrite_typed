import 'package:appwrite_typed_core/src/enum_value.dart';
import 'package:fpdart/fpdart.dart';

/// What an update has to write to turn a saved row into an edited one, one
/// column at a time: the fields of an update payload.
///
/// The method `changesTo` of a generated row model is built from these, and
/// so can be a payload made from the fields of a form:
///
/// ```dart
/// final changes = PostUpdatePayload(
///   title: ColumnChanges.of(post.title, titleField.text),
///   subtitle: ColumnChanges.optional(newSubtitle, clear: isSubtitleRemoved),
/// );
/// ```
abstract final class ColumnChanges {
  /// The value to write when [edited] differs from [saved], `None` when the
  /// two are the [same].
  ///
  /// For an optional column both are an [Option], and so is the value to
  /// write: `Some(None)` clears the column.
  static Option<T> of<T>(T saved, T edited) =>
      same(saved, edited) ? const Option.none() : Option.of(edited);

  /// The constant to write into a column of an enum.
  ///
  /// A value this build does not know cannot be written, so an [edited] that
  /// is an [UnknownValue] changes nothing.
  static Option<E> ofEnum<E>(EnumValue<E> saved, EnumValue<E> edited) =>
      saved == edited ? const Option.none() : edited.known;

  /// What to write into an optional column of an enum: `Some(None)` clears
  /// it.
  ///
  /// A [saved] value this build does not know is not cleared: a screen that
  /// could not show the value leaves the field empty without the person
  /// having chosen so. To clear it anyway, set the field of the payload to
  /// `Some(None)` by hand.
  static Option<Option<E>> ofOptionalEnum<E>(
    Option<EnumValue<E>> saved,
    Option<EnumValue<E>> edited,
  ) => switch ((saved, edited)) {
    (None(), None()) ||
    (Some(value: UnknownValue()), None()) ||
    (_, Some(value: UnknownValue())) => const Option.none(),
    (Some(), None()) => Option.of(const Option.none()),
    (None(), Some(:final value)) => Option.of(value.known),
    (Some(value: final before), Some(value: final after)) => ofEnum(
      before,
      after,
    ).map(Option.of),
  };

  /// What to write into an array of an enum.
  ///
  /// An array is written whole, so the values of [saved] this build does not
  /// know and [edited] has lost are put back at its end: the write would
  /// erase them otherwise.
  static Option<List<EnumValue<E>>> ofEnumList<E>(
    List<EnumValue<E>> saved,
    List<EnumValue<E>> edited,
  ) => of(saved, [
    ...edited,
    for (final value in saved)
      if (value is UnknownValue<E> && !edited.contains(value)) value,
  ]);

  /// The ids to write into a relationship to many rows, when [edited] names
  /// other rows than [saved]. The order of the ids means nothing: the server
  /// does not keep it.
  static Option<List<I>> ofRelatedIds<I>(
    Iterable<I> saved,
    Iterable<I> edited,
  ) {
    final before = saved.toSet();
    final after = edited.toSet();
    return before.length == after.length && before.containsAll(after)
        ? const Option.none()
        : Option.of(after.toList());
  }

  /// The field of a payload for an optional column from a nullable [value]:
  /// null leaves the column untouched, and [clear] clears it, whatever
  /// [value] is.
  static Option<Option<T>> optional<T extends Object>(
    T? value, {
    bool clear = false,
  }) => clear
      ? Option.of(const Option.none())
      : Option.fromNullable(value).map(Option.of);

  /// Whether two values of a column are the same: lists item by item, maps
  /// key by key, [Option]s by what they hold, moments of time in any time
  /// zone, everything else by `==`.
  static bool same(Object? a, Object? b) => switch ((a, b)) {
    (final DateTime a, final DateTime b) => a.isAtSameMomentAs(b),
    (Some(value: final Object? a), Some(value: final Object? b)) => same(a, b),
    (final List<Object?> a, final List<Object?> b) =>
      a.length == b.length &&
          a.indexed.every((item) => same(item.$2, b[item.$1])),
    (final Map<Object?, Object?> a, final Map<Object?, Object?> b) =>
      a.length == b.length &&
          a.entries.every(
            (entry) =>
                b.containsKey(entry.key) && same(entry.value, b[entry.key]),
          ),
    _ => a == b,
  };
}
