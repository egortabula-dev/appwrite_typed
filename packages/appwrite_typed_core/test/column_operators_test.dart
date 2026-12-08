import 'dart:convert';

import 'package:appwrite_typed_core/internal.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:test/test.dart';
import 'package:fpdart/fpdart.dart';

enum _Role implements ServerEnum {
  admin('ADMIN');

  const _Role(this.value);

  @override
  final String value;
}

const _views = NumOperators<Object, int>('views', min: Option.of(0));
const _bounded = NumOperators<Object, int>(
  'stock',
  min: Option.of(0),
  max: Option.of(100),
);
const _rating = NumOperators<Object, double>('rating', max: Option.of(5));
const _pinned = BoolOperators<Object>('pinned');
const _publishedAt = DateTimeOperators<Object>('publishedAt');
const _title = StringOperators<Object>('title');
const _tags = ListOperators<Object, String>('tags');
const _scores = ListOperators<Object, int>('scores');
const _roles = ListOperators<Object, _Role>('roles');
const _dates = ArrayOperators<Object, DateTime>('dates');

/// The value an operator puts into the data of a request.
String _wire(ColumnOperator<Object> operator) =>
    ColumnOperator.merged(const {}, [operator], replacesData: false).match(
      (problem) => fail('expected a valid operator, got $problem'),
      (data) => data[operator.column] as String,
    );

OperatorProblem _problem(ColumnOperator<Object> operator) =>
    operator.problem.getOrElse(() => fail('expected a problem'));

