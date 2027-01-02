@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

/// [snapshot] without the column [key] of the table [tableId].
Snapshot _without(Snapshot snapshot, String tableId, String key) => Snapshot(
  appwrite: snapshot.appwrite,
  buckets: snapshot.buckets,
  vectors: snapshot.vectors,
  tables: [
    for (final table in snapshot.tables)
      if (table.id != tableId)
        table
      else
        TableSchema(
          id: table.id,
          indexes: table.indexes,
          columns: [
            for (final column in table.columns)
              if (column.key != key) column,
          ],
        ),
  ],
);

/// The code of [spec], without the classes that name every column of a
/// table, used or not. Null when it cannot be generated.
Map<String, String>? _code(Spec spec, Snapshot snapshot) {
  try {
    return generate(spec, snapshot)
      ..removeWhere((path, _) => path.endsWith('_fields.dart'));
  } on GenerationException {
    return null;
  }
}

void main() {
  // The generator itself says what a package works with: whatever a column
  // changes in the code.
  for (final example in ['blog', 'catalog', 'leads', 'orders', 'reports']) {
    test('every column of `$example` the code depends on is known to be used, '
        'and no other', () {
      final root = '../../examples/$example';
      final project = readProjectSpec('$root/appwrite_typed.yaml');
      final snapshot = Snapshot.fromJson(
        File('$root/schema.snapshot.json').readAsStringSync(),
      );
      final uses = SchemaUses.of(project, snapshot);
      expect(uses.unknown, isEmpty);

      for (final spec in project.querySpecs) {
        final whole = _code(spec, snapshot)!;
        for (final table in spec.tables) {
          final columns = snapshot.table(table.id).columns;
          for (final column in columns) {
            final found = uses
                .ofColumn(table.id, column.key)
                .where(
                  (use) =>
                      use.package == spec.packageName &&
                      use.kind != UseKind.filter,
                );
            final without = _code(
              spec,
              _without(snapshot, table.id, column.key),
            );
            final isUsed =
                without == null ||
                without.length != whole.length ||
                whole.entries.any((file) => without[file.key] != file.value);
            expect(
              found.isNotEmpty,
              isUsed,
              reason:
                  '${spec.packageName}, ${table.id}.${column.key}: '
                  '${found.join(', ')}',
            );
          }
        }
      }
    });
  }

  group('a change reaches', () {
    const column = {'required': false, 'type': 'varchar', 'size': 64};
    const snapshot = Snapshot(
      appwrite: '2.8',
      tables: [
        TableSchema(
          id: 'authors',
          columns: [
            ColumnSchema({'key': 'name', ...column}),
            ColumnSchema({'key': 'bio', ...column}),
            ColumnSchema({'key': 'born', ...column}),
          ],
        ),
        TableSchema(
          id: 'posts',
          columns: [
            ColumnSchema({'key': 'title', ...column}),
            ColumnSchema({'key': 'slug', ...column}),
            ColumnSchema({'key': 'body', ...column}),
            ColumnSchema({
              'key': 'author',
              'type': 'relationship',
              'relatedTable': 'authors',
              'relationType': 'manyToOne',
            }),
          ],
          indexes: [
            IndexSchema(['slug'], type: IndexSchema.unique),
            IndexSchema(['title'], type: IndexSchema.unique),
            IndexSchema(['body'], type: IndexSchema.fulltext),
            IndexSchema(['title']),
          ],
        ),
      ],
      buckets: [
        BucketSchema({r'$id': 'photos', 'transformations': true}),
      ],
    );

    SchemaUses usesOf(String posts) => SchemaUses.of(
      ProjectSpec.fromYaml('''
appwrite: "2.8"
package: {name: blog}
tables:
  authors: {client: false}
  posts:
$posts
buckets:
  photos: {operations: [get, upload]}
'''),
      snapshot,
    );

    final uses = usesOf(r'''
    operations: [get, create, update]
    relations: {author: [name]}
    queries:
      getBySlug: {doc: One., by: slug}
      getByAuthor:
        doc: Some.
        where: [author.bio == $bio, title == x]
''');

    test('the writes for a limit, the models for a value that may be missing, '
        'and what creates rows for a required column', () {
      List<String> of(String property, Object? now) => [
        for (final use in uses.ofProperty('posts', 'slug', property, now))
          '$use',
      ];

      expect(of('size', 9), ['`createPost`', '`updatePost`']);
      expect(of('elements', ['a']), ['`createPost`', '`updatePost`']);
      expect(of('default', null), ['model `PostDocument`']);
      expect(of('required', false), ['model `PostDocument`']);
      expect(of('required', true), ['`createPost`', '`updatePost`']);
      expect(of('type', 'integer'), [
        'query `posts.getBySlug` (by)',
        'model `PostDocument`',
        '`createPost`',
        '`updatePost`',
      ]);
      expect(uses.ofCreating('posts').join(), '`createPost`');
      expect(uses.ofCreating('authors'), isEmpty);
    });

    test('what reads the column of a related row', () {
      expect(
        uses.ofColumn('authors', 'name').join(),
        'model `PostAuthorDocument`',
      );
      expect(
        uses.ofColumn('authors', 'bio').join(),
        'query `posts.getByAuthor` (where)',
      );
      expect(uses.ofColumn('authors', 'born'), isEmpty);
    });

    test('the filters of the application, where a method takes them: they may '
        'name any column', () {
      final open = usesOf('    {operations: [list], columns: [title]}');

      for (final (table, key) in [('posts', 'body'), ('authors', 'born')]) {
        expect(
          open.ofColumn(table, key).join(),
          '`getPosts` with a filter of the application',
        );
      }
    });

    test('the live lists: those of the spec by the columns they name, the '
        'one of any rows by every column of the table', () {
      final live = usesOf(r'''
    operations: [list, watch, live]
    columns: [title]
    liveQueries:
      liveOfSlug: {where: [slug == $slug], orderBy: [title]}
''');

      expect(live.unknown, isEmpty);
      expect(
        [for (final use in live.ofColumn('posts', 'slug')) '$use'],
        [
          'live query `posts.liveOfSlug` (where)',
          '`getPosts` with a filter of the application',
          '`watchPosts` with a filter of the application',
          '`livePosts` with a filter of the application',
        ],
      );
      expect(
        live.ofColumn('posts', 'title').map((use) => '$use'),
        contains('live query `posts.liveOfSlug` (orderBy)'),
      );
      expect(
        live.ofColumn('authors', 'born').join(),
        '`getPosts` with a filter of the application',
      );
    });

    test('the queries an index is for, unless another one does', () {
      final posts = snapshot.table('posts');
      List<SchemaUse> without(IndexSchema index, [SchemaUses? of]) =>
          (of ?? uses).ofIndex(
            'posts',
            index,
            TableSchema(
              id: 'posts',
              columns: posts.columns,
              indexes: [
                for (final other in posts.indexes)
                  if (other != index) other,
              ],
            ),
          );

      final [slug, title, body, plain] = posts.indexes;
      expect(without(slug).join(), 'query `posts.getBySlug`');
      expect(without(title), isEmpty);
      expect(without(plain), isEmpty);
      expect(without(body), isEmpty);
      expect(
        without(body, usesOf('    {operations: [list]}')).join(),
        '`getPosts` with a filter of the application',
      );
    });

    test('the methods of a bucket that depend on the setting', () {
      expect(
        uses.ofBucket('photos', 'maximumFileSize').join(),
        '`uploadPhoto`',
      );
      expect(
        uses.ofBucket('photos', 'transformations').join(),
        '`PhotosClient.previewUrl`',
      );
      expect(uses.ofBucket('photos').join(), 'client `PhotosClient`');
    });
  });
}
