// What the server has as a schema in YAML, and what changes on the server
// taken into a schema a person wrote.

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/schema_import.dart';
import 'package:appwrite_typed_gen/src/schema_plan.dart';
import 'package:appwrite_typed_gen/src/schema_spec.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:test/test.dart';

DeclaredSchema _schema(String yaml) => ProjectSpec.fromYaml(
  '''
appwrite: "2.8"
package: {name: notes_client}
tables: {notes: {}}
schema: schema.yaml
''',
  readFile: (_) => (source: yaml, url: Uri.parse('schema.yaml')),
).schema!;

/// The server the schema [yaml] describes.
ServerState _serverOf(String yaml) {
  final schema = _schema(yaml);
  return ServerState(
    databaseName: schema.databaseName,
    tables: {
      for (final table in schema.tables)
        table.id: ServerTable(
          id: table.id,
          settings: {
            'name': table.name ?? table.id,
            r'$permissions': [...?table.permissions],
            'rowSecurity': table.rowSecurity ?? false,
            'enabled': table.enabled ?? true,
            'description': table.description ?? '',
          },
          columns: schema.columnsOf(table),
          indexes: [
            for (final (i, index) in table.indexes.indexed)
              (
                key: 'index_$i',
                status: 'available',
                error: '',
                schema: index.schema,
                lengths: index.lengths,
              ),
          ],
        ),
    },
    buckets: {
      for (final bucket in schema.buckets)
        bucket.id: {
          r'$id': bucket.id,
          'name': bucket.name ?? bucket.id,
          r'$permissions': [...?bucket.permissions],
          ...bucket.settings,
        },
    },
  );
}

List<SchemaStep> _differences(String schema, ServerState server) =>
    planSchema(_schema(schema), server, databaseId: 'main');

const _everything = r'''
database: {name: "Main: one"}
tables:
  notes:
    name: Заметки
    description: "What \"people\" write"
    permissions:
      read: [any, team:x/owner]
      create: [users]
    rowSecurity: true
    enabled: false
    columns:
      title: varchar(64)
      body: mediumtext?
      n:
        type: integer?
        min: 0
        default: 1
      price:
        type: double?
        max: 10.5
      kind:
        type: enum
        values: [x, "true", "1"]
      kinds:
        type: enum[]?
        values: [x, y]
      tags: varchar(32)[]
      at:
        type: datetime?
        default: 2026-01-01T00:00:00Z
      site: url?
      secret:
        type: varchar(200)?
        encrypt: true
        description: "Don't read: me"
      place: point
      area:
        type: point?
        default: [1, 2.5]
      owner: {relation: people, kind: manyToOne, onDelete: cascade, twoWay: notes}
    indexes:
      - [kind, n desc]
      - {spatial: [place]}
      - {unique: [title]}
      - {columns: [body, title], lengths: [20, 30]}
  people:
    permissions: {}
    rowSecurity: false
    columns:
      name: varchar(10)
    indexes: [name]
buckets:
  files:
    permissions:
      read: [any]
    fileSecurity: true
    maximumFileSize: 10MB
    allowedFileExtensions: [png, jpg]
''';

