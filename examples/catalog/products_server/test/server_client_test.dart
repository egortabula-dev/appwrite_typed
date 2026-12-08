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

  @override
  Future<models.Row> getRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    List<String>? queries,
    String? transactionId,
  }) async {
    calls.add('getRow $databaseId/$tableId/$rowId');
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
}
