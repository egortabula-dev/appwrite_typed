import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orders_api_client/orders_api_client.dart';
import 'package:orders_repository/orders_repository.dart';

class _MockOrdersApiClient extends Mock implements OrdersApiClient {}

void main() {
  final dto = OrderDto(
    id: 'order-1',
    createdAt: DateTime.utc(2026, 1, 10),
    number: 'A-1',
    total: 120.5,
    itemsCount: 2,
    status: 'placed',
    isPaid: false,
    tags: const ['gift'],
    deliverAt: DateTime.utc(2026, 2),
    customer: const CustomerDto(id: 'customer-1', name: 'Ada'),
  );

  late OrdersApiClient client;
  late OrdersRepository repository;

  setUp(() {
    client = _MockOrdersApiClient();
    repository = OrdersRepository(ordersApiClient: client);
  });

  group('getUnpaidOrders', () {
    test('maps the rows to orders with their customer', () async {
      when(
        () => client.getUnpaidOrdersOfCustomer('customer-1'),
      ).thenAnswer((_) async => [dto]);

      final orders = await repository.getUnpaidOrders(
        customerId: 'customer-1',
      );

      expect(orders, [
        Order(
          id: 'order-1',
          number: 'A-1',
          total: 120.5,
          itemsCount: 2,
          status: OrderStatus.placed,
          isPaid: false,
          tags: const ['gift'],
          deliverAt: DateTime.utc(2026, 2),
          customer: const Customer(id: 'customer-1', name: 'Ada'),
        ),
      ]);
    });

    test('throws OrdersAccessDenied when the client is forbidden', () {
      when(
        () => client.getUnpaidOrdersOfCustomer(any()),
      ).thenThrow(const OrdersForbiddenException());

      expect(
        repository.getUnpaidOrders(customerId: 'customer-1'),
        throwsA(isA<OrdersAccessDenied>()),
      );
    });
  });

  group('getOrder', () {
    test('throws OrderNotFound when the client finds nothing', () {
      when(
        () => client.getOrder('order-1'),
      ).thenThrow(const OrderNotFoundException());

      expect(repository.getOrder('order-1'), throwsA(isA<OrderNotFound>()));
    });

    test('throws OrdersUnknownFailure for any other failure', () {
      when(
        () => client.getOrder('order-1'),
      ).thenThrow(const OrdersRequestException('boom', code: 500));

      expect(
        repository.getOrder('order-1'),
        throwsA(isA<OrdersUnknownFailure>()),
      );
    });
  });

  group('placeOrder', () {
    test('creates a placed order owned by the manager', () async {
      when(
        () => client.createOrder(
          number: 'A-1',
          total: 120.5,
          itemsCount: 2,
          status: 'placed',
          customerId: 'customer-1',
          ownerId: 'manager-1',
        ),
      ).thenAnswer((_) async => dto);

      final order = await repository.placeOrder(
        number: 'A-1',
        total: 120.5,
        itemsCount: 2,
        customerId: 'customer-1',
        ownerId: 'manager-1',
      );

      expect(order.status, OrderStatus.placed);
    });
  });

  group('markPaid', () {
    test('sets isPaid and nothing else', () async {
      when(
        () => client.updateOrder('order-1', isPaid: true),
      ).thenAnswer((_) async => dto);

      await repository.markPaid('order-1');

      verify(() => client.updateOrder('order-1', isPaid: true)).called(1);
    });
  });

  group('deleteOrder', () {
    test('deletes through the client', () async {
      when(() => client.deleteOrder('order-1')).thenAnswer((_) async {});

      await repository.deleteOrder('order-1');

      verify(() => client.deleteOrder('order-1')).called(1);
    });
  });
}