void main() {
  test('a server is written as the schema that describes it', () {
    expect(schemaToYaml(_serverOf(_everything)), _everything);
  });

  test('a schema and the server it describes do not differ', () {
    expect(_differences(_everything, _serverOf(_everything)), isEmpty);
  });

  const written = '''
# top comment
tables:
  notes:  # the main one
    permissions: {read: [any], create: [users]}
    columns:
      # what it is called
      title: varchar(64)  # short
      body: {type: mediumtext?, json: Body}
      n: {type: integer?, min: 0, default: 1}  # a number
      kind: {type: enum, values: [x, y]}
      list: {type: "enum[]?", values: [x, y]}
      count:
        # how many
        type: integer
        min: 1
      gone: ip?
      last: text?
    indexes:
      - kind
      - {unique: [title]}  # one of a kind
      - [title, n desc]
  people:
    columns: {name: varchar(10), owner: {relation: notes, kind: manyToOne}}
buckets:
  files:
    maximumFileSize: 10MB
''';

  String takeAll(
    String schema,
    String server, {
    List<String> tables = const [],
  }) {
    final state = _serverOf(server);
    final result = takeIntoSchema(
      schema,
      _differences(schema, state).where(canTake).toList(),
      state,
      schema: _schema(schema),
      tables: tables,
    );
    expect(_differences(result, state), isEmpty, reason: result);
    return result;
  }

  // The struct `Body` is checked by the spec, which has none here.
  final plain = written.replaceFirst('json: Body', 'description: text');

  test('only what differs is written anew', () {
    final server = plain
        .replaceFirst('title: varchar(64)', 'title: varchar(128)?')
        .replaceFirst(
          '{type: integer?, min: 0, default: 1}',
          '{type: integer?, max: 9}',
        )
        .replaceFirst(
          '{type: enum, values: [x, y]}',
          '{type: enum?, values: [x, y, z], default: z}',
        )
        .replaceFirst('"enum[]?", values: [x, y]', '"varchar(3)[]"')
        .replaceFirst('        min: 1\n', '        min: 2\n')
        .replaceFirst('      gone: ip?\n', '')
        .replaceFirst(
          'last: text?\n',
          'last: text?\n      nick: varchar(20)?\n      '
              'tags: {type: "varchar(3)[]?", description: "a: b"}\n',
        )
        .replaceFirst('      - kind\n', '')
        .replaceFirst('[title, n desc]', '{fulltext: [last]}')
        .replaceFirst('create: [users]', 'update: [users, label:vip]')
        .replaceFirst('onDelete: cascade', 'onDelete: setNull')
        .replaceFirst('name: varchar(10)', 'name: varchar(12)')
        .replaceFirst('10MB', '20MB');

    expect(takeAll(plain, server), '''
# top comment
tables:
  notes:  # the main one
    permissions: {read: [any], update: [users, label:vip]}
    columns:
      # what it is called
      title: varchar(128)?  # short
      body: {type: mediumtext?, description: text}
      n: {type: integer?, max: 9}  # a number
      kind: {type: enum?, values: [x, y, z], default: z}
      list: {type: "varchar(3)[]"}
      count:
        # how many
        type: integer
        min: 2
      last: text?
      nick: varchar(20)?
      tags: {type: "varchar(3)[]?", description: "a: b"}
    indexes:
      - {unique: [title]}  # one of a kind
      - {fulltext: [last]}
  people:
    columns: {name: varchar(12), owner: {relation: notes, kind: manyToOne}}
buckets:
  files:
    maximumFileSize: 20MB
''');
  });

  // In its place, since the tables are in the order of the alphabet.
  test('a table of the server is added whole', () {
    final server = plain.replaceFirst('buckets:', '''
  extra:
    name: Extra
    permissions: {read: [any]}
    columns:
      a: {type: integer, min: 1}
    indexes: [a]
buckets:''');
    expect(
      takeAll(plain, server, tables: ['extra']),
      contains('''
tables:
  extra:
    name: Extra
    permissions:
      read: [any]
    rowSecurity: false
    columns:
      a:
        type: integer
        min: 1
    indexes: [a]
  notes:  # the main one
'''),
    );
  });

  test('the last index goes with its key, the first one comes with it', () {
    const without = 'tables:\n  notes:\n    columns: {a: text}\n';
    const with_ = '$without    indexes: [{fulltext: [a]}]\n';
    expect(takeAll(with_, without), without);
    expect(takeAll(without, with_), with_);
  });

  test('what the packages read in a column stays when its type changes', () {
    const before =
        'tables:\n  notes:\n    columns:\n'
        '      a: {type: url?, convert: uri, description: x}\n';
    expect(
      takeAll(before, before.replaceFirst('url?', 'varchar(9)')),
      'tables:\n  notes:\n    columns:\n'
      '      a: {type: varchar(9), convert: uri, description: x}\n',
    );
  });

  test('a schema in JSON stays JSON, in the order it has', () {
    const before = r'''
{
	"$schema": "./appwrite_typed.schema.json#/$defs/schema",
	"tables": {
		"notes": {
			"description": "\ud83d\ude00 \\u0041",
			"columns": {"title": "varchar(64)", "kind": {"type": "enum", "values": ["x", "y"]}},
			"indexes": ["kind"]
		}
	}
}
''';
    const after = r'''
tables:
  notes:
    description: "😀 \\u0041"
    columns:
      title: varchar(128)?
      kind: {type: enum, values: [x, "true"]}
      n: {type: integer?, min: 0}
    indexes: [kind, {unique: [title]}]
  extra:
    permissions: {read: [any]}
    columns: {a: text}
''';
    final schema = DeclaredSchema.read(
      readSpec(
        before,
        sourceUrl: Uri.parse('schema.json'),
        problems: Problems(),
      ),
    );
    final state = _serverOf(after);
    final taken = takeIntoSchema(
      before,
      planSchema(schema, state, databaseId: '').where(canTake).toList(),
      state,
      schema: schema,
      isJson: true,
      tables: ['extra'],
    );
    expect(taken, r'''
{
  "$schema": "./appwrite_typed.schema.json#/$defs/schema",
  "tables": {
    "extra": {
      "permissions": {
        "read": ["any"]
      },
      "rowSecurity": false,
      "columns": {
        "a": "text"
      }
    },
    "notes": {
      "description": "😀 \\u0041",
      "columns": {
        "title": "varchar(128)?",
        "kind": {
          "type": "enum",
          "values": ["x", "true"]
        },
        "n": {
          "type": "integer?",
          "min": 0
        }
      },
      "indexes": [
        "kind",
        {
          "unique": ["title"]
        }
      ]
    }
  }
}
''');
    expect(_differences(taken, state), isEmpty);
  });

  test('a spec in JSON names the file too, and nothing else moves', () {
    for (final (before, after) in [
      (
        '{\n\t"appwrite": "2.8",\n\t"project": "\\ud83d\\ude00",\n'
            '\t"package": {"name": "a"}\n}\n',
        '{\n\t"appwrite": "2.8",\n\t"project": "\\ud83d\\ude00",\n'
            '\t"schema": "schema.json",\n\t"package": {"name": "a"}\n}\n',
      ),
      (
        '{"package": {"name": "a"}, "appwrite": "2.8"}',
        '{"package": {"name": "a"}, "appwrite": "2.8", '
            '"schema": "schema.json"}',
      ),
    ]) {
      expect(nameSchemaFile(before, 'schema.json', isJson: true), after);
    }
  });

  test('the spec names the file among its first lines', () {
    expect(
      nameSchemaFile(
        '# spec\nappwrite: "2.8"\nproject: demo # here\n\n# What for\n'
            'package: {name: a}\n',
        'schema.yaml',
      ),
      '# spec\nappwrite: "2.8"\nproject: demo # here\nschema: schema.yaml\n\n'
      '# What for\npackage: {name: a}\n',
    );
  });
}
