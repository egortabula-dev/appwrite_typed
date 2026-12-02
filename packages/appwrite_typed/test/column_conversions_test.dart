import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:test/test.dart';

void main() {
  group('JsonTextHook', () {
    const hook = JsonTextHook();

    test('reads the text of a list and of an object', () {
      expect(hook.beforeDecode('[{"a":1}]'), [
        {'a': 1},
      ]);
      expect(hook.beforeDecode('{"a":[1,2]}'), {
        'a': [1, 2],
      });
    });

    test('refuses text that is not JSON, the empty text included', () {
      expect(() => hook.beforeDecode(''), throwsFormatException);
      expect(() => hook.beforeDecode('a: 1'), throwsFormatException);
    });

    test('passes what is not text on the way in', () {
      expect(hook.beforeDecode(null), isNull);
      expect(hook.beforeDecode(const [1]), const [1]);
    });

    test('writes a list and an object as text', () {
      expect(
        hook.afterEncode([
          {'a': 1},
        ]),
        '[{"a":1}]',
      );
      expect(hook.afterEncode({'a': <int>[]}), '{"a":[]}');
      expect(hook.afterEncode(<String>[]), '[]');
    });

    test('passes what is neither on the way out', () {
      expect(hook.afterEncode(null), isNull);
      expect(hook.afterEncode('kept'), 'kept');
    });
  });

  group('UriMapper', () {
    const mapper = UriMapper();

    test('reads and writes an address as text', () {
      // Arrange
      const text = 'https://example.com/a?b=1#c';

      // Act
      final uri = mapper.decode(text);

      // Assert
      expect(uri.host, 'example.com');
      expect(mapper.encode(uri), text);
    });

    test('takes a word as a relative address, as Uri.parse does', () {
      expect(mapper.decode('not a url').toString(), 'not%20a%20url');
    });

    test('refuses what is not an address or not text', () {
      expect(() => mapper.decode('http://[bad'), throwsFormatException);
      expect(() => mapper.decode(5), throwsA(isA<TypeError>()));
    });
  });

  group('a Duration kept as a count', () {
    test('is read in the unit of the column', () {
      for (final (unit, expected) in [
        (DurationUnit.milliseconds, const Duration(milliseconds: 90)),
        (DurationUnit.seconds, const Duration(seconds: 90)),
        (DurationUnit.minutes, const Duration(minutes: 90)),
        (DurationUnit.hours, const Duration(hours: 90)),
        (DurationUnit.days, const Duration(days: 90)),
      ]) {
        // Act
        final read = const DurationMapper().decode(
          DurationHook(unit).beforeDecode(90)!,
        );

        // Assert
        expect(read, expected, reason: unit.name);
      }
    });

    test('is written in whole units, dropping what is less than one', () {
      // Arrange
      const hook = DurationHook(DurationUnit.minutes);
      const mapper = DurationMapper();

      // Assert
      expect(hook.afterEncode(mapper.encode(const Duration(hours: 2))), 120);
      expect(hook.afterEncode(mapper.encode(const Duration(seconds: 119))), 1);
      expect(hook.afterEncode(mapper.encode(Duration.zero)), 0);
    });

    test('is read from a count the server sent as a fraction of zero or '
        'as text, as a whole-number column is', () {
      // Arrange
      const hook = DurationHook(DurationUnit.seconds);

      // Assert
      expect(hook.beforeDecode(90.0), 90 * Duration.microsecondsPerSecond);
      expect(hook.beforeDecode('90'), 90 * Duration.microsecondsPerSecond);
    });

    test('refuses a number that is not whole, and text that is not one', () {
      // Arrange
      const hook = DurationHook(DurationUnit.seconds);

      // Assert
      expect(() => hook.beforeDecode(1.5), throwsFormatException);
      expect(() => hook.beforeDecode('soon'), throwsFormatException);
    });

    test('passes what is not a number', () {
      const hook = DurationHook(DurationUnit.seconds);
      expect(hook.beforeDecode(null), isNull);
      expect(hook.afterEncode(null), isNull);
    });
  });

  group('the columns of the other types', () {
    test('a Uri is compared as an address and searched as text', () {
      // Arrange
      const column = UriColumn<Object>('site');
      final uri = Uri.parse('https://example.com/a');

      // Assert
      expect(
        [
          column.equal(uri),
          column.notEqual(uri),
          column.isIn([uri]),
          column.startsWith('https://'),
          column.contains('example'),
          column.isNull(),
        ].map((it) => it.toQuery().toNullable()),
        [
          Query.equal('site', 'https://example.com/a'),
          Query.notEqual('site', 'https://example.com/a'),
          Query.equal('site', ['https://example.com/a']),
          Query.startsWith('site', 'https://'),
          Query.contains('site', 'example'),
          Query.isNull('site'),
        ],
      );
      expect(column.asc.toQuery(), Query.orderAsc('site'));
    });

    test('a Duration is compared in the unit of the column', () {
      // Arrange
      const column = DurationColumn<Object>('length', DurationUnit.seconds);

      // Assert
      expect(
        [
          column.equal(const Duration(minutes: 1)),
          column.lessThan(const Duration(milliseconds: 1999)),
          column.between(Duration.zero, const Duration(hours: 1)),
        ].map((it) => it.toQuery().toNullable()),
        [
          Query.equal('length', 60),
          Query.lessThan('length', 1),
          Query.between('length', 0, 3600),
        ],
      );
    });

    test('JSON is only asked whether it is there', () {
      // Arrange
      const column = JsonColumn<Object>('settings');

      // Assert
      expect(column.isNull().toQuery().toNullable(), Query.isNull('settings'));
      expect(
        column.isNotNull().toQuery().toNullable(),
        Query.isNotNull('settings'),
      );
      expect(
        column.isNull().toQuery('lead.').toNullable(),
        Query.isNull('lead.settings'),
      );
    });

    test('a text column keeps every filter it had', () {
      // Arrange
      const column = StringColumn<Object>('title');

      // Assert
      expect(
        [
          column.equal('a'),
          column.startsWith('a'),
          column.notEndsWith('a'),
          column.search('a'),
          column.regex('^a'),
        ].map((it) => it.toQuery().toNullable()),
        [
          Query.equal('title', 'a'),
          Query.startsWith('title', 'a'),
          Query.notEndsWith('title', 'a'),
          Query.search('title', 'a'),
          Query.regex('title', '^a'),
        ],
      );
    });
  });
}
