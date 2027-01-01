// What `awgen apply` makes of a server and a schema that differ.

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/schema_plan.dart';
import 'package:test/test.dart';

ProjectSpec _project(String columns, {String more = '', String queries = ''}) =>
    ProjectSpec.fromYaml('''
appwrite: "2.8"
package: {name: notes_client}
tables:
  notes:
    queries: {$queries}
schema:
  tables:
    notes:
      columns: {$columns}
$more''');

Map<String, dynamic> _column(
  String key, [
  Map<String, dynamic> more = const {},
]) => {
  'key': key,
  'type': 'varchar',
  'size': 64,
  'required': false,
  'array': false,
  'default': null,
  ...more,
};

ServerIndex _index(String key, IndexSchema schema, {String? status}) => (
  key: key,
  status: status ?? 'available',
  error: '',
  schema: schema,
  lengths: const [],
);

/// The steps as `apply` prints them, each after `!` when it breaks a client
/// and after its [Hold].
List<String> _plan(
  ProjectSpec project,
  List<Map<String, dynamic>> columns, {
  List<ServerIndex> indexes = const [],
  List<Map<String, dynamic>>? snapshot,
}) {
  final state = ServerState(
    tables: {
      'notes': ServerTable(
        id: 'notes',
        settings: const {'name': 'Notes', r'$permissions': <Object>[]},
        columns: [for (final column in columns) ColumnSchema(column)],
        indexes: indexes,
      ),
    },
    buckets: const {},
  );
  final schema = project.schema!;
  return [
    for (final step in planSchema(
      schema,
      state,
      databaseId: 'main',
      needs: needsAfter(project, schema, state, null),
      snapshot: Snapshot(
        appwrite: '2.8',
        tables: [
          TableSchema(
            id: 'notes',
            columns: [
              for (final column in snapshot ?? columns) ColumnSchema(column),
            ],
          ),
        ],
      ),
    ))
      [
        if (step.hold != Hold.none) '${step.hold.name}: ',
        if (step.breaksClient) '! ',
        '$step',
      ].join(),
  ];
}

