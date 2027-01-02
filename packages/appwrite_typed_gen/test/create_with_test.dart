import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.8",
 "tables": [
  {"$id": "workouts", "columns": [
    {"key": "title", "type": "varchar", "size": 255, "required": true},
    {"key": "stats", "type": "relationship", "required": false, "relatedTable": "stats", "relationType": "oneToMany", "twoWay": false, "side": "parent"},
    {"key": "place", "type": "relationship", "required": false, "relatedTable": "places", "relationType": "manyToOne", "twoWay": false, "side": "parent"}
  ]},
  {"$id": "stats", "columns": [
    {"key": "word", "type": "varchar", "size": 255, "required": true},
    {"key": "hits", "type": "integer", "required": true}
  ]},
  {"$id": "places", "columns": [
    {"key": "name", "type": "varchar", "size": 255, "required": true},
    {"key": "parent", "type": "relationship", "required": false, "relatedTable": "places", "relationType": "manyToOne", "twoWay": false, "side": "parent"}
  ]},
  {"$id": "clashes", "columns": [
    {"key": "stats", "type": "relationship", "required": false, "relatedTable": "stats", "relationType": "oneToMany", "twoWay": false, "side": "parent"},
    {"key": "newStats", "type": "varchar", "size": 255, "required": false}
  ]}
 ]}''';

Map<String, String> _generate(
  String tables, {
  String target = 'flutter',
}) => generate(
  Spec.fromYaml('''
appwrite: "2.8"
package: {name: trainings, target: $target}
tables:
$tables'''),
  Snapshot.fromJson(_snapshot),
);

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (error) => '$error ${error.hint}',
    'message',
    contains(fragment),
  ),
);

/// [source] without whitespace, so a check does not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

Matcher _has(String code) => contains(_squashed(code));

const _models = 'lib/src/models';

void main() {
  group('createWith', () {
    test('gives the payload the new rows of a relationship to many', () {
      // Act
      final files = _generate('''
  workouts: {createWith: [stats]}
  stats: {client: false}
  places: {client: false}
''');
      final payload = _squashed(
        files['$_models/workout_create_payload.dart']!,
      );

      // Assert
      expect(payload, _has('this.newStats = const [],'));
      expect(
        payload,
        _has('''
@MappableField(hook: NotAColumnHook())
final List<StatDraft> newStats;'''),
      );
      expect(
        payload,
        _has('''
Map<String, dynamic> toData() => {
  ...toMap(),
  if (newStats.isNotEmpty)
    'stats': [
      for (final id in stats) id.value,
      for (final row in newStats) newRelatedRow(row.toRow()),
    ],
};'''),
      );
      expect(payload, isNot(contains('newPlace')));
    });

    test('gives the payload the one new row of a relationship to one', () {
      final payload = _squashed(
        _generate('''
  workouts: {createWith: [place]}
  stats: {client: false}
  places: {client: false}
''')['$_models/workout_create_payload.dart']!,
      );

      expect(payload, _has('final Option<PlaceDraft> newPlace;'));
      expect(payload, _has('assert(place is None || newPlace is None,'));
      expect(
        payload,
        _has(
          '''
if (newPlace case Some(:final value)) 'place': newRelatedRow(value.toRow()),''',
        ),
      );
    });

    test('writes the payload and the draft of a table without a client', () {
      final files = _generate('''
  workouts: {createWith: [stats]}
  stats: {client: false}
  places: {client: false}
''');

      expect(files, contains('$_models/stat_create_payload.dart'));
      expect(
        files['$_models/stat_draft.dart'],
        allOf(
          contains('final class StatDraft'),
          contains('gives a row created with another'),
        ),
      );
      expect(files, isNot(contains('$_models/place_draft.dart')));
      expect(files, isNot(contains('lib/src/stats_client.dart')));
    });

    test('the draft takes what the permissions of its table need', () {
      String draft(String permissions) => _generate('''
  workouts: {createWith: [stats]}
  stats: {permissions: $permissions}
  places: {client: false}
''')['$_models/stat_draft.dart']!;

      final own = draft('{read: [owner]}');
      expect(own, contains('required this.ownerId'));
      expect(own, contains(r"r'$permissions': ["));
      expect(own, isNot(contains('appwrite_typed.dart')));
      expect(draft('private'), contains('appwrite_typed.dart'));
    });

    test('goes on from a new row to its own new rows, back to itself', () {
      final files = _generate('''
  workouts: {createWith: [place]}
  stats: {client: false}
  places: {client: false, createWith: [parent]}
''');

      expect(
        files['$_models/place_create_payload.dart'],
        contains('final Option<PlaceDraft> newParent;'),
      );
    });

    test('works in a package for a server', () {
      final files = _generate('''
  workouts: {createWith: [stats]}
  stats: {client: false}
  places: {client: false}
''', target: 'server');

      expect(
        files['$_models/stat_draft.dart'],
        contains('package:dart_appwrite/dart_appwrite.dart'),
      );
    });

    test('changes nothing where it is not set', () {
      final files = _generate('''
  workouts:
  stats: {client: false}
  places: {client: false}
''');

      expect(
        files['$_models/workout_create_payload.dart'],
        allOf(
          contains('Map<String, dynamic> toData() => toMap();'),
          isNot(contains('newStats')),
        ),
      );
      expect(files, isNot(contains('$_models/stat_create_payload.dart')));
    });
  });

  group('createWith is refused', () {
    const related = '''
  stats: {client: false}
  places: {client: false}
''';

    test('for what is not a relationship', () {
      expect(
        () => _generate('  workouts: {createWith: [stat]}\n$related'),
        _fails(
          '`stat` is not a relationship of the table. Relationships: stats, '
          'place.',
        ),
      );
      expect(
        () => _generate('  workouts: {createWith: [stat]}\n$related'),
        _fails('Did you mean `stats`?'),
      );
      expect(
        () => _generate('  workouts: {createWith: [title]}\n$related'),
        _fails('`title` is not a relationship of the table.'),
      );
    });

    test('for a relationship listed twice', () {
      expect(
        () => _generate('  workouts: {createWith: [stats, stats]}\n$related'),
        _fails('`stats` is listed twice'),
      );
    });

    test('for a relationship left out of the columns', () {
      expect(
        () => _generate(
          '  workouts: {columns: [title], createWith: [stats]}\n$related',
        ),
        _fails('`stats` is left out of `columns`'),
      );
    });

    test('for a client that creates no rows', () {
      expect(
        () => _generate(
          '  workouts: {operations: [get], createWith: [stats]}\n$related',
        ),
        _fails('the client creates no rows. Add `create` or `upsert`'),
      );
    });

    test('for a related table whose required columns are left out', () {
      expect(
        () => _generate('''
  workouts: {createWith: [stats]}
  stats: {client: false, columns: [word]}
  places: {client: false}
'''),
        _fails(
          'without the required columns hits. Add them to `columns`, or leave '
          'the relationship out of `createWith` of `workouts`.',
        ),
      );
    });

    test('for a field that a column already is', () {
      expect(
        () => _generate('  clashes: {createWith: [stats]}\n$related'),
        _fails(
          'would be the field `newStats` of `ClashCreatePayload`, which a '
          'column of the table already is',
        ),
      );
    });
  });
}
