// The generated server client against the test server, through
// dart_appwrite, as a function would use it.
//
// Skipped unless APPWRITE_API_KEY is set. The client takes the database as a
// parameter, so the test makes a database of its own, `frl388_<random>`, with
// the `products` and `stores` tables of the snapshot, and deletes it at the
// end, with every transaction that was not there before it: the server
// keeps them after they end.
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';
import 'dart:math';

import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart' as enums;
import 'package:fpdart/fpdart.dart';
import 'package:products_server/products_server.dart';
import 'package:test/test.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

final String _database =
    'frl388_${Random().nextInt(1 << 32).toRadixString(36)}';
const _table = 'products';
const _stores = 'stores';

const _moscow = GeoPoint(longitude: 37.62, latitude: 55.75);
const _petersburg = GeoPoint(longitude: 30.32, latitude: 59.94);
const _kazan = GeoPoint(longitude: 49.12, latitude: 55.79);

/// A square of 2 by 2 degrees around [center], closed.
GeoPolygon _around(GeoPoint center) {
  GeoPoint at(double dx, double dy) => GeoPoint(
    longitude: center.longitude + dx,
    latitude: center.latitude + dy,
  );
  return GeoPolygon([
    [at(-1, -1), at(1, -1), at(1, 1), at(-1, 1), at(-1, -1)],
  ]);
}

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

