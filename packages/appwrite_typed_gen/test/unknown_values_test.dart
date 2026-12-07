import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.7",
 "tables": [
  {"$id": "authors", "columns": [
    {"key": "name", "type": "varchar", "size": 64, "required": true},
    {"key": "rank", "type": "string", "format": "enum",
     "elements": ["junior", "senior"], "required": false},
    {"key": "posts", "type": "relationship", "relatedTable": "posts",
     "relationType": "oneToMany", "side": "parent"}
  ]},
  {"$id": "posts", "columns": [
    {"key": "title", "type": "varchar", "size": 64, "required": true},
    {"key": "state", "type": "string", "format": "enum",
     "elements": ["draft", "live"], "required": true},
    {"key": "tags", "type": "string", "format": "enum",
     "elements": ["a", "b"], "required": false, "array": true},
    {"key": "contacts", "type": "text", "required": false},
    {"key": "author", "type": "relationship", "relatedTable": "authors",
     "relationType": "manyToOne", "side": "child"}
  ]},
  {"$id": "notes", "columns": [
    {"key": "text", "type": "varchar", "size": 64, "required": true}
  ]}
 ]}''';

const _tables = '''
structs:
  Contact:
    kind: {type: enum, values: [phone, mail]}
    address: Address
  Address:
    city: string
tables:
  posts:
    operations: [get, list]
    json:
      contacts: {list: Contact}
    relations:
      author: [name, rank]
    queries:
      getTitles:
        model: PostTitle
        columns: [title, author]
        relations:
          author: [name]
    aggregates:
      countByState:
        model: PostsByState
        select: {count: count(*), last: max(state)}
        groupBy: [state]
  authors:
    operations: [get]
    relations:
      posts: all
  notes:
    operations: [get]
''';

Map<String, String> _generate({String tables = _tables}) => generate(
  Spec.fromYaml('appwrite: "2.7"\npackage: {name: blog_client}\n$tables'),
  Snapshot.fromJson(_snapshot),
);

/// [source] without whitespace and trailing commas, so a check does not
/// depend on how the formatter breaks lines.
String _squashed(String source) => source
    .replaceAll(RegExp(r'\s+'), '')
    .replaceAll(',)', ')')
    .replaceAll(',]', ']');

/// What a model gives for the column [source], squashed.
String _column(String source) =>
    "UnknownEnumValue(source:'$source',raw:raw,origin:EnumOrigin.column)";

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (e) => e.problems.map((problem) => problem.message).join('\n'),
    'message',
    contains(fragment),
  ),
);

void main() {
  late Map<String, String> files;
  setUpAll(() => files = _generate());
  String model(String file) => _squashed(
    files['lib/src/models/$file.dart'] ?? fail('no $file among ${files.keys}'),
  );

  test('a row reports its enum columns, its arrays of them, its JSON and '
      'what it loads', () {
    final document = model('post_document');

    expect(
      document,
      contains(
        'classPostDocumentwithPostDocumentMappable'
        'implementsReportsUnknownValues{',
      ),
    );
    expect(
      document,
      contains(
        'Iterable<UnknownEnumValue>getunknownValues=>['
        'if(statecaseUnknownValue(:finalraw))'
        '${_column('posts.state')},'
        'for(finaltagsItemintags)if(tagsItemcaseUnknownValue(:finalraw))'
        '${_column('posts.tags')},'
        'if(contactscaseSome(value:finalcontactsValue))'
        'for(finalcontactsItemincontactsValue)...contactsItem.unknownValues,'
        'for(finalauthorIteminauthor)...authorItem.unknownValues];',
      ),
    );
  });

  test('a related row names the column by its own table', () {
    expect(
      model('post_author_document'),
      contains(
        'if(rankcaseSome(value:finalrankValue))'
        'if(rankValuecaseUnknownValue(:finalraw))'
        '${_column('authors.rank')}',
      ),
    );
  });

  test('a shape without enums neither reports nor forwards', () {
    expect(model('post_title_document'), isNot(contains('unknownValues')));
    expect(
      model('post_title_author_document'),
      isNot(contains('unknownValues')),
    );
    expect(model('note_document'), isNot(contains('ReportsUnknownValues')));
  });

  test('a table that loads another whole forwards to it', () {
    expect(
      model('author_document'),
      allOf(
        contains(_column('authors.rank')),
        contains('for(finalpostsIteminposts)...postsItem.unknownValues'),
      ),
    );
  });

  group('tables that load each other whole', () {
    const snapshot = r'''
{"appwrite": "2.7",
 "tables": [
  {"$id": "plain", "columns": [
    {"key": "name", "type": "varchar", "size": 64, "required": true},
    {"key": "other", "type": "relationship", "relatedTable": "rich",
     "relationType": "oneToOne", "side": "parent"}
  ]},
  {"$id": "rich", "columns": [
    {"key": "kind", "type": "string", "format": "enum",
     "elements": ["a", "b"], "required": true},
    {"key": "back", "type": "relationship", "relatedTable": "plain",
     "relationType": "oneToOne", "side": "child"},
    {"key": "parent", "type": "relationship", "relatedTable": "rich",
     "relationType": "manyToOne", "side": "child"}
  ]}
 ]}''';
    Map<String, String> generateWith(String rich) => generate(
      Spec.fromYaml('''
