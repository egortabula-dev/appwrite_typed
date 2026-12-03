// The `where` of the table in the spec: `is_active == true` and
// `released_at isNotNull`. Every read keeps to it.

import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:products_client/products_client.dart';

class _MockTablesDB extends Mock implements TablesDB {}

class _MockRealtime extends Mock implements Realtime {}

const Map<String, dynamic> _shown = {
  'title': 'Tea',
  'sku': 'T-1',
  'price': 10,
  'stock': 3,
  'kind': 'physical',
  'is_active': true,
  'currency': 'RUB',
  'released_at': '2026-11-01T10:00:00.000+00:00',
};
final Map<String, dynamic> _inactive = {..._shown, 'is_active': false};
final Map<String, dynamic> _unreleased = {..._shown, 'released_at': null};

const _date = '2026-11-01T10:00:00.000+00:00';

Row _row(Map<String, dynamic> data) => Row(
  $id: 'p1',
  $sequence: '1',
  $tableId: 'products',
  $databaseId: 'db',
  $createdAt: _date,
  $updatedAt: _date,
  $permissions: const [],
  data: data,
);

void main() {
  late _MockTablesDB tablesDB;
  late _MockRealtime realtime;
  late ProductsClient products;

  final where = [
    Query.equal('is_active', true),
    Query.isNotNull('released_at'),
  ];

  setUp(() {
    tablesDB = _MockTablesDB();
    realtime = _MockRealtime();
    products = ProductsClient(
      tablesDB: tablesDB,
      databaseId: 'db',
      realtime: realtime,
    );
  });

  group('a read by id', () {
    void answer(Map<String, dynamic> data) => when(
      () => tablesDB.getRow(
        databaseId: any(named: 'databaseId'),
        tableId: any(named: 'tableId'),
        rowId: any(named: 'rowId'),
        queries: any(named: 'queries'),
      ),
    ).thenAnswer((_) async => _row(data));

    test('gives a row that matches', () async {
      answer(_shown);
      final product = await products
          .getProduct(productId: const ProductId('p1'))
          .run();
      expect(product.map((p) => p.title), const Right<Object, String>('Tea'));
    });

    for (final (what, data) in [
      ('not active', _inactive),
      ('not released', _unreleased),
    ]) {
      test('does not find a row that is $what', () async {
        answer(data);
        const id = ProductId('p1');
        expect(
          (await products.getProduct(productId: id).run())
              .getLeft()
              .toNullable(),
          isA<GetProductNotFound>(),
        );
        expect(
          (await products.getProductCard(productId: id).run())
              .getLeft()
              .toNullable(),
          isA<GetProductNotFound>(),
        );
      });
    }

    test('asks for the columns it checks', () async {
      answer(_shown);
      await products.getProductCard(productId: const ProductId('p1')).run();
      verify(
        () => tablesDB.getRow(
          databaseId: 'db',
          tableId: 'products',
          rowId: 'p1',
          queries: [
            Query.select(['title', 'price', 'is_active', 'released_at']),
          ],
        ),
      ).called(1);
    });
  });

  test('a list sends it before the filters of the call', () async {
    when(
      () => tablesDB.listRows(
        databaseId: any(named: 'databaseId'),
        tableId: any(named: 'tableId'),
        queries: any(named: 'queries'),
        total: any(named: 'total'),
        ttl: any(named: 'ttl'),
      ),
    ).thenAnswer((_) async => RowList(total: 0, rows: const []));

    await products.getProducts(where: [ProductFields.stock.equal(1)]).run();
    await products.getProductCards().run();

    final sent = verify(
      () => tablesDB.listRows(
        databaseId: 'db',
        tableId: 'products',
        queries: captureAny(named: 'queries'),
        total: true,
      ),
    ).captured;
    expect(sent, [
      [
        Query.select(['*']),
        ...where,
        Query.equal('stock', 1),
        Query.limit(25),
      ],
      [
        Query.select(['title', 'price']),
        ...where,
        Query.limit(25),
      ],
    ]);
  });

  test('an aggregate sends it', () async {
    when(
      () => tablesDB.createQuery(
        databaseId: any(named: 'databaseId'),
        tableId: any(named: 'tableId'),
        queries: any(named: 'queries'),
      ),
    ).thenAnswer(
      (_) async => RowList(
        total: 1,
        rows: [
          _row({'count': 7}),
        ],
      ),
    );

    final stats = await products.getCatalogStats().run();

    expect(stats.map((s) => s.count), const Right<Object, int>(7));
    verify(
      () => tablesDB.createQuery(
        databaseId: 'db',
        tableId: 'products',
        queries: [...where, Query.count('*', 'count')],
      ),
    ).called(1);
  });

  test('a product taken off sale leaves the stream as a deletion', () async {
    final source = StreamController<RealtimeMessage>.broadcast();
    when(
      () => realtime.subscribe(any(), queries: any(named: 'queries')),
    ).thenAnswer(
      (_) => RealtimeSubscription(
        close: () async {},
        unsubscribe: () async {},
        update: ({channels, queries}) async {},
        channels: const [],
        queries: const [],
        controller: source,
      ),
    );
    final got = <String>[];
    final listening = products.watchProducts().listen(
      (result) => got.add(
        result.match((e) => '$e', (event) => '${event.runtimeType}'),
      ),
    );
    await pumpEventQueue();

    for (final (kind, data) in [
      ('create', _unreleased),
      ('update', _shown),
      ('update', _inactive),
    ]) {
      source.add(
        RealtimeMessage(
          events: ['tablesdb.db.tables.products.rows.p1.$kind'],
          payload: {
            r'$id': 'p1',
            r'$createdAt': _date,
            r'$updatedAt': _date,
            ...data,
          },
          channels: const [],
          timestamp: _date,
        ),
      );
    }
    await pumpEventQueue();
    await listening.cancel();

    expect(got, [startsWith('RowUpdated<'), startsWith('RowDeleted<')]);
  });
}
