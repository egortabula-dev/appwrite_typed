// The core builds the strings the server reads without an SDK. These tests
// compare them with the ones the SDK of this package builds, method by
// method, so that a change of the SDK shows here.
import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:appwrite_typed_core/internal.dart';
import 'package:test/test.dart';

final String _at = DateTime.utc(2026, 1, 2, 3, 4, 5).toIso8601String();

/// Each case is the name, the string of the core and the one of the SDK.
const _polygon = [
  [
    [0, 0],
    [1, 0],
    [1, 1],
    [0, 0],
  ],
];

final _queries = <(String, String Function(), String Function())>[
  for (final (name, core, sdk) in [
    ('vectorDot', WireQuery.vectorDot, Query.vectorDot),
    ('vectorCosine', WireQuery.vectorCosine, Query.vectorCosine),
    ('vectorEuclidean', WireQuery.vectorEuclidean, Query.vectorEuclidean),
  ])
    (
      name,
      () => core('embeddings', [0.5, -1, 2]),
      () => sdk('embeddings', [0.5, -1, 2]),
    ),
  (
    'distanceEqual',
    () => WireQuery.distanceEqual('a', [1.5, 2], 300),
    () => Query.distanceEqual('a', [1.5, 2], 300),
  ),
  (
    'distanceEqual in degrees',
    () => WireQuery.distanceEqual('a', [1.5, 2], 3, meters: false),
    () => Query.distanceEqual('a', [1.5, 2], 3, false),
  ),
  (
    'distanceNotEqual',
    () => WireQuery.distanceNotEqual('a', [1.5, 2], 300),
    () => Query.distanceNotEqual('a', [1.5, 2], 300),
  ),
  (
    'distanceNotEqual in degrees',
    () => WireQuery.distanceNotEqual('a', [1.5, 2], 3, meters: false),
    () => Query.distanceNotEqual('a', [1.5, 2], 3, false),
  ),
  (
    'distanceGreaterThan',
    () => WireQuery.distanceGreaterThan('a', [1.5, 2], 300),
    () => Query.distanceGreaterThan('a', [1.5, 2], 300),
  ),
  (
    'distanceGreaterThan in degrees',
    () => WireQuery.distanceGreaterThan(
      'a',
      [1.5, 2],
      3,
      meters: false,
    ),
    () => Query.distanceGreaterThan('a', [1.5, 2], 3, false),
  ),
  (
    'distanceLessThan',
    () => WireQuery.distanceLessThan('a', [1.5, 2], 300),
    () => Query.distanceLessThan('a', [1.5, 2], 300),
  ),
  (
    'distanceLessThan in degrees',
    () => WireQuery.distanceLessThan('a', [1.5, 2], 3, meters: false),
    () => Query.distanceLessThan('a', [1.5, 2], 3, false),
  ),
  (
    'intersects',
    () => WireQuery.intersects('a', _polygon),
    () => Query.intersects('a', _polygon),
  ),
  (
    'notIntersects',
    () => WireQuery.notIntersects('a', _polygon),
    () => Query.notIntersects('a', _polygon),
  ),
  (
    'crosses',
    () => WireQuery.crosses('a', _polygon),
    () => Query.crosses('a', _polygon),
  ),
  (
    'notCrosses',
    () => WireQuery.notCrosses('a', _polygon),
    () => Query.notCrosses('a', _polygon),
  ),
  (
    'overlaps',
    () => WireQuery.overlaps('a', _polygon),
    () => Query.overlaps('a', _polygon),
  ),
  (
    'notOverlaps',
    () => WireQuery.notOverlaps('a', _polygon),
    () => Query.notOverlaps('a', _polygon),
  ),
  (
    'touches',
    () => WireQuery.touches('a', _polygon),
    () => Query.touches('a', _polygon),
  ),
  (
    'notTouches',
    () => WireQuery.notTouches('a', _polygon),
    () => Query.notTouches('a', _polygon),
  ),
  (
    'covers',
    () => WireQuery.covers('a', _polygon),
    () => Query.covers('a', _polygon),
  ),
  (
    'notCovers',
    () => WireQuery.notCovers('a', _polygon),
    () => Query.notCovers('a', _polygon),
  ),
  (
    'spatialEquals',
    () => WireQuery.spatialEquals('a', _polygon),
    () => Query.spatialEquals('a', _polygon),
  ),
  (
    'notSpatialEquals',
    () => WireQuery.notSpatialEquals('a', _polygon),
    () => Query.notSpatialEquals('a', _polygon),
  ),
  ('equal', () => WireQuery.equal('a', 1), () => Query.equal('a', 1)),
  (
    'equal of a list',
    () => WireQuery.equal('a', ['x', 'y']),
    () => Query.equal('a', ['x', 'y']),
  ),
  (
    'equal of a date',
    () => WireQuery.equal('a', _at),
    () => Query.equal('a', _at),
  ),
  (
    'equal of null',
    () => WireQuery.equal('a', null),
    () => Query.equal('a', null),
  ),
  (
    'notEqual',
    () => WireQuery.notEqual('a', true),
    () => Query.notEqual('a', true),
  ),
  ('regex', () => WireQuery.regex('a', '^x'), () => Query.regex('a', '^x')),
  (
    'lessThan',
    () => WireQuery.lessThan('a', 1.5),
    () => Query.lessThan('a', 1.5),
  ),
  (
    'lessThanEqual',
    () => WireQuery.lessThanEqual('a', 2),
    () => Query.lessThanEqual('a', 2),
  ),
  (
    'greaterThan',
    () => WireQuery.greaterThan('a', 3),
    () => Query.greaterThan('a', 3),
  ),
  (
    'greaterThanEqual',
    () => WireQuery.greaterThanEqual('a', 4),
    () => Query.greaterThanEqual('a', 4),
  ),
  (
    'search',
    () => WireQuery.search('a', 'x y'),
    () => Query.search('a', 'x y'),
  ),
  (
    'notSearch',
    () => WireQuery.notSearch('a', 'x'),
    () => Query.notSearch('a', 'x'),
  ),
  ('isNull', () => WireQuery.isNull('a'), () => Query.isNull('a')),
  ('isNotNull', () => WireQuery.isNotNull('a'), () => Query.isNotNull('a')),
  (
    'between',
    () => WireQuery.between('a', 1, 2),
    () => Query.between('a', 1, 2),
  ),
  (
    'notBetween',
    () => WireQuery.notBetween('a', 'a', 'b'),
    () => Query.notBetween('a', 'a', 'b'),
  ),
  (
    'startsWith',
    () => WireQuery.startsWith('a', 'x'),
    () => Query.startsWith('a', 'x'),
  ),
  (
    'notStartsWith',
    () => WireQuery.notStartsWith('a', 'x'),
    () => Query.notStartsWith('a', 'x'),
  ),
  (
    'endsWith',
    () => WireQuery.endsWith('a', 'x'),
    () => Query.endsWith('a', 'x'),
  ),
  (
    'notEndsWith',
    () => WireQuery.notEndsWith('a', 'x'),
    () => Query.notEndsWith('a', 'x'),
  ),
  (
    'contains',
    () => WireQuery.contains('a', 'x'),
    () => Query.contains('a', 'x'),
  ),
  (
    'notContains',
    () => WireQuery.notContains('a', 'x'),
    () => Query.notContains('a', 'x'),
  ),
  (
    'containsAny',
    () => WireQuery.containsAny('a', ['x', 1]),
    () => Query.containsAny('a', ['x', 1]),
  ),
  (
    'containsAll',
    () => WireQuery.containsAll('a', ['x']),
    () => Query.containsAll('a', ['x']),
  ),
  (
    'or',
    () => WireQuery.or([WireQuery.equal('a', 1), WireQuery.isNull('b')]),
    () => Query.or([Query.equal('a', 1), Query.isNull('b')]),
  ),
  (
    'and',
    () => WireQuery.and([WireQuery.equal('a', 1), WireQuery.isNull('b')]),
    () => Query.and([Query.equal('a', 1), Query.isNull('b')]),
  ),
  (
    'relationship',
    () => WireQuery.relationship('r', [
      WireQuery.select(['*']),
    ]),
    () => Query.relationship('r', [
      Query.select(['*']),
    ]),
  ),
  (
    'select',
    () => WireQuery.select([r'$id', 'a.*']),
    () => Query.select([r'$id', 'a.*']),
  ),
  ('orderAsc', () => WireQuery.orderAsc('a'), () => Query.orderAsc('a')),
  ('orderDesc', () => WireQuery.orderDesc('a'), () => Query.orderDesc('a')),
  ('orderRandom', WireQuery.orderRandom, Query.orderRandom),
  (
    'on',
    () => WireQuery.on('user', r'u.$id'),
    () => Query.on('user', r'u.$id'),
  ),
  (
    'join',
    () => WireQuery.join('join', 'users', 'u', [
      WireQuery.on('user', r'u.$id'),
      WireQuery.on('team', 'u.team'),
    ]),
    () => Query.join('users', 'u', [
      Query.on('user', r'u.$id'),
      Query.on('team', 'u.team'),
    ]),
  ),
  (
    'leftJoin',
    () => WireQuery.join('leftJoin', 'users', 'u', [
      WireQuery.on('user', r'u.$id'),
    ]),
    () => Query.leftJoin('users', 'u', [Query.on('user', r'u.$id')]),
  ),
  (
    'cursorBefore',
    () => WireQuery.cursorBefore('x'),
    () => Query.cursorBefore('x'),
  ),
  (
    'cursorAfter',
    () => WireQuery.cursorAfter('x'),
    () => Query.cursorAfter('x'),
  ),
  ('limit', () => WireQuery.limit(25), () => Query.limit(25)),
  ('offset', () => WireQuery.offset(50), () => Query.offset(50)),
];

