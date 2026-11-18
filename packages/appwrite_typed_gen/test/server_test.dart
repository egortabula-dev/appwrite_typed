import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

class _FakeSource implements SchemaSource {
  _FakeSource(
    this.tables, {
    this.serverVersion = '2.7.1',
    this.emptyIn = const {},
  });

  final Map<String, List<Map<String, dynamic>>> tables;
  final String serverVersion;

  /// Whether row security is enabled on the tables.
  bool? rowSecurity = true;

  @override
  Future<bool?> hasRowSecurity(String tableId) async => rowSecurity;

  /// The buckets of the server, by id.
  Map<String, Map<String, dynamic>> buckets = {};

  @override
  Future<Map<String, dynamic>> bucket(String bucketId) async =>
      buckets[bucketId]!;

  /// Column key to the answer about missing values.
  final Map<String, bool?> emptyIn;

  /// The columns the answer was asked for.
  final List<String> asked = [];

  @override
  Future<bool?> hasRowsWithout(String tableId, String column) async {
    asked.add(column);
    return emptyIn.containsKey(column) ? emptyIn[column] : false;
  }

  @override
  Future<String> version() async => serverVersion;

  @override
  Future<List<Map<String, dynamic>>> columns(String tableId) async =>
      tables[tableId]!;
}

final _spec = ProjectSpec.fromYaml('''
appwrite: "2.7"
endpoint: https://example.com/v1
project: demo
database: main
package:
  name: notes_client
  output: notes_client
tables:
  notes: {}
''');

Map<String, dynamic> _column(String key, {String status = 'available'}) => {
  'key': key,
  'type': 'varchar',
  'size': 64,
  'required': true,
  'status': status,
  'error': '',
  r'$createdAt': '2026-11-01T10:00:00.000+00:00',
  r'$updatedAt': '2026-11-02T10:00:00.000+00:00',
};

