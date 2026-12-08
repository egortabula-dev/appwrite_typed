import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.7",
 "buckets": [{"$id": "images", "maximumFileSize": 1, "allowedFileExtensions": []}],
 "tables": [
  {"$id": "users", "columns": [
    {"key": "name", "type": "varchar", "size": 255, "required": true}
  ]},
  {"$id": "posts", "columns": [
    {"key": "title", "type": "varchar", "size": 255, "required": true},
    {"key": "views", "type": "integer", "required": true},
    {"key": "rating", "type": "double", "required": true},
    {"key": "isPinned", "type": "boolean", "required": true},
    {"key": "publishedAt", "type": "datetime", "required": true},
    {"key": "type", "type": "string", "format": "enum", "elements": ["a", "b"], "required": true},
    {"key": "tags", "type": "varchar", "size": 32, "required": false, "array": true},
    {"key": "roles", "type": "string", "format": "enum", "elements": ["a", "b"], "required": false, "array": true},
    {"key": "dates", "type": "datetime", "required": false, "array": true},
    {"key": "site", "type": "string", "format": "url", "required": false},
    {"key": "length", "type": "integer", "required": false},
    {"key": "settings", "type": "text", "required": false},
    {"key": "imageId", "type": "varchar", "size": 36, "required": false},
    {"key": "user", "type": "relationship", "required": false, "relatedTable": "users", "relationType": "manyToOne", "twoWay": false, "side": "parent"}
  ], "indexes": [
    {"columns": ["title"], "type": "fulltext"},
    {"columns": ["site"], "type": "fulltext"}
  ]}
 ]}''';

Map<String, String> _generate(String methods) => generate(
  Spec.fromYaml('''
appwrite: "2.7"
package: {name: blog_client}
buckets: {images: {}}
tables:
  users: {client: false}
  posts:
    files: {imageId: images}
    json: {settings: {list: string}}
    convert:
      site: uri
      length: {type: duration, unit: seconds}
