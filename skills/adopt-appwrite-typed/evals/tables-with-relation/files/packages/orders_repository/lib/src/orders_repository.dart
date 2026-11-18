import 'package:orders_api_client/orders_api_client.dart';
import 'package:orders_repository/src/failures.dart';
import 'package:orders_repository/src/models/customer.dart';
import 'package:orders_repository/src/models/order.dart';

/// Orders in the terms of the app. Every method throws an [OrdersFailure].
class OrdersRepository {
  const OrdersRepository({required OrdersApiClient ordersApiClient})
    : _client = ordersApiClient;

  final OrdersApiClient _client;

  Future<Order> getOrder(String orderId) =>
      _guard(() async => _toOrder(await _client.getOrder(orderId)));

  /// The unpaid orders of the customer, the ones to deliver soonest first.
  Future<List<Order>> getUnpaidOrders({required String customerId}) => _guard(
    () async => [
      for (final dto in await _client.getUnpaidOrdersOfCustomer(customerId))
        _toOrder(dto),
    ],
  );

  /// Places a new order of [customerId] on behalf of [ownerId].
  Future<Order> placeOrder({
    required String number,
    required double total,
    required int itemsCount,
    required String customerId,
    required String ownerId,
    List<String> tags = const [],
    String? comment,
    DateTime? deliverAt,
  }) => _guard(
    () async => _toOrder(
      await _client.createOrder(
        number: number,
        total: total,
        itemsCount: itemsCount,
        status: OrderStatus.placed.name,
        customerId: customerId,
        ownerId: ownerId,
        tags: tags,
        comment: comment,
        deliverAt: deliverAt,
      ),
    ),
  );

  Future<Order> markPaid(String orderId) => _guard(
    () async => _toOrder(await _client.updateOrder(orderId, isPaid: true)),
  );

  Future<Order> cancelOrder(String orderId, {String? reason}) => _guard(
    () async => _toOrder(
      await _client.updateOrder(
        orderId,
        status: OrderStatus.cancelled.name,
        comment: reason,
      ),
    ),
  );

  Future<void> deleteOrder(String orderId) =>
      _guard(() => _client.deleteOrder(orderId));

  Order _toOrder(OrderDto dto) => Order(
    id: dto.id,
    number: dto.number,
    total: dto.total,
    itemsCount: dto.itemsCount,
    status: OrderStatus.values.byName(dto.status),
    isPaid: dto.isPaid,
    tags: dto.tags,
    comment: dto.comment,
    deliverAt: dto.deliverAt,
    customer: switch (dto.customer) {
      final CustomerDto customer => Customer(
        id: customer.id,
        name: customer.name,
        email: customer.email,
      ),
      null => null,
    },
  );

  Future<T> _guard<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on OrderNotFoundException {
      throw const OrderNotFound();
    } on OrdersForbiddenException {
      throw const OrdersAccessDenied();
    } on OrdersApiException catch (error) {
      throw OrdersUnknownFailure(error);
    }
  }
}
