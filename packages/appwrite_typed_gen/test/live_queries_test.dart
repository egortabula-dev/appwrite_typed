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
    {"key": "author", "type": "relationship", "relatedTable": "authors",
     "relationType": "manyToOne", "side": "parent"}
  ]}
 ],
 "indexes": {}}''';

Map<String, String> _generate(String orders, {String target = ''}) => generate(
  Spec.fromYaml(
    'appwrite: "2.8"\npackage: {name: shop_client$target}\n'
    'tables:\n  authors:\n    client: false\n  orders:\n$orders',
  ),
  Snapshot.fromJson(_snapshot),
);

String _client(String orders) =>
    _generate(orders)['lib/src/orders_client.dart']!
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(',)', ')')
        .replaceAll(',]', ']');

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (e) => [
      e.message,
      for (final problem in e.problems) '${problem.hint}',
    ].join('\n'),
    'message',
    contains(fragment),
  ),
);

/// The client with the live query [lines].
String _query(String lines) =>
    '    operations: [list, watch]\n'
    '    liveQueries:\n      liveSome:\n$lines';

void main() {
  test('`live` gives a list of any rows, which keeps to the `where` of the '
      'table', () {
    final client = _client(
      '    operations: [list, watch, live]\n    where: [status != paid]\n',
    );

    expect(
      client,
      allOf(
        contains(
          'LiveRows<OrderDocument>liveOrders({'
          'List<ColumnFilter<OrderDocument>>where=const[],'
          'List<Sort<OrderDocument>>orderBy=const[],intlimit=25,'
          'Option<Duration>refreshEvery=constOption.none(),})=>'
          'liveRows<OrderDocument,OrderDocument>(',
        ),
        contains('where:[..._where,...where],orderBy:orderBy,limit:limit'),
      ),
    );
  });

  test('a list is observed under its own name, and so are the repeats of its '
      'reads', () {
    final client = _client('    operations: [list, watch, live]\n');
    const call =
        "constClientCall(client:'OrdersClient',method:'liveOrders',"
        "targetKind:CallTargetKind.table,target:'orders')";

    expect(client, contains(').observed(_observer,$call)'));
    expect(
      client,
      contains(
        '.retried(_retry,_observer,$call,within:_timeout)'
        '.timedOut(_timeout,GetOrdersTimedOut.new)',
      ),
    );
  });

  test('a model with relationships is not decoded from an event', () {
    const columns = '    columns: [status, total, note]\n';

    expect(
      _client('    operations: [list, watch, live]\n'),
      contains('decodesEvents:false'),
    );
    expect(
      _client('    operations: [list, watch, live]\n$columns'),
      contains('decodesEvents:true'),
    );
  });

  test('a live query is a method with the parameters of its filters', () {
    final files = _generate(
      _query(r'''
        doc: The orders of at least [least].
        where:
          - total >= $least
          - note == $?note
          - or:
              - status == paid
              - note startsWith 'x'
        orderBy:
          - total: desc
          - $createdAt
        limit: 50
'''),
    );
    final client = files['lib/src/orders_client.dart']!;
    final squashed = client
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(',)', ')')
        .replaceAll(',]', ']');

    expect(client, contains('/// The orders of at least [least].'));
    expect(client, isNot(contains('liveOrders')));
    expect(
      squashed,
      allOf(
        contains(
          'LiveRows<OrderDocument>liveSome({requiredintleast,'
          'Option<String>note=constOption.none(),intlimit=50,'
          'Option<Duration>refreshEvery=constOption.none(),})',
        ),
        contains(
          'where:[OrderFields.total.greaterThanEqual(least),'
          'if(notecaseSome(value:finalnote))OrderFields.note.equal(note),'
          'Filter.or<OrderDocument>([OrderFields.status.equal('
          "OrderStatus.paid),OrderFields.note.startsWith('x')])]",
        ),
        contains(
          'orderBy:[OrderFields.total.desc,OrderFields.createdAt.asc]',
        ),
      ),
    );
  });

  test('leaves an empty column out of what differs from a value, where '
      'databases disagree', () {
    expect(
      _client(_query("        where: [note != 'x', status != paid]\n")),
      contains(
        "where:[EventFilter.and([OrderFields.note.notEqual('x'),"
        'OrderFields.note.isNotNull()]),'
        'OrderFields.status.notEqual(OrderStatus.paid)]',
      ),
    );
  });

  test('a live query needs neither filters nor an order', () {
    expect(
      _client(_query('        limit: 5\n')),
      contains('where:[],orderBy:[],limit:limit'),
    );
  });

  group('refuses', () {
    for (final (what, orders, message) in [
      (
        '`live` without `watch`',
        '    operations: [list, live]\n',
        '`live` keeps a list up to date by the events of Realtime, and this '
            'needs `list` and `watch` in `operations`.',
      ),
      (
        'live queries without `list`',
        '    operations: [get, watch]\n'
            '    liveQueries: {liveSome: {limit: 5}}\n',
        '`liveQueries` keep a list up to date',
      ),
      (
        'a list of a table of one row',
        '    row: global\n    operations: [get, watch, live]\n',
        'Follow the row with `watch`.',
      ),
      (
        'live queries of a table without a client',
        '    client: false\n    liveQueries: {liveSome: {limit: 5}}\n',
        'cannot be combined with `operations`, `queries`, `streams` or '
            '`liveQueries`',
      ),
      (
        'a name that is not one of a method',
        '    operations: [list, watch]\n'
            '    liveQueries: {LiveSome: {limit: 5}}\n',
        'named in lowerCamelCase',
      ),
      (
        'a random order',
        _query('        orderBy: [random]\n'),
        'a random order has no place for a new row',
      ),
      (
        'a filter by a related row',
        _query("        where: [author.name == 'x']\n"),
        '`author.name` is a column of another row. A change there sends no '
            'event of `orders`',
      ),
      (
        'a filter by a related row in a group',
        _query(
          "        where: [{or: [author.name == 'x', total > 1]}]\n",
        ),
        '`author.name` is a column of another row',
      ),
      (
        'an order by a related row',
        _query('        orderBy: [author.name]\n'),
        '`author.name` is a column of another row',
      ),
      (
        'a shape of its own',
        _query('        model: OrderName\n        columns: [note]\n'),
        'gives the row model of the table',
      ),
      (
        'a window wider than the runtime takes',
        _query('        limit: 1001\n'),
        'from 1 to 1000',
      ),
      (
        'a parameter the method has',
        _query('        where: [total == \$limit]\n'),
        r'parameter `$limit` has the name of a parameter the method takes',
      ),
      (
        'two methods of one name',
        '    operations: [list, watch, live]\n'
            '    liveQueries: {liveOrders: {limit: 5}}\n',
        'two methods of the client would be named `liveOrders`',
      ),
    ]) {
      test(what, () {
        expect(() => _generate(orders), _fails(message));
      });
    }

    test('a list in a package for a server', () {
      expect(
        () => _generate(
          '    operations: [list, live]\n',
          target: ', target: server',
        ),
        _fails('needs `list` and `watch`'),
      );
      expect(
        () => _generate(
          '    operations: [list, watch, live]\n',
          target: ', target: server',
        ),
        _fails('keep lists of them `live`'),
      );
    });
  });
}
