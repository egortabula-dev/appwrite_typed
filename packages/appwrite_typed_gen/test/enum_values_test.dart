import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:test/test.dart';

String _snapshot(String elements, {String more = ''}) =>
    '''
{
  "appwrite": "2.7",
  "databaseId": "main",
  "tables": [
    {
      "\$id": "authors",
      "columns": [
        {"key": "name", "type": "varchar", "size": 64, "required": true},
        {"key": "rank", "type": "string", "format": "enum",
          "elements": ["junior", "senior"], "required": false}
      ]
    },
    {
      "\$id": "posts",
      "columns": [
        {"key": "title", "type": "varchar", "size": 64, "required": true},
        {"key": "state", "type": "string", "format": "enum",
          "elements": $elements, "required": true$more},
        {"key": "author", "type": "relationship", "relatedTable": "authors",
          "relationType": "manyToOne"}
      ]
    }
  ]
}
''';

const _tables = '''
tables:
  posts:
    operations: [get, list, create, update]
    relations:
      author: [name, rank]
    queries:
      getLivePosts:
        where:
          - state == live
    aggregates:
      countByState:
        model: PostsByState
        select: {count: count(*), last: max(state)}
        groupBy: [state]
  authors:
    client: false
''';

Map<String, String> _generate({
  String elements = '["draft", "live"]',
  String more = '',
}) => generate(
  Spec.fromYaml('appwrite: "2.7"\npackage: {name: blog_client}\n$_tables'),
  Snapshot.fromJson(_snapshot(elements, more: more)),
);

/// [source] without whitespace, so a check does not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

void main() {
  group('an enum column', () {
    test('becomes an enum of the values of the snapshot and nothing '
        'else', () {
      final source = _generate()['lib/src/models/post_state.dart']!;

      expect(source, contains('enum PostState implements ServerEnum {'));
      expect(source, contains("draft('draft')"));
      expect(source, contains("live('live');"));
      expect(source, isNot(contains('unknown')));
      // The mapping is the one of the core: no mapper is built for the enum.
      expect(source, isNot(contains('.mapper.dart')));
      expect(source, isNot(contains('Mappable')));
    });

    test('is read as a value the package may not know', () {
      final document = _generate()['lib/src/models/post_document.dart']!;

      expect(document, contains('final EnumValue<PostState> state;'));
      expect(
        _squashed(document),
        contains(
          'includeCustomMappers:[OptionMapper(),EnumValueMapper(),'
          'ServerEnumMapper<PostState>(PostState.values),]',
        ),
      );
    });

    test('is read the same way through a relationship, when it has no '
        'value, in a group and as the smallest or the largest', () {
      final files = _generate();

      expect(
        files['lib/src/models/post_author_document.dart'],
        allOf(
          contains('final Option<EnumValue<AuthorRank>> rank;'),
          contains('ServerEnumMapper<AuthorRank>(AuthorRank.values)'),
        ),
      );
      expect(
        files['lib/src/models/posts_by_state.dart'],
        allOf(
          contains('final EnumValue<PostState> state;'),
          contains('final Option<EnumValue<PostState>> last;'),
          contains('ServerEnumMapper<PostState>(PostState.values)'),
        ),
      );
    });

    test('is written and filtered by as the enum itself', () {
      final files = _generate();

      expect(
        files['lib/src/models/post_create_payload.dart'],
        allOf(
          contains('final PostState state;'),
          contains('ServerEnumMapper<PostState>(PostState.values)'),
          isNot(contains('EnumValue')),
        ),
      );
      expect(
        files['lib/src/models/post_update_payload.dart'],
        allOf(
          contains('final Option<PostState> state;'),
          isNot(contains('EnumValue')),
        ),
      );
      expect(
        files['lib/src/models/post_fields.dart'],
        contains('EnumColumn<PostDocument, PostState>'),
      );
      expect(
        files['lib/src/posts_client.dart'],
        contains('PostFields.state.equal(PostState.live)'),
      );
    });

    test('with a default on the server is read as that constant when the '
        'row has none', () {
      final document = _generate(
        more: ', "default": "draft"',
      )['lib/src/models/post_document.dart']!;

      expect(
        document,
        contains('this.state = const KnownValue(PostState.draft),'),
      );
    });

    test('with a value named like a member of the enum still compiles', () {
      final source = _generate(
        elements:
            '["live", "value", "values", "index", "hashCode", "unknown", "2x"]',
      )['lib/src/models/post_state.dart']!;

      for (final constant in [
        "valueValue('value')",
        "valuesValue('values')",
        "indexValue('index')",
        "hashCodeValue('hashCode')",
        "unknown('unknown')",
        "value2x('2x')",
      ]) {
        expect(source, contains(constant));
      }
    });

    test('with two values that would be one constant is rejected', () {
      expect(
        () => _generate(elements: '["in-progress", "in_progress", "live"]'),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.message,
            'message',
            allOf(
              contains('Column `posts.state`'),
              contains('`in-progress` and `in_progress`'),
              contains('`inProgress`'),
            ),
          ),
        ),
      );
    });
  });

  group('an enum preference', () {
    Map<String, String> generateWith(String theme) => generate(
      Spec.fromYaml('''
appwrite: "2.7"
package: {name: auth_client}
auth:
  methods: [anonymous]
  prefs:
    theme: $theme
'''),
      const Snapshot(appwrite: '2.7', databaseId: '', tables: []),
    );

    test('is read and written as a value the build may not know', () {
      final files = generateWith(
        '{type: enum, values: [light, dark], default: light}',
      );

      expect(
        files['lib/src/models/auth_theme.dart'],
        contains('enum AuthTheme implements ServerEnum {'),
      );
      expect(
        files['lib/src/models/auth_prefs.dart'],
        allOf(
          contains('final EnumValue<AuthTheme> theme;'),
          contains('this.theme = const KnownValue(AuthTheme.light)'),
          contains('ServerEnumMapper<AuthTheme>(AuthTheme.values)'),
        ),
      );
    });

    test('without a default is an optional value', () {
      expect(
        generateWith(
          '{type: enum, values: [light, dark]}',
        )['lib/src/models/auth_prefs.dart'],
        contains('final Option<EnumValue<AuthTheme>> theme;'),
      );
    });

    test('with two values that would be one constant is rejected', () {
      expect(
        () => generateWith('{type: enum, values: [a-b, a_b]}'),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.message,
            'message',
            contains('`a-b` and `a_b`'),
          ),
        ),
      );
    });
  });

  test('sameConstant finds the first two values of one constant', () {
    expect(sameConstant(['a', 'b', 'ab']), isNull);
    expect(sameConstant(['Text', 'text']), ('Text', 'text'));
    expect(sameConstant(['x-y', 'z', 'x_y']), ('x-y', 'x_y'));
  });
}
