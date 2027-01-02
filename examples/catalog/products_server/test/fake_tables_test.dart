// The generated client on the tables in memory: what a test of an app or a
// function gets without a server.
import 'package:appwrite_typed_server/testing.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:products_server/products_server.dart';
import 'package:test/test.dart';

T _right<T>(Either<Object, T> result) =>
    result.getOrElse((failure) => fail('$failure'));

Object? _left(Either<Object, Object?> result) => result.getLeft().toNullable();

void main() {
  late FakeTablesDB tables;
  late ProductsClient products;

  setUp(() {
    tables = FakeTablesDB();
    products = ProductsClient(tablesDB: tables, databaseId: tables.databaseId);
  });

  ProductCreatePayload payload(String title, {double price = 10}) =>
      ProductCreatePayload(title: title, sku: 'sku-$title', price: price);

  test('writes and reads rows through the models', () async {
    final tea = _right(
      await products.createProduct(payload: payload('Tea')).run(),
    );
    final read = _right(await products.getProduct(productId: tea.id).run());
    final bySku = _right(await products.getProductBySku(sku: 'sku-Tea').run());

    expect(read, tea);
    expect(bySku, Some(tea));
  });

  test('filters, sorts and pages', () async {
    _right(
      await products
          .createProducts(
            rows: [
              for (var price = 1; price <= 5; price++)
                ProductDraft(payload: payload('p$price', price: price * 1.0)),
            ],
          )
          .run(),
    );

    final page = _right(
      await products
          .getProducts(
            where: [ProductFields.price.greaterThan(1)],
            orderBy: [ProductFields.price.desc],
            limit: 2,
          )
          .run(),
    );

    expect(page.items.map((product) => product.price), [5, 4]);
    expect(page.total, const Some(4));
  });

  test('changes with operators and counters', () async {
    final tea = _right(
      await products.createProduct(payload: payload('Tea')).run(),
    );

    final changed = _right(
      await products
          .updateProduct(
            productId: tea.id,
            operators: [ProductOperators.price.multiply(2)],
          )
          .run(),
    );
    final counted = _right(
      await products
          .incrementProduct(
            productId: tea.id,
            column: ProductFields.stock,
            by: 3,
          )
          .run(),
    );

    expect(changed.price, 20);
    expect(counted.stock, 3);
  });

  test('the failures are those of the client', () async {
    final missing = await products
        .getProduct(productId: const ProductId('none'))
        .run();
    tables.failWith(noConnectionError(), method: 'listRows');
    final offline = await products.getProducts().run();

    expect(_left(missing), isA<GetProductNotFound>());
    expect(_left(offline), isA<GetProductsNoConnection>());
  });

  test('a transaction writes both rows or none', () async {
    final transactions = TransactionsClient(tablesDB: tables);
    tables.seed('products', [
      {r'$id': 'p1', 'title': 'Tea', 'sku': 's', 'price': 1},
    ]);
    final operations = products.operations;

    final result = await transactions.commit([
      operations.updateProduct(
        productId: const ProductId('p1'),
        payload: const ProductUpdatePayload(title: Some('Coffee')),
      ),
      operations.createProduct(
        productId: const ProductId('p1'),
        payload: payload('Twice'),
        permissions: const [],
      ),
    ]).run();

    expect(_left(result), isA<TransactionConflict>());
    expect(tables.row('products', 'p1')!['title'], 'Tea');
  });

  test('an aggregate is answered by the test', () async {
    tables.stub(
      'createQuery',
      (_) async => models.RowList.fromMap({
        'total': 1,
        'rows': [
          {
            r'$id': '',
            r'$sequence': '',
            r'$tableId': '',
            r'$databaseId': '',
            r'$createdAt': '',
            r'$updatedAt': '',
            r'$permissions': <String>[],
            'count': 7,
          },
        ],
      }),
    );

    final stats = _right(await products.getCatalogStats().run());

    expect(stats.count, 7);
  });
}
