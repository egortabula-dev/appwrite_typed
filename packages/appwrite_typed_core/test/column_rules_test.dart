import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

const _name = StringColumn<Object>('name', rule: LengthRule(5));
const _age = NumColumn<Object, int>(
  'age',
  rule: RangeRule(min: Some(2), max: Some(5)),
);
const _rating = NumColumn<Object, double>(
  'rating',
  rule: RangeRule(min: Some(0.1), max: Some(0.3)),
);
const _email = StringColumn<Object>(
  'email',
  rule: FormatRule(ColumnFormat.email),
);
const _site = UriColumn<Object>('site', rule: FormatRule(ColumnFormat.url));
const _length = DurationColumn<Object>(
  'length',
  DurationUnit.seconds,
  rule: RangeRule(max: Some(60)),
);
const _tags = ListColumn<Object, String>.ruled('tags', LengthRule(3));
const _bio = StringColumn<Object>('bio');

/// What the server 2.8.2 answered, 02.01.2027, for a value written alone into
/// a column of the format.
final _answers =
    jsonDecode(File('test/fixtures/server_formats.json').readAsStringSync())
        as Map<String, dynamic>;

List<String> _values(ColumnFormat format, String answer) =>
    ((_answers[format.name] as Map<String, dynamic>)[answer] as List<dynamic>)
        .cast();

bool _passes(ColumnFormat format, String value) =>
    FormatRule(format).check(value).isNone();

