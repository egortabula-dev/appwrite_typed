import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{
  "appwrite": "2.7",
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
        {"key": "views", "type": "integer", "required": true, "min": 0,
          "max": 9223372036854775807},
        {"key": "stock", "type": "integer", "required": false, "min": -5,
          "max": 100},
        {"key": "rating", "type": "double", "required": false, "min": 0,
          "max": 5},
        {"key": "pinned", "type": "boolean", "required": false},
        {"key": "publishedAt", "type": "datetime", "required": false},
        {"key": "email", "type": "string", "format": "email",
          "required": false},
        {"key": "state", "type": "string", "format": "enum",
          "elements": ["draft", "live"], "required": false},
        {"key": "imageId", "type": "varchar", "size": 36, "required": false},
        {"key": "site", "type": "varchar", "size": 200, "required": false},
        {"key": "tags", "type": "varchar", "size": 32, "array": true,
          "required": false},
        {"key": "roles", "type": "string", "format": "enum",
          "elements": ["admin", "reader"], "array": true, "required": false},
        {"key": "dates", "type": "datetime", "array": true,
          "required": false},
        {"key": "links", "type": "string", "format": "url", "array": true,
          "required": false},
        {"key": "gallery", "type": "varchar", "size": 36, "array": true,
          "required": false},
        {"key": "author", "type": "relationship", "relatedTable": "authors",
          "relationType": "manyToOne"}
      ]
    }
  ],
  "buckets": [
    {"$id": "images", "name": "images"}
  ]
}
''';

Map<String, String> _generate(String table) => generate(
  Spec.fromYaml('''
appwrite: "2.7"
package:
  name: blog_client
  directory: blog_client
buckets:
  images: {}
tables:
  authors:
    client: false
$table
'''),
  Snapshot.fromJson(_snapshot),
);

const _posts = '''
  posts:
    files:
      imageId: images
      gallery: images
    convert:
      site: uri
''';

String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

void main() {
  group('with operators', () {
    late Map<String, String> files;
    late String operators;
    late String client;

    setUpAll(() {
      files = _generate(
        '$_posts    operations: [get, update, upsert, operators]',
      );
      operators = files['lib/src/models/post_operators.dart']!;
      client = files['lib/src/posts_client.dart']!;
    });

    test('a class has the operators of each kind of column', () {
      final squashed = _squashed(operators);
      expect(
        squashed,
        contains("staticconsttitle=StringOperators<PostDocument>('title');"),
      );
      expect(
        squashed,
        contains(
          "staticconstviews=NumOperators<PostDocument,int>('views',"
          'min:Option.of(0),);',
        ),
      );
      expect(
        squashed,
        contains(
          "staticconststock=NumOperators<PostDocument,int>('stock',"
          'min:Option.of(-5),max:Option.of(100),);',
        ),
      );
      expect(
        squashed,
        contains(
          "staticconstrating=NumOperators<PostDocument,double>('rating',"
          'min:Option.of(0),max:Option.of(5),);',
        ),
      );
      expect(
        squashed,
        contains("staticconstpinned=BoolOperators<PostDocument>('pinned');"),
      );
      expect(
        squashed,
        contains(
          'staticconstpublishedAt='
          "DateTimeOperators<PostDocument>('publishedAt');",
        ),
      );
      expect(
        squashed,
        contains("staticconsttags=ListOperators<PostDocument,String>('tags');"),
      );
      expect(
        squashed,
        contains(
          "staticconstroles=ListOperators<PostDocument,PostRole>('roles');",
        ),
      );
      expect(
        squashed,
        contains(
          "staticconstdates=ArrayOperators<PostDocument,DateTime>('dates');",
        ),
      );
    });

    test('an array of file ids takes the type of the id', () {
      expect(
        _squashed(operators),
        contains(
          "staticconstgallery=ListOperators<PostDocument,ImageId>('gallery');",
        ),
      );
      expect(operators, contains('image_id.dart'));
    });

    test('a column whose result the server would not check has none', () {
      for (final name in ['email', 'state', 'imageId', 'site', 'links']) {
        expect(operators, isNot(contains('static const $name ')));
      }
      expect(operators, isNot(contains('author')));
    });

    test('update and upsert take operators, and merge them first', () {
      final squashed = _squashed(client);
      expect(
        RegExp(
          r'List<ColumnOperator<PostDocument>>operators=const\[\],',
        ).allMatches(squashed),
        hasLength(6),
        reason: 'update and upsert of the client, staged and operations',
      );
      expect(
        squashed,
        contains(
          'ColumnOperator.merged(payload.toData(),operators,'
          'replacesData:false,)'
          '.mapLeft<UpdatePostException>(UpdatePostInvalidOperator.new)'
          '.filterOrElse((data)=>data.isNotEmpty||permissions.isSome(),',
        ),
      );
      expect(
        squashed,
        contains(
          'ColumnOperator.merged(payload.toData(),operators,'
          'replacesData:true,)'
          '.mapLeft<UpsertPostException>(UpsertPostInvalidOperator.new)',
        ),
      );
      expect(squashed, contains('operators:operators,);'));
    });

    test('the staged update does not read the answer', () {
      final staged = client.substring(
        client.indexOf('class StagedPostsClient'),
      );
      expect(staged, contains('carries operators in place of their results'));
      expect(
        _squashed(staged),
        contains('data:data,permissions:permissions.toNullable(),'),
      );
    });

    test('update and upsert can fail with an invalid operator', () {
      for (final operation in ['update', 'upsert']) {
        final name = operation == 'update' ? 'UpdatePost' : 'UpsertPost';
        final source =
            files['lib/src/exceptions/${operation}_post_exception.dart']!;
        expect(source, contains('class ${name}InvalidOperator'));
        expect(source, contains('final OperatorProblem problem;'));
      }
    });
  });

  group('with operators and', () {
    test('a permission policy, update can go without a payload', () {
      // Act
      final files = _generate('''
  posts:
    operations: [get, create, update, upsert, operators]
    permissions: publicRead
    columns: [title, views, pinned]
