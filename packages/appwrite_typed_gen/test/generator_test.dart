import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{
  "appwrite": "2.8",
  "databaseId": "main",
  "tables": [
    {
      "$id": "authors",
      "columns": [
        {"key": "name", "type": "varchar", "size": 64, "required": true}
      ]
    },
    {
      "$id": "posts",
      "columns": [
        {"key": "title", "type": "varchar", "size": 64, "required": true},
        {"key": "views", "type": "integer", "required": false, "default": 0},
        {"key": "state", "type": "string", "format": "enum",
          "elements": ["draft", "live"], "required": true},
        {"key": "author", "type": "relationship", "relatedTable": "authors",
          "relationType": "manyToOne"},
        {"key": "comments", "type": "relationship",
          "relatedTable": "authors", "relationType": "oneToMany"},
        {"key": "place", "type": "vector", "required": false}
      ]
    }
  ]
}
''';

String _spec(String tables, {String appwrite = '2.8'}) =>
    '''
appwrite: "$appwrite"
package:
  name: blog_client
  directory: blog_client
tables:
$tables
''';

Map<String, String> _generate(String tables, {String appwrite = '2.8'}) =>
    generate(
      Spec.fromYaml(_spec(tables, appwrite: appwrite)),
      Snapshot.fromJson(_snapshot),
    );

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

/// [source] without whitespace: for checks that must not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

void main() {
  group('examples', () {
    for (final example in ['orders', 'catalog', 'blog', 'leads', 'reports']) {
      test('$example is exactly what the generator emits', () {
        // Arrange
        final root = p.join('..', '..', 'examples', example);
        // Read as the CLI does: a spec may keep its `schema` in a file of
        // its own.
        final project = readProjectSpec(p.join(root, 'appwrite_typed.yaml'));
        // A spec with neither tables nor buckets needs no snapshot.
        final snapshotFile = File(p.join(root, project.snapshot));
        final snapshot = snapshotFile.existsSync()
            ? Snapshot.fromJson(snapshotFile.readAsStringSync())
            : const Snapshot(appwrite: '2.8', tables: []);

        for (final spec in project.packages) {
          final output = p.join(root, spec.directory);

          // Act
          final files = generate(spec, snapshot)
            ..removeWhere((path, _) => !path.startsWith('lib/'));
          final onDisk = {
            for (final file
                in Directory(p.join(output, 'lib'))
                    .listSync(recursive: true)
                    .whereType<File>()
                    .where((f) => !f.path.endsWith('.mapper.dart')))
              p.relative(file.path, from: output): file.readAsStringSync(),
          };

          // Assert
          expect(
            files.keys.toSet(),
            onDisk.keys.toSet(),
            reason: spec.packageName,
          );
          for (final MapEntry(key: path, value: content) in files.entries) {
            expect(content, onDisk[path], reason: '${spec.packageName} $path');
          }
        }
      });
    }
  });

  group('a spec with several packages', () {
    const source = '''
appwrite: "2.8"
packages:
  people_client:
    description: People.
    tables:
      authors: {}
  library_client:
    directory: generated/library
    tables:
      posts:
        operations: [get]
      authors:
        client: false