void main() {
  group('pull', () {
    test('keeps the schema and drops what changes on its own', () async {
      // Arrange
      final source = _FakeSource({
        'notes': [_column('title')],
      });

      // Act
      final result = await pull(_spec, source);

      // Assert
      expect(result.warnings, isEmpty);
      expect(result.snapshot.appwrite, '2.7');
      expect(result.snapshot.databaseId, 'main');
      expect(result.snapshot.table('notes').columns.single.raw, {
        'key': 'title',
        'type': 'varchar',
        'size': 64,
        'required': true,
      });
    });

    test('skips a column that is not available yet and says so', () async {
      // Arrange
      final source = _FakeSource({
        'notes': [_column('title'), _column('body', status: 'processing')],
      });

      // Act
      final result = await pull(_spec, source);

      // Assert
      expect(result.snapshot.table('notes').columns.map((c) => c.key), [
        'title',
      ]);
      expect(result.warnings.single, contains('`notes.body` is skipped'));
    });

    test('refuses a server of another Appwrite release line', () {
      // Arrange
      final source = _FakeSource({'notes': []}, serverVersion: '2.8.0');

      // Act and assert
      expect(
        () => pull(_spec, source),
        throwsA(
          isA<GenerationException>().having(
            (e) => e.message,
            'message',
            contains('The server runs Appwrite 2.8.0'),
          ),
        ),
      );
    });

    test('writes the same snapshot text for the same schema', () async {
      // Arrange
      final forward = _FakeSource({
        'notes': [_column('title')],
      });
      final reversed = _FakeSource({
        'notes': [
          Map.fromEntries(_column('title').entries.toList().reversed),
        ],
      });

      // Act
      final a = (await pull(_spec, forward)).snapshot.toJson();
      final b = (await pull(_spec, reversed)).snapshot.toJson();

      // Assert
      expect(a, b);
      expect(Snapshot.fromJson(a).toJson(), a);
    });
  });

  group('buckets', () {
    final spec = ProjectSpec.fromYaml('''
appwrite: "2.7"
endpoint: https://example.com/v1
project: demo
database: main
package:
  name: notes_client
  output: notes_client
tables:
  notes: {}
buckets:
  covers:
    permissions: private
''');

    Map<String, dynamic> bucket({
      int maximumFileSize = 1000,
      bool fileSecurity = true,
      bool enabled = true,
    }) => {
      r'$id': 'covers',
      r'$createdAt': '2026-01-01T00:00:00.000+00:00',
      r'$permissions': <String>[],
      'name': 'Covers',
      'totalSize': 12,
      'enabled': enabled,
      'fileSecurity': fileSecurity,
      'maximumFileSize': maximumFileSize,
      'allowedFileExtensions': ['jpg'],
      'compression': 'none',
      'encryption': true,
      'antivirus': true,
      'transformations': true,
    };

    _FakeSource source(Map<String, dynamic> covers) => _FakeSource({
      'notes': [_column('title')],
    })..buckets = {'covers': covers};

    test('are pulled with the settings the code depends on and nothing '
        'that changes on its own', () async {
      // Act
      final result = await pull(spec, source(bucket()));

      // Assert
      final pulled = result.snapshot.buckets.single;
      expect(pulled.id, 'covers');
      expect(pulled.maximumFileSize, 1000);
      expect(pulled.allowedFileExtensions, ['jpg']);
      expect(pulled.raw.keys, isNot(contains('totalSize')));
      expect(pulled.raw.keys, isNot(contains('name')));
      expect(pulled.raw.keys, isNot(contains(r'$createdAt')));
      expect(result.warnings, isEmpty);
      expect(
        Snapshot.fromJson(result.snapshot.toJson()).buckets.single.raw,
        pulled.raw,
      );
    });

    test('a changed setting is reported by the diff', () async {
      // Arrange
      final local = (await pull(spec, source(bucket()))).snapshot;
      final server = (await pull(
        spec,
        source(bucket(maximumFileSize: 5)),
      )).snapshot;

      // Act
      final changes = diffSnapshots(local, server);

      // Assert
      expect(changes, ['bucket covers: maximumFileSize 1000 → 5']);
    });

    test('a policy on a bucket without file security and a disabled bucket '
        'are warned about', () async {
      // Act
      final result = await pull(
        spec,
        source(bucket(fileSecurity: false, enabled: false)),
      );

      // Assert
      expect(result.warnings, hasLength(2));
      expect(result.warnings.first, contains('is disabled on the server'));
      expect(
        result.warnings.last,
        contains('file security is disabled on the bucket'),
      );
    });
  });

  group('missing values in required columns', () {
    Map<String, dynamic> optional(String key) => {
      ..._column(key),
      'required': false,
    };

    test('are not looked for on the first pull', () async {
      // Arrange
      final source = _FakeSource(
        {
          'notes': [_column('title')],
        },
        emptyIn: {'title': true},
      );

      // Act
      final result = await pull(_spec, source);

      // Assert
      expect(source.asked, isEmpty);
      expect(result.warnings, isEmpty);
    });

    test('are looked for only in columns that became required', () async {
      // Arrange
      final previous = (await pull(
        _spec,
        _FakeSource({
          'notes': [_column('title'), optional('body')],
        }),
      )).snapshot;
      final source = _FakeSource(
        {
          'notes': [_column('title'), _column('body'), _column('inn')],
        },
        emptyIn: {'inn': true},
      );

      // Act
      final result = await pull(_spec, source, previous: previous);

      // Assert
      expect(source.asked, ['body', 'inn']);
      expect(result.warnings.single, contains('`notes.inn` is required'));
      expect(result.snapshot.table('notes').columns, hasLength(3));
    });

    test('are looked for in every required column on request', () async {
      // Arrange
      final source = _FakeSource(
        {
          'notes': [_column('title'), optional('body')],
        },
        emptyIn: {'title': true},
      );

      // Act
      final result = await pull(_spec, source, dataCheck: DataCheck.all);

      // Assert
      expect(source.asked, ['title']);
      expect(result.warnings.single, contains('`notes.title` is required'));
    });

    test('an answer the server could not give is a warning too', () async {
      // Arrange
      final source = _FakeSource(
        {
          'notes': [_column('title')],
        },
        emptyIn: {'title': null},
      );

      // Act
      final result = await pull(_spec, source, dataCheck: DataCheck.all);

      // Assert
      expect(result.warnings.single, contains('Could not check'));
    });
  });

  group('a permission policy', () {
    final withPolicy = ProjectSpec.fromYaml('''
appwrite: "2.7"
endpoint: https://example.com/v1
project: demo
database: main
package:
  name: notes_client
  output: notes_client
tables:
  notes:
    permissions: publicRead
''');

    test('is warned about when the table has no row security', () async {
      // Arrange
      final source = _FakeSource({
        'notes': [_column('title')],
      })..rowSecurity = false;

      // Act
      final result = await pull(withPolicy, source);

      // Assert
      expect(
        result.warnings.single,
        contains('row security is disabled on the table'),
      );
      expect(result.snapshot.table('notes').columns, hasLength(1));
    });

    test('raises no warning when row security is enabled', () async {
      // Arrange
      final source = _FakeSource({
        'notes': [_column('title')],
      });

      // Act
      final result = await pull(withPolicy, source);

      // Assert
      expect(result.warnings, isEmpty);
    });

    test('is not checked for a table without one', () async {
      // Arrange
      final source = _FakeSource({
        'notes': [_column('title')],
      })..rowSecurity = false;

      // Act
      final result = await pull(_spec, source);

      // Assert
      expect(result.warnings, isEmpty);
    });
  });

  group('diffSnapshots', () {
    Future<Snapshot> snapshot(List<Map<String, dynamic>> columns) async =>
        (await pull(_spec, _FakeSource({'notes': columns}))).snapshot;

    test('is empty for the same schema', () async {
      // Arrange
      final local = await snapshot([_column('title')]);
      final server = await snapshot([_column('title')]);

      // Act and assert
      expect(diffSnapshots(local, server), isEmpty);
    });

    test('names added, removed and changed columns', () async {
      // Arrange
      final local = await snapshot([_column('title'), _column('old')]);
      final server = await snapshot([
        {..._column('title'), 'size': 128, 'required': false},
        _column('fresh'),
      ]);

      // Act
      final changes = diffSnapshots(local, server);

      // Assert
      expect(changes, [
        'notes.fresh: added on the server',
        'notes.old: removed on the server',
        'notes.title: required true → false',
        'notes.title: size 64 → 128',
      ]);
    });
  });

  group('sourceFor', () {
    test('asks for the API key when it is not set', () {
      expect(
        () => sourceFor(_spec, const {}),
        throwsA(
          isA<GenerationException>().having(
            (e) => e.message,
            'message',
            contains('APPWRITE_API_KEY'),
          ),
        ),
      );
    });

    test('takes the endpoint and the project from the environment', () {
      // Arrange
      final spec = ProjectSpec.fromYaml('''
appwrite: "2.7"
database: main
package: {name: a, output: a}
tables: {notes: {}}
''');

      // Act
      final source = sourceFor(spec, const {
        'APPWRITE_API_KEY': 'k',
        'APPWRITE_ENDPOINT': 'https://example.com/v1',
        'APPWRITE_PROJECT': 'p',
      });

      // Assert
      expect(
        source,
        isA<HttpSchemaSource>()
            .having((s) => s.endpoint, 'endpoint', 'https://example.com/v1')
            .having((s) => s.project, 'project', 'p'),
      );
    });

    test('names the server settings missing from the spec', () {
      // Arrange
      final spec = ProjectSpec.fromYaml('''
appwrite: "2.7"
package: {name: a, output: a}
tables: {notes: {}}
''');

      // Act and assert
      expect(
        () => sourceFor(spec, const {'APPWRITE_API_KEY': 'k'}),
        throwsA(
          isA<GenerationException>().having(
            (e) => e.message,
            'message',
            contains(
              'endpoint (or APPWRITE_ENDPOINT), project (or APPWRITE_PROJECT), '
              'database',
            ),
          ),
        ),
      );
    });
  });
}
