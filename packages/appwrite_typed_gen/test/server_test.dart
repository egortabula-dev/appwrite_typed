import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

class _FakeSource implements SchemaSource {
  _FakeSource(
    this.schema, {
    this.serverVersion = '2.7.1',
    this.emptyIn = const {},
  });

  final Map<String, List<Map<String, dynamic>>> schema;

  @override
  Future<List<Map<String, dynamic>>> tables() async => [
    for (final id in schema.keys) {r'$id': id},
  ];

  @override
  Future<List<Map<String, dynamic>>> buckets() async => storage.values.toList();
  final String serverVersion;

  /// Whether row security is enabled on the tables.
  bool? rowSecurity = true;

  /// The indexes of every table.
  List<Map<String, dynamic>> indexes = [];

  @override
  Future<Map<String, dynamic>?> table(String tableId) async =>
      schema.containsKey(tableId)
      ? {r'$id': tableId, 'rowSecurity': rowSecurity, 'indexes': indexes}
      : null;

  /// The buckets of the server, by id.
  Map<String, Map<String, dynamic>> storage = {};

  @override
  Future<Map<String, dynamic>?> bucket(String bucketId) async =>
      storage[bucketId];

  /// The collections of VectorsDB of the server, by `database/id`.
  Map<String, Map<String, dynamic>> vectors = {};

  @override
  Future<Map<String, dynamic>?> vectorCollection(
    String databaseId,
    String collectionId,
  ) async => vectors['$databaseId/$collectionId'];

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
  Future<List<Map<String, dynamic>>?> columns(String tableId) async =>
      schema[tableId];
}