final _operators = <(String, String Function(), String Function())>[
  ('increment', WireOperator.increment, Operator.increment),
  (
    'increment to a max',
    () => WireOperator.increment(2, 10),
    () => Operator.increment(2, 10),
  ),
  (
    'decrement',
    () => WireOperator.decrement(1.5),
    () => Operator.decrement(1.5),
  ),
  (
    'decrement to a min',
    () => WireOperator.decrement(2, 0),
    () => Operator.decrement(2, 0),
  ),
  ('multiply', () => WireOperator.multiply(3), () => Operator.multiply(3)),
  (
    'multiply to a max',
    () => WireOperator.multiply(3, 9),
    () => Operator.multiply(3, 9),
  ),
  ('divide', () => WireOperator.divide(2), () => Operator.divide(2)),
  (
    'divide to a min',
    () => WireOperator.divide(2, 1),
    () => Operator.divide(2, 1),
  ),
  ('modulo', () => WireOperator.modulo(7), () => Operator.modulo(7)),
  ('power', () => WireOperator.power(2), () => Operator.power(2)),
  (
    'power to a max',
    () => WireOperator.power(2, 100),
    () => Operator.power(2, 100),
  ),
  (
    'arrayAppend',
    () => WireOperator.arrayAppend(['x', 1]),
    () => Operator.arrayAppend(['x', 1]),
  ),
  (
    'arrayPrepend',
    () => WireOperator.arrayPrepend(['x']),
    () => Operator.arrayPrepend(['x']),
  ),
  (
    'arrayInsert',
    () => WireOperator.arrayInsert(1, 'x'),
    () => Operator.arrayInsert(1, 'x'),
  ),
  (
    'arrayRemove',
    () => WireOperator.arrayRemove('x'),
    () => Operator.arrayRemove('x'),
  ),
  ('arrayUnique', WireOperator.arrayUnique, Operator.arrayUnique),
  (
    'arrayIntersect',
    () => WireOperator.arrayIntersect(['x']),
    () => Operator.arrayIntersect(['x']),
  ),
  (
    'arrayDiff',
    () => WireOperator.arrayDiff(['x']),
    () => Operator.arrayDiff(['x']),
  ),
  for (final (wire, sdk) in [
    (WireCondition.equal, Condition.equal),
    (WireCondition.notEqual, Condition.notEqual),
    (WireCondition.greaterThan, Condition.greaterThan),
    (WireCondition.greaterThanEqual, Condition.greaterThanEqual),
    (WireCondition.lessThan, Condition.lessThan),
    (WireCondition.lessThanEqual, Condition.lessThanEqual),
    (WireCondition.contains, Condition.contains),
  ])
    (
      'arrayFilter ${sdk.value}',
      () => WireOperator.arrayFilter(wire, 3),
      () => Operator.arrayFilter(sdk, 3),
    ),
  for (final (wire, sdk) in [
    (WireCondition.isNull, Condition.isNull),
    (WireCondition.isNotNull, Condition.isNotNull),
  ])
    (
      'arrayFilter ${sdk.value}',
      () => WireOperator.arrayFilter(wire),
      () => Operator.arrayFilter(sdk),
    ),
  (
    'stringConcat',
    () => WireOperator.stringConcat('x'),
    () => Operator.stringConcat('x'),
  ),
  (
    'stringReplace',
    () => WireOperator.stringReplace('a', 'b'),
    () => Operator.stringReplace('a', 'b'),
  ),
  ('toggle', WireOperator.toggle, Operator.toggle),
  (
    'dateAddDays',
    () => WireOperator.dateAddDays(3),
    () => Operator.dateAddDays(3),
  ),
  (
    'dateSubDays',
    () => WireOperator.dateSubDays(3),
    () => Operator.dateSubDays(3),
  ),
  ('dateSetNow', WireOperator.dateSetNow, Operator.dateSetNow),
];