''');

      // Assert
      final client = _squashed(files['lib/src/posts_client.dart']!);
      expect(
        RegExp(
          r'PostUpdatePayloadpayload=constPostUpdatePayload\(\),'
          r'List<ColumnOperator<PostDocument>>operators=const\[\],',
        ).allMatches(client),
        hasLength(3),
        reason: 'the client, staged and operations',
      );
      expect(client, contains('(data)=>data.isNotEmpty,'));
      expect(
        files['lib/src/exceptions/update_post_exception.dart'],
        contains('The call sets no column and has no operator,'),
      );
    });

    test('only upsert, the update is not there', () {
      // Act
      final files = _generate(
        '$_posts    operations: [get, upsert, operators]',
      );

      // Assert
      expect(files['lib/src/posts_client.dart'], contains('operators'));
      expect(
        files.keys,
        isNot(contains('lib/src/models/post_update_payload.dart')),
      );
    });

    test('no bounds, the class needs no fpdart', () {
      // Act
      final files = _generate('''
  posts:
    columns: [title, pinned]
    operations: [get, update, operators]
''');

      // Assert
      expect(
        files['lib/src/models/post_operators.dart'],
        isNot(contains('fpdart')),
      );
    });

    test('a class of the same name, generation stops', () {
      expect(
        () => _generate('''
  posts:
    model: Num
    columns: [title]
    operations: [get, update, operators]
'''),
        _fails('the operators class `NumOperators`'),
      );
    });
  });

  group('without operators', () {
    test('nothing of them is generated', () {
      // Act
      final files = _generate('$_posts    operations: [get, update, upsert]');

      // Assert
      expect(files.keys, isNot(contains('lib/src/models/post_operators.dart')));
      expect(files['lib/src/posts_client.dart'], isNot(contains('operator')));
      expect(
        files['lib/src/exceptions/update_post_exception.dart'],
        isNot(contains('InvalidOperator')),
      );
      expect(
        files['lib/src/exceptions/upsert_post_exception.dart'],
        isNot(contains('InvalidOperator')),
      );
    });

    test('the payloads do not change with them', () {
      // Act
      final without = _generate('$_posts    operations: [get, update, upsert]');
      final with_ = _generate(
        '$_posts    operations: [get, update, upsert, operators]',
      );

      // Assert
      for (final file in [
        'lib/src/models/post_update_payload.dart',
        'lib/src/models/post_create_payload.dart',
        'lib/src/models/post_document.dart',
      ]) {
        expect(with_[file], without[file], reason: file);
      }
    });
  });

  group('the spec', () {
    test('needs update or upsert for operators', () {
      expect(
        () => _generate('$_posts    operations: [get, create, operators]'),
        _fails('`operators` adds changes made on the server'),
      );
    });

    test('needs a column that takes an operator', () {
      expect(
        () => _generate('''
  posts:
    columns: [email, state]
    operations: [get, update, operators]
'''),
        _fails('no column of the client takes an operator'),
      );
    });
  });
}
