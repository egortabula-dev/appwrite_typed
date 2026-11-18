import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orders_api_client/orders_api_client.dart';

class _MockTablesDB extends Mock implements TablesDB {}

models.Row _row({String id = 'order-1', Object? customer}) => models.Row(
  $id: id,
  $sequence: '1',
  $tableId: 'orders',
  $databaseId: 'main',
  $createdAt: '2026-01-10T10:00:00.000+00:00',
  $updatedAt: '2026-01-10T10:00:00.000+00:00',
  $permissions: const [],
  data: {
    'number': 'A-1',
    'total': 120.5,
    'itemsCount': 2,
    'status': 'placed',
    'isPaid': false,
    'tags': ['gift'],
    'comment': null,
    'deliverAt': '2026-02-01T09:00:00.000+00:00',
    'customer': customer,
  },
);

void main() {
  late TablesDB tablesDB;
  late OrdersApiClient client;

  setUp(() {
    tablesDB = _MockTablesDB();
    client = OrdersApiClient(tablesDB: tablesDB, databaseId: 'main');
  });

  group('getOrder', () {
    test('decodes the order with its customer', () async {
      when(
        () => tablesDB.getRow(
          databaseId: 'main',
          tableId: 'orders',
          rowId: 'order-1',
          queries: any(named: 'queries'),
        ),
      ).thenAnswer(
        (_) async => _row(
          customer: <String, dynamic>{
            r'$id': 'customer-1',
            'name': 'Ada',
            'email': null,
          },
        ),
      );

      final order = await client.getOrder('order-1');

      expect(order.number, 'A-1');
      expect(order.status, 'placed');
      expect(order.deliverAt, DateTime.utc(2026, 2, 1, 9));
      expect(order.customer?.name, 'Ada');
    });

    test('throws OrderNotFoundException on 404', () {
      when(
        () => tablesDB.getRow(
          databaseId: any(named: 'databaseId'),
          tableId: any(named: 'tableId'),
          rowId: any(named: 'rowId'),
          queries: any(named: 'queries'),
        ),
      ).thenThrow(AppwriteException('Not found', 404, 'row_not_found'));

      expect(
        client.getOrder('order-1'),
        throwsA(isA<OrderNotFoundException>()),
      );
    });
  });

  group('getUnpaidOrdersOfCustomer', () {
    test('filters through the relation and sorts by delivery', () async {
      when(
        () => tablesDB.listRows(
          databaseId: 'main',
          tableId: 'orders',
          queries: any(named: 'queries'),
        ),
      ).thenAnswer((_) async => models.RowList(total: 1, rows: [_row()]));

      final orders = await client.getUnpaidOrdersOfCustomer('customer-1');

      expect(orders, hasLength(1));
      final queries =
          verify(
                () => tablesDB.listRows(
                  databaseId: 'main',
                  tableId: 'orders',
                  queries: captureAny(named: 'queries'),
                ),
              ).captured.single
              as List<String>;
      expect(queries, contains(Query.equal('isPaid', false)));
      expect(queries, contains(Query.equal(r'customer.$id', 'customer-1')));
      expect(queries, contains(Query.orderAsc('deliverAt')));
    });
  });

  group('createOrder', () {
    test('lets users read the order and the owner change it', () async {
      when(
        () => tablesDB.createRow(
          databaseId: 'main',
          tableId: 'orders',
          rowId: any(named: 'rowId'),
          data: any(named: 'data'),
          permissions: any(named: 'permissions'),
        ),
      ).thenAnswer((_) async => _row());
      when(
        () => tablesDB.getRow(
          databaseId: 'main',
          tableId: 'orders',
          rowId: 'order-1',
          queries: any(named: 'queries'),
        ),
      ).thenAnswer((_) async => _row());

      await client.createOrder(
        number: 'A-1',
        total: 120.5,
        itemsCount: 2,
        status: 'placed',
        customerId: 'customer-1',
        ownerId: 'manager-1',
      );

      final permissions =
          verify(
                () => tablesDB.createRow(
                  databaseId: 'main',
                  tableId: 'orders',
                  rowId: any(named: 'rowId'),
                  data: any(named: 'data'),
                  permissions: captureAny(named: 'permissions'),
                ),
              ).captured.single
              as List<String>;
      expect(permissions, [
        Permission.read(Role.users()),
        Permission.update(Role.user('manager-1')),
        Permission.delete(Role.user('manager-1')),
      ]);
    });
  });

  group('deleteOrder', () {
    test('throws OrdersForbiddenException on 401', () {
      when(
        () => tablesDB.deleteRow(
          databaseId: any(named: 'databaseId'),
          tableId: any(named: 'tableId'),
          rowId: any(named: 'rowId'),
        ),
      ).thenThrow(AppwriteException('No', 401, 'user_unauthorized'));

      expect(
        client.deleteOrder('order-1'),
        throwsA(isA<OrdersForbiddenException>()),
      );
    });
  });
}
