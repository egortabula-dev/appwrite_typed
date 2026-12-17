// Checks the aggregate queries against a real Appwrite server.
//
// Every expected value is computed here from the raw rows of the table, so
// the test works with whatever data the table holds. It changes nothing.
//
// Skipped unless APPWRITE_API_KEY is set.

import 'dart:io';
import 'dart:math';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:users_client/users_client.dart';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

T _right<L, T>(Either<L, T> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

num _sum(Iterable<num> values) => values.fold<num>(0, (a, b) => a + b);

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  final tablesDB = TablesDB(
    Client()
        .setEndpoint('https://appwrite.egortabula.dev/v1')
        .setProject('testproject')
        .addHeader('X-Appwrite-Key', apiKey),
  );
  final users = UsersClient(tablesDB: tablesDB, databaseId: 'production');

  // The raw rows: the aggregates are compared with the same sums done here.
  late List<Map<String, dynamic>> rows;

  setUpAll(() async {
    final list = await tablesDB.listRows(
      databaseId: 'production',
      tableId: 'users',
      queries: [Query.limit(1000)],
    );
    rows = list.rows.map((row) => row.data).toList();
    expect(rows, isNotEmpty);
  });

  List<int> ages(Iterable<Map<String, dynamic>> of) =>
      of.map((row) => row['age'] as int).toList();

  group('getUserStats', () {
    test('matches the same numbers computed from the rows', () async {
      const minAge = 18;
      final matching = rows.where((row) => (row['age'] as int) >= minAge);

      final stats = _right(await users.getUserStats(minAge: minAge).run());

      final expectedAges = ages(matching);
      expect(stats.count, matching.length);
      expect(
        stats.genders,
        matching.map((row) => row['gender']).toSet().length,
      );
      expect(
        stats.averageAge.toNullable(),
        closeTo(_sum(expectedAges) / expectedAges.length, 1e-9),
      );
      expect(
        stats.youngest,
        Option.of(expectedAges.reduce((a, b) => a < b ? a : b)),
      );
      expect(
        stats.oldest,
        Option.of(expectedAges.reduce((a, b) => a > b ? a : b)),
      );
      expect(
        stats.totalHeight.toNullable(),
        closeTo(
          _sum(matching.map((row) => row['height'] as num)),
          1e-6,
        ),
      );
      expect(
        stats.firstCreatedAt,
        Option.of(
          matching
              .map((row) => DateTime.parse(row[r'$createdAt'] as String))
              .reduce((a, b) => a.isBefore(b) ? a : b),
        ),
      );
      // The sample standard deviation: the squares over n - 1.
      final mean = _sum(expectedAges) / expectedAges.length;
      final squares = _sum(
        expectedAges.map((age) => (age - mean) * (age - mean)),
      );
      expect(
        stats.ageSpread.toNullable(),
        closeTo(sqrt(squares / (expectedAges.length - 1)), 1e-6),
      );
    });

    test('counts are zero and the rest is None when no row matches', () async {
      final stats = _right(await users.getUserStats(minAge: 100000).run());

      expect(stats.count, 0);
      expect(stats.genders, 0);
      expect(stats.averageAge, const Option<double>.none());
      expect(stats.youngest, const Option<int>.none());
      expect(stats.totalHeight, const Option<double>.none());
      expect(stats.firstCreatedAt, const Option<DateTime>.none());
      expect(stats.ageSpread, const Option<double>.none());
    });
  });

  group('countUsersByGender', () {
    Map<UserGender, List<Map<String, dynamic>>> byGender() => {
      for (final gender in UserGender.values)
        gender: rows.where((row) => row['gender'] == gender.value).toList(),
    }..removeWhere((_, group) => group.isEmpty);

    test('returns one result per gender with the group typed', () async {
      final groups = _right(await users.countUsersByGender(minCount: 0).run());

      final expected = byGender();
      expect(
        groups.map((g) => g.gender).toSet(),
        expected.keys.map(KnownValue.new).toSet(),
      );
      for (final group in groups) {
        final groupAges = ages(
          expected[group.gender.known.getOrElse(
            () => fail('a gender this package does not know'),
          )]!,
        );
        expect(group.count, groupAges.length, reason: '${group.gender}');
        expect(
          group.averageAge.toNullable(),
          closeTo(_sum(groupAges) / groupAges.length, 1e-9),
          reason: '${group.gender}',
        );
      }
    });

    test('sorts the groups by the count, the largest first', () async {
      final groups = _right(await users.countUsersByGender(minCount: 0).run());

      final counts = groups.map((g) => g.count).toList();
      expect(counts, [...counts]..sort((a, b) => b.compareTo(a)));
    });

    test('having keeps only the groups at or above the count', () async {
      final sizes = byGender().values.map((group) => group.length).toList()
        ..sort();
      final threshold = sizes.last;

      final groups = _right(
        await users.countUsersByGender(minCount: threshold).run(),
      );

      expect(groups, isNotEmpty);
      expect(groups.map((g) => g.count), everyElement(threshold));
      expect(
        groups.length,
        sizes.where((size) => size >= threshold).length,
      );
    });

    test('limit cuts the number of groups', () async {
      final groups = _right(
        await users.countUsersByGender(minCount: 0, limit: 1).run(),
      );

      expect(groups, hasLength(1));
    });
  });
}