void main() {
  group('NumOperators', () {
    test('sends the operators of the SDK', () {
      expect(_wire(_views.increment()), WireOperator.increment());
      expect(_wire(_views.increment(by: 3)), WireOperator.increment(3));
      expect(_wire(_views.decrement(by: 2)), WireOperator.decrement(2, 0));
      expect(_wire(_views.multiply(3)), WireOperator.multiply(3));
      expect(_wire(_views.divide(2)), WireOperator.divide(2, 0));
      expect(_wire(_views.modulo(7)), WireOperator.modulo(7));
      expect(_wire(_views.power(2)), WireOperator.power(2));
      expect(_wire(_rating.multiply(1.5)), WireOperator.multiply(1.5, 5.0));
    });

    test('sends the bound of the column on the side the server takes', () {
      expect(_wire(_bounded.increment()), WireOperator.increment(1, 100));
      expect(_wire(_bounded.multiply(2)), WireOperator.multiply(2, 100));
      expect(_wire(_bounded.power(2)), WireOperator.power(2, 100));
      expect(_wire(_bounded.decrement()), WireOperator.decrement(1, 0));
      expect(_wire(_bounded.divide(2)), WireOperator.divide(2, 0));
    });

    test('sends the tighter of the bound of the call and the column', () {
      expect(
        _wire(_bounded.increment(onlyUpTo: const Some(50))),
        WireOperator.increment(1, 50),
      );
      expect(
        _wire(_bounded.increment(onlyUpTo: const Some(500))),
        WireOperator.increment(1, 100),
      );
      expect(
        _wire(_bounded.decrement(onlyDownTo: const Some(10))),
        WireOperator.decrement(1, 10),
      );
      expect(
        _wire(_bounded.decrement(onlyDownTo: const Some(-10))),
        WireOperator.decrement(1, 0),
      );
      expect(
        _wire(_views.increment(onlyUpTo: const Some(9))),
        WireOperator.increment(1, 9),
      );
    });

    test('refuses a negative amount of a counter', () {
      expect(
        _problem(_views.increment(by: -1)),
        const OperatorNegativeAmount('views'),
      );
      expect(
        _problem(_views.decrement(by: -1)),
        const OperatorNegativeAmount('views'),
      );
    });

    test('refuses a division by zero', () {
      expect(_problem(_views.divide(0)), const OperatorZeroDivisor('views'));
      expect(_problem(_views.modulo(0)), const OperatorZeroDivisor('views'));
    });

    test('refuses a number that is not finite', () {
      expect(
        _problem(_rating.multiply(double.nan)),
        const OperatorNotFinite('rating'),
      );
      expect(
        _problem(_rating.increment(by: double.infinity)),
        const OperatorNotFinite('rating'),
      );
      expect(
        _problem(_rating.increment(onlyUpTo: const Some(double.nan))),
        const OperatorNotFinite('rating'),
      );
      expect(
        _problem(_rating.power(double.negativeInfinity)),
        const OperatorNotFinite('rating'),
      );
    });
  });

  test('BoolOperators toggles', () {
    expect(_wire(_pinned.toggle()), WireOperator.toggle());
  });

  test('DateTimeOperators move the date and set it now', () {
    expect(_wire(_publishedAt.addDays(3)), WireOperator.dateAddDays(3));
    expect(_wire(_publishedAt.addDays(-3)), WireOperator.dateAddDays(-3));
    expect(_wire(_publishedAt.subtractDays(1)), WireOperator.dateSubDays(1));
    expect(_wire(_publishedAt.setNow()), WireOperator.dateSetNow());
  });

  group('StringOperators', () {
    test('append and replace', () {
      expect(_wire(_title.append('!')), WireOperator.stringConcat('!'));
      expect(
        _wire(_title.replace('a', 'b')),
        WireOperator.stringReplace('a', 'b'),
      );
    });

    test('refuse an empty search', () {
      expect(
        _problem(_title.replace('', 'b')),
        const OperatorEmptySearch('title'),
      );
    });
  });

  group('ListOperators', () {
    test('send the operators of the SDK', () {
      expect(
        _wire(_tags.append(['a', 'b'])),
        WireOperator.arrayAppend(['a', 'b']),
      );
      expect(_wire(_tags.prepend(['a'])), WireOperator.arrayPrepend(['a']));
      expect(_wire(_tags.insert(1, 'a')), WireOperator.arrayInsert(1, 'a'));
      expect(_wire(_tags.remove('a')), WireOperator.arrayRemove('a'));
      expect(_wire(_tags.unique()), WireOperator.arrayUnique());
      expect(_wire(_tags.intersect(['a'])), WireOperator.arrayIntersect(['a']));
      expect(_wire(_tags.diff(['a'])), WireOperator.arrayDiff(['a']));
    });

    test('filter by every condition the server takes', () {
      expect(
        _wire(_scores.filter(ArrayCondition.equal(5))),
        WireOperator.arrayFilter(WireCondition.equal, 5),
      );
      expect(
        _wire(_scores.filter(ArrayCondition.notEqual(5))),
        WireOperator.arrayFilter(WireCondition.notEqual, 5),
      );
      expect(
        _wire(_scores.filter(ArrayCondition.greaterThan(5))),
        WireOperator.arrayFilter(WireCondition.greaterThan, 5),
      );
      expect(
        _wire(_scores.filter(ArrayCondition.greaterThanEqual(5))),
        WireOperator.arrayFilter(WireCondition.greaterThanEqual, 5),
      );
      expect(
        _wire(_scores.filter(ArrayCondition.lessThan(5))),
        WireOperator.arrayFilter(WireCondition.lessThan, 5),
      );
      expect(
        _wire(_scores.filter(ArrayCondition.lessThanEqual(5))),
        WireOperator.arrayFilter(WireCondition.lessThanEqual, 5),
      );
      expect(
        _wire(_scores.filter(ArrayCondition.isNull())),
        WireOperator.arrayFilter(WireCondition.isNull),
      );
      expect(
        _wire(_tags.filter(ArrayCondition.isNotNull())),
        WireOperator.arrayFilter(WireCondition.isNotNull),
      );
    });

    test('send an enum and a date as the server keeps them', () {
      expect(
        _wire(_roles.append([_Role.admin])),
        WireOperator.arrayAppend(['ADMIN']),
      );
      expect(
        _wire(_roles.remove(_Role.admin)),
        WireOperator.arrayRemove('ADMIN'),
      );
      expect(
        _wire(_roles.filter(ArrayCondition.equal(_Role.admin))),
        WireOperator.arrayFilter(WireCondition.equal, 'ADMIN'),
      );
      expect(
        _wire(_dates.append([DateTime.utc(2026, 1, 2, 3, 4, 5, 6, 7)])),
        WireOperator.arrayAppend(['2026-01-02T03:04:05.006+00:00']),
      );
    });

    test('refuse an empty list and a negative position', () {
      expect(_problem(_tags.append([])), const OperatorEmptyValues('tags'));
      expect(_problem(_tags.prepend([])), const OperatorEmptyValues('tags'));
      expect(_problem(_tags.intersect([])), const OperatorEmptyValues('tags'));
      expect(_problem(_tags.diff([])), const OperatorEmptyValues('tags'));
      expect(
        _problem(_tags.insert(-1, 'a')),
        const OperatorNegativeIndex('tags'),
      );
    });
  });

  test('an array of numbers refuses one that is not finite', () {
    const ratings = ListOperators<Object, double>('ratings');
    expect(
      _problem(ratings.append([1, double.nan])),
      const OperatorNotFinite('ratings'),
    );
    expect(
      _problem(ratings.insert(0, double.infinity)),
      const OperatorNotFinite('ratings'),
    );
    expect(
      _problem(ratings.remove(double.nan)),
      const OperatorNotFinite('ratings'),
    );
    expect(
      _problem(ratings.intersect([double.nan])),
      const OperatorNotFinite('ratings'),
    );
    expect(
      _problem(ratings.filter(ArrayCondition.greaterThan(double.infinity))),
      const OperatorNotFinite('ratings'),
    );
  });

  test('a bound of the column that is not finite is refused', () {
    const odd = NumOperators<Object, double>(
      'odd',
      max: Option.of(double.infinity),
    );
    expect(_problem(odd.increment()), const OperatorNotFinite('odd'));
  });

  test('operators of one column are equal whatever their row type', () {
    const typed = NumOperators<String, int>('views');
    const untyped = NumOperators<Object?, int>('views');
    expect(typed.increment() == untyped.increment(), isTrue);
    expect(untyped.increment() == typed.increment(), isTrue);
  });

  test('every condition of the SDK is offered, but contains', () {
    // The server refuses `contains` in a filter of an array. A new condition
    // of a newer SDK shows up here to be decided on.
    final offered = {
      for (final condition in [
        ArrayCondition.equal(1),
        ArrayCondition.notEqual(1),
        ArrayCondition.greaterThan(1),
        ArrayCondition.greaterThanEqual(1),
        ArrayCondition.lessThan(1),
        ArrayCondition.lessThanEqual(1),
        ArrayCondition.isNull<int>(),
        ArrayCondition.isNotNull<int>(),
      ])
        ((jsonDecode(_wire(_scores.filter(condition))) as Map)['values']
                as List)
            .first,
    };
    expect(offered, {
      for (final condition in WireCondition.values)
        if (condition != WireCondition.contains) condition.value,
    });
  });

  group('ColumnOperator.merged', () {
    test('adds the operators to the data', () {
      expect(
        ColumnOperator.merged(
          {'title': 'New'},
          [_views.increment(), _pinned.toggle()],
          replacesData: false,
        ),
        isA<Right<OperatorProblem, Map<String, dynamic>>>()
            .having((result) => result.value, 'value', {
              'title': 'New',
              'views': WireOperator.increment(),
              'pinned': WireOperator.toggle(),
            }),
      );
    });

    test('gives the problem of an operator', () {
      expect(
        ColumnOperator.merged(const {}, [
          _pinned.toggle(),
          _views.divide(0),
        ], replacesData: false),
        const Left<OperatorProblem, Map<String, dynamic>>(
          OperatorZeroDivisor('views'),
        ),
      );
    });

    test('refuses two operators of one column', () {
      expect(
        ColumnOperator.merged(const {}, [
          _views.increment(),
          _views.multiply(2),
        ], replacesData: false),
        const Left<OperatorProblem, Map<String, dynamic>>(
          OperatorColumnRepeated('views'),
        ),
      );
    });

    test('refuses a column the update clears', () {
      expect(
        ColumnOperator.merged(
          {'views': null},
          [_views.increment()],
          replacesData: false,
        ),
        const Left<OperatorProblem, Map<String, dynamic>>(
          OperatorColumnAlsoSet('views'),
        ),
      );
    });

    test('gives the first problem in the order of the operators', () {
      expect(
        ColumnOperator.merged(const {}, [
          _views.increment(),
          _views.increment(),
          _title.replace('', 'x'),
        ], replacesData: false),
        const Left<OperatorProblem, Map<String, dynamic>>(
          OperatorColumnRepeated('views'),
        ),
      );
    });

    test('refuses a column the data of an update sets', () {
      expect(
        ColumnOperator.merged(
          {'views': 3},
          [_views.increment()],
          replacesData: false,
        ),
        const Left<OperatorProblem, Map<String, dynamic>>(
          OperatorColumnAlsoSet('views'),
        ),
      );
    });

    test('replaces the value of the data of an upsert', () {
      expect(
        ColumnOperator.merged(
          {'views': 0, 'title': 'T'},
          [_views.increment()],
          replacesData: true,
        ),
        isA<Right<OperatorProblem, Map<String, dynamic>>>().having(
          (result) => result.value,
          'value',
          {'views': WireOperator.increment(), 'title': 'T'},
        ),
      );
    });
  });
}