/// Numbers the SDK refuses, with the operator each is given to.
final _refused = <(String, void Function(), void Function())>[
  (
    'increment NaN',
    () => WireOperator.increment(double.nan),
    () => Operator.increment(double.nan),
  ),
  (
    'increment to an infinite max',
    () => WireOperator.increment(1, double.infinity),
    () => Operator.increment(1, double.infinity),
  ),
  (
    'decrement to a NaN min',
    () => WireOperator.decrement(1, double.nan),
    () => Operator.decrement(1, double.nan),
  ),
  (
    'multiply by infinity',
    () => WireOperator.multiply(double.infinity),
    () => Operator.multiply(double.infinity),
  ),
  ('divide by zero', () => WireOperator.divide(0), () => Operator.divide(0)),
  (
    'divide to an infinite min',
    () => WireOperator.divide(2, double.negativeInfinity),
    () => Operator.divide(2, double.negativeInfinity),
  ),
  ('modulo by zero', () => WireOperator.modulo(0), () => Operator.modulo(0)),
  (
    'modulo by NaN',
    () => WireOperator.modulo(double.nan),
    () => Operator.modulo(double.nan),
  ),
  (
    'power of NaN',
    () => WireOperator.power(double.nan),
    () => Operator.power(double.nan),
  ),
];

