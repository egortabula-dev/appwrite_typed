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

    test('with two values of one identifier gets a constant for each', () {
      final files = _generate(
        elements: '["in-progress", "live", "in_progress", "In Progress"]',
        more: ', "default": "in_progress"',
      );

      expect(
        files['lib/src/models/post_state.dart'],
        allOf(
          contains("inProgress('in-progress')"),
          contains("inProgress2('in_progress')"),
          contains("inProgress3('In Progress')"),
        ),
      );
      // Whatever names the value uses the constant of that value.
      expect(
        files['lib/src/models/post_document.dart'],
        contains('this.state = const KnownValue(PostState.inProgress2),'),
      );
    });

    test('with a value that has nothing to make a name of still gets a '
        'constant', () {
      final source = _generate(
        elements: r'["live", "", "---", "тёмная", "c$d\u0027s"]',
      )['lib/src/models/post_state.dart']!;

      expect(source, contains("empty('')"));
      expect(source, contains("empty2('---')"));
      expect(source, contains("empty3('тёмная')"));
      expect(source, contains(r"cDS('c\$d\'s')"));
    });

    test('next to a text column whose default has a bracket in it', () {
      // The default of a text column is written as it is, whatever it holds.
      final files = generate(
        Spec.fromYaml(
          'appwrite: "2.7"\npackage: {name: blog_client}\n'
          'tables: {notes: {operations: [get]}}\n',
        ),
        Snapshot.fromJson(r'''
{"appwrite": "2.7", "databaseId": "main", "tables": [{"$id": "notes",
  "columns": [{"key": "note", "type": "varchar", "size": 64,
    "required": false, "default": "n/a (none)"}]}]}
'''),
      );

      expect(
        files['lib/src/models/note_document.dart'],
        contains("this.note = 'n/a (none)',"),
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
  });

  test('enumConstants tells apart the values of one identifier', () {
    expect(enumConstants(['a', 'b', 'ab']), {'a': 'a', 'b': 'b', 'ab': 'ab'});
    expect(enumConstants(['Text', 'text', 'text2']), {
      'Text': 'text',
      'text': 'text2',
      'text2': 'text22',
    });
  });
}