''';

    test('describes each package with the shared server settings', () {
      // Act
      final project = ProjectSpec.fromYaml(source);

      // Assert
      expect(project.packages.map((p) => p.packageName), [
        'people_client',
        'library_client',
      ]);
      expect(project.packages.map((p) => p.appwrite), everyElement('2.8'));
      expect(project.packages.map((p) => p.directory), [
        'people_client',
        'generated/library',
      ]);
      expect(project.packages.first.packageDescription, 'People.');
    });

    test('lists every table once for the schema snapshot', () {
      expect(ProjectSpec.fromYaml(source).tableIds, ['authors', 'posts']);
    });

    test('gives each package only its own clients', () {
      // Arrange
      // The posts table of the test snapshot has columns the generator
      // refuses, so the second package keeps only the reference to authors.
      final project = ProjectSpec.fromYaml(
        source.replaceFirst('      posts:\n        operations: [get]\n', ''),
      );
      final snapshot = Snapshot.fromJson(_snapshot);

      // Act
      final people = generate(project.packages[0], snapshot);
      final library = generate(project.packages[1], snapshot);

      // Assert
      expect(people.keys, contains('lib/src/authors_client.dart'));
      expect(people.keys, contains('lib/people_client.dart'));
      expect(library.keys, isNot(contains('lib/src/authors_client.dart')));
      expect(library.keys, contains('lib/library_client.dart'));
      expect(library.keys, contains('lib/src/models/author_id.dart'));
    });

    test('a single-package spec still reads as one package', () {
      // Act
      final project = ProjectSpec.fromYaml(_spec('  authors: {}'));

      // Assert
      expect(project.packages.single.packageName, 'blog_client');
      expect(project.packages.single.directory, 'blog_client');
    });

    test('is rejected when a key is misspelled or out of place', () {
      expect(
        () => ProjectSpec.fromYaml('$source\nendpont: https://example.com'),
        _fails('The spec: unknown key `endpont`'),
      );
      expect(
        () => ProjectSpec.fromYaml('$source\nauth:\n  methods: [anonymous]'),
        _fails('go under a package'),
      );
      expect(
        () => ProjectSpec.fromYaml(
          source.replaceFirst('description: People.', 'tabels: {}'),
        ),
        _fails('Package `people_client`: unknown key `tabels`'),
      );
      expect(
        () => ProjectSpec.fromYaml(
          source.replaceFirst('people_client', 'People-Client'),
        ),
        _fails('the name of a package is lower case'),
      );
    });

    test('marks the packages as members of a workspace', () {
      // Act
      final own = source.replaceFirst(
        'directory: generated/library',
        'workspace: false',
      );
      final project = ProjectSpec.fromYaml('$own\nworkspace: true');

      // Assert
      expect(project.packages.map((p) => p.isWorkspaceMember), [true, false]);
    });

    test('is rejected when it mixes both shapes', () {
      expect(
        () => ProjectSpec.fromYaml('$source\ntables:\n  authors: {}'),
        _fails('It cannot have both'),
      );
    });

    test('is rejected when two packages share a directory', () {
      expect(
        () => ProjectSpec.fromYaml(
          source.replaceFirst('generated/library', 'people_client'),
        ),
        _fails('written to the same directory'),
      );
    });

    test('is rejected when a package has no tables', () {
      expect(
        () => ProjectSpec.fromYaml(
          'appwrite: "2.8"\npackages:\n  empty_client: {}',
        ),
        _fails('needs a `tables` mapping'),
      );
    });
  });

  group('generate', () {
    test('emits only the id and the columns of a table without a client', () {
      // Act
      final files = _generate('  authors:\n    client: false');

      // Assert
      expect(files.keys.where((path) => path.endsWith('.dart')).toSet(), {
        'lib/blog_client.dart',
        'lib/src/models/author_fields.dart',
        'lib/src/models/author_id.dart',
        'lib/src/models/models.dart',
      });
    });

    test('leaves fpdart out of a model without optional columns', () {
      // Act
      final files = _generate('  authors:\n    operations: [get]');

      // Assert
      final model = files['lib/src/models/author_document.dart']!;
      expect(model, isNot(contains('fpdart')));
      expect(model, isNot(contains('OptionMapper')));
    });

    test('leaves nothing for `flutter pub get` to add to the analysis', () {
      // Act
      final files = _generate('  authors:\n    operations: [get]');

      // Assert
      // Flutter 3.50 adds this pattern itself, and `--check` would then find
      // the file changed.
      expect(files['analysis_options.yaml'], contains('- "build/**"'));
    });

    test('marks every file with the Appwrite release line', () {
      // Act
      final files = _generate('  authors: {}');

      // Assert
      for (final MapEntry(key: path, value: content) in files.entries) {
        if (!path.endsWith('.dart')) continue;
        expect(
          content,
          startsWith(
            '// Generated by appwrite_typed_gen for '
            'Appwrite 2.8.',
          ),
          reason: path,
        );
      }
    });

    test('silences the lint about long lines only where there is one', () {
      // Act
      const long =
          'getTheNewestOfAllTheAuthorsWhoWereEverPublishedByThisHouse'
          'OrByAnyOtherHouseThatItHasBoughtSince';
      final files = _generate(
        '  authors:\n'
        '    queries:\n'
        '      $long:\n'
        '        orderBy: [{\$createdAt: desc}]\n',
      );

      // Assert
      final sources = files.entries.where((file) => file.key.endsWith('.dart'));
      final silenced = {
        for (final MapEntry(key: path, value: content) in sources)
          if (content.contains(
            '// ignore_for_file: lines_longer_than_80_chars, '
            'unnecessary_ignore\n',
          ))
            path,
      };
      final long80 = {
        for (final MapEntry(key: path, value: content) in sources)
          if (content
              .split('\n')
              .any((line) => line.length > 80 && !line.startsWith('export ')))
            path,
      };
      expect(silenced, long80);
      expect(silenced, isNotEmpty);
    });

    test('pins the SDK and asks for the cores of the generator', () {
      // Act
      final pubspec = _generate('  authors: {}')['pubspec.yaml']!;

      // Assert
      expect(pubspec, contains('version: 0.1.0'));
      expect(pubspec, contains('appwrite: $appwriteSdkVersion'));
      expect(pubspec, contains('appwrite_typed: "^$generatorVersion"\n'));
    });
  });

  group('operations', () {
    Set<String> sources(Map<String, String> files) => files.keys
        .where((path) => path.startsWith('lib/src/'))
        .map((path) => path.split('/').last)
        .toSet();

    test('all five are generated by default', () {
      // Act
      final client = _generate('  authors: {}')['lib/src/authors_client.dart']!;

      // Assert
      for (final method in [
        'getAuthor(',
        'getAuthors(',
        'createAuthor(',
        'updateAuthor(',
        'deleteAuthor(',
      ]) {
        expect(client, contains(method));
      }
    });

    test('only the listed ones get a method, a payload and failures', () {
      // Act
      final files = _generate('  authors:\n    operations: [get, create]');

      // Assert
      final client = files['lib/src/authors_client.dart']!;
      expect(client, contains('getAuthor('));
      expect(client, contains('createAuthor('));
      expect(client, isNot(contains('getAuthors(')));
      expect(client, isNot(contains('updateAuthor(')));
      expect(client, isNot(contains('deleteAuthor(')));
      expect(
        sources(files),
        containsAll([
          'get_author_exception.dart',
          'create_author_exception.dart',
          'author_create_payload.dart',
        ]),
      );
      expect(sources(files), isNot(contains('author_update_payload.dart')));
      expect(sources(files), isNot(contains('get_authors_exception.dart')));
      expect(sources(files), isNot(contains('delete_author_exception.dart')));
    });

    test('a named query works without the list method being offered', () {
      // Act
      final files = _generate(
        '  authors:\n'
        '    operations: [get]\n'
        '    queries:\n'
        '      getByName:\n'
        '        where:\n'
        r'          - name == $name',
      );

      // Assert
      final client = files['lib/src/authors_client.dart']!;
      expect(client, contains('getByName('));
      expect(client, contains('_getAuthors('));
      expect(client, isNot(contains(' getAuthors(')));
      expect(sources(files), contains('get_authors_exception.dart'));
    });

    test('an unknown operation is rejected', () {
      expect(
        () => _generate('  authors:\n    operations: [get, remove]'),
        _fails('unknown operations remove'),
      );
    });

    test('client: false cannot be combined with operations', () {
      expect(
        () => _generate('  authors:\n    client: false\n    operations: [get]'),
        _fails('cannot be combined'),
      );
    });
  });

  group('wording', () {
    test('words with a consonant sound take the article a', () {
      // Arrange
      const snapshot = r'''
{"appwrite": "2.8", "databaseId": "main", "tables": [
  {"$id": "users", "columns": [{"key": "name", "type": "text"}]},
  {"$id": "orders", "columns": [{"key": "name", "type": "text"}]}
]}''';

      // Act
      final files = generate(
        Spec.fromYaml(_spec('  users: {}\n  orders: {}')),
        Snapshot.fromJson(snapshot),
      );

      // Assert
      final users = files['lib/src/users_client.dart']!;
      final orders = files['lib/src/orders_client.dart']!;
      expect(users, contains('/// Creates a user from [payload].'));
      expect(users, contains('/// Creates a [UsersClient].'));
      expect(orders, contains('/// Creates an order from [payload].'));
      expect(orders, contains('/// Creates an [OrdersClient].'));
    });

    test('a query without sorting passes no orderBy', () {
      // Act
      final files = _generate(
        '  authors:\n'
        '    queries:\n'
        '      getByName:\n'
        '        where:\n'
        r'          - name == $name',
      );

      // Assert
      expect(
        files['lib/src/authors_client.dart'],
        isNot(contains('orderBy: []')),
      );
    });
  });

  group('relationships', () {
    Map<String, String> generateWith(
      String relationType,
      String side, {
      String load = 'all',
    }) => generate(
      Spec.fromYaml(
        _spec(
          '  authors:\n'
          '${load.isEmpty ? '' : '    relations:\n      works: $load\n'}'
          '    operations: [get, list, create, update, delete]\n'
          '  books: {client: false}',
        ),
      ),
      Snapshot.fromJson('''
{"appwrite": "2.8", "databaseId": "main", "tables": [
  {"\$id": "books", "columns": [
    {"key": "title", "type": "text", "required": true},
    {"key": "isbn", "type": "varchar", "size": 13}
  ]},
  {"\$id": "authors", "columns": [
    {"key": "works", "type": "relationship", "relatedTable": "books",
     "relationType": "$relationType", "side": "$side"}
  ]}
]}'''),
    );

    for (final (type, side) in [
      ('oneToMany', 'parent'),
      ('manyToOne', 'child'),
      ('manyToMany', 'parent'),
      ('manyToMany', 'child'),
    ]) {
      test('$type on the $side side holds a list of rows', () {
        // Act
        final files = generateWith(type, side);

        // Assert
        expect(
          files['lib/src/models/author_document.dart'],
          contains('final List<BookDocument> works;'),
        );
        expect(
          files['lib/src/models/author_create_payload.dart'],
          contains('final List<BookId> works;'),
        );
        expect(
          files['lib/src/models/author_update_payload.dart'],
          contains('final Option<List<BookId>> works;'),
        );
        expect(
          files['lib/src/models/author_fields.dart'],
          contains('RelationColumn<AuthorDocument, BookDocument>'),
        );
      });
    }

    for (final (type, side) in [
      ('manyToOne', 'parent'),
      ('oneToMany', 'child'),
      ('oneToOne', 'parent'),
      ('oneToOne', 'child'),
    ]) {
      test('$type on the $side side holds one row', () {
        // Act
        final files = generateWith(type, side);

        // Assert
        expect(
          files['lib/src/models/author_document.dart'],
          contains('final Option<BookDocument> works;'),
        );
        expect(
          files['lib/src/models/author_create_payload.dart'],
          contains('final Option<BookId> works;'),
        );
      });
    }
  });

  group('loading a relationship', () {
    Map<String, String> generateWith(String type, String load) => generate(
      Spec.fromYaml(
        _spec(
          '  authors:\n'
          '${load.isEmpty ? '' : '    relations:\n      works: $load\n'}'
          '  books: {client: false}',
        ),
      ),
      Snapshot.fromJson('''
{"appwrite": "2.8", "databaseId": "main", "tables": [
  {"\$id": "books", "columns": [
    {"key": "title", "type": "text", "required": true},
    {"key": "isbn", "type": "varchar", "size": 13},
    {"key": "shelf", "type": "relationship", "relatedTable": "authors",
     "relationType": "manyToOne", "side": "parent"}
  ]},
  {"\$id": "authors", "columns": [
    {"key": "works", "type": "relationship", "relatedTable": "books",
     "relationType": "$type", "side": "parent"}
  ]}
]}'''),
    );
    String model(Map<String, String> files) =>
        files['lib/src/models/author_document.dart']!;
    String client(Map<String, String> files) =>
        files['lib/src/authors_client.dart']!;

    test('one related row loads as its id by default, without a select', () {
      // Act
      final files = generateWith('manyToOne', '');

      // Assert
      expect(model(files), contains('final Option<BookId> works;'));
      expect(model(files), contains('hook: RelatedIdHook()'));
      expect(client(files), contains("_select = ['*'];"));
    });

    test('many related rows are not loaded by default', () {
      // Act
      final files = generateWith('oneToMany', '');

      // Assert
      expect(model(files), isNot(contains('works')));
      expect(client(files), contains("_select = ['*'];"));
      expect(
        files['lib/src/models/author_create_payload.dart'],
        contains('final List<BookId> works;'),
      );
      expect(
        files['lib/src/models/author_fields.dart'],
        contains('static const works = RelationColumn'),
      );
    });

    test('none leaves the field out but keeps writes and filters', () {
      // Act
      final files = generateWith('manyToOne', 'none');

      // Assert
      expect(model(files), isNot(contains('works')));
      expect(
        files['lib/src/models/author_create_payload.dart'],
        contains('final Option<BookId> works;'),
      );
    });

    test('id asks for the ids of many related rows', () {
      // Act
      final files = generateWith('oneToMany', 'id');

      // Assert
      expect(model(files), contains('final List<BookId> works;'));
      expect(client(files), contains(r"_select = ['*', r'works.$id'];"));
    });

    test('all loads the whole related row', () {
      // Act
      final files = generateWith('manyToOne', 'all');

      // Assert
      expect(model(files), contains('final Option<BookDocument> works;'));
      expect(client(files), contains("_select = ['*', 'works.*'];"));
    });

    test('a list of columns loads them into a model of its own', () {
      // Act
      final files = generateWith('manyToOne', '[title, isbn]');

      // Assert
      final projection = files['lib/src/models/author_works_document.dart']!;
      expect(
        model(files),
        contains('final Option<AuthorWorksDocument> works;'),
      );
      expect(
        client(files),
        contains("_select = ['*', 'works.title', 'works.isbn'];"),
      );
      expect(projection, contains('final BookId id;'));
      expect(projection, contains('final String title;'));
      expect(projection, contains('final Option<String> isbn;'));
      expect(projection, isNot(contains('createdAt')));
    });

    test('a column that the related table does not have is rejected', () {
      expect(
        () => generateWith('manyToOne', '[titel]'),
        _fails('table `books` has no column `titel`'),
      );
    });

    test('the whole row model of a related table exists only for all', () {
      // Act
      final byId = generateWith('manyToOne', 'id');
      final byColumns = generateWith('manyToOne', '[title]');
      final whole = generateWith('manyToOne', 'all');

      // Assert
      const model = 'lib/src/models/book_document.dart';
      const columns = 'lib/src/models/book_fields.dart';
      expect(byId.keys, isNot(contains(model)));
      expect(byColumns.keys, isNot(contains(model)));
      expect(whole.keys, contains(model));
      expect(byId[columns], contains('StringColumn<BookFields>'));
      expect(whole[columns], contains('StringColumn<BookDocument>'));
      expect(
        byId['lib/src/models/author_fields.dart'],
        contains('RelationColumn<AuthorDocument, BookFields>'),
      );
    });

    test('a relationship cannot be loaded through a relationship', () {
      expect(
        () => generateWith('manyToOne', '[shelf]'),
        _fails('is itself a relationship'),
      );
    });

    test('an unknown mode is rejected', () {
      expect(
        () => generateWith('manyToOne', 'some'),
        _fails('expected `none`, `id`, `all`, a list of column keys'),
      );
    });

    test('a setting for a relationship that does not exist is rejected', () {
      expect(
        () => _generate('  authors:\n    relations:\n      books: all'),
        _fails('has no relationships books'),
      );
    });
  });

  group('choosing columns', () {
    const snapshot = r'''
{"appwrite": "2.8", "databaseId": "main", "tables": [
  {"$id": "racks", "columns": [{"key": "label", "type": "text"}]},
  {"$id": "books", "columns": [
    {"key": "title", "type": "text", "required": true},
    {"key": "isbn", "type": "varchar", "size": 13},
    {"key": "pages", "type": "integer", "required": true},
    {"key": "genre", "type": "string", "format": "enum",
     "elements": ["novel", "poetry"], "required": false},
    {"key": "shelf", "type": "relationship", "relatedTable": "racks",
     "relationType": "manyToOne", "side": "parent"}
  ]}
]}''';

    Map<String, String> generateWith(String books) => generate(
      Spec.fromYaml(_spec('  books:\n$books\n  racks: {client: false}')),
      Snapshot.fromJson(snapshot),
    );
    const readOnly = '    operations: [get, list]\n';

    test('the model and the select hold only the chosen columns', () {
      // Act
      final files = generateWith('$readOnly    columns: [title, isbn]');

      // Assert
      final model = files['lib/src/models/book_document.dart']!;
      expect(model, contains('final String title;'));
      expect(model, contains('final Option<String> isbn;'));
      expect(model, isNot(contains('pages')));
      expect(model, isNot(contains('genre')));
      expect(model, isNot(contains('shelf')));
      expect(
        files['lib/src/books_client.dart'],
        contains("_select = ['title', 'isbn'];"),
      );
    });

    test('realtime events carry a model without the relationships', () {
      // Act
      final files = generateWith('    operations: [get, watch]');

      // Assert
      final model = files['lib/src/models/book_event_document.dart']!;
      expect(
        files['lib/src/books_client.dart'],
        contains(
          'Stream<RowEventResult<BookId, BookEventDocument>> watchBooks',
        ),
      );
      expect(model, contains('class BookEventDocument'));
      expect(model, contains('final String title;'));
      expect(model, isNot(contains('shelf')));
      expect(
        files['lib/src/models/book_document.dart'],
        contains(' shelf;'),
      );
      expect(
        files['lib/src/models/models.dart'],
        contains("export 'book_event_document.dart';"),
      );
    });

    group('or and and in where', () {
      String squeezed(String source) => source.replaceAll(RegExp(r'\s+'), '');
      String client(
        List<String> where, {
        List<String> orderBy = const [],
      }) => squeezed(
        generateWith(
          [
            '    queries:',
            '      findBooks:',
            '        where:',
            for (final line in where) '          $line',
            if (orderBy.isNotEmpty) '        orderBy:',
            for (final line in orderBy) '          $line',
          ].join('\n'),
        )['lib/src/books_client.dart']!,
      );

      test('become Filter.or and Filter.and with the parameters of the '
          'method', () {
        // Act
        final source = client([
          '- pages > 10',
          '- or:',
          r'    - genre == $genre',
          '    - and:',
          r'        - pages >= $minPages',
          '        - isbn isNotNull',
        ]);

        // Assert
        expect(
          source,
          contains(
            squeezed('''
            where: [
              BookFields.pages.greaterThan(10),
              Filter.or<BookDocument>([
                BookFields.genre.equal(genre),
                Filter.and<BookDocument>([
                  BookFields.pages.greaterThanEqual(minPages),
                  BookFields.isbn.isNotNull(),
                ]),
              ]),
            ],'''),
          ),
        );
        expect(source, contains('requiredBookGenregenre,'));
        expect(source, contains('requiredintminPages,'));
      });

      test('between and notBetween take the two ends of a range', () {
        // Act
        final source = client([
          r'- pages between $from $to',
          '- pages notBetween 10 20',
        ]);

        // Assert
        expect(source, contains('BookFields.pages.between(from,to),'));
        expect(source, contains('BookFields.pages.notBetween(10,20),'));
        expect(source, contains('requiredintfrom,'));
        expect(source, contains('requiredintto,'));
      });

      test('between with one value is rejected', () {
        expect(
          () => client(['- pages between 10']),
          _fails('takes two values'),
        );
      });

      test('a named query pages like the list method', () {
        // Act
        final source = client(['- pages > 10']);

        // Assert
        final method = source.substring(source.indexOf('findBooks({'));
        expect(method, contains('Option<int>offset=constOption.none(),'));
        expect(
          method,
          contains('Option<BookId>cursorBefore=constOption.none(),'),
        );
        expect(method, contains('offset:offset,'));
        expect(method, contains('cursorBefore:cursorBefore,'));
      });

      test('reject a group with fewer than two filters', () {
        expect(
          () => client(['- or:', '    - pages > 10']),
          _fails('needs at least two filters'),
        );
      });

      test('reject a group that is not or or and', () {
        expect(
          () => client(['- not:', '    - pages > 10', '    - pages < 20']),
          _fails('or a group: `or:` or `and:`'),
        );
        expect(
          () => client(['- or: pages > 10']),
          _fails('or a group: `or:` or `and:`'),
        );
      });

      test('reject a filter by a related row inside a group', () {
        expect(
          () => client([
            '- or:',
            r'    - shelf.label == $label',
            '    - pages < 20',
          ]),
          _fails('does not accept inside `or`'),
        );
        expect(
          () => client([
            '- or:',
            '    - pages > 10',
            '    - and:',
            r'        - shelf.$id == $shelfId',
            '        - pages < 20',
          ]),
          _fails('does not accept inside `and`'),
        );
      });

      test('keep a filter by a related row next to a group', () {
        // Act
        final source = client([
          r'- shelf.label == $label',
          '- or:',
          '    - pages > 10',
          '    - isbn isNull',
        ]);

        // Assert
        expect(
          source,
          contains(
            squeezed('''
            where: [
              BookFields.shelf.where(RackFields.label.equal(label)),
              Filter.or<BookDocument>([
                BookFields.pages.greaterThan(10),
                BookFields.isbn.isNull(),
              ]),
            ],'''),
          ),
        );
      });

      test('check the columns inside a group like outside', () {
        expect(
          () => client(['- or:', '    - pagse > 10', '    - pages < 20']),
          _fails('has no column `pagse`'),
        );
      });

      test(r'a filter with `$?` is sent only when its parameter is given, '
          'inside a group and by a related row too', () {
        // Act
        final source = client([
          r'- genre == $?genre',
          '- or:',
          r'    - title contains $?query',
          r'    - isbn startsWith $?query',
          r'- shelf.label == $?label',
          '- pages > 10',
        ]);

        // Assert
        expect(
          source,
          contains(
            squeezed('''
            where: [
              if (genre case Some(value: final genre))
                BookFields.genre.equal(genre),
              Filter.or<BookDocument>([
                if (query case Some(value: final query))
                  BookFields.title.contains(query),
                if (query case Some(value: final query))
                  BookFields.isbn.startsWith(query),
              ]),
              if (label case Some(value: final label))
                BookFields.shelf.where(RackFields.label.equal(label)),
              BookFields.pages.greaterThan(10),
            ],'''),
          ),
        );
        expect(source, contains('Option<BookGenre>genre=constOption.none(),'));
        expect(source, contains('Option<String>query=constOption.none(),'));
      });

      test(r'a range of two `$?` is sent when both are given', () {
        // Act
        final source = client([r'- pages between $?from $?to']);

        // Assert
        expect(
          source,
          contains(
            squeezed('''
            if ((from, to) case (Some(value: final from), Some(value: final to),))
              BookFields.pages.between(from, to),'''),
          ),
        );
      });

      test('notIn excludes a list, given or written in the spec', () {
        // Act
        final source = client([
          r'- $id notIn $excludeIds',
          '- genre notIn [poetry]',
        ]);

        // Assert
        expect(source, contains('BookFields.id.isNotIn(excludeIds),'));
        expect(
          source,
          contains('BookFields.genre.isNotIn([BookGenre.poetry]),'),
        );
        expect(source, contains('requiredList<BookId>excludeIds,'));
      });

      test('text is compared like a number', () {
        // Act
        final source = client([
          r'- title between $from $to',
          "- isbn >= '978'",
        ]);

        // Assert
        expect(source, contains('BookFields.title.between(from,to),'));
        expect(source, contains("BookFields.isbn.greaterThanEqual('978'),"));
        expect(source, contains('requiredStringfrom,'));
      });

      test('`allRows` reads every row as one list, page by page, and fails on '
          'a row that does not decode', () {
        // Act
        final files = generateWith(
          [
            '    queries:',
            '      getEveryBook:',
            '        allRows: true',
            '        where:',
            r'          - genre == $?genre',
            '        orderBy:',
            '          - title',
          ].join('\n'),
        );
        final source = squeezed(files['lib/src/books_client.dart']!);

        // Assert
        expect(
          source,
          contains(
            squeezed('''
            TaskEither<GetBooksException, List<BookDocument>> getEveryBook({
              Option<BookGenre> genre = const Option.none(),
            }) => everyRow(
              (cursor) => _getBooks(
                where: [
                  if (genre case Some(value: final genre))
                    BookFields.genre.equal(genre),
                ],
                orderBy: [BookFields.title.asc],
                limit: 100,
                cursorAfter: cursor.map(BookId.new),
                countTotal: false,
              ).retried(
                _retry,
                _observer,
                const ClientCall(
                  client: 'BooksClient',
                  method: 'getEveryBook',
                  targetKind: CallTargetKind.table,
                  target: 'books',
                ),
                within: _timeout,
              ).timedOut(_timeout, GetBooksTimedOut.new),
              onMalformed: GetBooksMalformedRow.new,
            ).observed('''),
          ),
        );
        expect(
          files['lib/src/exceptions/get_books_exception.dart'],
          contains('class GetBooksMalformedRow extends GetBooksException'),
        );
      });

      test('`allRows` takes the size of its pages, and a shape of its own', () {
        // Act
        final source = squeezed(
          generateWith(
            [
              '    queries:',
              '      getEveryTitle:',
              '        allRows: {pageSize: 500}',
              '        model: BookTitle',
              '        columns: [title]',
            ].join('\n'),
          )['lib/src/books_client.dart']!,
        );

        // Assert
        expect(
          source,
          contains(
            'TaskEither<GetBooksException,List<BookTitleDocument>>'
            'getEveryTitle()=>everyRow(',
          ),
        );
        expect(source, contains('limit:constOption.of(500),'));
        expect(source, contains('total:false,'));
        expect(source, contains('.map(_toBookTitleDocument)'));
      });

      test('without `allRows` the list family has no MalformedRow', () {
        expect(
          generateWith(
            '    queries:\n      findBooks:\n        where:\n'
            '          - pages > 1',
          )['lib/src/exceptions/get_books_exception.dart'],
          isNot(contains('MalformedRow')),
        );
      });

      test('`limit` is what the method asks for unless told otherwise', () {
        // Act
        final source = squeezed(
          generateWith(
            '    queries:\n      getLongBooks:\n        limit: 10\n'
            '        orderBy:\n          - pages: desc',
          )['lib/src/books_client.dart']!,
        );

        // Assert
        final method = source.substring(source.indexOf('getLongBooks({'));
        expect(method, startsWith('getLongBooks({intlimit=10,'));
      });

      test('a sort is a column, ascending, or a column and its direction', () {
        // Act
        final source = client(
          [
            '- pages > 1',
          ],
          orderBy: ['- title', '- pages: desc', '- isbn: asc'],
        );

        // Assert
        expect(
          source,
          contains(
            'orderBy:[BookFields.title.asc,BookFields.pages.desc,'
            'BookFields.isbn.asc,],',
          ),
        );
        expect(
          client(['- pages > 1'], orderBy: ['- random']),
          contains('orderBy:[Sort.random()],'),
        );
      });

      test('reject a sort written the old way, a wrong direction, two '
          'columns in one item', () {
        expect(
          () => client(['- pages > 1'], orderBy: ['- title asc']),
          _fails('cannot read the sort `title asc`'),
        );
        expect(
          () => client(['- pages > 1'], orderBy: ['- title: down']),
          _fails('`down` is not a direction of a sort'),
        );
        expect(
          () =>
              client(['- pages > 1'], orderBy: ['- {title: asc, pages: desc}']),
          _fails('a sort is one column and its direction'),
        );
      });

      test(
        'reject `allRows` with `limit`, a wrong `allRows`, a wrong `limit`',
        () {
          String query(String body) => '    queries:\n      q:\n$body';
          expect(
            () =>
                generateWith(query('        allRows: true\n        limit: 5')),
            _fails('reads every row, so it has no `limit`'),
          );
          expect(
            () => generateWith(query('        allRows: yes please')),
            _fails('`allRows` is `true`, or `{pageSize: <rows>}`'),
          );
          expect(
            () => generateWith(query('        allRows: {pageSize: 0}')),
            _fails('`pageSize` is a whole number above zero'),
          );
          expect(
            () => generateWith(query('        limit: many')),
            _fails('`limit` is a whole number above zero'),
          );
        },
      );

      test('the list operation reads every page as a stream', () {
        // Act
        final source = squeezed(
          generateWith(
            '    operations: [list]',
          )['lib/src/books_client.dart']!,
        );

        // Assert
        expect(
          source,
          contains(
            squeezed('''
            Stream<Either<GetBooksException, PartialList<BookDocument>>>
            getAllBooks({
              List<Filter<BookDocument>> where = const [],
              List<Sort<BookDocument>> orderBy = const [],
              int pageSize = defaultPageSize,
              Option<int> maxPages = const Option.none(),
            }) => pages(
              (cursor) => _getBooks(
                where: where,
                orderBy: orderBy,
                limit: pageSize,
                cursorAfter: cursor.map(BookId.new),
                countTotal: false,
              ).retried(
                _retry,
                _observer,
                const ClientCall(
                  client: 'BooksClient',
                  method: 'getAllBooks',
                  targetKind: CallTargetKind.table,
                  target: 'books',
                ),
                within: _timeout,
              ).timedOut(_timeout, GetBooksTimedOut.new),
              maxPages: maxPages,
            ).observed('''),
          ),
        );
      });

      test('get a read by many values, and a column by its key', () {
        final files = generateWith('');

        expect(
          squeezed(files['lib/src/books_client.dart']!),
          allOf(
            contains(
              squeezed('''
              TaskEither<GetBooksException, PartialList<BookDocument>>
              getBooksByValues<V>(
                Iterable<V> values, {
                required Filter<BookDocument> Function(List<V> values) filter,
                List<Filter<BookDocument>> where = const [],
                int pageSize = defaultPageSize,
              }) => rowsByValues('''),
            ),
            // Each request is limited in time and repeated, not the whole.
            contains(squeezed('idOf: (row) => row.id, ).observed(')),
          ),
        );
        expect(
          squeezed(files['lib/src/models/book_fields.dart']!),
          allOf(
            contains(squeezed('static Option<C> byKey<C extends Object>(')),
            contains(squeezed("'title': title,")),
            contains(squeezed(r"r'$id': id,")),
          ),
        );
      });

      test('leave the read by values to a query of that name', () {
        final client = generateWith(
          '    queries:\n'
          '      getBooksByValues: {orderBy: [title]}',
        )['lib/src/books_client.dart']!;

        expect(client, isNot(contains('rowsByValues')));
        expect(client, contains('getBooksByValues({'));
      });

      test(r'reject a filter that mixes `$` and `$?`', () {
        expect(
          () => client([r'- pages between $from $?to']),
          _fails('takes both a required and an optional parameter'),
        );
      });

      test(r'reject a parameter written both as `$` and as `$?`', () {
        expect(
          () => client([r'- pages > $min', r'- pages < $?min']),
          _fails(r'is written both as `$min` and as `$?min`'),
        );
      });

      test('reject a parameter that is not lowerCamelCase', () {
        expect(
          () => client([r'- pages > $?Min']),
          _fails('is not a parameter'),
        );
      });
    });

    test('filters keep every column of the table', () {
      // Act
      final files = generateWith('$readOnly    columns: [title]');

      // Assert
      final columns = files['lib/src/models/book_fields.dart']!;
      expect(columns, contains('static const pages ='));
      expect(columns, contains('static const genre ='));
      expect(columns, contains('static const shelf ='));
    });

    test('a chosen relationship is asked for by name', () {
      // Act
      final files = generateWith('$readOnly    columns: [title, shelf]');

      // Assert
      expect(
        files['lib/src/books_client.dart'],
        contains(r"_select = ['title', r'shelf.$id'];"),
      );
      expect(
        files['lib/src/models/book_document.dart'],
        contains('final Option<RackId> shelf;'),
      );
    });

    test('the update payload sets only the chosen columns', () {
      // Act
      final files = generateWith(
        '    operations: [get, update]\n    columns: [title, genre]',
      );

      // Assert
      final payload = files['lib/src/models/book_update_payload.dart']!;
      expect(payload, contains('final Option<String> title;'));
      expect(payload, contains('genre;'));
      expect(payload, isNot(contains('pages')));
      expect(payload, isNot(contains('isbn')));
    });

    test('creating needs every required column to be chosen', () {
      expect(
        () => generateWith('    columns: [title]'),
        _fails('cannot be created without the required columns pages'),
      );
    });

    test('creating works once the required columns are chosen', () {
      // Act
      final files = generateWith('    columns: [title, pages]');

      // Assert
      final payload = files['lib/src/models/book_create_payload.dart']!;
      expect(payload, contains('required this.title'));
      expect(payload, contains('required this.pages'));
      expect(payload, isNot(contains('isbn')));
    });

    test('a column that the table does not have is rejected', () {
      expect(
        () => generateWith('$readOnly    columns: [titel]'),
        _fails('has no columns titel'),
      );
    });

    test('a configured relationship must be chosen too', () {
      expect(
        () => generateWith(
          '$readOnly    columns: [title]\n    relations:\n      shelf: all',
        ),
        _fails('is not listed under `columns`'),
      );
    });
  });

  group('a named query with a shape of its own', () {
    const snapshot = r'''
{"appwrite": "2.8", "databaseId": "main", "tables": [
  {"$id": "writers", "columns": [
    {"key": "name", "type": "text", "required": true},
    {"key": "email", "type": "string", "format": "email"}
  ]},
  {"$id": "books", "columns": [
    {"key": "title", "type": "text", "required": true},
    {"key": "body", "type": "longtext"},
    {"key": "pages", "type": "integer", "required": true},
    {"key": "writer", "type": "relationship", "relatedTable": "writers",
     "relationType": "manyToOne", "side": "parent"}
  ]}
]}''';
    const preview =
        '        model: BookPreview\n'
        '        columns: [title, writer]\n'
        '        relations:\n'
        '          writer: [name]\n';

    Map<String, String> generateWith(String queries, {String table = ''}) =>
        generate(
          Spec.fromYaml(
            _spec(
              '  books:\n$table    queries:\n$queries'
              '  writers: {client: false}',
            ),
          ),
          Snapshot.fromJson(snapshot),
        );

    test('gets a model named with the Document suffix', () {
      // Act
      final files = generateWith('      getPreviews:\n$preview');

      // Assert
      final model = files['lib/src/models/book_preview_document.dart']!;
      expect(model, contains('class BookPreviewDocument'));
      expect(model, contains('final BookId id;'));
      expect(model, contains('final String title;'));
      expect(model, isNot(contains('body')));
      expect(model, isNot(contains('pages')));
      expect(
        model,
        contains('final Option<BookPreviewWriterDocument> writer;'),
      );
      expect(
        files['lib/src/models/book_preview_writer_document.dart'],
        contains('class BookPreviewWriterDocument'),
      );
    });

    test('asks the server for its own columns and returns its model', () {
      // Act
      final client = generateWith(
        '      getPreviews:\n$preview',
      )['lib/src/books_client.dart']!;

      // Assert
      expect(
        client,
        contains("_bookPreviewSelect = ['title', 'writer.name'];"),
      );
      expect(client, contains('PartialList<BookPreviewDocument>>'));
      expect(client, contains('.map(_toBookPreviewDocument)'));
      expect(client, contains("_select = ['*'];"));
    });

    test('leaves the row model and the other methods as they were', () {
      // Act
      final files = generateWith(
        '      getPreviews:\n$preview'
        '      getLong:\n'
        '        where:\n'
        '          - pages > 500\n',
      );

      // Assert
      final client = files['lib/src/books_client.dart']!;
      expect(
        files['lib/src/models/book_document.dart'],
        contains('final Option<String> body;'),
      );
      expect(client, contains('getLong({'));
      expect(_squashed(client), contains('=>_getBooks(where:[BookFields'));
    });

    test('shares one model between queries that declare it the same', () {
      // Act
      final files = generateWith(
        '      getPreviews:\n$preview'
        '      getLongPreviews:\n$preview'
        '        where:\n'
        '          - pages > 500\n',
      );

      // Assert
      final client = files['lib/src/books_client.dart']!;
      expect(
        files.keys.where((path) => path.contains('book_preview_document')),
        hasLength(1),
      );
      expect('_bookPreviewSelect ='.allMatches(client), hasLength(1));
      expect('_toBookPreviewDocument(Row'.allMatches(client), hasLength(1));
      expect(client, contains('getPreviews({'));
      expect(client, contains('getLongPreviews({'));
    });

    test('rejects one model name declared with two shapes', () {
      expect(
        () => generateWith(
          '      getPreviews:\n$preview'
          '      getOther:\n'
          '        model: BookPreview\n'
          '        columns: [title]\n',
        ),
        _fails('must declare it the same way'),
      );
    });

    test('rejects a model named like the row model of a table', () {
      expect(
        () => generateWith(
          '      getOther:\n        model: Book\n        columns: [title]\n',
        ),
        _fails('is the row model of a table'),
      );
    });

    test('rejects columns without a model name', () {
      expect(
        () => generateWith('      getOther:\n        columns: [title]\n'),
        _fails('needs a `model`'),
      );
    });

    test('rejects a model name without a shape', () {
      expect(
        () => generateWith('      getOther:\n        model: BookPreview\n'),
        _fails('has a `model` but no `columns`'),
      );
    });

    group('by id', () {
      const card =
          '      getCard:\n'
          r'        by: $id'
          '\n'
          '        model: BookCard\n'
          '        columns: [title, body]\n';

      test('reads one row and fails the way get does', () {
        // Act
        final client = generateWith(card)['lib/src/books_client.dart']!;

        // Assert
        expect(
          client,
          contains('TaskEither<GetBookException, BookCardDocument> getCard({'),
        );
        expect(client, contains('required BookId bookId,'));
        expect(client, contains("_bookCardSelect = ['title', 'body'];"));
        expect(client, contains('mapLeft(GetBookMalformedRow.new)'));
      });

      test('brings the failures of get without the get operation', () {
        // Act
        final files = generateWith(card, table: '    operations: []\n');

        // Assert
        expect(
          files.keys,
          contains('lib/src/exceptions/get_book_exception.dart'),
        );
        expect(
          files.keys,
          isNot(contains('lib/src/exceptions/get_books_exception.dart')),
        );
        expect(
          files['lib/src/books_client.dart'],
          isNot(contains(' getBook(')),
        );
      });

      test('shares a model with a list query that declares it the same', () {
        // Act
        final files = generateWith(
          '$card'
          '      getCards:\n'
          '        model: BookCard\n'
          '        columns: [title, body]\n',
        );

        // Assert
        final client = files['lib/src/books_client.dart']!;
        expect('_toBookCardDocument(Row'.allMatches(client), hasLength(1));
        expect(client, contains('PartialList<BookCardDocument>>'));
        expect(client, contains('BookCardDocument> getCard({'));
      });

      test('cannot have filters', () {
        expect(
          () => generateWith('$card        where:\n          - pages > 1\n'),
          _fails('cannot have `where` or `orderBy`'),
        );
      });

      test('needs a model of its own', () {
        expect(
          () => generateWith('      getCard:\n        by: \$id\n'),
          _fails('would repeat the `get` operation'),
        );
      });

      test('knows no other key than id and those of a unique index', () {
        expect(
          () => generateWith(card.replaceFirst(r'by: $id', 'by: title')),
          _fails('no unique index of `books` is on exactly `title`'),
        );
      });
    });

    test('works when the client offers no operations of its own', () {
      // Act
      final client = generateWith(
        '      getPreviews:\n$preview',
        table: '    operations: []\n',
      )['lib/src/books_client.dart']!;

      // Assert
      expect(client, contains('getPreviews({'));
      expect(client, isNot(contains('getBooks(')));
      expect(client, isNot(contains('_toBookDocument')));
    });
  });

  group('storage buckets', () {
    String snapshot({
      int maximumFileSize = 1000,
      String extensions = '["jpg", "PNG"]',
      bool transformations = true,
    }) =>
        '''
{"appwrite": "2.8", "databaseId": "main",
 "tables": [
  {"\$id": "posts", "columns": [
    {"key": "title", "type": "text", "required": true},
    {"key": "coverId", "type": "varchar", "size": 36},
    {"key": "pages", "type": "integer"}
  ]}
 ],
 "buckets": [
  {"\$id": "covers", "maximumFileSize": $maximumFileSize,
   "allowedFileExtensions": $extensions, "fileSecurity": true,
   "transformations": $transformations}
 ]}''';

    Map<String, String> generateWith(String body, {String? schema}) => generate(
      Spec.fromYaml('''
appwrite: "2.8"
package:
  name: blog_client
  directory: blog_client
$body
'''),
      Snapshot.fromJson(schema ?? snapshot()),
    );

    const allOperations =
        '    operations: [upload, get, list, update, delete, download, view, '
        'preview]';

    test('get an id type, a file type with fields and a client', () {
      // Act
      final files = generateWith('buckets:\n  covers:\n$allOperations');
      final client = files['lib/src/covers_client.dart']!;
      final file = files['lib/src/models/cover_file.dart']!;

      // Assert
      expect(
        files['lib/src/models/cover_id.dart'],
        contains('extension type const CoverId(String value)'),
      );
      expect(file, contains('typedef CoverFile = StoredFile<CoverId>;'));
      expect(
        file,
        contains(
          "static const size = NumColumn<CoverFile, int>('sizeOriginal')",
        ),
      );
      expect(client, contains('class CoversClient {'));
      expect(client, contains("static const bucketId = 'covers';"));
      expect(client, contains('static const maximumFileSize = 1000;'));
      expect(
        client,
        contains("static const allowedExtensions = <String>['jpg', 'png'];"),
      );
      for (final method in [
        'uploadCover({',
        'getCover({',
        'getCovers({',
        'updateCover({',
        'deleteCover({',
        'downloadCover({',
        'viewCover({',
        'previewCover({',
        'Uri viewUrl({',
        'Uri downloadUrl({',
        'Uri previewUrl({',
      ]) {
        expect(client, contains(method));
      }
      // The core puts the limit: its failure says which upload can go on.
      expect(client, contains('timeout: _transferTimeout,'));
      expect(client, isNot(contains('UploadFileTimedOut')));
      expect(
        files['lib/blog_client.dart'],
        contains("export 'src/covers_client.dart';"),
      );
      expect(
        files['lib/src/models/models.dart'],
        allOf(contains('cover_id.dart'), contains('cover_file.dart')),
      );
    });

    test('offer upload, get, list, delete and download by default, and the '
        'links always', () {
      // Act
      final client = generateWith(
        'buckets:\n  covers: {}',
      )['lib/src/covers_client.dart']!;

      // Assert
      expect(client, contains('uploadCover({'));
      expect(client, contains('downloadCover({'));
      expect(client, isNot(contains('updateCover({')));
      expect(client, isNot(contains('previewCover({')));
      expect(client, contains('Uri viewUrl({'));
      expect(client, contains('Uri previewUrl({'));
    });

    test('watch adds streams of file events and makes the client take a '
        'Realtime', () {
      // Act
      final watching = generateWith(
        'buckets:\n  covers:\n    operations: [get, watch]',
      )['lib/src/covers_client.dart']!;
      final plain = generateWith(
        'buckets:\n  covers: {}',
      )['lib/src/covers_client.dart']!;

      // Assert
      expect(watching, contains('required this._realtime'));
      expect(watching, contains('final Realtime _realtime;'));
      expect(
        watching,
        contains('Stream<FileEventResult<CoverId>> watchCovers({'),
      );
      expect(
        watching,
        contains('List<EventFilter<CoverFile>> where = const [],'),
      );
      expect(
        watching,
        contains('Stream<FileEventResult<CoverId>> watchCover({'),
      );
      expect(plain, isNot(contains('Realtime')));
      expect(plain, isNot(contains('watchCovers')));
    });

    test('take their names from model and plural', () {
      // Act
      final files = generateWith(
        'buckets:\n  covers:\n    model: PostCover\n    plural: PostCovers',
      );

      // Assert
      expect(
        files['lib/src/post_covers_client.dart'],
        contains('uploadPostCover({'),
      );
      expect(files.keys, contains('lib/src/models/post_cover_id.dart'));
    });

    test('take a folder as text when the spec lists none', () {
      // Act
      final files = generateWith('buckets:\n  covers: {}');

      // Assert
      expect(
        files['lib/src/models/cover_file.dart'],
        contains("folder = FolderColumn<CoverFile, String>('folder')"),
      );
      expect(
        files['lib/src/covers_client.dart'],
        contains('Option<String> folder = const Option.none(),'),
      );
      expect(files.keys, isNot(contains('lib/src/models/cover_folder.dart')));
    });

    test('get a type with a constant for each folder the spec lists', () {
      // Act
      final files = generateWith(
        'buckets:\n  covers:\n'
        '    folders: [drafts, drafts/old/, 2026, root, length]',
      );
      final folder = files['lib/src/models/cover_folder.dart']!;

      // Assert
      expect(
        folder,
        contains('extension type const CoverFolder._(String _path)'),
      );
      for (final constant in [
        "root = CoverFolder._('')",
        "drafts = CoverFolder._('drafts/')",
        "draftsOld = CoverFolder._('drafts/old/')",
        "value2026 = CoverFolder._('2026/')",
        // Names the type has already.
        "rootValue = CoverFolder._('root/')",
        "lengthValue = CoverFolder._('length/')",
      ]) {
        expect(folder, contains('static const $constant;'));
      }
      expect(
        files['lib/src/models/cover_file.dart'],
        contains("folder = FolderColumn<CoverFile, CoverFolder>('folder')"),
      );
      expect(
        files['lib/src/covers_client.dart'],
        contains('Option<CoverFolder> folder = const Option.none(),'),
      );
      expect(
        files['lib/src/models/models.dart'],
        contains('cover_folder.dart'),
      );
    });

    test('refuse a folder the server would refuse, a repeated one and an '
        'empty list', () {
      for (final (folders, problem) in [
        ('[/drafts]', 'is not a folder'),
        ('[drafts//old]', 'is not a folder'),
        ('[../drafts]', 'is not a folder'),
        ('[""]', 'is not a folder'),
        ('[drafts, drafts/]', 'twice'),
        ('[]', 'is empty'),
      ]) {
        expect(
          () => generateWith('buckets:\n  covers:\n    folders: $folders'),
          throwsA(
            isA<GenerationException>().having(
              (e) => e.message,
              'message',
              contains(problem),
            ),
          ),
          reason: folders,
        );
      }
    });

    test('have no preview when the bucket does not transform images', () {
      // Arrange
      final schema = snapshot(transformations: false);

      // Act
      final client = generateWith(
        'buckets:\n  covers: {}',
        schema: schema,
      )['lib/src/covers_client.dart']!;

      // Assert
      expect(client, isNot(contains('previewUrl')));
      expect(
        () =>
            generateWith('buckets:\n  covers:\n$allOperations', schema: schema),
        _fails('image transformations are disabled'),
      );
    });

    test('leave the limits out when the bucket has none', () {
      // Act
      final client = generateWith(
        'buckets:\n  covers: {}',
        schema: snapshot(maximumFileSize: 0, extensions: '[]'),
      )['lib/src/covers_client.dart']!;

      // Assert
      expect(client, isNot(contains('maximumFileSize: const Option.of(')));
      expect(client, isNot(contains('allowedExtensions: allowedExtensions')));
      expect(client, contains('static const allowedExtensions = <String>[];'));
    });

    test('set the permissions of an upload from a policy', () {
      // Act
      final client = generateWith(
        'buckets:\n  covers:\n    permissions: private',
      )['lib/src/covers_client.dart']!;

      // Assert
      expect(client, contains('required String ownerId,'));
      expect(
        client,
        contains('permissions: Option.of(RowPermissions.private('),
      );
      expect(
        client,
        isNot(
          contains('Option<List<String>> permissions = const Option.none()'),
        ),
      );
    });

    test('reject what the spec gets wrong', () {
      expect(
        () => generateWith('buckets:\n  covers:\n    operations: [zip]'),
        _fails('unknown operations zip'),
      );
      expect(
        () => generateWith('buckets:\n  covers:\n    colour: red'),
        _fails('unknown key `colour`'),
      );
      expect(
        () => generateWith('buckets:\n  avatars: {}'),
        _fails('Bucket `avatars` is in the spec but not in the schema'),
      );
      expect(
        () => generateWith(
          'buckets:\n  covers:\n    operations: [get]\n'
          '    permissions: private',
        ),
        _fails('the client does not upload'),
      );
      expect(
        () => generateWith(''),
        _fails('needs a `tables` mapping, a `buckets` mapping'),
      );
    });

    group('a column that holds file ids', () {
      String withFiles(String files) =>
          'buckets:\n  covers: {}\ntables:\n  posts:\n    files:\n$files';

      test('gets the id type of the bucket everywhere', () {
        // Act
        final files = generateWith(withFiles('      coverId: covers'));

        // Assert
        for (final file in [
          'post_document',
          'post_create_payload',
        ]) {
          final source = files['lib/src/models/$file.dart']!;
          expect(source, contains('final Option<CoverId> coverId;'));
          expect(source, contains("models/cover_id.dart';"));
        }
        expect(
          files['lib/src/models/post_update_payload.dart'],
          contains('final Option<Option<CoverId>> coverId;'),
        );
        expect(
          files['lib/src/models/post_fields.dart'],
          contains(
            "static const coverId = Column<PostDocument, CoverId>('coverId');",
          ),
        );
      });

      test('is compared with a typed id in a named query', () {
        // Act
        final client = generateWith(
          '${withFiles('      coverId: covers')}\n'
          '    queries:\n'
          '      getPostsByCover:\n'
          '        where:\n'
          r'          - coverId == $coverId'
          '\n'
          "          - coverId != 'none'\n",
        )['lib/src/posts_client.dart']!;

        // Assert
        expect(client, contains('required CoverId coverId,'));
        expect(client, contains('PostFields.coverId.equal(coverId)'));
        expect(
          client,
          contains("PostFields.coverId.notEqual(const CoverId('none'))"),
        );
      });

      test('must be a text column of the table and name a bucket of the '
          'package', () {
        expect(
          () => generateWith(withFiles('      cover: covers')),
          _fails('the table has no column `cover`'),
        );
        expect(
          () => generateWith(withFiles('      pages: covers')),
          _fails('it is not a text column'),
        );
        expect(
          () => generateWith(withFiles('      coverId: avatars')),
          _fails('points at bucket `avatars`'),
        );
      });
    });
  });

  group('auth', () {
    Map<String, String> generateWith(String auth) => generate(
      Spec.fromYaml('''
appwrite: "2.8"
package:
  name: auth_client
  directory: auth_client
auth:
$auth
'''),
      Snapshot.fromJson(
        '{"appwrite": "2.8", "databaseId": "main", "tables": []}',
      ),
    );

    const full = '''
  methods: [emailPassword]
  labels: [admin, early-access]
  prefs:
    theme: { type: enum, values: [light, dark], default: light }
    locale: string
    fontScale: { type: double, default: 1 }
    onboarded: { type: bool, default: false }''';

    test('gets a package of its own with a client, an id and typed names', () {
      // Act
      final files = generateWith(full);
      final client = files['lib/src/auth_client.dart']!;
      final user = files['lib/src/models/auth_user.dart']!;

      // Assert
      expect(
        files['lib/src/models/auth_user_id.dart'],
        contains('extension type const AuthUserId(String value)'),
      );
      expect(
        user,
        contains(
          'typedef AuthUser = AuthAccount<AuthUserId, AuthPrefs, AuthLabel>;',
        ),
      );
      expect(user, contains('typedef AuthUserState = AuthState<AuthUser>;'));
      expect(client, contains('class AuthClient {'));
      expect(
        client,
        contains('Option<AuthStore> store = const Option.none(),'),
      );
      expect(client, contains('ValueStream<AuthUserState> get state'));
      for (final method in [
        'restore()',
        'signUp({',
        'signInWithEmailPassword({',
        'signOut()',
        'signOutEverywhere()',
        'signOutOtherSessions()',
        'endSession({',
        'getSessions()',
        'getSession({',
        'refreshSession({',
        'deactivateAccount()',
        'getPhoto({',
        'photoUrl({',
        'updateName({',
        'updateEmail({',
        'updatePassword({',
        'updatePrefs(',
        'close()',
      ]) {
        expect(client, contains(method));
      }
      expect(
        files['lib/auth_client.dart'],
        contains("export 'src/auth_client.dart';"),
      );
      expect(files.keys, isNot(contains(contains('exceptions'))));
    });

    test('features add the methods of verification and recovery', () {
      // Act
      final plain = generateWith('  methods: [emailPassword]');
      final withFeatures = generateWith(
        '  methods: [emailPassword]\n'
        '  features: [emailVerification, phoneVerification, '
        'passwordRecovery, mfa, identities, jwt, passkeys, push, '
        'watch]',
      )['lib/src/auth_client.dart']!;

      // Assert
      for (final method in [
        'sendEmailVerificationCode({',
        'confirmEmailVerificationCode(',
        'sendEmailVerificationLink({',
        'confirmEmailVerification(',
        'updatePhone({',
        'sendPhoneVerificationCode()',
        'confirmPhoneVerificationCode(',
        'getMfaFactors()',
        'startMfaChallenge({',
        'confirmMfaChallenge(',
        'enableMfa()',
        'disableMfa()',
        'addMfaAuthenticator()',
        'confirmMfaAuthenticator({',
        'removeMfaAuthenticator()',
        'createMfaRecoveryCodes()',
        'getMfaRecoveryCodes()',
        'regenerateMfaRecoveryCodes()',
        'getIdentities()',
        'removeIdentity({',
        'createJwt({',
        'getPasskeys()',
        'addPasskey({',
        'renamePasskey({',
        'removePasskey({',
        'registerPushTarget({',
        'updatePushTarget({',
        'removePushTarget({',
        'watchAccount()',
        'required Realtime realtime',
        'sendRecoveryCode({',
        'confirmRecoveryCode(',
        'sendRecoveryLink({',
        'confirmRecovery(',
      ]) {
        expect(withFeatures, contains(method));
        expect(plain['lib/src/auth_client.dart'], isNot(contains(method)));
      }
      expect(
        () => generateWith(
          '  methods: [emailPassword]\n  features: [telepathy]',
        ),
        _fails('unknown features telepathy'),
      );
    });

    test('every way to sign in adds its own methods and nothing else', () {
      // Act
      String client(String methods) => generateWith(
        '  methods: [$methods]',
      )['lib/src/auth_client.dart']!;
      final byCode = client('emailOtp');
      final byLink = client('magicUrl');
      final byPhone = client('phoneOtp');
      final anonymous = client('anonymous');
      final byPasskey = client('passkey');
      final all = client('emailPassword, emailOtp, magicUrl, anonymous');

      // Assert
      expect(byPasskey, contains('signInWithPasskey({'));
      expect(all, isNot(contains('signInWithPasskey')));
      expect(byPhone, contains('sendPhoneSignInCode({'));
      expect(byPhone, contains('signInWithPhoneCode('));
      expect(
        byPhone,
        contains('PhoneSignInChallenge<AuthUserId> challenge, {'),
      );
      expect(byPhone, isNot(contains('sendSignInCode({')));
      expect(byCode, isNot(contains('sendPhoneSignInCode')));
      expect(byCode, contains('sendSignInCode({'));
      expect(byCode, contains('signInWithEmailCode('));
      expect(byCode, isNot(contains('signInWithEmailPassword')));
      expect(byCode, isNot(contains('signUp({')));
      expect(byCode, isNot(contains('updatePassword')));
      expect(byLink, contains('sendMagicLink({'));
      expect(byLink, contains('signInWithMagicLink('));
      expect(byLink, isNot(contains('sendSignInCode')));
      expect(anonymous, contains('signInAnonymously()'));
      expect(anonymous, contains('needs `emailPassword` among the methods'));
      for (final method in [
        'signInWithEmailPassword({',
        'sendSignInCode({',
        'sendMagicLink({',
        'signInAnonymously()',
      ]) {
        expect(all, contains(method));
      }
      expect(all, contains('with [updateEmail]'));
    });

    test('oauthBrowser lists its providers and adds one method for all of '
        'them', () {
      // Act
      final files = generateWith(
        '  methods:\n'
        '    - emailPassword\n'
        '    - oauthBrowser: [google, apple, yandex]',
      );
      final providers = files['lib/src/models/auth_oauth_provider.dart']!;
      final client = files['lib/src/auth_client.dart']!;

      // Assert
      expect(providers, contains('google(OAuthProvider.google)'));
      expect(providers, contains('apple(OAuthProvider.apple)'));
      expect(providers, contains('yandex(OAuthProvider.yandex)'));
      expect(providers, isNot(contains('github')));
      expect(client, contains('signInWithOAuth({'));
      expect(client, contains('required AuthOAuthProvider provider,'));
      expect(client, contains('signInWithEmailPassword({'));
      expect(
        generateWith('  methods: [emailPassword]').keys,
        isNot(contains('lib/src/models/auth_oauth_provider.dart')),
      );
    });

    test('oauthBrowser rejects a missing, unknown or repeated provider', () {
      expect(
        () => generateWith('  methods: [oauthBrowser]'),
        _fails('`oauthBrowser` needs the list of the providers'),
      );
      expect(
        () => generateWith('  methods:\n    - oauthBrowser: [gogle]'),
        _fails('unknown providers gogle'),
      );
      expect(
        () => generateWith('  methods:\n    - oauthBrowser: [google, google]'),
        _fails('a provider is listed twice'),
      );
    });

    test('oauthNative providers and a custom token add their own methods', () {
      // Act
      String client(String methods) => generateWith(
        '  methods:\n$methods',
      )['lib/src/auth_client.dart']!;
      final both = client(
        '    - oauthNative: [google, apple]\n    - customToken',
      );
      final google = client('    - oauthNative: [google]');

      // Assert
      expect(both, contains('signInWithGoogle({'));
      expect(both, contains('signInWithApple({'));
      expect(both, contains('required String nonce,'));
      expect(both, contains('signInWithCustomToken({'));
      expect(google, contains('signInWithGoogle({'));
      expect(google, isNot(contains('signInWithApple')));
      expect(google, isNot(contains('signInWithCustomToken')));
      expect(
        () => client('    - oauthNative: [vk]'),
        _fails('takes the tokens of google and apple by itself'),
      );
      expect(
        () => client('    - oauthNative'),
        _fails('the list of the providers is missing'),
      );
    });

    test('the comments of the browser and the native sign-in point at each '
        'other', () {
      // Act
      String client(String methods) => generateWith(
        '  methods:\n$methods',
      )['lib/src/auth_client.dart']!;
      final both = client(
        '    - oauthBrowser: [google]\n    - oauthNative: [google, apple]',
      );
      final browser = client('    - oauthBrowser: [google]');
      final native = client('    - oauthNative: [apple]');

      // Assert
      expect(
        both,
        contains('  /// - [signInWithGoogle]\n  /// - [signInWithApple]'),
      );
      expect(both, contains('/// use [signInWithOAuth].'));
      expect(browser, contains('list them under `oauthNative` in the spec.'));
      expect(
        native,
        contains('list the provider under `oauthBrowser` in the spec.'),
      );
    });

    test('a provider of oauthNative with settings signs in through the '
        'deployed function', () {
      // Act
      String client(String methods) => generateWith(
        '  methods:\n$methods',
      )['lib/src/auth_client.dart']!;
      final yandex = client(
        '    - oauthNative: [google, {yandex: {clientId: ours}}]',
      );

      // Assert
      expect(yandex, contains('signInWithGoogle({'));
      expect(yandex, contains('signInWithYandex({'));
      expect(yandex, contains("functionId: 'appwrite-typed-auth',"));
      expect(yandex, contains("provider: 'yandex',"));
      expect(
        () => client('    - oauthNative: [yandex]'),
        _fails('`yandex` needs `clientId`'),
      );
      expect(
        () => client('    - oauthNative: [{yandex: {clientId: a, x: b}}]'),
        _fails('`yandex` needs `clientId`'),
      );
      expect(
        () => client('    - oauthNative: [{google: {clientId: a}}]'),
        _fails('`google` takes no settings'),
      );
      expect(
        () => client('    - oauthNative: [{vk: {clientId: a}}]'),
        _fails('unknown providers vk'),
      );
    });

    test('every call of the client can be observed', () {
      // Act
      final client = generateWith(full)['lib/src/auth_client.dart']!;
      final squashed = _squashed(client);

      // Assert
      expect(client, contains('this._observer = const Option.none(),'));
      expect(client, contains('final Option<ClientObserver> _observer;'));
      expect(
        squashed,
        contains(
          ".observed(_observer,constClientCall(client:'AuthClient',"
          "method:'restore',targetKind:CallTargetKind.account,"
          "target:'account',),)",
        ),
      );
      expect(
        squashed,
        contains('.timedOut(_timeout,GetAuthUserTimedOut.new).observed('),
      );
      expect(
        client,
        contains('this._timeout = const Some(defaultCallTimeout),'),
      );
      // Every public method that returns a task or a stream is wrapped.
      final declared = RegExp(
        r'^  (?:TaskEither|Stream)<[\s\S]*?\n?\s*(\w+)\(',
        multiLine: true,
      ).allMatches(client).map((match) => match.group(1)).toSet();
      final observed = RegExp(
        r"method: '(\w+)'",
      ).allMatches(client).map((match) => match.group(1)).toSet();
      expect(declared, isNotEmpty);
      expect(observed, declared);
    });

    test('every failure type of a table has a NoConnection variant, '
        'matched before anything else', () {
      // Act
      final files = generate(
        Spec.fromYaml(
          File('../../examples/orders/appwrite_typed.yaml').readAsStringSync(),
        ),
        Snapshot.fromJson(
          File('../../examples/orders/schema.snapshot.json').readAsStringSync(),
        ),
      );
      final exceptions = {
        for (final MapEntry(key: path, value: source) in files.entries)
          if (path.endsWith('_exception.dart')) path: source,
      };

      // Assert
      expect(exceptions, isNotEmpty);
      for (final MapEntry(key: path, value: source) in exceptions.entries) {
        expect(
          _squashed(source),
          contains('switch(error){_whenisNoConnection(error)=>const'),
          reason: path,
        );
        expect(source, contains('NoConnection extends'), reason: path);
        expect(source, contains('TimedOut extends'), reason: path);
      }
    });

    test('the variants that mean the same in every operation implement the '
        'interfaces of the core, the others none', () {
      // Arrange
      final variant = RegExp(
        r'class(\w+?)extends\w+?Exceptionwith\w+?Mappable'
        r'(?:implements(\w+?))?\{',
      );
      const shared = {
        'NoConnection': 'NoConnectionFailure',
        'TimedOut': 'TimedOutFailure',
        'RateLimited': 'RateLimitedFailure',
        'ServerError': 'ServerErrorFailure',
        'Forbidden': 'ForbiddenFailure',
        'MalformedRow': 'MalformedFailure',
        'Unexpected': 'UnexpectedFailure',
      };
      const ofSome = {
        'NotFound': 'NotFoundFailure',
        'AlreadyExists': 'AlreadyExistsFailure',
        'UniqueViolation': 'AlreadyExistsFailure',
      };

      // Act
      final files = generate(
        Spec.fromYaml(
          File('../../examples/orders/appwrite_typed.yaml').readAsStringSync(),
        ),
        Snapshot.fromJson(
          File('../../examples/orders/schema.snapshot.json').readAsStringSync(),
        ),
      );

      // Assert
      for (final MapEntry(key: path, value: source) in files.entries) {
        if (!path.endsWith('_exception.dart')) continue;
        final variants = {
          for (final match in variant.allMatches(_squashed(source)))
            match[1]!: match[2],
        };
        expect(
          variants,
          hasLength('Mappable'.allMatches(source).length ~/ 2 - 1),
          reason: '$path: a variant this test does not read',
        );
        expect(source, contains('implements ClientFailure {'));
        expect(
          source,
          contains(
            RegExp('/(get_(?!or_create)|aggregate)').hasMatch(path)
                ? 'mayHaveBeenApplied => false;'
                : 'mayHaveBeenApplied => kind.canFollowAppliedWrite;',
          ),
          reason: path,
        );
        for (final ending in shared.keys.where((it) => it != 'MalformedRow')) {
          expect(
            variants.keys,
            contains(endsWith(ending)),
            reason: '$path has no $ending',
          );
        }
        for (final MapEntry(key: name, value: interface) in variants.entries) {
          expect(
            interface,
            {...shared, ...ofSome}.entries
                .where((it) => name.endsWith(it.key))
                .map((it) => it.value)
                .firstOrNull,
            reason: name,
          );
        }
      }
    });

    test('an answer of 500 and above is matched after every type the '
        'operation knows, and before the catch-all', () {
      // Act
      final source = _squashed(
        generate(
          Spec.fromYaml(
            File(
              '../../examples/orders/appwrite_typed.yaml',
            ).readAsStringSync(),
          ),
          Snapshot.fromJson(
            File(
              '../../examples/orders/schema.snapshot.json',
            ).readAsStringSync(),
          ),
        )['lib/src/exceptions/create_order_exception.dart']!,
      );

      // Assert
      expect(
        source,
        contains(
          'AppwriteException(code:429)=>constCreateOrderRateLimited(),'
          'AppwriteException(serverErrorCode:finalcode?)=>'
          'CreateOrderServerError(code),'
          '_=>CreateOrderUnexpected(error,stackTrace),',
        ),
      );
      expect(
        source,
        contains(
          'constCreateOrderServerError(this.statusCode);'
          '@overridefinalintstatusCode;',
        ),
      );
    });

    test('signing in through the browser gets no time limit', () {
      // Act
      final squashed = _squashed(
        generateWith(
          '  methods:\n    - emailPassword\n    - oauthBrowser: [google]',
        )['lib/src/auth_client.dart']!,
      );

      // Assert
      expect(
        squashed,
        contains(
          'scopes:scopes).observed(_observer,constClientCall('
          "client:'AuthClient',method:'signInWithOAuth',",
        ),
      );
      expect(
        squashed,
        contains('.timedOut(_timeout,SignInTimedOut.new).observed('),
      );
    });

    test('turns labels into an enum that keeps the server value', () {
      // Act
      final labels = generateWith(full)['lib/src/models/auth_label.dart']!;

      // Assert
      expect(labels, contains("admin('admin')"));
      expect(labels, contains("earlyAccess('early-access')"));
      expect(labels, contains('static Option<AuthLabel> fromValue('));
    });

    test('turns prefs into a class with defaults and options', () {
      // Act
      final files = generateWith(full);
      final prefs = files['lib/src/models/auth_prefs.dart']!;

      // Assert
      expect(
        prefs,
        contains('this.theme = const KnownValue(AuthTheme.light),'),
      );
      expect(prefs, contains('this.locale = const Option.none(),'));
      expect(prefs, contains('this.fontScale = 1.0,'));
      expect(prefs, contains('this.onboarded = false,'));
      expect(prefs, contains('final EnumValue<AuthTheme> theme;'));
      expect(prefs, contains('final Option<String> locale;'));
      expect(prefs, contains('final double fontScale;'));
      expect(
        files['lib/src/models/auth_theme.dart'],
        allOf(contains("light('light')"), contains("dark('dark')")),
      );
    });

    test('without labels and prefs uses Never and Unit and has no '
        'updatePrefs', () {
      // Act
      final files = generateWith('  methods: [emailPassword]');
      final client = files['lib/src/auth_client.dart']!;

      // Assert
      expect(
        files['lib/src/models/auth_user.dart'],
        contains('typedef AuthUser = AuthAccount<AuthUserId, Unit, Never>;'),
      );
      expect(client, isNot(contains('updatePrefs')));
      expect(client, contains('toPrefs: (_) => unit,'));
      expect(files.keys, isNot(contains('lib/src/models/auth_prefs.dart')));
      expect(files.keys, isNot(contains('lib/src/models/auth_label.dart')));
    });

    test('rejects what the spec gets wrong', () {
      expect(() => generateWith('  labels: [a]'), _fails('needs `methods`'));
      expect(
        () => generateWith('  methods: [carrierPigeon]'),
        _fails('unknown methods carrierPigeon'),
      );
      expect(() => generateWith('  methods: []'), _fails('the list is empty'));
      expect(
        () => generateWith('  methods: [emailPassword]\n  colour: red'),
        _fails('unknown key `colour`'),
      );
      expect(
        () => generateWith('  methods: [emailPassword]\n  labels: [a, a]'),
        _fails('lists a label twice'),
      );
      for (final (pref, fragment) in [
        ('Theme: string', 'lowerCamelCase'),
        ('theme: colour', 'unknown type `colour`'),
        ('theme: { type: enum }', '`values` lists the values of an `enum`'),
        ('theme: { type: string, values: [a] }', '`values` lists the values'),
        ('theme: { type: bool, default: yes-please }', 'is not a value'),
        (
          'theme: { type: enum, values: [a, b], default: c }',
          'is not a value',
        ),
        ('theme: { type: string, size: 3 }', 'unknown key `size`'),
      ]) {
        expect(
          () => generateWith('  methods: [emailPassword]\n  prefs:\n    $pref'),
          _fails(fragment),
        );
      }
    });
  });

  group('realtime streams', () {
    test('come with the watch operation and make the client take a '
        'Realtime', () {
      // Act
      final files = _generate('  authors:\n    operations: [get, watch]');
      final client = files['lib/src/authors_client.dart']!;

      // Assert
      expect(client, contains('required this._realtime'));
      expect(client, contains('final Realtime _realtime;'));
      expect(
        client,
        contains(
          'Stream<RowEventResult<AuthorId, AuthorDocument>> watchAuthors({',
        ),
      );
      expect(
        client,
        contains('List<EventFilter<AuthorDocument>> where = const [],'),
      );
      expect(
        client,
        contains(
          'Stream<RowEventResult<AuthorId, AuthorDocument>> watchAuthor({',
        ),
      );
      expect(
        _squashed(client),
        contains('.table(_authorsTableId).row(authorId.value)'),
      );
      expect(files.keys, isNot(contains(contains('author_event_document'))));
    });

    test('are left out of a client whose spec does not list watch', () {
      // Act
      final client = _generate('  authors: {}')['lib/src/authors_client.dart']!;

      // Assert
      expect(client, isNot(contains('Realtime')));
      expect(client, isNot(contains('watchAuthors')));
    });

    test('reject a query or an aggregate named like a watch method', () {
      expect(
        () => _generate(
          '  authors:\n'
          '    operations: [get, watch]\n'
          '    queries:\n'
          '      watchAuthors:\n'
          '        where:\n'
          '          - name == \$name\n',
        ),
        _fails('two methods of the client would be named `watchAuthors`'),
      );
    });
  });

  group('staged operations for transactions', () {
    String client(String operations) => _generate(
      '  authors:\n    operations: $operations',
    )['lib/src/authors_client.dart']!;

    test('come with a client that writes', () {
      // Act
      final source = client('[get, create, update, delete]');

      // Assert
      expect(
        source,
        contains(
          'StagedAuthorsClient staged(TransactionId transactionId)',
        ),
      );
      expect(source, contains('class StagedAuthorsClient {'));
      expect(
        source,
        contains('TaskEither<CreateAuthorException, AuthorId> createAuthor({'),
      );
      expect(
        source,
        contains('TaskEither<UpdateAuthorException, Unit> updateAuthor({'),
      );
      expect(
        source,
        contains('TaskEither<DeleteAuthorException, Unit> deleteAuthor({'),
      );
      expect(
        'transactionId: _transactionId.value'.allMatches(source),
        hasLength(3),
      );
    });

    test('hold only the write operations the client offers', () {
      // Act
      final source = client('[get, update]');

      // Assert
      final staged = source.substring(
        source.indexOf('class StagedAuthorsClient'),
      );
      expect(staged, contains(' updateAuthor({'));
      expect(staged, isNot(contains(' createAuthor({')));
      expect(staged, isNot(contains(' deleteAuthor({')));
      expect(staged, isNot(contains(' getAuthor({')));
    });

    test('are left out of a client that only reads', () {
      // Act
      final source = client('[get, list]');

      // Assert
      expect(source, isNot(contains('Staged')));
      expect(source, isNot(contains('TransactionId')));
    });
  });

  group('operations for one request', () {
    String client(String table) =>
        _generate(table)['lib/src/authors_client.dart']!;

    test('come with a client that writes, one per write it offers', () {
      // Act
      final source = client(
        '  authors:\n    operations: [get, create, update, delete]',
      );

      // Assert
      expect(
        source,
        contains('AuthorsClientOperations get operations =>'),
      );
      final operations = source.substring(
        source.indexOf('class AuthorsClientOperations'),
      );
      expect(operations, contains('RowOperation createAuthor({'));
      expect(operations, contains('RowOperation updateAuthor({'));
      expect(operations, contains('RowOperation deleteAuthor({'));
      expect(operations, isNot(contains('upsertAuthor')));
      expect(operations, isNot(contains('getAuthor')));
      expect(operations, isNot(contains('TaskEither')));
    });

    test('need the id and the permissions of a new row', () {
      // Act
      final source = client('  authors:\n    operations: [create]');

      // Assert
      final operations = source.substring(
        source.indexOf('class AuthorsClientOperations'),
      );
      expect(
        operations.replaceAll(RegExp(r'\s+'), ' '),
        contains(
          'RowOperation createAuthor({ required AuthorId authorId, '
          'required AuthorCreatePayload payload, '
          'required List<String> permissions, })',
        ),
      );
    });

    test('take the permissions of the policy of the table', () {
      // Act
      final source = client(
        '  authors:\n    operations: [create]\n    permissions: publicRead',
      );

      // Assert
      final operations = source
          .substring(source.indexOf('class AuthorsClientOperations'))
          .replaceAll(RegExp(r'\s+'), ' ');
      expect(operations, contains('required String ownerId,'));
      expect(
        operations,
        contains('permissions: RowPermissions.publicRead(ownerId: ownerId)'),
      );
      expect(operations, isNot(contains('List<String> permissions')));
    });

    test('are left out of a client that only reads', () {
      // Act
      final source = client('  authors:\n    operations: [get, list]');

      // Assert
      expect(source, isNot(contains('RowOperation')));
    });

    test('take their name from no query', () {
      expect(
        () => _generate(
          '  authors:\n'
          '    operations: [get, create]\n'
          '    queries:\n'
          '      operations:\n'
          '        where:\n'
          '          - name == \$name\n',
        ),
        _fails('two methods of the client would be named `operations`'),
      );
    });
  });

  group('optional operations and settings', () {
    Map<String, String> files(String operations) =>
        _generate('  authors:\n    operations: $operations');
    String client(String operations) =>
        files(operations)['lib/src/authors_client.dart']!;

    test('upsert and the counters are not generated by default', () {
      // Act
      final source = _generate('  authors: {}')['lib/src/authors_client.dart']!;

      // Assert
      expect(source, isNot(contains('upsertAuthor')));
      expect(source, isNot(contains('incrementAuthor')));
      expect(source, isNot(contains('decrementAuthor')));
    });

    test('upsert takes the create payload and brings its own failures', () {
      // Act
      final generated = files('[upsert]');

      // Assert
      final source = generated['lib/src/authors_client.dart']!;
      expect(
        source,
        contains(
          'TaskEither<UpsertAuthorException, AuthorDocument> upsertAuthor({',
        ),
      );
      expect(source, contains('required AuthorCreatePayload payload,'));
      expect(
        generated.keys,
        containsAll([
          'lib/src/models/author_create_payload.dart',
          'lib/src/exceptions/upsert_author_exception.dart',
        ]),
      );
      expect(
        generated.keys,
        isNot(contains('lib/src/exceptions/create_author_exception.dart')),
      );
    });

    test('the counters take a numeric column of the table', () {
      // Act
      final source = client('[increment, decrement]');

      // Assert
      expect(source, contains(' incrementAuthor({'));
      expect(source, contains(' decrementAuthor({'));
      expect(
        'required NumColumn<AuthorDocument, num> column,'.allMatches(source),
        hasLength(6),
        reason: 'two methods of the client, two staged and two operations',
      );
      expect(source, contains('Option<num> max = const Option.none(),'));
      expect(source, contains('Option<num> min = const Option.none(),'));
    });

    test('a counter at its bound is a failure of its own', () {
      // Act
      final failures = files(
        '[increment]',
      )['lib/src/exceptions/increment_author_exception.dart']!;

      // Assert
      expect(failures, contains('class IncrementAuthorLimitReached'));
      expect(failures, contains("'column_limit_exceeded'"));
      expect(failures, contains('class IncrementAuthorNotFound'));
    });

    test('a list can skip the total and use the server cache', () {
      // Act
      final source = client('[list]');

      // Assert
      expect(source, contains('bool countTotal = true,'));
      expect(
        source,
        contains('Option<Duration> cacheFor = const Option.none(),'),
      );
      expect(source, contains('total: countTotal,'));
      expect(source, contains('ttl: cacheFor'));
    });

    test('an update can replace the permissions alone', () {
      // Act
      final source = client('[update]');

      // Assert
      expect(
        source,
        contains('AuthorUpdatePayload payload = const AuthorUpdatePayload(),'),
      );
      expect(
        source,
        contains('(value) => value.isNotEmpty || permissions.isSome(),'),
      );
      expect(
        'permissions: permissions.toNullable(),'.allMatches(source),
        hasLength(2),
        reason: 'the update of the client and the staged one',
      );
    });
  });

  group('a permission policy', () {
    String client(String policy, {String operations = ''}) => _generate(
      '  authors:\n$operations    permissions: $policy',
    )['lib/src/authors_client.dart']!;

    test('makes create ask for the owner and set the permissions', () {
      // Act
      final source = client('publicRead');

      // Assert
      expect(source, contains('required String ownerId,'));
      expect(
        source,
        contains('permissions: RowPermissions.publicRead(ownerId: ownerId),'),
      );
      expect(source, isNot(contains('Option<List<String>> permissions')));
      expect(source, isNot(contains('permissions.toNullable()')));
    });

    test('asks for the team and the owner when the set needs both', () {
      // Act
      final source = client('teamRead');

      // Assert
      expect(source, contains('required String ownerId,'));
      expect(source, contains('required TeamId teamId,'));
      expect(
        _squashed(source),
        contains('RowPermissions.teamRead(ownerId:ownerId,teamId:teamId,)'),
      );
    });

    test('asks for nothing when the set needs no one', () {
      // Act
      final source = client('readOnly');

      // Assert
      expect(source, contains('permissions: RowPermissions.readOnly(),'));
      expect(source, isNot(contains('ownerId')));
      expect(source, isNot(contains('teamId')));
    });

    test('applies to upsert, the staged writes and the operations', () {
      // Act
      final source = client(
        'private',
        operations: '    operations: [create, upsert]\n',
      );

      // Assert
      expect(
        'permissions: RowPermissions.private(ownerId: ownerId),'.allMatches(
          source,
        ),
        hasLength(6),
        reason: 'create and upsert, each also staged and as an operation',
      );
    });

    test('takes the permissions away from update', () {
      // Act
      final source = client('publicRead');

      // Assert
      expect(source, contains('required AuthorUpdatePayload payload,'));
      expect(source, contains('(value) => value.isNotEmpty,'));
      expect(source, isNot(contains('permissions.isSome()')));
    });

    test('leaves the methods as they were without a policy', () {
      // Act
      final source = _generate('  authors: {}')['lib/src/authors_client.dart']!;

      // Assert
      expect(source, contains('Option<List<String>> permissions'));
      expect(source, isNot(contains('RowPermissions.')));
      expect(source, isNot(contains('ownerId')));
    });

    test('rejects an unknown set', () {
      expect(
        () => client('everyone'),
        _fails('`permissions: everyone` is not known'),
      );
    });

    test('rejects a policy on a table without a client', () {
      expect(
        () => _generate(
          '  authors:\n    client: false\n    permissions: private',
        ),
        _fails('has nothing to apply to'),
      );
    });
  });

  group('permissions described in the spec', () {
    String client(String description, {String operations = ''}) => _generate(
      '  authors:\n$operations    permissions:\n$description',
    )['lib/src/authors_client.dart']!;
    Matcher rejects(String description, String fragment) => predicate(
      (_) {
        expect(() => client(description), _fails(fragment));
        return true;
      },
    );

    test('a chat: the owner and the other person read, the owner writes', () {
      // Act
      final source = client(
        '      read: [owner, user:\$peerId]\n'
        '      update: [owner]\n'
        '      delete: [owner]\n',
      );

      // Assert
      expect(source, contains('required String ownerId,'));
      expect(source, contains('required String peerId,'));
      expect(source, contains('Permission.read(Role.user(ownerId)),'));
      expect(source, contains('Permission.read(Role.user(peerId)),'));
      expect(source, contains('Permission.update(Role.user(ownerId)),'));
      expect(source, contains('Permission.delete(Role.user(ownerId)),'));
      expect(source, isNot(contains('Option<List<String>> permissions')));
    });

    test('every kind of role becomes the matching Role call', () {
      // Act
      final source = client(
        '      read:\n'
        '        - any\n'
        '        - guests\n'
        '        - users\n'
        '        - users/verified\n'
        '        - user:fixed-id\n'
        '        - user:\$peerId/unverified\n'
        '        - team:\$teamId\n'
        '        - team:\$teamId/\$teamRole\n'
        '        - team:support/agent\n'
        '        - member:\$memberId\n'
        '        - label:moderator\n',
      );

      // Assert
      expect(source, contains('required TeamId teamId,'));
      expect(source, contains('required String teamRole,'));
      expect(source, contains('required MembershipId memberId,'));
      for (final role in [
        'Role.any()',
        'Role.guests()',
        'Role.users()',
        "Role.users('verified')",
        "Role.user('fixed-id')",
        "Role.user(peerId, 'unverified')",
        'Role.team(teamId.value)',
        'Role.team(teamId.value, teamRole)',
        "Role.team('support', 'agent')",
        'Role.member(memberId.value)',
        "Role.label('moderator')",
      ]) {
        expect(source, contains('Permission.read($role)'), reason: role);
      }
    });

    test('parameters are asked for once, in order of first mention', () {
      // Act
      final source = client(
        '      read: [user:\$peerId, owner]\n'
        '      update: [owner, user:\$peerId]\n',
        operations: '    operations: [create]\n',
      );

      // Assert
      final method = source.substring(
        source.indexOf('> createAuthor({'),
        source.indexOf('}) =>'),
      );
      expect(
        RegExp(r'required String (\w+),').allMatches(method).map((m) => m[1]),
        ['peerId', 'ownerId'],
      );
    });

    test('write stands for update and delete', () {
      // Act
      final source = client('      write: [label:admin]\n');

      // Assert
      expect(source, contains("Permission.update(Role.label('admin')),"));
      expect(source, contains("Permission.delete(Role.label('admin')),"));
      expect(source, isNot(contains('Permission.write(')));
    });

    test('a description without parameters asks the caller for nothing', () {
      // Act
      final source = client('      read: [any]\n      write: [label:admin]\n');

      // Assert
      expect(source, isNot(contains('required String')));
    });

    test('applies to upsert, the staged writes and the operations', () {
      // Act
      final source = client(
        '      read: [owner]\n',
        operations: '    operations: [create, upsert]\n',
      );

      // Assert
      expect(
        'Permission.read(Role.user(ownerId))'.allMatches(source),
        hasLength(6),
      );
    });

    test('refuses create, which a row cannot carry', () {
      expect(
        null,
        rejects('      create: [users]\n', 'cannot carry a `create`'),
      );
    });

    test('refuses an action or a role it does not know', () {
      expect(null, rejects('      share: [any]\n', 'unknown action `share`'));
      expect(
        null,
        rejects('      read: [everyone]\n', 'cannot read the role `everyone`'),
      );
      expect(
        null,
        rejects(
          '      read: [users/banned]\n',
          'cannot read the role `users/banned`',
        ),
      );
      expect(
        null,
        rejects('      read: ["user:"]\n', 'cannot read the role `user:`'),
      );
    });

    test('explains a role that YAML read as a mapping', () {
      expect(
        null,
        rejects(
          '      read:\n        - user: \$peerId\n',
          'without a space after the colon',
        ),
      );
    });

    test('refuses a parameter that clashes or is not a name', () {
      expect(
        null,
        rejects(
          '      read: [user:\$payload]\n',
          'would clash with a parameter the method already has',
        ),
      );
      expect(
        null,
        rejects('      read: [user:\$Peer]\n', 'is not a parameter name'),
      );
    });

    test('refuses an empty list', () {
      expect(null, rejects('      read: []\n', 'non-empty list of roles'));
    });
  });

  group('aggregates', () {
    const snapshot = r'''
{"appwrite": "2.8", "databaseId": "main", "tables": [
  {"$id": "books", "columns": [
    {"key": "title", "type": "text", "required": true},
    {"key": "pages", "type": "integer", "required": true},
    {"key": "price", "type": "double", "required": false},
    {"key": "genre", "type": "string", "format": "enum",
     "elements": ["novel", "poetry"], "required": true},
    {"key": "in_print", "type": "boolean", "required": false},
    {"key": "tags", "type": "varchar", "size": 20, "array": true}
  ]}
]}''';

    Map<String, String> generateWith(String aggregates, {String table = ''}) =>
        generate(
          Spec.fromYaml(_spec('  books:\n$table    aggregates:\n$aggregates')),
          Snapshot.fromJson(snapshot),
        );
    const stats =
        '      getBookStats:\n'
        '        model: BookStats\n'
        '        select:\n'
        '          count: count(*)\n'
        '          genres: countDistinct(genre)\n'
        '          totalPages: sum(pages)\n'
        '          totalPrice: sum(price)\n'
        '          averagePages: avg(pages)\n'
        '          longest: max(pages)\n'
        '          firstTitle: min(title)\n'
        r'          newest: max($createdAt)'
        '\n';
    const byGenre =
        '      countBooksByGenre:\n'
        '        model: BooksByGenre\n'
        '        groupBy: [genre, in_print]\n'
        '        select:\n'
        '          count: count(*)\n'
        '          averagePrice: avg(price)\n';

    test('a result without groups is one object', () {
      // Act
      final client = generateWith(stats)['lib/src/books_client.dart']!;

      // Assert
      expect(
        client,
        contains('TaskEither<AggregateBooksException, BookStats>'),
      );
      expect(client, contains('_tablesDB.createQuery('));
      expect(client, contains("Query.count('*', 'count'),"));
      expect(client, contains("Query.countDistinct('genre', 'genres'),"));
      expect(client, contains(r"Query.max(r'$createdAt', 'newest'),"));
      expect(client, isNot(contains('Query.limit(')));
    });

    test('counts are numbers, the rest can be missing', () {
      // Act
      final model = generateWith(stats)['lib/src/models/book_stats.dart']!;

      // Assert
      for (final field in [
        'final int count;',
        'final int genres;',
        'final Option<int> totalPages;',
        'final Option<double> totalPrice;',
        'final Option<double> averagePages;',
        'final Option<int> longest;',
        'final Option<String> firstTitle;',
        'final Option<DateTime> newest;',
      ]) {
        expect(model, contains(field), reason: field);
      }
    });

    test('a grouped result is a list with the grouped columns typed', () {
      // Act
      final files = generateWith(byGenre);

      // Assert
      final client = files['lib/src/books_client.dart']!;
      final model = files['lib/src/models/books_by_genre.dart']!;
      expect(
        client,
        contains('TaskEither<AggregateBooksException, List<BooksByGenre>>'),
      );
      expect(client, contains("Query.groupBy(['genre', 'in_print']),"));
      expect(client, contains('int limit = 25,'));
      expect(client, contains('Query.limit(limit),'));
      expect(model, contains('final EnumValue<BookGenre> genre;'));
      expect(model, contains("@MappableField(key: 'in_print')"));
      expect(model, contains('final Option<bool> inPrint;'));
      expect(model, contains('final int count;'));
    });

    test('filters, having and sorting become queries and parameters', () {
      // Act
      final client = generateWith(
        '$byGenre'
        '        where:\n'
        r'          - pages >= $minPages'
        '\n'
        '        having:\n'
        r'          - count > $minCount'
        '\n'
        '          - averagePrice < 500\n'
        '        orderBy:\n'
        '          - count: desc\n'
        '          - genre\n',
      )['lib/src/books_client.dart']!;

      // Assert
      expect(client, contains('required int minPages,'));
      expect(client, contains('required int minCount,'));
      expect(
        client,
        contains('BookFields.pages.greaterThanEqual(minPages),'),
      );
      expect(client, contains("Query.greaterThan('count', minCount),"));
      expect(client, contains("Query.lessThan('averagePrice', 500),"));
      expect(client, contains('...filterQueries<BookDocument>(['));
      expect(client, contains("Query.orderDesc('count'),"));
      expect(client, contains("Query.orderAsc('genre'),"));
    });

    test('brings its own failures and works without other operations', () {
      // Act
      final files = generateWith(stats, table: '    operations: []\n');

      // Assert
      expect(
        files.keys,
        contains('lib/src/exceptions/aggregate_books_exception.dart'),
      );
      expect(
        files['lib/src/exceptions/aggregate_books_exception.dart'],
        contains('class AggregateBooksMalformedRow'),
      );
      expect(files['lib/src/books_client.dart'], isNot(contains('getBook(')));
    });

    group('rejects', () {
      // One aggregate named getOne with the given lines under it.
      String one(List<String> lines) => [
        '      getOne:',
        '        model: One',
        for (final line in lines) '        $line',
        '',
      ].join('\n');
      String select(String value) => one(['select:', '  $value']);
      String grouped(String value, [List<String> more = const []]) =>
          one(['groupBy: [genre]', 'select:', '  $value', ...more]);
      void expectFails(String aggregates, String fragment) =>
          expect(() => generateWith(aggregates), _fails(fragment));

      test('a function that needs a number on another column', () {
        expectFails(select('x: sum(title)'), 'needs a numeric column');
      });

      test('an unknown function, column or a star outside count', () {
        expectFails(select('x: median(pages)'), 'Known functions');
        expectFails(select('x: sum(pagse)'), 'has no column `pagse`');
        expectFails(select('x: sum(*)'), 'only goes with count');
      });

      test('an array or a boolean where it cannot be used', () {
        expectFails(select('x: min(tags)'), 'a relationship or an array');
        expectFails(select('x: max(in_print)'), 'the boolean `in_print`');
        expectFails(
          one(['groupBy: [tags]', 'select:', '  n: count(*)']),
          'cannot group by `tags`',
        );
      });

      test('having or sorting without groups', () {
        expectFails(
          one(['select:', '  n: count(*)', 'having:', '  - n > 1']),
          'but no `groupBy`',
        );
      });

      test('having or sorting over something the query does not have', () {
        expectFails(
          grouped('n: count(*)', ['having:', '  - m > 1']),
          'cannot read the `having` condition',
        );
        expectFails(
          grouped('n: count(*)', ['orderBy:', '  - pages: desc']),
          'cannot sort by `pages`',
        );
      });

      test('having or sorting without groups', () {
        expectFails(
          one(['select:', '  n: count(*)', 'having:', '  - n > 1']),
          'but no `groupBy`',
        );
        expectFails(
          one(['select:', '  n: count(*)', 'orderBy:', '  - n: desc']),
          'but no `groupBy`',
        );
      });

      test('a missing model or select', () {
        expectFails(
          '      getOne:\n        select:\n          n: count(*)\n',
          'needs a `model`',
        );
        expectFails(one([]), 'needs `select`');
      });

      test('a result named like a column the query groups by', () {
        expectFails(
          grouped('genre: count(*)'),
          'has the name of a column the query groups by',
        );
      });

      test('a name that another method of the client has', () {
        expectFails(
          select('n: count(*)').replaceFirst('getOne', 'getBook'),
          'two methods of the client would be named `getBook`',
        );
      });
    });
  });

  group('generate rejects', () {
    test('a spec for another Appwrite release line', () {
      expect(
        () => _generate('  authors: {}', appwrite: '2.9'),
        _fails('emits code for Appwrite 2.8'),
      );
    });

    test('a snapshot pulled from another Appwrite release line', () {
      expect(
        () => generate(
          Spec.fromYaml(_spec('  authors: {}')),
          Snapshot.fromJson(_snapshot.replaceFirst('"2.8"', '"2.6"')),
        ),
        _fails('was pulled from Appwrite 2.6'),
      );
    });

    test('a table that is not in the snapshot', () {
      expect(() => _generate('  ghosts: {}'), _fails('Table `ghosts`'));
    });

    test('a relationship to a table that is not in the spec', () {
      expect(() => _generate('  posts: {}'), _fails('not in the spec'));
    });

    test('an unsupported column type', () {
      // posts has a column of a type the generator does not know.
      expect(
        () => _generate('  posts: {}\n  authors: {client: false}'),
        _fails('not supported'),
      );
    });

    test('an unknown table option', () {
      expect(
        () => _generate('  authors:\n    cleint: false'),
        _fails('unknown key `cleint`'),
      );
    });

    group('a named query', () {
      String query(String where) =>
          '  authors:\n    queries:\n      q:\n        where:\n'
          '          - $where';

      test('over a column that does not exist', () {
        expect(
          () => _generate(query(r'nmae == $name')),
          _fails('has no column `nmae`'),
        );
      });

      test('with an unknown operator', () {
        expect(
          () => _generate(query(r'name ~= $name')),
          _fails('Known operators'),
        );
      });

      test('with a literal of the wrong type', () {
        expect(() => _generate(query('name == 5')), _fails('a quoted string'));
      });
    });
  });

  group('the pubspec of a client on disk', () {
    late Directory directory;
    late String spec;
    late File pubspec;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('client_pubspec_');
      File(
        '../../examples/blog/schema.snapshot.json',
      ).copySync(p.join(directory.path, 'schema.snapshot.json'));
      spec = p.join(directory.path, 'appwrite_typed.yaml');
      File(spec).writeAsStringSync('''
appwrite: "2.8"
package: {name: people_client}
tables:
  users: {}
''');
      pubspec = File(p.join(directory.path, 'people_client', 'pubspec.yaml'));
    });

    tearDown(() => directory.deleteSync(recursive: true));

    test('is written once, and then kept with its own sources', () {
      // Arrange
      generateToDisk(spec);
      final mine = pubspec.readAsStringSync().replaceFirst(
        RegExp(r'appwrite_typed:\n    path: .*'),
        'appwrite_typed:\n    path: ../../appwrite_typed',
      );
      pubspec.writeAsStringSync(mine);

      // Act
      generateToDisk(spec);

      // Assert
      expect(pubspec.readAsStringSync(), mine);
    });

    for (final (what, edit, message) in [
      (
        'no appwrite_typed',
        (String text) =>
            text.replaceFirst(RegExp(r'  appwrite_typed:\n    path: .*\n'), ''),
        '`appwrite_typed` is not a dependency',
      ),
      (
        'appwrite_typed of another major version',
        (String text) => text.replaceFirst(
          RegExp(r'appwrite_typed:\n    path: .*'),
          'appwrite_typed: ^$_otherMajor',
        ),
        '`appwrite_typed` is `^$_otherMajor`',
      ),
      (
        'another version of the SDK',
        (String text) => text.replaceFirst(
          'appwrite: $appwriteSdkVersion',
          'appwrite: 27.0.0',
        ),
        '`appwrite` is `27.0.0`, and the code is written for '
            '`$appwriteSdkVersion`',
      ),
    ]) {
      test('stops when it has $what', () {
        // Arrange
        generateToDisk(spec);
        pubspec.writeAsStringSync(edit(pubspec.readAsStringSync()));

        // Act and assert
        expect(() => generateProject(spec), _fails(message));
      });
    }

    for (final (what, edit) in [
      (
        'a prerelease of the version',
        (String text) => text.replaceFirst(
          RegExp(r'appwrite_typed:\n    path: .*'),
          'appwrite_typed: $generatorVersion-dev.1',
        ),
      ),
      (
        'another SDK under pubspec_overrides.yaml',
        (String text) {
          File(
            p.join(directory.path, 'people_client', 'pubspec_overrides.yaml'),
          ).writeAsStringSync(
            'dependency_overrides:\n  appwrite: 99.0.0\n',
          );
          return text.replaceFirst(
            'appwrite: $appwriteSdkVersion',
            'appwrite: 99.0.0',
          );
        },
      ),
    ]) {
      test('takes $what', () {
        // Arrange
        generateToDisk(spec);
        pubspec.writeAsStringSync(edit(pubspec.readAsStringSync()));

        // Act and assert
        expect(() => generateProject(spec), returnsNormally);
      });
    }

    test('leaves versions to the workspace when it is a member', () {
      // Arrange
      File(spec).writeAsStringSync(
        File(spec).readAsStringSync().replaceFirst(
          'package: {name: people_client}',
          'package: {name: people_client, workspace: true}',
        ),
      );
      generateToDisk(spec);
      pubspec.writeAsStringSync(
        pubspec.readAsStringSync().replaceFirst(
          'appwrite: $appwriteSdkVersion',
          'appwrite: 99.0.0',
        ),
      );

      // Act and assert
      expect(() => generateProject(spec), returnsNormally);
    });

    test('stops when it is a workspace member and the spec says not', () {
      // Arrange
      generateToDisk(spec);
      pubspec.writeAsStringSync(
        '${pubspec.readAsStringSync()}\nresolution: workspace\n',
      );

      // Act and assert
      expect(
        () => generateProject(spec),
        _fails('it has `resolution: workspace`, and the spec does not say'),
      );
    });

    test('names a missing name as missing', () {
      // Arrange
      generateToDisk(spec);
      pubspec.writeAsStringSync(
        pubspec.readAsStringSync().replaceFirst('name: people_client\n', ''),
      );

      // Act and assert
      expect(() => generateProject(spec), _fails('it has no `name`'));
    });

    test('stops when the spec makes it a workspace member and it is not', () {
      // Arrange
      generateToDisk(spec);
      File(spec).writeAsStringSync(
        File(spec).readAsStringSync().replaceFirst(
          'package: {name: people_client}',
          'package: {name: people_client, workspace: true}',
        ),
      );

      // Act and assert
      expect(
        () => generateProject(spec),
        _fails('it has no `resolution: workspace`'),
      );
    });
  });
}

/// A version of the cores of another major version than the generator's.
Version get _otherMajor =>
    Version.parse(generatorVersion).nextBreaking.nextBreaking;