$methods'''),
  Snapshot.fromJson(_snapshot),
);

Map<String, String> _where(String filter) =>
    _generate("    queries:\n      getSome:\n        where: ['$filter']\n");

Map<String, String> _orderBy(String column) =>
    _generate('    queries:\n      getSome:\n        orderBy: [$column]\n');

Matcher _fails(String message) => throwsA(
  isA<GenerationException>().having((e) => e.message, 'message', message),
);

/// Each operator of the spec and the method of the runtime it becomes, with
/// the values it takes.
const _operators = {
  '==': ('equal', r'$a'),
  '!=': ('notEqual', r'$a'),
  '>': ('greaterThan', r'$a'),
  '>=': ('greaterThanEqual', r'$a'),
  '<': ('lessThan', r'$a'),
  '<=': ('lessThanEqual', r'$a'),
  'in': ('isIn', r'$a'),
  'notIn': ('isNotIn', r'$a'),
  'between': ('between', r'$a $b'),
  'notBetween': ('notBetween', r'$a $b'),
  'startsWith': ('startsWith', r'$a'),
  'notStartsWith': ('notStartsWith', r'$a'),
  'endsWith': ('endsWith', r'$a'),
  'notEndsWith': ('notEndsWith', r'$a'),
  'contains': ('contains', r'$a'),
  'notContains': ('notContains', r'$a'),
  'containsAny': ('containsAny', r'$a'),
  'containsAll': ('containsAll', r'$a'),
  'search': ('search', r'$a'),
  'notSearch': ('notSearch', r'$a'),
  'regex': ('regex', r'$a'),
  'isNull': ('isNull', ''),
  'isNotNull': ('isNotNull', ''),
};

/// The filters and the sorts of each column class of the runtime package,
/// its own and the inherited ones, read from its source.
Map<String, Set<String>> _runtimeMethods() {
  final source = File(
    '../appwrite_typed_core/lib/src/query.dart',
  ).readAsStringSync();
  final own = <String, Set<String>>{};
  final parents = <String, List<String>>{};
  for (final match in RegExp(
    r'^(?:base |final )*(?:class|mixin) (\w+)<([^{]*)\{\n(.*?)^\}',
    multiLine: true,
    dotAll: true,
  ).allMatches(source)) {
    final name = match[1]!;
    own[name] = {
      for (final method in RegExp(
        r'^  (?:\w*Filter|Sort)<R> (?:get )?(\w+)',
        multiLine: true,
      ).allMatches(match[3]!))
        method[1]!,
    };
    parents[name] = [
      for (final parent in RegExp(
        r'(?:extends|with) (\w+)<',
      ).allMatches(match[2]!))
        parent[1]!,
    ];
  }
  Set<String> all(String name) => {
    ...?own[name],
    for (final parent in parents[name] ?? const <String>[]) ...all(parent),
  };
  return {for (final name in own.keys) name: all(name)};
}

void main() {
  group('the generator takes the operators the runtime has, and no other,', () {
    final runtime = _runtimeMethods();
    final fields = _generate('')['lib/src/models/post_fields.dart']!;
    for (final (column, field) in [
      (r'$id', 'id'),
      (r'$createdAt', 'createdAt'),
      for (final name in [
        'title', 'views', 'rating', 'isPinned', 'publishedAt', 'type', //
        'tags',
        'roles',
        'dates',
        'site',
        'length',
        'settings',
        'imageId',
        'user',
      ])
        (name, name),
    ]) {
      test('for `$column`', () {
        final type = RegExp(
          'static const $field =\\s+(\\w+)<',
        ).firstMatch(fields)![1]!;
        final methods = runtime[type]!;
        expect(methods, contains('isNull'), reason: type);

        bool takes(Map<String, String> Function() generate) {
          try {
            generate();
            return true;
          } on GenerationException {
            return false;
          }
        }

        expect(
          {
            for (final MapEntry(key: operator, value: (method, values))
                in _operators.entries)
              if (takes(() => _where('$column $operator $values'.trim())))
                method,
            if (takes(() => _orderBy(column))) ...['asc', 'desc'],
          },
          // `where` of a relationship is the dot of a path.
          methods.difference({'where'}),
          reason: type,
        );
      });
    }
  });

  group('an operator that does not work on the column is refused', () {
    for (final (filter, message) in [
      (
        r'views startsWith $prefix',
        'Query `posts.getSome`: `startsWith` does not work on `views`, which '
            'is an integer. Use one of ==, !=, in, notIn, >, >=, <, <=, '
            'between, notBetween, isNull, isNotNull.',
      ),
      (
        r'tags == $tag',
        'Query `posts.getSome`: `==` does not work on `tags`, which is an '
            'array. Use one of contains, notContains, containsAny, '
            'containsAll, isNull, isNotNull.',
      ),
      (
        r'user.name containsAny $names',
        'Query `posts.getSome`: `containsAny` does not work on `name`, which '
            'is text. Use one of ==, !=, in, notIn, >, >=, <, <=, between, '
            'notBetween, startsWith, notStartsWith, endsWith, notEndsWith, '
            'contains, notContains, search, notSearch, regex, isNull, '
            'isNotNull.',
      ),
    ]) {
      test('in `$filter`', () => expect(() => _where(filter), _fails(message)));
    }

    test('in a group', () {
      expect(
        () => _generate(r'''
    queries:
      getSome:
        where:
          - or:
              - isPinned > $a
              - views > 1
'''),
        _fails(
          'Query `posts.getSome`: `>` does not work on `isPinned`, which is a '
          'boolean. Use one of ==, !=, in, notIn, isNull, isNotNull.',
        ),
      );
    });

    test('in the filters of an aggregate', () {
      expect(
        () => _generate(r'''
    aggregates:
      getStats:
        model: PostStats
        select: {count: count(*)}
        where: [type startsWith $a]
'''),
        _fails(
          'Query `posts.getStats`: `startsWith` does not work on `type`, '
          'which is an enum. Use one of ==, !=, in, notIn, isNull, isNotNull.',
        ),
      );
    });
  });

  test('a sort by an array or a relationship is refused', () {
    expect(
      () => _orderBy('tags'),
      _fails(
        'Query `posts.getSome`: rows cannot be sorted by `tags`, which is an '
        'array.',
      ),
    );
    expect(
      () => _orderBy('user'),
      _fails(
        'Query `posts.getSome`: rows cannot be sorted by `user`, which is a '
        'relationship.',
      ),
    );
  });
}
