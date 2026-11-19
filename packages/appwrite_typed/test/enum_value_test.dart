import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:dart_mappable/dart_mappable.dart';

import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

enum Kind implements ServerEnum {
  text('text'),
  inProgress('in-progress');

  const Kind(this.value);

  @override
  final String value;
}

enum Other implements ServerEnum {
  text('text');

  const Other(this.value);

  @override
  final String value;
}

void main() {
  setUpAll(
    () => MapperContainer.globals.useAll(const [
      EnumValueMapper(),
      ServerEnumMapper<Kind>(Kind.values),
      ServerEnumMapper<Other>(Other.values),
    ]),
  );

  T read<T>(Object? value) => MapperContainer.globals.fromValue<T>(value);
  Object? write<T>(T value) => MapperContainer.globals.toValue<T>(value);

  group('EnumValue.parse', () {
    test('gives the constant the text names', () {
      expect(
        EnumValue.parse('in-progress', Kind.values),
        const KnownValue(Kind.inProgress),
      );
    });

    test('keeps the text it does not know', () {
      final value = EnumValue.parse('audio', Kind.values);
      expect(value, const UnknownValue<Kind>('audio'));
      expect(value.raw, 'audio');
      expect(value.known, const Option<Kind>.none());
    });
  });

  test('a known value gives its constant and its text', () {
    const value = KnownValue(Kind.inProgress);
    expect(value.known, const Option.of(Kind.inProgress));
    expect(value.raw, 'in-progress');
    expect('$value', 'KnownValue(Kind.inProgress)');
  });

  test('values are equal by what they hold, within one enum', () {
    expect(const UnknownValue<Kind>('a'), const UnknownValue<Kind>('a'));
    expect(
      const UnknownValue<Kind>('a').hashCode,
      const UnknownValue<Kind>('a').hashCode,
    );
    expect(
      const UnknownValue<Kind>('a'),
      isNot(const UnknownValue<Kind>('b')),
    );
    expect(
      const UnknownValue<Kind>('a'),
      isNot(const UnknownValue<Other>('a')),
    );
    expect(
      const KnownValue(Kind.text),
      isNot(const UnknownValue<Kind>('text')),
    );
  });

  test('equality does not depend on which side is asked', () {
    const typed = UnknownValue<Kind>('a');
    const loose = UnknownValue<Object?>('a');

    expect(typed == loose, isFalse);
    expect(loose == typed, isFalse);
    expect({typed, loose}, hasLength(2));
    expect(
      const KnownValue<Object?>(Kind.text) == const KnownValue(Kind.text),
      isFalse,
    );
  });

  group('EnumValueMapper', () {
    test('reads a known and an unknown value of the right enum', () {
      expect(read<EnumValue<Kind>>('text'), const KnownValue(Kind.text));
      expect(
        read<EnumValue<Kind>>('audio'),
        const UnknownValue<Kind>('audio'),
      );
      // Two enums with the same text do not get in each other's way.
      expect(read<EnumValue<Other>>('text'), const KnownValue(Other.text));
      expect(
        read<EnumValue<Other>>('in-progress'),
        const UnknownValue<Other>('in-progress'),
      );
    });

    test('writes back the text it was read with', () {
      expect(write(read<EnumValue<Kind>>('audio')), 'audio');
      expect(
        write<EnumValue<Kind>>(const KnownValue(Kind.inProgress)),
        'in-progress',
      );
    });

    test('reads a list of values', () {
      expect(read<List<EnumValue<Kind>>>(['text', 'audio']), const [
        KnownValue(Kind.text),
        UnknownValue<Kind>('audio'),
      ]);
    });

    test('does not take what is not text for a value', () {
      expect(
        () => read<EnumValue<Kind>>(5),
        throwsA(isA<MapperException>()),
      );
      expect(
        () => read<EnumValue<Kind>>(const {'a': 1}),
        throwsA(isA<MapperException>()),
      );
    });
  });

  group('ServerEnumMapper', () {
    test('reads and writes the enum itself', () {
      expect(read<Kind>('in-progress'), Kind.inProgress);
      expect(write(Kind.inProgress), 'in-progress');
    });

    test('does not know a value that is not a constant', () {
      expect(() => read<Kind>('audio'), throwsA(isA<MapperException>()));
    });
  });
}
