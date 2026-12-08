import 'dart:convert';

import 'package:appwrite_typed_core/internal.dart';
import 'package:test/test.dart';

// What the server reads, written out. The packages that use an SDK compare
// these strings with the ones their SDK builds.
void main() {
  group('WireQuery', () {
    test('writes the method, the attribute and the values', () {
      expect(jsonDecode(WireQuery.equal('a', 1)), {
        'method': 'equal',
        'attribute': 'a',
        'values': [1],
      });
    });

    test('keeps a list of values as it is', () {
      expect(jsonDecode(WireQuery.between('a', 1, 2)), {
        'method': 'between',
        'attribute': 'a',
        'values': [1, 2],
      });
    });

    test('leaves out what a query does not have', () {
      expect(jsonDecode(WireQuery.isNull('a')), {
        'method': 'isNull',
        'attribute': 'a',
      });
      expect(jsonDecode(WireQuery.limit(5)), {
        'method': 'limit',
        'values': [5],
      });
      expect(jsonDecode(WireQuery.orderRandom()), {'method': 'orderRandom'});
    });

    test('nests the queries of a group as objects', () {
      expect(
        jsonDecode(WireQuery.or([WireQuery.isNull('a'), WireQuery.limit(1)])),
        {
          'method': 'or',
          'values': [
            {'method': 'isNull', 'attribute': 'a'},
            {
              'method': 'limit',
              'values': [1],
            },
          ],
        },
      );
    });
  });

  group('WireOperator', () {
    test('writes the method and the values', () {
      expect(jsonDecode(WireOperator.increment(2, 10)), {
        'method': 'increment',
        'values': [2, 10],
      });
      expect(jsonDecode(WireOperator.toggle()), {
        'method': 'toggle',
        'values': <Object?>[],
      });
      expect(jsonDecode(WireOperator.arrayFilter(WireCondition.isNull)), {
        'method': 'arrayFilter',
        'values': ['isNull', null],
      });
    });

    test('refuses what the server cannot apply', () {
      expect(() => WireOperator.increment(double.nan), throwsArgumentError);
      expect(() => WireOperator.divide(0), throwsArgumentError);
      expect(() => WireOperator.modulo(0), throwsArgumentError);
      expect(() => WireOperator.power(2, double.infinity), throwsArgumentError);
    });
  });
}
