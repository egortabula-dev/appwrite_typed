// The server client on a fake TablesDB of dart_appwrite: what it sends and
// what it makes of the answers, on the Dart VM a function runs on.
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:products_server/products_server.dart';
import 'package:test/test.dart';

Map<String, dynamic> _row(String id, {String sku = 'T-1'}) => {
  r'$id': id,
  r'$sequence': '1',
  r'$tableId': 'products',
  r'$databaseId': 'production',
  r'$createdAt': '2026-11-01T10:00:00.000+00:00',
  r'$updatedAt': '2026-11-01T10:00:00.000+00:00',
  r'$permissions': <String>[],
  'title': 'Tea',
  'sku': sku,
  'price': 10.5,
  'stock': 3,
  'kind': 'gift-card',
  'is_active': true,
  'currency': 'RUB',
};

/// Answers with [rows] and keeps what it was asked.
final class _FakeTablesDB implements TablesDB {
  _FakeTablesDB([this.rows = const []]);

  final List<Map<String, dynamic>> rows;
  final calls = <String>[];
  Map<dynamic, dynamic>? created;

  /// The queries of the last read of one row.
  List<String>? readQueries;

  @override
  Future<models.Row> getRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    List<String>? queries,
    String? transactionId,
  }) async {
    calls.add('getRow $databaseId/$tableId/$rowId');
    readQueries = queries;
    if (failure case final error?) throw error;
    for (final row in rows) {
      if (row[r'$id'] == rowId) return models.Row.fromMap(row);
    }
    throw AppwriteException('Row not found', 404, 'row_not_found');
  }

  @override
  Future<models.RowList> listRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
    bool? total,
    int? ttl,
  }) async {
    calls.add('listRows $databaseId/$tableId $queries');
    return models.RowList(
      total: rows.length,
      rows: [for (final row in rows) models.Row.fromMap(row)],
    );
  }

  @override
  Future<models.Row> createRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    required Map<dynamic, dynamic> data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    calls.add('createRow $databaseId/$tableId/$rowId $permissions');
    created = data;
    return models.Row.fromMap({..._row(rowId), ...data});
  }

  @override
  Future<models.Row> updateRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    Map<dynamic, dynamic>? data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    calls.add('updateRow $databaseId/$tableId/$rowId $data $permissions');
    if (failure case final error?) throw error;
    return models.Row.fromMap({
      ..._row(rowId),
      // The server keeps each permission once.
      r'$permissions': {...?permissions}.toList(),
    });
  }

  @override
  Future<models.Row> upsertRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    Map<dynamic, dynamic>? data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    calls.add('upsertRow $databaseId/$tableId/$rowId');
    return models.Row.fromMap(_row(rowId));
  }

  /// The rows of the bulk calls, and their data and queries.
  List<Map<dynamic, dynamic>>? sentRows;
  Map<dynamic, dynamic>? sentData;
  List<String>? sentQueries;

  /// What a bulk update or delete says it changed.
  int changed = 0;

  /// What a call throws instead of answering.
  Object? failure;

  models.RowList _written(List<Map<dynamic, dynamic>> rows) => models.RowList(
    total: rows.length,
    rows: [
      for (final row in rows)
        models.Row.fromMap({
          ..._row(row[r'$id'] as String),
          ...row.cast<String, dynamic>(),
        }),
    ],
  );

  @override
  Future<models.RowList> createRows({
    required String databaseId,
    required String tableId,
    required List<Map<dynamic, dynamic>> rows,
    String? transactionId,
  }) async {
    calls.add('createRows ${rows.length}');
    if (failure case final error?) throw error;
    sentRows = rows;
    return _written(rows);
  }

  @override
  Future<models.RowList> upsertRows({
    required String databaseId,
    required String tableId,
    required List<Map<dynamic, dynamic>> rows,
    String? transactionId,
  }) async {
    calls.add('upsertRows ${rows.length}');
    if (failure case final error?) throw error;
    sentRows = rows;
    return _written(rows);
  }

  @override
  Future<models.RowList> updateRows({
    required String databaseId,
    required String tableId,
    Map<dynamic, dynamic>? data,
    List<String>? queries,
    String? transactionId,
  }) async {
    calls.add('updateRows');
    if (failure case final error?) throw error;
    sentData = data;
    sentQueries = queries;
    // The answer carries at most a batch of rows; the total is the count.
    return models.RowList(total: changed, rows: const []);
  }

  @override
  Future<models.RowList> deleteRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
  }) async {
    calls.add('deleteRows');
    if (failure case final error?) throw error;
    sentQueries = queries;
    return models.RowList(total: changed, rows: const []);
  }

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _Recorder extends ClientObserver {
  final events = <String>[];

  @override
  void onSuccess(ClientCall call, Duration took) =>
      events.add('success ${call.name}');

  @override
  void onFailure(ClientCall call, Object failure, Duration took) =>
      events.add('failure ${call.name}');
}