void main() {
  test('what only grows is changed in place', () {
    expect(
      _plan(
        _project(
          'a: varchar(128)?, b: {type: integer?, min: 0}, '
          'c: {type: enum, values: [x, y, z]}, '
          'd: {type: varchar(64)?, default: hi, description: what}, e: text?',
        ),
        [
          _column('a'),
          {'key': 'b', 'type': 'integer', 'min': 1, 'max': 9},
          {
            'key': 'c',
            'type': 'string',
            'format': 'enum',
            'elements': ['x', 'y'],
            'required': true,
          },
          _column('d'),
        ],
      ),
      [
        '~ notes.a: size 64 → 128',
        '~ notes.b: min 1 → 0',
        '~ notes.b: max 9 → none',
        '~ notes.c: values x, y → x, y, z',
        '~ notes.d: default none → hi',
        '~ notes.d: description none → what',
        '+ notes.e: text?',
      ],
    );
  });

  test('what loses data waits for a flag, and breaks clients', () {
    expect(
      _plan(
        _project('a: varchar(32)?, c: {type: enum?, values: [x]}'),
        [
          _column('a'),
          {
            'key': 'c',
            'type': 'string',
            'format': 'enum',
            'elements': ['x', 'y'],
          },
          _column('old'),
        ],
        indexes: [
          _index('by_old', const IndexSchema(['old'])),
        ],
      ),
      [
        'loses: ! ~ notes.a: size 64 → 32',
        'loses: ! ~ notes.c: values x, y → x',
        'loses: ! - notes.old: varchar(64)?, not in the schema',
        endsWith('index on old (by_old), not in the schema and for no query'),
      ],
    );
  });

  test('a column is never made anew', () {
    expect(
      _plan(
        _project(
          'a: integer?, b: "varchar(64)[]?", '
          'c: {type: varchar(64)?, encrypt: true}',
        ),
        [_column('a'), _column('b'), _column('c')],
      ),
      [
        startsWith('never: ! ~ notes.a: type varchar(64)? → integer?'),
        startsWith('never: ~ notes.b: type varchar(64)? → varchar(64)[]?'),
        startsWith('never: ~ notes.c: encrypt false → true'),
      ],
    );
  });

  test('a new required column and a rename break the clients of the '
      'snapshot', () {
    final project = _project(
      'b: varchar(64), c: {type: varchar(64)?, renamedFrom: a}',
    );
    expect(_plan(project, [_column('a')]), [
      '! + notes.b: varchar(64)',
      '! ~ notes.c: renamed from a',
    ]);
    // A snapshot that has them already has clients that know them.
    expect(
      _plan(
        project,
        [_column('a')],
        snapshot: [
          _column('b', const {'required': true}),
          _column('c'),
        ],
      ),
      ['+ notes.b: varchar(64)', '~ notes.c: renamed from a'],
    );
    // Renamed before: nothing to do.
    expect(
      _plan(project, [
        _column('b', const {'required': true}),
        _column('c'),
      ]),
      isEmpty,
    );
    expect(
      _plan(project, [
        _column('a'),
        _column('b', const {'required': true}),
        _column('c'),
      ]),
      [startsWith('never: ~ notes.c: renamed from a (the server has both')],
    );
  });

  test('the indexes follow from the queries', () {
    const query =
        r'find: {where: [b == $b], orderBy: [{a: desc}]}, '
        'one: {by: a}';
    expect(
      _plan(_project('a: varchar(64), b: integer?', queries: query), [
        _column('a', const {'required': true}),
        {'key': 'b', 'type': 'integer'},
      ]),
      [
        '+ notes: unique index on a, for notes.one',
        '+ notes: index on b, a desc, for notes.find',
      ],
    );
    // One that does is kept, whatever it is called.
    expect(
      _plan(
        _project('a: varchar(64), b: integer?', queries: query),
        [
          _column('a', const {'required': true}),
          {'key': 'b', 'type': 'integer'},
        ],
        indexes: [
          _index(
            'mine',
            const IndexSchema(['b', 'a'], descending: {'a'}),
          ),
          _index('own', const IndexSchema(['a'], type: 'unique')),
        ],
      ),
      isEmpty,
    );
    // Only what a query cannot do without.
    expect(
      _plan(
        _project(
          'a: varchar(64), b: integer?',
          queries: query,
          more: '      queryIndexes: false\n',
        ),
        [
          _column('a', const {'required': true}),
          {'key': 'b', 'type': 'integer'},
        ],
      ),
      ['+ notes: unique index on a, for notes.one'],
    );
  });

  test('an index follows a renamed column', () {
    expect(
      _plan(
        _project(
          'c: {type: varchar(64)?, renamedFrom: a}',
          more: '      indexes: [c]\n',
        ),
        [_column('a')],
        indexes: [
          _index('by_a', const IndexSchema(['a'])),
        ],
      ),
      ['! ~ notes.c: renamed from a'],
    );
  });

  test('an index the server failed to build is made again', () {
    expect(
      _plan(
        _project('a: varchar(64)?', more: '      indexes: [a]\n'),
        [_column('a')],
        indexes: [
          _index('by_a', const IndexSchema(['a']), status: 'failed'),
        ],
      ),
      [
        '+ notes: index on a',
        'loses: - notes: index on a (by_a), with the status failed',
      ],
    );
  });

  test('a relationship the server cannot make is told', () {
    expect(
      _plan(
        _project(
          '',
          more:
              '    tree:\n'
              '      columns:\n'
              '        up: {relation: tree, kind: manyToOne}\n'
              '        to: {relation: nowhere, kind: manyToOne}\n',
        ),
        const [],
      ),
      [
        '+ tree: new table',
        contains('{relation: tree, kind: oneToMany, twoWay: up}'),
        contains('neither the schema nor the server has the table `nowhere`'),
      ],
    );
  });
}