void main() {
  group('LengthRule counts code points, as the server does', () {
    for (final (value, fits) in [
      ('', true),
      ('abcde', true),
      ('abcdef', false),
      ('ёёёёё', true),
      ('ёёёёёё', false),
      ('😀😀😀😀😀', true),
      ('😀😀😀😀😀😀', false),
      // A family is five code points.
      ('👨‍👩‍👧', true),
      ('👨‍👩‍👧a', false),
      ('e\u0301e\u0301e', true),
      ('e\u0301e\u0301e\u0301', false),
      ('      ', false),
    ]) {
      test(jsonEncode(value), () {
        expect(
          _name.check(value),
          fits
              ? const None()
              : Some(ValueTooLong(length: value.runes.length, maxLength: 5)),
        );
      });
    }
  });

  group('RangeRule', () {
    test('takes both bounds', () {
      expect([1, 2, 5, 6].map((v) => _age.check(v).isNone()), [
        false,
        true,
        true,
        false,
      ]);
      expect(
        [0.09999, 0.1, 0.3, 0.1 + 0.2].map((v) => _rating.check(v).isNone()),
        [false, true, true, false],
      );
    });

    test('refuses what is not a number', () {
      expect(_rating.check(double.nan).isSome(), isTrue);
      expect(_rating.check(double.infinity).isSome(), isTrue);
    });

    test('has one bound or both', () {
      const atLeast = RangeRule(min: Some(0));
      expect(atLeast.check(-1), const Some(ValueOutOfRange(min: Some(0))));
      expect(atLeast.check(1 << 40), const None());
    });
  });

  group('FormatRule', () {
    for (final format in ColumnFormat.values) {
      test('never refuses ${format.name} the server takes', () {
        expect(
          _values(format, 'accepted').where((v) => !_passes(format, v)),
          isEmpty,
        );
      });
    }

    // Where the rule is not sure it leaves the value to the server.
    test('finds what the server refuses', () {
      expect(
        {
          for (final format in ColumnFormat.values)
            format.name: [
              for (final value in _values(format, 'refused'))
                if (_passes(format, value)) value,
            ],
        },
        {
          'email': ['"a b"@c.co', 'a@[1.2.3]', 'a@[::1]', 'a"b@c.co'],
          'url': _unsureUrls,
          'ip': <String>[],
        },
      );
    });

    test('limits the length of an email and of an address', () {
      String email(int length) {
        final label = 'a' * 60;
        final start = 'a@$label.$label.$label.$label.';
        return start + 'b' * (length - start.length);
      }

      expect(_passes(ColumnFormat.email, email(254)), isTrue);
      expect(
        const FormatRule(ColumnFormat.email).check(email(255)),
        const Some(ValueTooLong(length: 255, maxLength: 254)),
      );
      final address = 'https://a.co/'.padRight(2000, 'x');
      expect(_passes(ColumnFormat.url, address), isTrue);
      expect(_passes(ColumnFormat.url, '${address}x'), isFalse);
    });
  });

  group('a column', () {
    test('tells its limits to a form', () {
      expect(_name.maxLength, const Some(5));
      expect(_email.maxLength, const Some(254));
      expect(_bio.maxLength, const None());
      expect((_age.min, _age.max), (const Some(2), const Some(5)));
      expect(const NumColumn<Object, int>('n').min, const None());
    });

    test('checks the value it converts as the server gets it', () {
      expect(_site.check(Uri.parse('https://a.co')), const None());
      expect(
        _site.check(Uri.parse('/a')),
        const Some(ValueMalformed(ColumnFormat.url)),
      );
      expect(_length.check(const Duration(minutes: 1)), const None());
      expect(_length.check(const Duration(seconds: 61)).isSome(), isTrue);
    });

    test('without a rule takes everything', () {
      expect(_bio.check('a' * 100000), const None());
    });
  });

  group('InvalidValue.of', () {
    test('gives one value for each wrong column, in their order', () {
      expect(
        InvalidValue.of(
          {
            'age': 1,
            'name': 'abcdef',
            'tags': ['abc', 'abcd', 'abcde'],
            'bio': 'x',
          },
          const [_name, _age, _email, _tags, _bio],
        ),
        const [
          InvalidValue('name', ValueTooLong(length: 6, maxLength: 5)),
          InvalidValue('age', ValueOutOfRange(min: Some(2), max: Some(5))),
          InvalidValue('tags', ValueTooLong(length: 4, maxLength: 3)),
        ],
      );
    });

    test('passes over a column that is cleared or not set', () {
      expect(InvalidValue.of({'name': null}, const [_name, _age]), isEmpty);
    });

    test('says what is wrong without the value', () {
      expect(
        InvalidValue.of({'name': 'secret'}, const [_name]).single.toString(),
        'InvalidValue(name: ValueTooLong(6 of 5 characters))',
      );
    });
  });

  group('a list of wrong values', () {
    const values = [
      InvalidValue('views', ValueOutOfRange(min: Some(0))),
      InvalidValue('name', ValueTooLong(length: 6, maxLength: 5)),
    ];

    test('refuses a write for the first one', () async {
      expect(
        await values.refuse((column, problem) => (column, problem)).run(),
        const Left<(String, ValueProblem), Unit>((
          'views',
          ValueOutOfRange(min: Some(0)),
        )),
      );
      expect(
        await const <InvalidValue>[].refuse((column, _) => column).run(),
        const Right<String, Unit>(unit),
      );
    });

    test('names the first wrong row of many', () async {
      (int, String) at(int index, String column, ValueProblem _) =>
          (index, column);
      expect(
        await InvalidValue.refuseRows([const [], values, values], at).run(),
        Left<(int, String), Unit>((1, values.first.column)),
      );
      expect(
        await InvalidValue.refuseRows([const [], const []], at).run(),
        const Right<(int, String), Unit>(unit),
      );
    });

    test('loses those an operator replaces', () {
      final operators = [const NumOperators<Object, int>('views').increment()];
      expect(values.notReplacedBy(operators).map((v) => v.column), ['name']);

      RowOperation upsert(List<ColumnOperator<Object>> operators) =>
          RowOperation.upsert(
            databaseId: 'db',
            tableId: 't',
            rowId: 'r',
            data: const {'views': -1},
            permissions: const [],
            operators: operators,
            invalidValues: values.take(1),
          );
      expect(upsert(const []).invalidValue, Some(values.first));
      expect(upsert(operators).invalidValue, const None());
    });
  });
}

const _unsureUrls = [
  'https://[zz]/',
  'https://a@b@c.co',
  'http://é@a.co',
  'http://u:é@a.co',
  'http://[::1',
  'http://[1.2.3.4]',
  'http://[fe80::1%25eth0]/',
  'file://',
];