final _spec = ProjectSpec.fromYaml('''
appwrite: "2.7"
endpoint: https://example.com/v1
project: demo
database: main
package:
  name: notes_client
  directory: notes_client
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

  group('indexes', () {
    Map<String, dynamic> index(
      List<String> columns, {
      String type = 'unique',
      String status = 'available',
    }) => {
      r'$id': '1_1_${columns.join('_')}',
      r'$createdAt': '2026-11-01T10:00:00.000+00:00',
      'key': 'by_${columns.join('_')}',
      'type': type,
      'status': status,
      'error': '',
      'columns': columns,
      'lengths': [for (final _ in columns) 0],
      'orders': [for (final _ in columns) 'asc'],
    };

    Future<PullResult> pulled(List<Map<String, dynamic>> indexes) => pull(
      _spec,
      _FakeSource({
        'notes': [_column('title')],
      })..indexes = indexes,
    );

    test('are in the snapshot by what they are, without their names', () async {
      final result = await pulled([
        index(['title', 'slug']),
        index(['body'], type: 'fulltext'),
        index(['slug']),
        index(['title'], type: 'key'),
      ]);
      final table = result.snapshot.table('notes');

      expect(result.warnings, isEmpty);
      expect(table.indexes.map((index) => '$index'), [
        'fulltext index on body',
        'unique index on slug',
        'unique index on title, slug',
        'index on title',
      ]);
      expect(table.isSearchable('body'), isTrue);
      expect(table.isSearchable('title'), isFalse);
      expect(table.hasUniqueIndexOn(['slug', 'title']), isTrue);
      expect(table.hasUniqueIndexOn(['title']), isFalse);
      final written = result.snapshot.toJson();
      expect(Snapshot.fromJson(written).toJson(), written);
    });

    test('do not change the snapshot of a table without them', () async {
      final result = await pulled([]);

      expect(result.snapshot.toJson(), isNot(contains('indexes')));
    });

    test('give one snapshot whatever order they were made in', () async {
      final indexes = [
        index(['title']),
        index(['slug']),
      ];

      expect(
        (await pulled(indexes)).snapshot.toJson(),
        (await pulled(indexes.reversed.toList())).snapshot.toJson(),
      );
    });

    test('that the server has not built are skipped with a warning', () async {
      final result = await pulled([
        index(['title'], status: 'failed'),
      ]);

      expect(result.snapshot.table('notes').indexes, isEmpty);
      expect(
        result.warnings.single,
        'Index `notes.by_title` is skipped: its status is `failed`.',
      );
    });

    test('are compared: one that is gone breaks a client', () async {
      final indexed = await pulled([
        index(['title', 'slug']),
      ]);
      final reordered = await pulled([
        index(['slug', 'title']),
      ]);
      final without = await pulled([]);

      // The same rows are kept apart, so only the speed is another.
      final turned = diffSnapshots(indexed.snapshot, reordered);
      expect(turned, hasLength(2));
      expect(turned.any((change) => change.breaksClient), isFalse);
      final gone = diffSnapshots(indexed.snapshot, without).single;
      expect(
        '$gone',
        'notes: unique index on title, slug: in the snapshot, not on the '
            'server',
      );
      expect(gone.breaksClient, isTrue);
      final added = diffSnapshots(without.snapshot, indexed).single;
      expect(
        '$added',
        'notes: unique index on title, slug: on the server, not in the '
            'snapshot',
      );
      expect(added.breaksClient, isFalse);
    });

    test('that only make reads faster do not break a client when gone, the '
        'ones a search needs do', () async {
      final without = await pulled([]);
      for (final (type, breaks) in [('key', false), ('fulltext', true)]) {
        final indexed = await pulled([
          index(['title'], type: type),
        ]);

        expect(
          diffSnapshots(indexed.snapshot, without).single.breaksClient,
          breaks,
          reason: type,
        );
      }
    });

    test('keep their directions, in whatever case the server sends '
        'them', () async {
      final result = await pulled([
        {
          ...index(['title', 'views'], type: 'key'),
          'orders': ['ASC', 'DESC'],
        },
        {
          ...index(['body'], type: 'fulltext'),
          'orders': ['DESC'],
        },
      ]);
      final written = result.snapshot.toJson();

      expect(result.snapshot.table('notes').indexes.map((i) => '$i'), [
        'fulltext index on body',
        'index on title, views desc',
      ]);
      expect(Snapshot.fromJson(written).toJson(), written);
    });
  });

  group('vector collections', () {
    final spec = ProjectSpec.fromYaml('''
appwrite: "2.7"
endpoint: https://example.com/v1
project: demo
database: main
structs:
  Hint:
    title: string!
package:
  name: notes_client
  directory: notes_client
tables:
  notes: {}
vectors:
  hints: {database: memory, metadata: Hint}
''');

    Map<String, dynamic> collection({int dimension = 4}) => {
      r'$id': 'hints',
      r'$createdAt': '2026-01-01T00:00:00.000+00:00',
      r'$permissions': <String>[],
      'databaseId': 'memory',
      'name': 'Hints',
      'enabled': true,
      'documentSecurity': false,
      'attributes': <Object>[],
      'indexes': <Object>[],
      'bytesUsed': 1103,
      'dimension': dimension,
    };

    _FakeSource source([Map<String, dynamic>? hints]) => _FakeSource({
      'notes': [_column('title')],
    })..vectors = {'memory/hints': ?hints};

    test('are pulled with the dimension and nothing that changes on its '
        'own', () async {
      // Act
      final result = await pull(spec, source(collection()));

      // Assert
      final pulled = result.snapshot.vectors.single;
      expect(pulled.path, 'memory/hints');
      expect(pulled.dimension, 4);
      expect(pulled.raw.keys, isNot(contains('bytesUsed')));
      expect(pulled.raw.keys, isNot(contains('attributes')));
      expect(
        Snapshot.fromJson(result.snapshot.toJson()).vectors.single.raw,
        pulled.raw,
      );
    });

    test('another dimension breaks the client', () async {
      // Arrange
      final local = (await pull(spec, source(collection()))).snapshot;

      // Act
      final changes = diffSnapshots(
        local,
        await pull(spec, source(collection(dimension: 768))),
      );

      // Assert
      expect(
        changes.single.description,
        'vectors memory/hints: dimension 4 → 768',
      );
      expect(changes.single.breaksClient, isTrue);
    });

    test('a collection the server does not have is left out and '
        'named', () async {
      // Arrange
      final local = (await pull(spec, source(collection()))).snapshot;

      // Act
      final pulled = await pull(spec, source());

      // Assert
      expect(pulled.snapshot.vectors, isEmpty);
      expect(pulled.missingVectors, ['memory/hints']);
      final change = diffSnapshots(local, pulled).single;
      expect(change.description, 'vectors memory/hints: not on the server');
      expect(change.breaksClient, isTrue);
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
  directory: notes_client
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
    })..storage = {'covers': covers};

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
      final server = await pull(spec, source(bucket(maximumFileSize: 5)));

      // Act
      final changes = diffSnapshots(local, server);

      // Assert
      expect(
        changes.single.description,
        'bucket covers: maximumFileSize 1000 → 5',
      );
      // A file the client was told fits is refused.
      expect(changes.single.breaksClient, isTrue);
    });

    test('a setting is told to break the client or not', () async {
      // Arrange
      final local = (await pull(spec, source(bucket()))).snapshot;
      Future<Map<String, bool>> against(Map<String, dynamic> changed) async => {
        for (final change in diffSnapshots(
          local,
          await pull(spec, source({...bucket(), ...changed})),
        ))
          change.description: change.breaksClient,
      };

      // Act and assert
      expect(await against({'maximumFileSize': 2000}), {
        'bucket covers: maximumFileSize 1000 → 2000': false,
      });
      // No limit is written as zero.
      expect(await against({'maximumFileSize': 0}), {
        'bucket covers: maximumFileSize 1000 → 0': false,
      });
      expect(
        await against({
          'allowedFileExtensions': ['JPG', 'png'],
          'antivirus': false,
          'compression': 'gzip',
        }),
        {
          'bucket covers: allowedFileExtensions ["jpg"] → ["JPG","png"]': false,
          'bucket covers: antivirus true → false': false,
          'bucket covers: compression "none" → "gzip"': false,
        },
      );
      expect(
        await against({
          'allowedFileExtensions': ['png'],
          'enabled': false,
          'transformations': false,
        }),
        {
          'bucket covers: allowedFileExtensions ["jpg"] → ["png"]': true,
          'bucket covers: enabled true → false': true,
          'bucket covers: transformations true → false': true,
        },
      );
    });

    test('a limit that appears where there was none breaks the client: it '
        'checks no size before it sends', () async {
      final local = (await pull(
        spec,
        source(bucket(maximumFileSize: 0)),
      )).snapshot;

      final change = diffSnapshots(
        local,
        await pull(spec, source(bucket())),
      ).single;

      expect(change.breaksClient, isTrue);
    });

    test('a bucket the server does not have is left out and named', () async {
      // Arrange
      final local = (await pull(spec, source(bucket()))).snapshot;
      final without = _FakeSource({
        'notes': [_column('title')],
      });

      // Act
      final pulled = await pull(spec, without);

      // Assert
      expect(pulled.missingBuckets, ['covers']);
      expect(pulled.snapshot.buckets, isEmpty);
      final change = diffSnapshots(local, pulled).single;
      expect(change.description, 'bucket covers: not on the server');
      expect(change.breaksClient, isTrue);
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
  directory: notes_client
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
    Future<PullResult> pulled(List<Map<String, dynamic>> columns) =>
        pull(_spec, _FakeSource({'notes': columns}));

    Future<Snapshot> snapshot(List<Map<String, dynamic>> columns) async =>
        (await pulled(columns)).snapshot;

    test('is empty for the same schema', () async {
      // Arrange
      final local = await snapshot([_column('title')]);
      final server = await pulled([_column('title')]);

      // Act and assert
      expect(diffSnapshots(local, server), isEmpty);
    });

    test('names added, removed and changed columns', () async {
      // Arrange
      final local = await snapshot([_column('title'), _column('old')]);
      final server = await pulled([
        {..._column('title'), 'size': 128, 'required': false},
        _column('fresh'),
      ]);

      // Act
      final changes = diffSnapshots(local, server);

      // Assert
      expect(changes.map((change) => '$change'), [
        'notes.fresh: on the server, not in the snapshot',
        'notes.old: in the snapshot, not on the server',
        'notes.title: required true → false',
        'notes.title: size 64 → 128',
      ]);
    });

    test('tells what breaks a client generated from the snapshot from what '
        'it survives', () async {
      // Arrange
      Map<String, dynamic> column(
        String key, {
        bool required = false,
        Map<String, dynamic> more = const {},
      }) => {..._column(key), 'required': required, ...more};
      final local = await snapshot([
        column('gone'),
        column('wider', more: {'size': 64}),
        column('narrower', more: {'size': 64}),
        column('kind', more: {'type': 'varchar'}),
        column('count', more: {'type': 'integer'}),
        column('longer', more: {'type': 'varchar'}),
        column(
          'state',
          more: {
            'elements': ['new', 'done'],
          },
        ),
        column(
          'stage',
          more: {
            'elements': ['new', 'done'],
          },
        ),
        column('note', more: {'default': null}),
        column('mood', more: {'default': 'fine'}),
        column('flag', more: {'default': 'on'}),
        column('age', more: {'min': 0, 'max': 10}),
        column('must'),
        column('free', required: true),
        column('many', more: {'array': false}),
        column('mail', more: {'format': 'email'}),
        column('site', more: {'format': null}),
        column('owner', more: {'onDelete': 'cascade', 'twoWay': false}),
        column('about', more: {'description': 'What it is about.'}),
      ]);
      final server = await pulled([
        column('wider', more: {'size': 128}),
        column('narrower', more: {'size': 32}),
        column('kind', more: {'type': 'integer'}),
        column('count', more: {'type': 'bigint'}),
        column('longer', more: {'type': 'longtext'}),
        column(
          'state',
          more: {
            'elements': ['new', 'done', 'late'],
          },
        ),
        column(
          'stage',
          more: {
            'elements': ['new'],
          },
        ),
        column('note', more: {'default': 'none'}),
        column('mood', more: {'default': 'good'}),
        column('flag', more: {'default': null}),
        column('age', more: {'min': -5, 'max': 5}),
        column('must', required: true),
        column('free'),
        column('many', more: {'array': true}),
        column('mail', more: {'format': null}),
        column('site', more: {'format': 'url'}),
        column('owner', more: {'onDelete': 'setNull', 'twoWay': true}),
        column('about', more: {'description': 'Nothing.'}),
        column('extra'),
        column('demanded', required: true),
      ]);

      // Act
      final breaking = {
        for (final change in diffSnapshots(local, server))
          '$change': change.breaksClient,
      };

      // Assert
      expect(breaking, {
        // A column the client reads and writes is not there.
        'notes.gone: in the snapshot, not on the server': true,
        // A column the client leaves out: fine unless the server demands it.
        'notes.extra: on the server, not in the snapshot': false,
        'notes.demanded: on the server, not in the snapshot': true,
        'notes.wider: size 64 → 128': false,
        'notes.narrower: size 64 → 32': true,
        'notes.kind: type "varchar" → "integer"': true,
        // The same Dart type on both sides.
        'notes.count: type "integer" → "bigint"': false,
        'notes.longer: type "varchar" → "longtext"': false,
        // A value the client does not know is read as unknown.
        'notes.state: elements ["new","done"] → ["new","done","late"]': false,
        // A value the client can still send is refused.
        'notes.stage: elements ["new","done"] → ["new"]': true,
        'notes.note: default null → "none"': false,
        'notes.mood: default "fine" → "good"': false,
        // Rows without a value now hold nothing, where the model has a field
        // that cannot be empty.
        'notes.flag: default "on" → null': true,
        'notes.age: min 0 → -5': false,
        'notes.age: max 10 → 5': true,
        'notes.must: required false → true': true,
        // The model has a field that cannot be empty.
        'notes.free: required true → false': true,
        'notes.many: array false → true': true,
        'notes.mail: format "email" → null': false,
        'notes.site: format null → "url"': true,
        'notes.owner: onDelete "cascade" → "setNull"': false,
        'notes.owner: twoWay false → true': false,
        'notes.about: description "What it is about." → "Nothing."': false,
      });
    });

    test('a table the server does not have is a difference of its own, and '
        'the rest of the schema is still compared', () async {
      // Arrange
      final spec = ProjectSpec.fromYaml('''
appwrite: "2.7"
endpoint: https://example.com/v1
project: demo
database: main
package: {name: a, directory: a}
tables: {notes: {}, tags: {}, drafts: {}}
''');
      final local = (await pull(
        spec,
        _FakeSource({
          'notes': [_column('title')],
          'tags': [_column('name')],
        }),
      )).snapshot;

      // Act: `tags` was in the snapshot, `drafts` never was.
      final pulled = await pull(
        spec,
        _FakeSource({
          'notes': [_column('title'), _column('body')],
        }),
      );

      // Assert
      expect(pulled.missingTables, ['tags', 'drafts']);
      expect(
        {
          for (final change in diffSnapshots(local, pulled))
            change.description: change.breaksClient,
        },
        {
          'tags: the table is not on the server': true,
          // No client of it was generated yet.
          'drafts: the table is not on the server': false,
          'notes.body: on the server, not in the snapshot': true,
        },
      );
    });
  });

  group('sourceFor', () {
    test('asks for the API key when it is not set', () {
      expect(
        () => sourceFor(environmentsOf(_spec, const {}).single),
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
package: {name: a, directory: a}
tables: {notes: {}}
''');

      // Act
      final source = sourceFor(
        environmentsOf(spec, const {
          'APPWRITE_API_KEY': 'k',
          'APPWRITE_ENDPOINT': 'https://example.com/v1',
          'APPWRITE_PROJECT': 'p',
        }).single,
      );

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
package: {name: a, directory: a}
tables: {notes: {}}
''');

      // Act and assert
      expect(
        () => sourceFor(
          environmentsOf(spec, const {'APPWRITE_API_KEY': 'k'}).single,
        ),
        throwsA(
          isA<GenerationException>().having(
            (e) => e.message,
            'message',
            contains(
              'endpoint (or APPWRITE_ENDPOINT), project (or APPWRITE_PROJECT), '
              'database (or APPWRITE_DATABASE)',
            ),
          ),
        ),
      );
    });
  });
}
