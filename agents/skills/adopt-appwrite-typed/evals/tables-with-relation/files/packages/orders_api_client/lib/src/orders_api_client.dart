import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:orders_api_client/src/exceptions.dart';
import 'package:orders_api_client/src/models/order_dto.dart';

/// Talks to the `orders` table.
class OrdersApiClient {
  const OrdersApiClient({
    required this._tablesDB,
    required this._databaseId,
  });

  static const _tableId = 'orders';

  /// The order itself and the whole row of its customer.
  static const _select = ['*', 'customer.*'];

  final TablesDB _tablesDB;
  final String _databaseId;

  /// Reads one order.
  Future<OrderDto> getOrder(String orderId) => _guard(() async {
    final row = await _tablesDB.getRow(
      databaseId: _databaseId,
      tableId: _tableId,
      rowId: orderId,
      queries: [Query.select(_select)],
    );
    return _decode(row);
  });

  /// Reads the unpaid orders of a customer, the ones to deliver soonest
  /// first.
  Future<List<OrderDto>> getUnpaidOrdersOfCustomer(
    String customerId, {
    int limit = 25,
  }) => _guard(() async {
    final list = await _tablesDB.listRows(
      databaseId: _databaseId,
      tableId: _tableId,
      queries: [
        Query.select(_select),
        Query.equal('isPaid', false),
        Query.equal(r'customer.$id', customerId),
        Query.orderAsc('deliverAt'),
        Query.limit(limit),
      ],
    );
    return list.rows.map(_decode).toList();
  });

  /// Creates an order. Signed-in users read it, [ownerId] changes and
  /// deletes it.
  Future<OrderDto> createOrder({
    required String number,
    required double total,
    required int itemsCount,
    required String status,
    required String customerId,
    required String ownerId,
    List<String> tags = const [],
    String? comment,
    DateTime? deliverAt,
  }) => _guard(() async {
    final row = await _tablesDB.createRow(
      databaseId: _databaseId,
      tableId: _tableId,
      rowId: ID.unique(),
      data: {
        'number': number,
        'total': total,
        'itemsCount': itemsCount,
        'status': status,
        'tags': tags,
        'comment': ?comment,
        'deliverAt': ?deliverAt?.toUtc().toIso8601String(),
        'customer': customerId,
      },
      permissions: [
        Permission.read(Role.users()),
        Permission.update(Role.user(ownerId)),
        Permission.delete(Role.user(ownerId)),
      ],
    );
    // The answer to a write carries the relation as an id: read the order
    // again to get the customer.
    return getOrder(row.$id);
  });

  /// Changes the given columns of an order and leaves the rest as it is.
  Future<OrderDto> updateOrder(
    String orderId, {
    String? status,
    bool? isPaid,
    String? comment,
  }) => _guard(() async {
    await _tablesDB.updateRow(
      databaseId: _databaseId,
      tableId: _tableId,
      rowId: orderId,
      data: {
        'status': ?status,
        'isPaid': ?isPaid,
        'comment': ?comment,
      },
    );
    return getOrder(orderId);
  });

  Future<void> deleteOrder(String orderId) => _guard(() async {
    await _tablesDB.deleteRow(
      databaseId: _databaseId,
      tableId: _tableId,
      rowId: orderId,
    );
  });

  OrderDto _decode(models.Row row) {
    try {
      return OrderDto.fromJson({
        ...row.data,
        r'$id': row.$id,
        r'$createdAt': row.$createdAt,
      });
    } on Object catch (error) {
      throw OrdersDecodingException(error);
    }
  }

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on OrdersApiException {
      rethrow;
    } on AppwriteException catch (error) {
      throw switch (error.code) {
        404 => const OrderNotFoundException(),
        401 || 403 => const OrdersForbiddenException(),
        _ => OrdersRequestException(error, code: error.code),
      };
    } on Object catch (error) {
      throw OrdersRequestException(error);
    }
  }
}
