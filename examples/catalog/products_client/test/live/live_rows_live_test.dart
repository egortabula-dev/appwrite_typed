// A live list against a real Appwrite server: after every write it shows what
// a read of the same rows gives.
//
// Skipped unless APPWRITE_API_KEY is set. Realtime does not take a key: the
// list is that of a guest, and the rows are written with the key. The test
// makes a database of its own, `frl587_<time>`, and deletes it at the end.
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' show RowList;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:products_client/products_client.dart';

const _endpoint = 'https://appwrite.egortabula.dev/v1';
const _table = 'products';

typedef _Json = Map<String, dynamic>;

/// Writes with the key, past the client: the SDK for an application has no
/// calls for a schema.
class _Server {
  _Server(this._key);

  final String _key;
  final _http = HttpClient();

  Future<_Json> call(String method, String path, [_Json? body]) async {
    final request = await _http.openUrl(method, Uri.parse('$_endpoint$path'));
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', _key)
      ..contentType = ContentType.json;
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    if (response.statusCode >= 300) {
      fail('$method $path: ${response.statusCode} $text');
    }
    return text.isEmpty ? {} : jsonDecode(text) as _Json;
  }

  void close() => _http.close(force: true);
}

/// Counts the requests for rows.
class _CountingTables extends TablesDB {
  _CountingTables(super.client);

  int reads = 0;

