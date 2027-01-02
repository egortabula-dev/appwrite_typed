import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.8",
 "tables": [
  {"$id": "authors", "columns": [
    {"key": "name", "type": "varchar", "size": 64, "required": true}
  ]},
  {"$id": "orders", "columns": [
    {"key": "status", "type": "string", "format": "enum",
     "elements": ["paid", "unpaid"], "required": true},
    {"key": "total", "type": "integer", "required": false},
    {"key": "note", "type": "varchar", "size": 64, "required": false},
    {"key": "tags", "type": "varchar", "size": 16, "array": true,
     "required": false},
    {"key": "author", "type": "relationship", "relatedTable": "authors",
     "relationType": "manyToOne", "side": "parent"}
  ]}
 ],
 "indexes": {}}''';

Map<String, String> _generate(String orders) => generate(
  Spec.fromYaml(
    'appwrite: "2.8"\npackage: {name: shop_client}\n'
    'tables:\n  authors:\n    client: false\n  orders:\n$orders',
  ),
  Snapshot.fromJson(_snapshot),
);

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
  group('a named stream', () {
    late String client;
    setUpAll(
      () => client = _squashed(
        _generate(r'''
    operations: [list, watch]
    where: [status != paid]
    streams:
      watchBigOrders:
        doc: Watches the orders of at least [least].
        where:
          - total >= $least
          - note == $?note
      watchMarked:
        where:
          - or:
              - note isNull
              - total < 10
''')['lib/src/orders_client.dart']!,
      ),
    );

    test('is a method with the parameters of its filters', () {
      expect(
        client,
        allOf(
          contains(
            'Stream<RowEventResult<OrderId,OrderEventDocument>>watchBigOrders({'
            'requiredintleast,Option<String>note=constOption.none(),})',
          ),
          contains(
            '_watchOrders(where:[OrderFields.total.greaterThanEqual(least),'
            'if(notecaseSome(value:finalnote))OrderFields.note.equal(note)])',
          ),
        ),
      );
    });

    test('joins a group as realtime does', () {
      expect(
        client,
        contains(
          '_watchOrders(where:[EventFilter.or([OrderFields.note.isNull(),'
          'EventFilter.and([OrderFields.total.lessThan(10),'
          'OrderFields.total.isNotNull()])])])',
        ),
      );
    });

    test('watches through the private stream, which keeps to the `where` '
        'of the table, and is reported to the observer once', () {
      expect(
        client,
        allOf(
          contains(
            'watchOrders({List<EventFilter<OrderDocument>>where=const[],})'
            '=>_watchOrders(where:where).observed(',
          ),
          contains('matches:_matchesWhere'),
          contains("method:'watchBigOrders'"),
        ),
      );
      expect(
        RegExp(r'_watchOrders\(where:\[').allMatches(client),
        hasLength(2),
      );
    });

    test('the doc of the spec comes first', () {
      expect(client, contains('///Watchestheordersofatleast[least].'));
      expect(client, contains('///Watchestheordersselectedby`watchMarked`.'));
    });
  });

  test('leaves out a row without a value where realtime would let it in', () {
    final client = _squashed(
      _generate(r'''
    operations: [list, watch]
    streams:
      watchSmall:
        where:
          - total < $most
          - note != 'x'
          - total <= 5
          - status != paid
          - total > 1
''')['lib/src/orders_client.dart']!,
    );

    expect(
      client,
      contains(
        '_watchOrders(where:['
        'EventFilter.and([OrderFields.total.lessThan(most),'
        'OrderFields.total.isNotNull()]),'
        "EventFilter.and([OrderFields.note.notEqual('x'),"
        'OrderFields.note.isNotNull()]),'
        'EventFilter.and([OrderFields.total.lessThanEqual(5),'
        'OrderFields.total.isNotNull()]),'
        'OrderFields.status.notEqual(OrderStatus.paid),'
        'OrderFields.total.greaterThan(1)])',
      ),
    );
  });

  test('without streams the stream of the table watches by itself', () {
    final client = _squashed(
      _generate(
        '    operations: [list, watch]\n',
      )['lib/src/orders_client.dart']!,
    );

    expect(client, isNot(contains('_watchOrders')));
    expect(client, contains('})=>watchRows('));
  });

  group('is refused', () {
    void refused(String fragment, String orders) =>
        expect(() => _generate(orders), _fails(fragment));

    String stream(String where) =>
        '    operations: [list, watch]\n    streams:\n      watchSome:\n'
        '        where: [$where]\n';

    test('without `watch` among the operations', () {
      refused(
        'they need `watch` in `operations`',
        '    operations: [list]\n    streams:\n      watchSome:\n'
            '        where: [total > 1]\n',
      );
    });

    test('with `client: false`', () {
      refused(
        'cannot be combined with `operations`, `queries`, `streams` or '
            '`liveQueries`',
        '    client: false\n    streams:\n      watchSome:\n'
            '        where: [total > 1]\n',
      );
    });

    test('without `where`', () {
      refused(
        'needs `where`',
        '    operations: [list, watch]\n    streams:\n      watchSome:\n'
            '        doc: Every order.\n',
      );
    });

    test('with an order or a limit', () {
      refused(
        'unknown key `orderBy`',
        '    operations: [list, watch]\n    streams:\n      watchSome:\n'
            '        where: [total > 1]\n        orderBy: [total]\n',
      );
    });

    test('with a name that is not lowerCamelCase', () {
      refused(
        'named in lowerCamelCase',
        '    operations: [list, watch]\n    streams:\n      WatchSome:\n'
            '        where: [total > 1]\n',
      );
    });

    test('with a name another method has', () {
      refused(
        'two methods of the client would be named `watchOrders`',
        '    operations: [list, watch]\n    streams:\n      watchOrders:\n'
            '        where: [total > 1]\n',
      );
      refused(
        'two methods of the client would be named `getAllOrders`',
        '    operations: [list, watch]\n    streams:\n      getAllOrders:\n'
            '        where: [total > 1]\n',
      );
    });

    test('with a word of Dart for a name', () {
      refused(
        '`switch` is a word of Dart',
        '    operations: [list, watch]\n    streams:\n      switch:\n'
            '        where: [total > 1]\n',
      );
    });

    test('comparing text by order', () {
      refused('Realtime orders text byte by byte', stream("note > 'a'"));
    });

    test('with an operator realtime does not take', () {
      refused(
        'Realtime does not take `startsWith`',
        stream("note startsWith 'a'"),
      );
      refused('Realtime does not take `between`', stream('total between 1 9'));
    });

    test('by a column of a related row, the relationship or an array', () {
      refused(
        'an event carries only the columns of the row itself',
        stream("author.name == 'x'"),
      );
      refused(
        'an event carries only the columns of the row itself',
        stream("{or: [total > 1, author.name == 'x']}"),
      );
      refused(
        'a stream filters by columns that hold one value',
        stream(
          'author isNull',
        ),
      );
      refused(
        'a stream filters by columns that hold one value',
        stream("tags == 'x'"),
      );
    });
  });
}