void main() {
  late TablesDB tables;
  var databaseMade = false;

  final before = <TransactionId>{};

  setUpAll(() async {
    if (_key == null) return;
    final server = AppwriteServer.connect(
      endpoint: _endpoint,
      project: _project,
      apiKey: _key!,
    );
    tables = TablesDB(server.client);
    before.addAll(
      (await _value(
        TransactionsClient(tablesDB: tables).list(limit: 100),
      )).items.map((transaction) => transaction.id),
    );
    await tables.create(databaseId: _database, name: 'FRL-388 live test');
    databaseMade = true;
    await tables.createTable(
      databaseId: _database,
      tableId: _table,
      name: 'products',
    );
    await _columns(tables);
    await tables.createTable(
      databaseId: _database,
      tableId: _stores,
      name: 'stores',
    );
    await _storeColumns(tables);
  });

  tearDownAll(() async {
    if (databaseMade) await tables.delete(databaseId: _database);
    if (_key == null) return;
    final transactions = TransactionsClient(tablesDB: tables);
    final after = await _value(transactions.list(limit: 100));
    for (final transaction in after.items) {
      if (!before.contains(transaction.id)) {
        await transactions.delete(transaction.id).run();
      }
    }
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    late ProductsClient products;

    setUp(() {
      products = ProductsClient(tablesDB: tables, databaseId: _database);
    });

    test('creates, reads, finds, changes, counts and deletes rows', () async {
      // Act & Assert: create, with the defaults of the server
      final tea = await _value(
        products.createProduct(
          payload: const ProductCreatePayload(
            title: 'Tea',
            sku: 'T-1',
            price: 4.5,
            kind: ProductKind.giftCard,
          ),
          productId: const Some(ProductId('tea')),
          permissions: Some(RowPermissions.readOnly()),
        ),
      );
      expect(tea.stock, 0);
      expect(tea.currency, 'RUB');
      await _value(
        products.createProduct(
          payload: const ProductCreatePayload(
            title: 'Cup',
            sku: 'C-1',
            price: 12,
          ),
          productId: const Some(ProductId('cup')),
        ),
      );

      // Act & Assert: read by id and by the unique column
      expect(
        (await _value(
          products.getProduct(productId: const ProductId('tea')),
        )).kind,
        const KnownValue(ProductKind.giftCard),
      );
      expect(
        (await _value(
          products.getProductBySku(sku: 'C-1'),
        )).map((product) => product.id),
        const Some(ProductId('cup')),
      );
      expect(await _value(products.getProductBySku(sku: 'none')), isA<None>());

      // Act & Assert: a named query and a list
      expect(
        (await _value(
          products.getProductsOfKind(kind: ProductKind.physical),
        )).items.map((product) => product.title),
        ['Cup'],
      );
      expect((await _value(products.getProducts())).total, const Some(2));

      // Act & Assert: update, operators, counters, upsert
      await _value(
        products.updateProduct(
          productId: const ProductId('cup'),
          payload: const ProductUpdatePayload(title: Some('Big cup')),
          operators: [ProductOperators.price.multiply(2)],
        ),
      );
      final cup = await _value(
        products.incrementProduct(
          productId: const ProductId('cup'),
          column: ProductFields.stock,
          by: 5,
        ),
      );
      expect(cup.title, 'Big cup');
      expect(cup.price, 24);
      expect(cup.stock, 5);
      expect(
        (await _value(
          products.decrementProduct(
            productId: const ProductId('cup'),
            column: ProductFields.stock,
            by: 2,
          ),
        )).stock,
        3,
      );
      await _value(
        products.upsertProduct(
          productId: const ProductId('pen'),
          payload: const ProductCreatePayload(
            title: 'Pen',
            sku: 'P-1',
            price: 1,
          ),
        ),
      );

      // Act & Assert: an aggregate
      expect((await _value(products.getCatalogStats())).count, 3);

      // Act & Assert: delete, and the failure of a row that is gone
      await _value(products.deleteProduct(productId: const ProductId('pen')));
      expect(
        (await products.getProduct(productId: const ProductId('pen')).run())
            .getLeft()
            .toNullable(),
        isA<GetProductNotFound>(),
      );
      expect(
        (await products
                .createProduct(
                  payload: const ProductCreatePayload(
                    title: 'Tea',
                    sku: 'T-2',
                    price: 1,
                  ),
                  productId: const Some(ProductId('tea')),
                )
                .run())
            .getLeft()
            .toNullable(),
        isA<CreateProductAlreadyExists>(),
      );
    });

    test('writes, changes and deletes many rows in one request', () async {
      ProductDraft draft(int i, {String prefix = 'B'}) => ProductDraft(
        payload: ProductCreatePayload(
          title: 'Bulk $prefix$i',
          sku: '$prefix-$i',
          price: 1,
          kind: i.isEven ? ProductKind.digital : ProductKind.physical,
        ),
        id: Some(ProductId('${prefix.toLowerCase()}$i')),
      );
      final bulk = [ProductFields.sku.startsWith('B-')];
      Future<int> count(List<Filter<ProductDocument>> where) async =>
          (await _value(
            products.getProducts(where: where, limit: 1),
          )).total.getOrElse(() => -1);

      // Act & Assert: a hundred rows, the limit of the server
      final created = await _value(
        products.createProducts(rows: [for (var i = 0; i < 100; i++) draft(i)]),
      );
      expect(created.items, hasLength(100));
      expect(created.total, const Some(100));
      expect(created.failures, isEmpty);

      // Act & Assert: the server refuses 101 rows itself
      final extra = [
        for (var i = 0; i < 101; i++) draft(i, prefix: 'X').toRow(),
      ];
      await expectLater(
        tables.createRows(databaseId: _database, tableId: _table, rows: extra),
        throwsA(isA<AppwriteException>().having((e) => e.code, 'code', 400)),
      );
      await expectLater(
        tables.upsertRows(databaseId: _database, tableId: _table, rows: extra),
        throwsA(isA<AppwriteException>().having((e) => e.code, 'code', 400)),
      );
      expect(
        (await products
                .createProducts(rows: extra.map((_) => draft(0)).toList())
                .run())
            .getLeft()
            .toNullable(),
        isA<CreateProductsTooManyRows>(),
      );

      // Act & Assert: a taken id or a taken value fails the whole batch
      final taken = await products
          .createProducts(
            rows: [
              draft(1, prefix: 'Y'),
              draft(0),
            ],
          )
          .run();
      expect(taken.getLeft().toNullable(), isA<CreateProductsAlreadyExists>());
      final twins = await products
          .createProducts(
            rows: [
              draft(1, prefix: 'Y'),
              draft(1, prefix: 'Y'),
            ],
          )
          .run();
      expect(twins.getLeft().toNullable(), isA<CreateProductsAlreadyExists>());
      expect(await count([ProductFields.sku.startsWith('Y-')]), 0);
      final repeated = await products
          .createProducts(
            rows: [
              draft(2, prefix: 'Z'),
              ProductDraft(
                payload: const ProductCreatePayload(
                  title: 'Twin',
                  sku: 'B-0',
                  price: 1,
                ),
              ),
            ],
          )
          .run();
      expect(
        repeated.getLeft().toNullable(),
        isA<CreateProductsUniqueViolation>(),
      );
      expect(await count([ProductFields.sku.startsWith('Z-')]), 0);

      // Act & Assert: upsert of new, changed and unchanged rows
      final upserted = await _value(
        products.upsertProducts(
          rows: [
            for (var i = 100; i < 150; i++) draft(i),
            ProductDraft(
              payload: const ProductCreatePayload(
                title: 'Bulk B0 again',
                sku: 'B-0',
                price: 1,
                kind: ProductKind.digital,
              ),
              id: const Some(ProductId('b0')),
            ),
            draft(1),
          ],
        ),
      );
      // Appwrite 2.8 leaves out the unchanged row; 2.7 sent it too.
      expect(upserted.items, hasLength(51));
      expect(upserted.total, const Some(51));
      expect(
        upserted.items.map((row) => row.id),
        isNot(contains(const ProductId('b1'))),
      );
      expect(
        (await _value(
          products.getProduct(productId: const ProductId('b0')),
        )).title,
        'Bulk B0 again',
      );
      expect(await count(bulk), 150);
      // A repeated id is refused when the row changes; on Appwrite 2.8 the
      // same unchanged row twice is skipped instead and answers nothing.
      final twice = await products
          .upsertProducts(
            rows: [
              draft(1, prefix: 'C'),
              draft(1, prefix: 'C'),
            ],
          )
          .run();
      expect(twice.getLeft().toNullable(), isA<UpsertProductsAlreadyExists>());
      final same = await _value(
        products.upsertProducts(rows: [draft(1), draft(1)]),
      );
      expect(same.items, isEmpty);

      // Act & Assert: the answer of an update holds a batch, the total all
      final raw = await tables.updateRows(
        databaseId: _database,
        tableId: _table,
        data: {'stock': 7},
        queries: filterQueries(bulk),
      );
      expect(raw.rows, hasLength(100));
      expect(raw.total, 150);
      expect(
        await _value(
          products.updateProducts(
            payload: const ProductUpdatePayload(isActive: Some(false)),
            operators: [ProductOperators.price.multiply(3)],
            where: [...bulk, ProductFields.kind.equal(ProductKind.digital)],
          ),
        ),
        75,
      );
      final changed = await _value(
        products.getProduct(productId: const ProductId('b2')),
      );
      expect(changed.isActive, isFalse);
      expect(changed.price, 3);
      expect(changed.stock, 7);
      expect(
        (await _value(
          products.getProduct(productId: const ProductId('b3')),
        )).isActive,
        isTrue,
      );
      expect(
        await _value(
          products.updateProducts(
            permissions: Some(RowPermissions.readOnly()),
            where: [ProductFields.sku.equal('B-3')],
          ),
        ),
        1,
      );
      expect(
        (await tables.getRow(
          databaseId: _database,
          tableId: _table,
          rowId: 'b3',
        )).$permissions,
        ['read("any")'],
      );

      // Act & Assert: delete by a filter, then every row
      expect(
        await _value(
          products.deleteProducts(
            where: [...bulk, ProductFields.kind.equal(ProductKind.physical)],
          ),
        ),
        75,
      );
      expect(await count(bulk), 75);
      final all = await count(const []);
      expect(await _value(products.deleteProducts()), all);
      expect(await count(const []), 0);
    });

    test('commits a transaction of several steps, and rolls back one that '
        'fails', () async {
      // Arrange
      final transactions = TransactionsClient(tablesDB: tables);
      const a = ProductId('tx-a');
      const b = ProductId('tx-b');
      Future<Option<int>> stockOf(ProductId id) async =>
          (await products.getProduct(productId: id).run()).match(
            (_) => const None(),
            (product) => Some(product.stock),
          );

      // Act: two rows and a counter in one request
      await _value(
        transactions.commit([
          products.operations.createProduct(
            productId: a,
            payload: const ProductCreatePayload(
              title: 'A',
              sku: 'TX-A',
              price: 1,
            ),
            permissions: const [],
          ),
          products.operations.createProduct(
            productId: b,
            payload: const ProductCreatePayload(
              title: 'B',
              sku: 'TX-B',
              price: 1,
              stock: 2,
            ),
            permissions: const [],
          ),
          products.operations.incrementProduct(
            productId: a,
            column: ProductFields.stock,
            by: 3,
          ),
        ]),
      );

      // Assert
      expect(await stockOf(a), const Some(3));
      expect(await stockOf(b), const Some(2));

      // Act: staged calls, and a body that fails after them
      final failed = await transactions
          .run<String, Unit>(
            body: (id) => products
                .staged(id)
                .deleteProduct(productId: a)
                .mapLeft((failure) => '$failure')
                .flatMap((_) => TaskEither.left('stop')),
            onException: (exception) => '$exception',
          )
          .run();

      // Assert: rolled back, nothing applied
      expect(failed, const Left<String, Unit>('stop'));
      expect(await stockOf(a), const Some(3));

      // Act: the same steps, committed
      await _value(
        transactions.run<String, Unit>(
          body: (id) {
            final staged = products.staged(id);
            return staged
                .deleteProduct(productId: a)
                .mapLeft((failure) => '$failure')
                .flatMap(
                  (_) => staged
                      .updateProduct(
                        productId: b,
                        payload: const ProductUpdatePayload(title: Some('B2')),
                      )
                      .mapLeft((failure) => '$failure'),
                );
          },
          onException: (exception) => '$exception',
        ),
      );

      // Assert
      expect(await stockOf(a), const None());
      expect((await _value(products.getProduct(productId: b))).title, 'B2');
      await _value(products.deleteProduct(productId: b));
    });

    test('reads and replaces the permissions of a row', () async {
      // Arrange: a row made with an API key and no permissions has none
      const id = ProductId('perm');
      await _value(
        products.createProduct(
          payload: const ProductCreatePayload(title: 'P', sku: 'P-1', price: 1),
          productId: const Some(id),
        ),
      );
      expect(await _value(products.getProductPermissions(productId: id)), []);
      final before = await tables.getRow(
        databaseId: _database,
        tableId: _table,
        rowId: id.value,
      );

      // Act
      final kept = await _value(
        products.setProductPermissions(
          productId: id,
          permissions: [
            Permission.read(Role.any()),
            Permission.write(Role.user('u1')),
            Permission.read(Role.user('u2', 'verified')),
            Permission.update(Role.team('t1', 'owner')),
            Permission.delete(Role.label('vip')),
            Permission.read(Role.any()),
          ],
        ),
      );

      // Assert: `write` is kept as update and delete, a repeat once, in order
      const expected = [
        'read("any")',
        'update("user:u1")',
        'delete("user:u1")',
        'read("user:u2/verified")',
        'update("team:t1/owner")',
        'delete("label:vip")',
      ];
      expect(kept, expected);
      expect(
        await _value(products.getProductPermissions(productId: id)),
        expected,
      );
      final after = await tables.getRow(
        databaseId: _database,
        tableId: _table,
        rowId: id.value,
      );
      expect(after.data['title'], 'P');
      expect(after.data['sku'], 'P-1');
      expect(after.$updatedAt, isNot(before.$updatedAt));

      // Act & Assert: what the server refuses, and an empty list
      for (final permissions in [
        [Permission.create(Role.any())],
        ['read("nobody")'],
      ]) {
        expect(
          (await products
                  .setProductPermissions(
                    productId: id,
                    permissions: permissions,
                  )
                  .run())
              .getLeft()
              .toNullable(),
          isA<SetProductPermissionsRejected>(),
        );
      }
      expect(
        await _value(
          products.setProductPermissions(productId: id, permissions: const []),
        ),
        [],
      );
      expect(await _value(products.getProductPermissions(productId: id)), []);

      // Act & Assert: a row that is not there
      const gone = ProductId('gone');
      expect(
        (await products.getProductPermissions(productId: gone).run())
            .getLeft()
            .toNullable(),
        isA<GetProductPermissionsNotFound>(),
      );
      expect(
        (await products
                .setProductPermissions(productId: gone, permissions: const [])
                .run())
            .getLeft()
            .toNullable(),
        isA<SetProductPermissionsNotFound>(),
      );
      await _value(products.deleteProduct(productId: id));
    });

    test('writes, reads and finds rows by geometry', () async {
      // Arrange
      final stores = StoresClient(tablesDB: tables, databaseId: _database);
      final route = GeoLine(const [
        _moscow,
        GeoPoint(longitude: 35.9, latitude: 56.86),
      ]);
      Future<List<String>> names(
        TaskEither<GetStoresException, PartialList<StoreDocument>> read,
      ) async =>
          [for (final store in (await _value(read)).items) store.name]..sort();

      // Act: create, with the default of the server for `pickup`
      final moscow = await _value(
        stores.createStore(
          payload: StoreCreatePayload(
            name: 'Moscow',
            location: _moscow,
            route: Some(route),
            deliveryArea: Some(_around(_moscow)),
          ),
          storeId: const Some(StoreId('moscow')),
        ),
      );
      await _value(
        stores.createStore(
          payload: const StoreCreatePayload(
            name: 'Petersburg',
            location: _petersburg,
            pickup: _petersburg,
          ),
        ),
      );
      final kazan = await _value(
        stores.createStore(
          payload: StoreCreatePayload(
            name: 'Kazan',
            location: _kazan,
            deliveryArea: Some(_around(_kazan)),
          ),
        ),
      );

      // Assert: the row comes back as it was written
      expect(moscow.location, _moscow);
      expect(moscow.pickup, const GeoPoint(longitude: 37.62, latitude: 55.75));
      expect(moscow.route, Some(route));
      final read = await _value(
        stores.getStore(storeId: const StoreId('moscow')),
      );
      expect(read.deliveryArea, Some(_around(_moscow)));
      expect(read.route, Some(route));

      // Assert: by distance in meters. Petersburg is 635 km from Moscow,
      // Kazan 720 km.
      expect(
        await names(stores.getStoresNear(point: _moscow, meters: 650000)),
        ['Moscow', 'Petersburg'],
      );
      expect(
        await names(
          stores.getStoresWithin5Km(
            point: const GeoPoint(longitude: 37.63, latitude: 55.76),
          ),
        ),
        ['Moscow'],
      );

      // Assert: by an area that covers a point, and by a line that crosses
      // an area
      expect(
        await names(
          stores.getStoresDeliveringTo(
            address: const GeoPoint(longitude: 49.5, latitude: 55.5),
          ),
        ),
        ['Kazan'],
      );
      expect(
        await names(
          stores.getStoresOnRoute(
            area: Some(
              _around(const GeoPoint(longitude: 36.5, latitude: 56.3)),
            ),
          ),
        ),
        ['Moscow'],
      );
      expect(await names(stores.getStoresOnRoute()), ['Kazan', 'Moscow']);

      // Assert: by the fields, with a filter in a group
      expect(
        await names(
          stores.getStores(
            where: [
              Filter.or([
                StoreFields.route.isNotNull(),
                StoreFields.location.spatialEquals(_kazan),
              ]),
            ],
          ),
        ),
        ['Kazan', 'Moscow'],
      );

      // Act & Assert: move a store, then read it where it is
      await _value(
        stores.updateStore(
          storeId: kazan.id,
          payload: const StoreUpdatePayload(
            location: Some(GeoPoint(longitude: 37.7, latitude: 55.8)),
          ),
        ),
      );
      expect(await names(stores.getStoresNear(point: _moscow, meters: 10000)), [
        'Kazan',
        'Moscow',
      ]);

      // Act & Assert: the server refuses a latitude out of range
      final refused = await stores
          .createStore(
            payload: const StoreCreatePayload(
              name: 'Nowhere',
              location: GeoPoint(longitude: 0, latitude: 95),
            ),
          )
          .run();
      expect(
        refused.getLeft().toNullable(),
        isA<CreateStoreRejected>().having(
          (failure) => failure.message.toNullable(),
          'message',
          contains('Latitude'),
        ),
      );
    });
  });
}

