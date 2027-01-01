// The `schema` of a spec: how it is read, what is wrong with it, and what
// the packages take from it.

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/schema_spec.dart';
import 'package:test/test.dart';

const _head = '''
appwrite: "2.8"
endpoint: https://example.com/v1
project: demo
database: main
''';

ProjectSpec _project(String rest) => ProjectSpec.fromYaml('$_head$rest');

DeclaredSchema _schema(String yaml) => _project('''
package: {name: notes_client}
tables: {notes: {}}
schema:
${yaml.trimRight().split('\n').map((line) => '  $line').join('\n')}
''').schema!;

/// What is wrong with the one column [column].
String _problemOf(String column) {
  try {
    _schema('tables:\n  notes:\n    columns:\n      a: $column');
  } on GenerationException catch (error) {
    return error.problems.map((p) => [p.message, ?p.hint].join(' ')).join('\n');
  }
  return 'nothing';
}

void main() {
  test('reads the types of the columns', () {
    final columns = _schema('''
tables:
  notes:
    columns:
      a: varchar(64)
      b: mediumtext?
      c: integer[]
      d: {type: "varchar(8)[]?", description: d}
      e: {type: double?, min: 0, max: 1.5, default: 1}
      f: {type: enum?, values: [x, y], default: x}
      g: {type: point?, default: [1, 2.5]}
      h: {relation: notes, kind: oneToMany, twoWay: parent}
''').tables.single.columns;
    expect(
      [for (final column in columns) column.shape.notation],
      [
        'varchar(64)',
        'mediumtext?',
        'integer[]',
        'varchar(8)[]?',
        'double?',
        'enum?',
        'point?',
        'oneToMany relation to notes',
      ],
    );
    expect(columns[4].shape.toSchema('e').raw, {
      'key': 'e',
      'description': '',
      'type': 'double',
      'required': false,
      'array': false,
      'min': 0,
      'max': 1.5,
      'default': 1,
    });
    expect(columns[5].shape.toSchema('f').raw, containsPair('format', 'enum'));
    expect(columns[7].shape.relation!.onDelete, 'restrict');
  });

  test('reads the permissions, the indexes and the buckets', () {
    final schema = _schema('''
database: {name: Main}
tables:
  notes:
    permissions: {read: any, update: [users, team:x/owner]}
    columns: {a: text, b: integer}
    indexes:
      - a
      - [a, b desc]
      - {unique: [b]}
      - {columns: [a], lengths: [10], name: short}
  closed:
    permissions: {}
  open: {}
buckets:
  files: {maximumFileSize: 10MB, allowedFileExtensions: [PNG]}
''');
    expect(schema.databaseName, 'Main');
    expect(schema.tables.first.permissions, {
      'read("any")',
      'update("users")',
      'update("team:x/owner")',
    });
    expect(schema.table('closed')!.permissions, isEmpty);
    expect(schema.table('open')!.permissions, isNull);
    expect(
      [for (final index in schema.tables.first.indexes) '${index.schema}'],
      ['index on a', 'index on a, b desc', 'unique index on b', 'index on a'],
    );
    expect(schema.tables.first.indexes.last.lengths, [10]);
    expect(schema.buckets.single.settings, {
      'maximumFileSize': 10000000,
      'allowedFileExtensions': ['png'],
    });
  });

  test('says what is wrong with a column', () {
    for (final (column, problem) in const [
      ('varchar', 'needs its length'),
      ('text(5)', 'has no length'),
      ('varchar(5)?[]', 'cannot read the type'),
      ('int', 'It is called `integer`'),
      ('point[]', 'no lists of `point`'),
      ('enum', 'needs its values'),
      ('{type: integer, default: 1}', 'a required column has no default'),
      ('{type: "integer[]?", default: 1}', 'a list has no default'),
      ('{type: integer?, default: 5, max: 3}', 'outside `min` and `max`'),
      ('{type: integer?, min: 5, max: 3}', '`max` is less than `min`'),
      ('{type: text, min: 5}', '`min` is for a number'),
      ('{type: integer?, required: true}', 'unless its type ends with `?`'),
      ('{type: enum?, values: [x], default: y}', 'not one of `values`'),
      ('{type: text, convert: duration}', 'a duration needs `unit`'),
      ('{type: text, convert: uri, file: x}', 'a column is read one way'),
      ('{type: "text[]", convert: uri}', 'holds one value'),
      ('{relation: notes}', 'needs `kind`'),
      ('{relation: notes, kind: many}', '`kind` is one of'),
      ('{type: text, renamedFrom: a}', 'which the table still has'),
      (
        '{relation: notes, kind: oneToMany, twoWay: a}',
        'which has one already',
      ),
    ]) {
      expect(_problemOf(column), contains(problem), reason: column);
    }
  });

  test('says what is wrong with a table and a bucket', () {
    for (final (yaml, problem) in const [
      ('tables: {t: {permissions: {write: [any]}}}', 'Name the ones you mean'),
      (r'tables: {t: {permissions: {read: [user:$id]}}}', 'a role of one row'),
      ('tables: {t: {indexes: [x]}}', 'has no column `x`'),
      ('tables: {t: {columns: {a: text, A: text}}}', 'differ in case alone'),
      ('buckets: {b: {maximumFileSize: 10 apples}}', 'with a unit'),
      ('collections: {}', 'It is called `tables`'),
    ]) {
      expect(
        () => _schema(yaml),
        throwsA(
          isA<GenerationException>().having(
            (error) => renderProblems(error.problems),
            'message',
            contains(problem),
          ),
        ),
        reason: yaml,
      );
    }
  });

  group('what a column holds', () {
    const schema = '''
schema:
  tables:
    notes:
      columns:
        site: {type: varchar(99)?, convert: uri}
        photo: {type: varchar(36)?, file: photos}
''';

    test('goes to every package with the table', () {
      final project = _project('''
packages:
  one:
    tables: {notes: {}}
    buckets: {photos: {}}
  two:
    tables: {notes: {}}
  three:
    tables: {notes: {columns: [photo]}}
$schema''');
      final [one, two, three] = [
        for (final package in project.packages) package.tables.single,
      ];
      expect(one.conversions.keys, ['site']);
      expect(one.files.keys, ['photo']);
      expect(two.conversions.keys, ['site']);
      // Without the bucket it is plain text.
      expect(two.files, isEmpty);
      // Without the column there is nothing to read.
      expect(three.conversions, isEmpty);
      expect(project.notes, isEmpty);
    });

    test('can be left out of a package that says the same', () {
      final project = _project('''
package: {name: notes_client}
tables: {notes: {convert: {site: uri}}}
$schema''');
      expect(project.packages.single.tables.single.conversions.keys, ['site']);
      expect(project.notes.single.message, contains('can be removed here'));
    });

    test('cannot be something else in a package', () {
      expect(
        () => _project('''
package: {name: notes_client}
tables: {notes: {files: {site: photos}}}
buckets: {photos: {}}
$schema'''),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.message,
            'message',
            contains('the schema says something else'),
          ),
        ),
      );
    });

    test('waits until the column is on the server', () {
      final project = _project('''
package: {name: notes_client}
tables: {notes: {}}
$schema''');
      Snapshot snapshot(List<String> keys) => Snapshot(
        appwrite: '2.8',
        tables: [
          TableSchema(
            id: 'notes',
            columns: [
              for (final key in keys)
                ColumnSchema({'key': key, 'type': 'varchar', 'size': 99}),
            ],
          ),
        ],
      );
      String models(List<String> keys) =>
          generate(project.packages.single, snapshot(keys)).values.join();
      expect(models(['name']), isNot(contains('Uri')));
      expect(models(['name', 'site']), contains('Uri'));
    });
  });
}