void main() {
  test('reads a row by its id into the model', () async {
    // Arrange
    final tables = _FakeTablesDB([_row('p1')]);
    final client = ProductsClient(tablesDB: tables, databaseId: 'production');

    // Act
    final result = await client
        .getProduct(productId: const ProductId('p1'))
        .run();

    // Assert
    final product = result.getOrElse((failure) => fail('$failure'));
    expect(product.title, 'Tea');
    expect(product.kind, const KnownValue(ProductKind.giftCard));
    expect(tables.calls, ['getRow production/products/p1']);
  });

  test('turns an answer of the server into a variant of the failure', () async {
    // Arrange
    final client = ProductsClient(
      tablesDB: _FakeTablesDB(),
      databaseId: 'production',
    );

    // Act
    final result = await client
        .getProduct(productId: const ProductId('gone'))
        .run();

    // Assert
    expect(result.getLeft().toNullable(), isA<GetProductNotFound>());
  });

  test('finds a row by a unique column with a query of the spec', () async {
    // Arrange
    final tables = _FakeTablesDB([_row('p1', sku: 'T-9')]);
    final client = ProductsClient(tablesDB: tables, databaseId: 'production');

    // Act
    final result = await client.getProductBySku(sku: 'T-9').run();

    // Assert
    expect(
      result.getOrElse((failure) => fail('$failure')).map((p) => p.sku),
      const Some('T-9'),
    );
    expect(tables.calls.single, contains('"method":"equal"'));
    expect(tables.calls.single, contains('"attribute":"sku"'));
  });

  test(
    'creates a row with the id, the data and the permissions given',
    () async {
      // Arrange
      final tables = _FakeTablesDB();
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');

      // Act
      final result = await client
          .createProduct(
            payload: const ProductCreatePayload(
              title: 'Tea',
              sku: 'T-2',
              price: 4,
            ),
            productId: const Some(ProductId('p2')),
            permissions: Some(RowPermissions.readOnly()),
          )
          .run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(tables.calls, ['createRow production/products/p2 [read("any")]']);
      expect(tables.created, containsPair('sku', 'T-2'));
      expect(tables.created, containsPair('kind', 'physical'));
    },
  );

  test(
    'tells the observer given to the constructor about every call',
    () async {
      // Arrange
      final recorder = _Recorder();
      final client = ProductsClient(
        tablesDB: _FakeTablesDB([_row('p1')]),
        databaseId: 'production',
        observer: Some(recorder),
      );

      // Act
      await client.getProduct(productId: const ProductId('p1')).run();
      await client.getProduct(productId: const ProductId('gone')).run();

      // Assert
      expect(recorder.events, [
        'success ProductsClient.getProduct',
        'failure ProductsClient.getProduct',
      ]);
    },
  );

  group('rows written in one request', () {
    ProductDraft draft(String sku, {String? id}) => ProductDraft(
      payload: ProductCreatePayload(title: 'Tea $sku', sku: sku, price: 1),
      id: Option.fromNullable(id).map(ProductId.new),
    );

    test('are sent with their ids and permissions, and come back as '
        'models', () async {
      // Arrange
      final tables = _FakeTablesDB();
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');

      // Act
      final result = await client
          .createProducts(
            rows: [
              draft('A', id: 'a'),
              ProductDraft(
                payload: const ProductCreatePayload(
                  title: 'B',
                  sku: 'B',
                  price: 2,
                ),
                permissions: Some(RowPermissions.readOnly()),
              ),
            ],
          )
          .run();

      // Assert
      final page = result.getOrElse((failure) => fail('$failure'));
      expect(page.items.map((product) => product.sku), ['A', 'B']);
      expect(page.total, const Some(2));
      expect(tables.sentRows![0], containsPair(r'$id', 'a'));
      expect(tables.sentRows![0], isNot(contains(r'$permissions')));
      expect(tables.sentRows![1][r'$id'], isNotEmpty);
      expect(
        tables.sentRows![1],
        containsPair(r'$permissions', ['read("any")']),
      );
    });

    test('are refused past the size of a batch, before any request', () async {
      // Arrange
      final tables = _FakeTablesDB();
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');
      final small = ProductsClient(
        tablesDB: tables,
        databaseId: 'production',
        bulkBatchSize: 2,
      );

      // Act
      final many = await client
          .createProducts(rows: [for (var i = 0; i < 101; i++) draft('S$i')])
          .run();
      final three = await small
          .upsertProducts(rows: [draft('A'), draft('B'), draft('C')])
          .run();

      // Assert
      expect(
        many.getLeft().toNullable(),
        isA<CreateProductsTooManyRows>()
            .having((f) => f.count, 'count', 101)
            .having((f) => f.limit, 'limit', 100),
      );
      expect(three.getLeft().toNullable(), isA<UpsertProductsTooManyRows>());
      expect(tables.calls, isEmpty);
    });

    test('make no request when there are none', () async {
      // Arrange
      final tables = _FakeTablesDB();
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');

      // Act
      final result = await client.createProducts(rows: const []).run();

      // Assert
      expect(result.getOrElse((f) => fail('$f')).items, isEmpty);
      expect(tables.calls, isEmpty);
    });

    test('fail as a whole when an id is taken', () async {
      // Arrange
      final tables = _FakeTablesDB()
        ..failure = AppwriteException(
          'Row with the requested ID already exists.',
          409,
          'row_already_exists',
        );
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');

      // Act
      final result = await client.createProducts(rows: [draft('A')]).run();

      // Assert
      expect(result.getLeft().toNullable(), isA<CreateProductsAlreadyExists>());
    });
  });

  group('values the server would refuse', () {
    const tea = ProductCreatePayload(title: 'Tea', sku: 'T', price: 1);
    const tooCheap = ValueOutOfRange(min: Some(0.0), max: Some(1000000.0));
    const id = ProductId('p1');

    test('are refused before any request, whatever the write', () async {
      // Arrange
      final tables = _FakeTablesDB();
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');
      final wrong = tea.copyWith(price: -1);

      // Act
      final create = await client.createProduct(payload: wrong).run();
      final upsert = await client
          .upsertProduct(productId: id, payload: wrong)
          .run();
      final update = await client
          .updateProduct(
            productId: id,
            payload: const ProductUpdatePayload(currency: Some('EURO')),
          )
          .run();
      final updateMany = await client
          .updateProducts(payload: const ProductUpdatePayload(price: Some(-1)))
          .run();
      final createMany = await client
          .createProducts(
            rows: [
              const ProductDraft(payload: tea),
              ProductDraft(payload: wrong),
            ],
          )
          .run();
      final upsertMany = await client
          .upsertProducts(rows: [ProductDraft(payload: wrong)])
          .run();

      // Assert
      expect(
        create.getLeft().toNullable(),
        isA<CreateProductInvalidValue>()
            .having((f) => f.column, 'column', 'price')
            .having((f) => f.problem, 'problem', tooCheap)
            .having((f) => f.kind, 'kind', FailureKind.rejected),
      );
      expect(upsert.getLeft().toNullable(), isA<UpsertProductInvalidValue>());
      expect(
        update.getLeft().toNullable(),
        isA<UpdateProductInvalidValue>().having(
          (f) => f.problem,
          'problem',
          const ValueTooLong(length: 4, maxLength: 3),
        ),
      );
      expect(
        updateMany.getLeft().toNullable(),
        isA<UpdateProductsInvalidValue>(),
      );
      expect(
        createMany.getLeft().toNullable(),
        isA<CreateProductsInvalidValue>()
            .having((f) => f.index, 'index', 1)
            .having((f) => f.column, 'column', 'price'),
      );
      expect(
        upsertMany.getLeft().toNullable(),
        isA<UpsertProductsInvalidValue>().having((f) => f.index, 'index', 0),
      );
      expect(tables.calls, isEmpty);
    });

    test('do not stop a write where an operator takes their place', () async {
      // Arrange
      final tables = _FakeTablesDB();
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');

      // Act
      await client
          .upsertProduct(
            productId: id,
            payload: tea.copyWith(price: -1),
            operators: [ProductOperators.price.multiply(2)],
          )
          .run();

      // Assert
      expect(tables.calls, hasLength(1));
    });
  });

  group('rows changed or deleted by filters', () {
    test('send the data, the operators, the permissions and the filters, '
        'and count the rows', () async {
      // Arrange
      final tables = _FakeTablesDB()..changed = 150;
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');

      // Act
      final result = await client
          .updateProducts(
            payload: const ProductUpdatePayload(isActive: Some(false)),
            operators: [ProductOperators.price.multiply(2)],
            permissions: Some(RowPermissions.readOnly()),
            where: [ProductFields.kind.equal(ProductKind.digital)],
          )
          .run();

      // Assert
      expect(result, const Right<UpdateProductsException, int>(150));
      expect(tables.sentData, containsPair('is_active', false));
      expect(tables.sentData, contains('price'));
      expect(tables.sentData, containsPair(r'$permissions', ['read("any")']));
      expect(tables.sentQueries!.single, contains('"digital"'));
    });

    test('refuse a change that changes nothing, without a request', () async {
      // Arrange
      final tables = _FakeTablesDB();
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');

      // Act
      final result = await client.updateProducts().run();

      // Assert
      expect(
        result.getLeft().toNullable(),
        isA<UpdateProductsNothingToUpdate>(),
      );
      expect(tables.calls, isEmpty);
    });

    test('delete every row without filters', () async {
      // Arrange
      final tables = _FakeTablesDB()..changed = 3;
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');

      // Act
      final result = await client.deleteProducts().run();

      // Assert
      expect(result, const Right<DeleteProductsException, int>(3));
      expect(tables.sentQueries, isEmpty);
    });

    test('tell a key without the scope and a refused filter apart', () async {
      // Arrange
      final tables = _FakeTablesDB();
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');

      // Act
      tables.failure = AppwriteException(
        'The current user is not authorized.',
        401,
        'general_unauthorized_scope',
      );
      final update = await client
          .updateProducts(payload: const ProductUpdatePayload(stock: Some(1)))
          .run();
      tables.failure = AppwriteException(
        'Invalid query',
        400,
        'general_query_invalid',
      );
      final delete = await client.deleteProducts().run();

      // Assert
      expect(update.getLeft().toNullable(), isA<UpdateProductsForbidden>());
      expect(
        delete.getLeft().toNullable(),
        isA<DeleteProductsRejected>().having(
          (f) => f.message,
          'message',
          const Some('Invalid query'),
        ),
      );
    });

    test('are not repeated, though the client repeats reads', () async {
      // Arrange
      final tables = _FakeTablesDB()
        ..failure = AppwriteException('Server Error', 503, 'general', '{}');
      final client = ProductsClient(
        tablesDB: tables,
        databaseId: 'production',
        retry: const Some(RetryPolicy()),
      );

      // Act
      final result = await client
          .createProducts(
            rows: [
              ProductDraft(
                payload: const ProductCreatePayload(
                  title: 'A',
                  sku: 'A',
                  price: 1,
                ),
              ),
            ],
          )
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isA<CreateProductsServerError>());
      expect(tables.calls, ['createRows 1']);
    });
  });

  group('the permissions of a row', () {
    test('are read with no column of the row', () async {
      // Arrange
      final tables = _FakeTablesDB([
        {
          ..._row('p1'),
          r'$permissions': ['read("any")'],
        },
      ]);
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');

      // Act
      final result = await client
          .getProductPermissions(productId: const ProductId('p1'))
          .run();

      // Assert
      expect(result.getOrElse((failure) => fail('$failure')), ['read("any")']);
      expect(tables.calls, ['getRow production/products/p1']);
      expect(tables.readQueries, [
        Query.select([r'$id']),
      ]);
    });

    test('are replaced without data, and come back as the server keeps '
        'them', () async {
      // Arrange
      final tables = _FakeTablesDB();
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');
      final permissions = [
        Permission.read(Role.user('u1')),
        Permission.read(Role.user('u1')),
      ];

      // Act
      final result = await client
          .setProductPermissions(
            productId: const ProductId('p1'),
            permissions: permissions,
          )
          .run();

      // Assert
      expect(result.getOrElse((failure) => fail('$failure')), [
        'read("user:u1")',
      ]);
      expect(tables.calls, [
        'updateRow production/products/p1 null $permissions',
      ]);
    });

    test('fail with what the server answers', () async {
      // Arrange
      final tables = _FakeTablesDB();
      final client = ProductsClient(tablesDB: tables, databaseId: 'production');

      // Act
      final missing = await client
          .getProductPermissions(productId: const ProductId('gone'))
          .run();
      tables.failure = AppwriteException(
        'Invalid permissions param',
        400,
        'general_argument_invalid',
      );
      final rejected = await client
          .setProductPermissions(
            productId: const ProductId('p1'),
            permissions: [Permission.create(Role.any())],
          )
          .run();
      tables.failure = AppwriteException(
        'The current user is not authorized.',
        401,
        'general_unauthorized_scope',
      );
      final forbidden = await client
          .setProductPermissions(
            productId: const ProductId('p1'),
            permissions: const [],
          )
          .run();

      // Assert
      expect(
        missing.getLeft().toNullable(),
        isA<GetProductPermissionsNotFound>(),
      );
      expect(
        rejected.getLeft().toNullable(),
        isA<SetProductPermissionsRejected>().having(
          (f) => f.message,
          'message',
          const Some('Invalid permissions param'),
        ),
      );
      expect(
        forbidden.getLeft().toNullable(),
        isA<SetProductPermissionsForbidden>(),
      );
    });

    test(
      'are read again when the server fails, but not replaced again',
      () async {
        // Arrange
        final tables = _FakeTablesDB()
          ..failure = AppwriteException('Server Error', 503, 'general', '{}');
        final client = ProductsClient(
          tablesDB: tables,
          databaseId: 'production',
          retry: const Some(
            RetryPolicy(attempts: 2, firstPause: Duration(milliseconds: 1)),
          ),
        );

        // Act
        await client
            .getProductPermissions(productId: const ProductId('p1'))
            .run();
        await client
            .setProductPermissions(
              productId: const ProductId('p1'),
              permissions: const [],
            )
            .run();

        // Assert
        expect(tables.calls, [
          'getRow production/products/p1',
          'getRow production/products/p1',
          'updateRow production/products/p1 null []',
        ]);
      },
    );
  });
}