/// Makes the `stores` table of the snapshot, and waits until its columns
/// can be used.
Future<void> _storeColumns(TablesDB tables) async {
  final at = (databaseId: _database, tableId: _stores);
  await tables.createVarcharColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'name',
    size: 100,
    xrequired: true,
  );
  await tables.createPointColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'location',
    xrequired: true,
  );
  await tables.createPointColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'pickup',
    xrequired: false,
    xdefault: [37.62, 55.75],
  );
  await tables.createLineColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'route',
    xrequired: false,
  );
  await tables.createPolygonColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'delivery_area',
    xrequired: false,
  );
  await _available(
    () async => [
      for (final column in (await tables.listColumns(
        databaseId: at.databaseId,
        tableId: at.tableId,
      )).columns)
        (column as Map<String, dynamic>)['status'],
    ],
    5,
  );
}

/// Makes the columns and the unique indexes of the snapshot, and waits
/// until they can be used.
Future<void> _columns(TablesDB tables) async {
  final at = (databaseId: _database, tableId: _table);
  await tables.createVarcharColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'title',
    size: 255,
    xrequired: true,
  );
  await tables.createVarcharColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'sku',
    size: 64,
    xrequired: true,
  );
  await tables.createFloatColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'price',
    xrequired: true,
  );
  await tables.createIntegerColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'stock',
    xrequired: false,
    xdefault: 0,
  );
  await tables.createEnumColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'kind',
    elements: ['physical', 'digital', 'gift-card'],
    xrequired: false,
    xdefault: 'physical',
  );
  await tables.createBooleanColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'is_active',
    xrequired: false,
    xdefault: true,
  );
  await tables.createVarcharColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'currency',
    size: 3,
    xrequired: false,
    xdefault: 'RUB',
  );
  await tables.createDatetimeColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'released_at',
    xrequired: false,
  );
  await tables.createUrlColumn(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'site_url',
    xrequired: false,
  );
  await _available(
    () async => [
      for (final column in (await tables.listColumns(
        databaseId: at.databaseId,
        tableId: at.tableId,
      )).columns)
        (column as Map<String, dynamic>)['status'],
    ],
    9,
  );
  await tables.createIndex(
    databaseId: at.databaseId,
    tableId: at.tableId,
    key: 'sku',
    type: enums.TablesDBIndexType.unique,
    columns: ['sku'],
  );
  await _available(
    () async => [
      for (final index in (await tables.listIndexes(
        databaseId: at.databaseId,
        tableId: at.tableId,
      )).indexes)
        index.status,
    ],
    1,
  );
}

/// Waits until [statuses] gives [count] statuses, all `available`.
Future<void> _available(
  Future<List<Object?>> Function() statuses,
  int count,
) async {
  for (var i = 0; i < 60; i++) {
    final now = await statuses();
    if (now.length == count && now.every((s) => s == 'available')) return;
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  throw StateError('The schema of $_database.$_table did not become ready.');
}
