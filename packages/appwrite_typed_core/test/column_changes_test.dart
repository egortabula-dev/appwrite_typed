import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

enum Color implements ServerEnum {
  red('red'),
  blue('blue');

  const Color(this.value);

  @override
  final String value;
}

const red = KnownValue(Color.red);
const blue = KnownValue(Color.blue);
const newer = UnknownValue<Color>('newer');

void main() {
  test('a column is written only when its value differs', () {
    expect(ColumnChanges.of('a', 'a'), const Option<String>.none());
    expect(ColumnChanges.of('a', 'b'), Option.of('b'));
  });

  test('an optional column is set, cleared or left alone', () {
    const empty = Option<String>.none();
    expect(ColumnChanges.of(empty, empty).isNone(), isTrue);
    expect(ColumnChanges.of(Option.of('a'), empty), Option.of(empty));
    expect(ColumnChanges.of(empty, Option.of('a')), Option.of(Option.of('a')));
  });

  test('the same moment in two time zones is no change', () {
    final utc = DateTime.utc(2027, 1, 2, 3);
    expect(ColumnChanges.of(utc, utc.toLocal()).isNone(), isTrue);
    expect(
      ColumnChanges.of(Option.of(utc), Option.of(utc.toLocal())).isNone(),
      isTrue,
    );
  });

  test('lists are compared item by item and in order', () {
    expect(ColumnChanges.of([1, 2], [1, 2]).isNone(), isTrue);
    expect(ColumnChanges.of([1, 2], [2, 1]).toNullable(), [2, 1]);
    expect(ColumnChanges.of([1, 2], [1]).toNullable(), [1]);
  });

  test('maps are compared key by key', () {
    Map<String, Object?> json() => {
      'a': [1, null],
      'b': null,
    };
    expect(ColumnChanges.same(json(), json()), isTrue);
    expect(ColumnChanges.same(json(), {...json(), 'b': 1}), isFalse);
    expect(ColumnChanges.same({'a': null}, {'b': null}), isFalse);
  });

  test('a value of an enum this build does not know is never written', () {
    expect(ColumnChanges.ofEnum(red, red).isNone(), isTrue);
    expect(ColumnChanges.ofEnum(red, blue), Option.of(Color.blue));
    expect(ColumnChanges.ofEnum(newer, blue), Option.of(Color.blue));
    expect(ColumnChanges.ofEnum(red, newer).isNone(), isTrue);
  });

  test('an optional enum is cleared only from a value the build knows', () {
    const empty = Option<EnumValue<Color>>.none();
    Option<Option<Color>> change(
      Option<EnumValue<Color>> saved,
      Option<EnumValue<Color>> edited,
    ) => ColumnChanges.ofOptionalEnum(saved, edited);

    expect(change(empty, empty).isNone(), isTrue);
    expect(change(Option.of(red), Option.of(red)).isNone(), isTrue);
    expect(
      change(Option.of(red), empty),
      Option.of(const Option<Color>.none()),
    );
    expect(change(Option.of(newer), empty).isNone(), isTrue);
    expect(change(empty, Option.of(newer)).isNone(), isTrue);
    expect(change(empty, Option.of(blue)), Option.of(Option.of(Color.blue)));
    expect(
      change(Option.of(newer), Option.of(blue)),
      Option.of(Option.of(Color.blue)),
    );
  });

  test('an array of an enum keeps the values the build does not know', () {
    Option<List<EnumValue<Color>>> change(
      List<EnumValue<Color>> saved,
      List<EnumValue<Color>> edited,
    ) => ColumnChanges.ofEnumList(saved, edited);

    expect(change([red, newer], [red, newer]).isNone(), isTrue);
    expect(change([red, newer], [red]).isNone(), isTrue);
    expect(change([red, newer], [blue]).toNullable(), [blue, newer]);
  });

  test('the order of related ids is no change', () {
    expect(ColumnChanges.ofRelatedIds(['a', 'b'], ['b', 'a']).isNone(), isTrue);
    expect(ColumnChanges.ofRelatedIds(['a', 'b'], ['b']).toNullable(), ['b']);
    expect(ColumnChanges.ofRelatedIds(['a'], <String>[]).toNullable(), isEmpty);
  });

  test('a nullable value fills the field of an optional column', () {
    expect(ColumnChanges.optional<String>(null).isNone(), isTrue);
    expect(ColumnChanges.optional('a'), Option.of(Option.of('a')));
    expect(
      ColumnChanges.optional('a', clear: true),
      Option.of(const Option<String>.none()),
    );
  });
}