String _message(void Function() build) {
  try {
    build();
    // The SDK refuses with an error, and the core does as it does.
    // ignore: avoid_catching_errors
  } on ArgumentError catch (error) {
    return '${error.message}';
  }
  fail('Nothing was refused');
}

void main() {
  group('the core builds the queries of the SDK', () {
    for (final (name, wire, sdk) in _queries) {
      test(name, () => expect(wire(), sdk()));
    }
  });

  group('the core builds the operators of the SDK', () {
    for (final (name, wire, sdk) in _operators) {
      test(name, () => expect(wire(), sdk()));
    }
  });

  group('the core refuses the numbers the SDK refuses', () {
    for (final (name, wire, sdk) in _refused) {
      test(name, () => expect(_message(wire), _message(sdk)));
    }
  });

  test('the core knows every condition of the SDK', () {
    expect(
      WireCondition.values.map((condition) => condition.value),
      Condition.values.map((condition) => condition.value),
    );
  });

  test('the core builds the row permissions of the SDK', () {
    const team = TeamId('t1');
    List<String> write(String role) => [
      Permission.update(role),
      Permission.delete(role),
    ];
    expect(RowPermissions.private(ownerId: 'u1'), [
      Permission.read(Role.user('u1')),
      ...write(Role.user('u1')),
    ]);
    expect(RowPermissions.publicRead(ownerId: 'u1'), [
      Permission.read(Role.any()),
      ...write(Role.user('u1')),
    ]);
    expect(RowPermissions.usersRead(ownerId: 'u1'), [
      Permission.read(Role.users()),
      ...write(Role.user('u1')),
    ]);
    expect(RowPermissions.teamRead(teamId: team, ownerId: 'u1'), [
      Permission.read(Role.team('t1')),
      ...write(Role.user('u1')),
    ]);
    expect(RowPermissions.team(teamId: team), [
      Permission.read(Role.team('t1')),
      ...write(Role.team('t1')),
    ]);
    expect(RowPermissions.readOnly(), [Permission.read(Role.any())]);
  });
}