appwrite: "2.7"
package: {name: x}
tables:
  plain:
    operations: [get]
    relations:
      other: all
  rich:
    operations: [get]
    relations:
$rich
'''),
      Snapshot.fromJson(snapshot),
    );

    test('forward from the row model of the other', () {
      final files = generateWith('      back: id\n      parent: id');

      expect(
        _squashed(files['lib/src/models/plain_document.dart']!),
        contains('...otherValue.unknownValues'),
      );
    });

    test('both ways, or a table that loads itself whole, are refused: the '
        'server sends two levels of related rows', () {
      for (final rich in [
        '      back: all\n      parent: id',
        '      back: id\n      parent: all',
      ]) {
        expect(
          () => generateWith(rich),
          throwsA(
            isA<GenerationException>().having(
              (e) => e.message,
              'message',
              contains('would be the third level of related rows'),
            ),
          ),
        );
      }
    });
  });

  test('a struct that holds an enum only in a nested struct imports the '
      'core', () {
    final files = _generate(
      tables: _tables
          .replaceFirst(
            '  Contact:\n    kind: {type: enum, values: [phone, mail]}\n'
                '    address: Address\n',
            '  Contact:\n    kind: {type: enum, values: [phone, mail]}\n'
                '    address: Address\n'
                '  Basket:\n    lines: {list: Contact}\n    note: string!\n',
          )
          .replaceFirst(
            'contacts: {list: Contact}',
            'contacts: {list: Basket}',
          ),
    );
    final basket = files['lib/src/models/basket.dart']!;

    expect(
      basket,
      contains("import 'package:appwrite_typed/appwrite_typed.dart';"),
    );
    expect(
      _squashed(basket),
      contains('for(finallinesIteminlines)...linesItem.unknownValues'),
    );
  });

  test('a struct reports its own enum as unchecked, and forwards only to '
      'a struct that has one', () {
    final contact = model('contact');

    expect(
      contact,
      contains(
        'if(kindcaseSome(value:finalkindValue))'
        'if(kindValuecaseUnknownValue(:finalraw))'
        "UnknownEnumValue(source:'Contact.kind',raw:raw,"
        'origin:EnumOrigin.struct)',
      ),
    );
    expect(contact, isNot(contains('...address')));
    expect(model('address'), isNot(contains('unknownValues')));
  });

  test('the result of an aggregate reports its group and its largest '
      'value', () {
    expect(
      model('posts_by_state'),
      contains(
        'if(statecaseUnknownValue(:finalraw))'
        '${_column('posts.state')},'
        'if(lastcaseSome(value:finallastValue))'
        'if(lastValuecaseUnknownValue(:finalraw))'
        '${_column('posts.state')}',
      ),
    );
  });

  test('the preferences report an enum as unchecked', () {
    final prefs = generate(
      Spec.fromYaml('''
appwrite: "2.7"
package: {name: auth_client}
auth:
  methods: [anonymous]
  prefs:
    theme: {type: enum, values: [light, dark]}
    onboarded: bool
'''),
      const Snapshot(appwrite: '2.7', tables: []),
    )['lib/src/models/auth_prefs.dart']!;

    expect(
      _squashed(prefs),
      contains(
        'if(themecaseSome(value:finalthemeValue))'
        'if(themeValuecaseUnknownValue(:finalraw))'
        "UnknownEnumValue(source:'account.prefs.theme',raw:raw,"
        'origin:EnumOrigin.preference)];',
      ),
    );
  });

  group('the name unknownValues is refused', () {
    test('for a column', () {
      expect(
        () => generate(
          Spec.fromYaml(
            'appwrite: "2.7"\npackage: {name: x}\ntables:\n  notes: {}\n',
          ),
          Snapshot.fromJson(
            _snapshot.replaceFirst('"key": "text"', '"key": "unknownValues"'),
          ),
        ),
        _fails('no column can be named so'),
      );
    });

    test('for the result of an aggregate', () {
      expect(
        () => _generate(
          tables: _tables.replaceFirst(
            'select: {count: count(*)',
            'select: {unknownValues: count(*)',
          ),
        ),
        _fails('`unknownValues` is what the model of a result has'),
      );
    });

    test('for a field of a struct', () {
      expect(
        () => _generate(
          tables: _tables.replaceFirst(
            '    city: string',
            '    unknownValues: string',
          ),
        ),
        _fails('is what every generated class already has'),
      );
    });

    test('for a preference', () {
      expect(
        () => generate(
          Spec.fromYaml('''
appwrite: "2.7"
package: {name: auth_client}
auth:
  methods: [anonymous]
  prefs:
    unknownValues: bool
'''),
          const Snapshot(appwrite: '2.7', tables: []),
        ),
        _fails('report the values of enums this build does not know'),
      );
    });
  });
}
