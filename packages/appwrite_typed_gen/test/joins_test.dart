import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.8",
 "tables": [
  {"$id": "authors", "columns": [
    {"key": "name", "type": "varchar", "size": 64, "required": true},
    {"key": "email", "type": "varchar", "size": 64, "required": false},
    {"key": "age", "type": "integer", "required": true},
    {"key": "role", "type": "string", "format": "enum",
     "elements": ["admin", "guest"], "required": true},
    {"key": "tags", "type": "varchar", "size": 16, "array": true,
     "required": false}
  ]},
  {"$id": "orders", "columns": [
    {"key": "total", "type": "integer", "required": true},
    {"key": "email", "type": "varchar", "size": 64, "required": false},
    {"key": "author", "type": "relationship", "relatedTable": "authors",
     "relationType": "manyToOne", "side": "parent"}
  ]}
 ],
 "indexes": {}}''';

Spec _spec(String orders) => Spec.fromYaml(
  'appwrite: "2.8"\npackage: {name: shop_client}\n'
  'tables:\n  authors:\n    client: false\n  orders:\n$orders',
);

Map<String, String> _generate(String orders) =>
    generate(_spec(orders), Snapshot.fromJson(_snapshot));

String _squashed(String source) => source
    .replaceAll(RegExp(r'\s+'), '')
    .replaceAll(',)', ')')
    .replaceAll(',]', ']');

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (e) => [e.message, ...e.problems.map((p) => p.message)].join('\n'),
    'message',
    contains(fragment),
  ),
);

void main() {
  group('a query with a join', () {
    late String client;
    setUpAll(
      () => client = _squashed(
        _generate(r'''
    operations: [list]
    queries:
      getByAuthorAge:
        joins:
          writer:
            table: authors
            on: author == $id
        where:
          - writer.age >= $minAge
          - or:
              - writer.role == admin
              - total > 10
        orderBy:
          - writer.age: desc
      getByEmail:
        joins:
          writer:
            table: authors
            on: [email == email, author == $id]
            kind: left
        where:
          - writer.$id isNull
''')['lib/src/orders_client.dart']!,
      ),
    );

    test('declares the join as a constant of the client', () {
      expect(
        client,
        allOf(
          contains(
            'staticconst_getByAuthorAgeWriterJoin='
            "Join<OrderDocument,AuthorFields>(table:'authors',"
            r"alias:'writer',on:[('author',r'$id')]);",
          ),
          contains(
            'staticconst_getByEmailWriterJoin='
            "Join<OrderDocument,AuthorFields>(table:'authors',"
            r"alias:'writer',on:[('email','email'),('author',r'$id')],"
            'kind:JoinKind.left);',
          ),
        ),
      );
    });

    test('sends it and filters and sorts by the joined columns', () {
      expect(
        client,
        allOf(
          contains('joins:[_getByAuthorAgeWriterJoin]'),
          contains(
            '_getByAuthorAgeWriterJoin.where('
            'AuthorFields.age.greaterThanEqual(minAge))',
          ),
          contains(
            'Filter.or<OrderDocument>([_getByAuthorAgeWriterJoin.where('
            'AuthorFields.role.equal(AuthorRole.admin)),'
            'OrderFields.total.greaterThan(10)])',
          ),
          contains('_getByAuthorAgeWriterJoin.sort(AuthorFields.age.desc)'),
          contains('_getByEmailWriterJoin.where(AuthorFields.id.isNull())'),
        ),
      );
    });
  });

  group('an aggregate with a join', () {
    late Map<String, String> files;
    setUpAll(
      () => files = _generate(r'''
    operations: [list]
    aggregates:
      countByRole:
        model: OrdersByRole
        joins:
          writer:
            table: authors
            on: author == $id
            kind: left
        groupBy: [writer.role]
        select:
          count: count(*)
          oldest: max(writer.age)
          spread: stddevPop(total)
          bits: bitOr(total)
        orderBy:
          - writer.role: asc
'''),
    );

    test('sends the join and uses the joined columns', () {
      expect(
        _squashed(files['lib/src/orders_client.dart']!),
        allOf(
          contains('_countByRoleWriterJoin.toQuery(),'),
          contains("Query.groupBy(['writer.role'])"),
          contains("Query.max('writer.age','oldest')"),
          contains("Query.stddevPop('total','spread')"),
          contains("Query.bitOr('total','bits')"),
          contains("Query.orderAsc('writer.role')"),
        ),
      );
    });

    test('names the grouped field after the alias, and a left join makes it '
        'optional', () {
      final model = _squashed(files['lib/src/models/orders_by_role.dart']!);
      expect(
        model,
        allOf(
          contains("@MappableField(key:'writer.role')"),
          contains('finalOption<EnumValue<AuthorRole>>writerRole;'),
          contains('finalOption<int>oldest;'),
          contains('finalOption<double>spread;'),
          contains('finalOption<int>bits;'),
          contains("source:'authors.role'"),
        ),
      );
    });
  });

  group('the generator refuses', () {
    test('an alias that is a column of the table', () {
      expect(
        () => _generate(r'''
    operations: [list]
    queries:
      q:
        joins:
          author: {table: authors, on: author == $id}
'''),
        _fails('has a column `author`'),
      );
    });

    test('a table that is not in the spec of the package', () {
      expect(
        () => _generate(r'''
    operations: [list]
    queries:
      q:
        joins:
          w: {table: posts, on: author == $id}
'''),
        _fails('table `posts` is not in the spec of this package'),
      );
    });

    test('columns that never match', () {
      expect(
        () => _generate('''
    operations: [list]
    queries:
      q:
        joins:
          w: {table: authors, on: total == name}
'''),
        _fails('holds a number value and `authors.name` a text one'),
      );
    });

    test('a relationship matched with anything but the id', () {
      expect(
        () => _generate('''
    operations: [list]
    queries:
      q:
        joins:
          w: {table: authors, on: author == email}
'''),
        _fails(r'match it with `$id` of that table'),
      );
    });

    test('an array in `on`', () {
      expect(
        () => _generate('''
    operations: [list]
    queries:
      q:
        joins:
          w: {table: authors, on: email == tags}
'''),
        _fails('holds an array or a geometry'),
      );
    });

    test('a search in a joined column', () {
      expect(
        () => _generate(r'''
    operations: [list]
    queries:
      q:
        joins:
          w: {table: authors, on: author == $id}
        where:
          - w.name search $q
'''),
        _fails('the server searches only in columns of the table itself'),
      );
    });

    test('a join with `by`', () {
      expect(
        () => _spec(r'''
    operations: [list]
    queries:
      q:
        by: $id
        joins:
          w: {table: authors, on: author == $id}
'''),
        throwsA(isA<GenerationException>()),
      );
    });

    test('an unknown kind', () {
      expect(
        () => _spec(r'''
    operations: [list]
    queries:
      q:
        joins:
          w: {table: authors, on: author == $id, kind: right}
'''),
        throwsA(isA<GenerationException>()),
      );
    });

    test('a bitwise function of a column that is not an integer', () {
      expect(
        () => _generate('''
    operations: [list]
    aggregates:
      a:
        model: A
        select:
          x: bitAnd(email)
'''),
        _fails('works on the bits of integers'),
      );
    });

    test('a joined column of an alias that is not joined', () {
      expect(
        () => _generate('''
    operations: [list]
    aggregates:
      a:
        model: A
        groupBy: [w.role]
        select:
          n: count(*)
'''),
        _fails('`w` is not a join of this aggregate'),
      );
    });
  });
}