  @override
  Future<RowList> listRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
    bool? total,
    int? ttl,
  }) {
    reads++;
    return super.listRows(
      databaseId: databaseId,
      tableId: tableId,
      queries: queries,
      transactionId: transactionId,
      total: total,
      ttl: ttl,
    );
  }
}

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );

  Client guest() => Client().setEndpoint(_endpoint).setProject('testproject');
  final server = _Server(apiKey);
  final database = 'frl587_${DateTime.now().millisecondsSinceEpoch}';
  final rows = '/tablesdb/$database/tables/$_table/rows';
  final realtime = Realtime(guest());
  final counted = _CountingTables(guest());
  // The list and the reads it is compared with are of two clients, so that
  // only the reads of the list are counted.
  final products = ProductsClient(
    tablesDB: counted,
    realtime: realtime,
    databaseId: database,
  );
  final plain = ProductsClient(
    tablesDB: TablesDB(guest()),
    realtime: realtime,
    databaseId: database,
  );

  setUpAll(() async {
    await server.call('POST', '/tablesdb', {
      'databaseId': database,
      'name': 'FRL-587 live test',
    });
    await server.call('POST', '/tablesdb/$database/tables', {
      'tableId': _table,
      'name': _table,
      'rowSecurity': true,
      'columns': [
        {'key': 'title', 'type': 'varchar', 'size': 255, 'required': true},
        {'key': 'sku', 'type': 'varchar', 'size': 64, 'required': true},
        {'key': 'price', 'type': 'double', 'required': true},
        {'key': 'stock', 'type': 'integer', 'required': false, 'default': 0},
        {
          'key': 'kind',
          'type': 'string',
          'format': 'enum',
          'elements': ['physical', 'digital', 'gift-card'],
          'required': false,
          'default': 'physical',
        },
        {
          'key': 'is_active',
          'type': 'boolean',
          'required': false,
          'default': true,
        },
        {
          'key': 'currency',
          'type': 'varchar',
          'size': 3,
          'required': false,
          'default': 'RUB',
        },
        {'key': 'released_at', 'type': 'datetime', 'required': false},
        {
          'key': 'site_url',
          'type': 'string',
          'format': 'url',
          'required': false,
        },
      ],
    });
    for (var i = 0; ; i++) {
      final table = await server.call(
        'GET',
        '/tablesdb/$database/tables/$_table/columns',
      );
      final columns = (table['columns'] as List<dynamic>).cast<_Json>();
      if (columns.length == 9 &&
          columns.every((column) => column['status'] == 'available')) {
        break;
      }
      if (i == 40) fail('the columns are not available');
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  });

  tearDownAll(() async {
    await realtime.disconnect();
    await server.call('DELETE', '/tablesdb/$database');
    server.close();
  });

  final random = Random(587);
  var created = 0;

  /// The columns of a product, of few values, so that many are equal.
  _Json columns() => {
    'price': [0, 0.1, 0.2, 5, 5.5][random.nextInt(5)],
    'stock': random.nextInt(3),
    'is_active': random.nextInt(5) > 0,
    'released_at': '2026-01-0${random.nextInt(3) + 1}T00:00:00.123+00:00',
  };

  Future<String> create([_Json own = const {}]) async {
    final id = 'p${created++}';
    await server.call('POST', rows, {
      'rowId': id,
      'data': {'title': id, 'sku': id, ...columns(), ...own},
      'permissions': ['read("any")'],
    });
    return id;
  }

  Future<List<String>> read(
    List<Sort<ProductDocument>> orderBy,
    int limit,
  ) async => (await plain.getProducts(orderBy: orderBy, limit: limit).run())
      .getOrElse((failure) => fail('$failure'))
      .items
      .map((product) => product.id.value)
      .toList();

  Future<void> until(bool Function() done, String Function() reason) async {
    for (var i = 0; i < 50 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(done(), isTrue, reason: reason());
  }

  final orders = <String, List<Sort<ProductDocument>>>{
    'no order': [],
    'the price, down': [ProductFields.price.desc],
    'the stock, then the newest': [
      ProductFields.stock.asc,
      ProductFields.createdAt.desc,
    ],
    'the day of release, then the price': [
      ProductFields.releasedAt.asc,
      ProductFields.price.asc,
    ],
    'the title, which the database orders': [ProductFields.title.desc],
    'the last change, which an increment does not tell': [
      ProductFields.updatedAt.desc,
    ],
  };

  List<String> ids(LiveRowsState<ProductDocument> state) => [
    for (final product in state.rows) product.id.value,
  ];

  test('the lists show what the server gives, whoever orders them', () async {
    // Arrange
    final known = [for (var i = 0; i < 8; i++) await create()];
    const limit = 5;
    final states = <String, LiveRowsState<ProductDocument>>{};
    final listening = [
      for (final MapEntry(key: name, value: orderBy) in orders.entries)
        products
            .liveProducts(orderBy: orderBy, limit: limit)
            .states
            .listen((state) => states[name] = state),
    ];
    await until(
      () =>
          states.length == orders.length &&
          states.values.every((state) => state.isLoaded),
      () => '$states',
    );

    // Act & Assert
    for (var step = 0; step < 16; step++) {
      final id = known[random.nextInt(known.length)];
      final what = switch (step % 8) {
        0 || 3 => 'create',
        5 => 'delete',
        6 => 'increment',
        _ => 'update',
      };
      switch (what) {
        case 'create':
          known.add(await create());
        case 'delete':
          known.remove(id);
          await server.call('DELETE', '$rows/$id');
        case 'increment':
          await server.call('PATCH', '$rows/$id/stock/increment', {'value': 1});
        case _:
          await server.call('PATCH', '$rows/$id', {'data': columns()});
      }
      for (final MapEntry(key: name, value: orderBy) in orders.entries) {
        final expected = await read(orderBy, limit);
        await until(
          () => ids(states[name]!).toString() == expected.toString(),
          () =>
              'step $step, $what $id, by $name: '
              '${ids(states[name]!)}, the server has $expected',
        );
      }
    }
    for (final subscription in listening) {
      await subscription.cancel();
    }
  });

  test('a list of numbers that is held whole makes no read for an event, and '
      'takes the product out when the `where` of the table does', () async {
    // Arrange
    const shown = {
      'kind': 'digital',
      'is_active': true,
      'released_at': '2026-01-01T00:00:00.000+00:00',
    };
    final cheap = await create({...shown, 'price': 1});
    var state = const LiveRowsState<ProductDocument>.loading();
    final listening = products
        .liveProductsOfKind(
          kind: ProductKind.digital,
          maxPrice: const Some(100),
        )
        .states
        .listen((next) => state = next);
    await until(() => state.isLoaded, () => '$state');
    final reads = counted.reads;

    // Act & Assert
    final dear = await create({...shown, 'price': 50});
    await until(() => ids(state).length == 2, () => '$state');
    expect(ids(state), [cheap, dear]);

    await server.call('PATCH', '$rows/$cheap', {
      'data': {'price': 60},
    });
    await until(() => ids(state).last == cheap, () => '$state');

    await server.call('PATCH', '$rows/$dear', {
      'data': {'is_active': false},
    });
    await until(() => ids(state).length == 1, () => '$state');

    await server.call('DELETE', '$rows/$cheap');
    await until(() => ids(state).isEmpty, () => '$state');
    expect(counted.reads, reads);
    await listening.cancel();
  });

  test('a full list fills up after a deletion, shows more when asked, and a '
      'row the guest may no longer read goes with a refresh', () async {
    // Arrange
    final orderBy = [ProductFields.price.asc];
    final list = products.liveProducts(orderBy: orderBy, limit: 2);
    var state = const LiveRowsState<ProductDocument>.loading();
    final listening = list.states.listen((next) => state = next);
    await until(() => state.isLoaded, () => '$state');
    expect(state.hasMore, isTrue);

    // Act & Assert
    await server.call('DELETE', '$rows/${ids(state).first}');
    final filled = await read(orderBy, 2);
    await until(() => '${ids(state)}' == '$filled', () => '$state');

    expect(await list.showMore(1), const Right<WatchReadFailed, Unit>(unit));
    expect(ids(state), await read(orderBy, 3));

    final hidden = ids(state).first;
    await server.call('PATCH', '$rows/$hidden', {'permissions': <String>[]});
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(ids(state), contains(hidden), reason: 'the server sends no event');
    await list.refresh();
    expect(ids(state), isNot(contains(hidden)));

    await server.call('PATCH', '$rows/$hidden', {
      'permissions': ['read("any")'],
    });
    await until(() => ids(state).contains(hidden), () => '$state');
    await listening.cancel();
  });
}
