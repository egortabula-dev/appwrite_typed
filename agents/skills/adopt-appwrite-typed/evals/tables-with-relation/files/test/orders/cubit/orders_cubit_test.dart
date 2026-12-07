import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orders_app/orders/cubit/orders_cubit.dart';
import 'package:orders_repository/orders_repository.dart';

class _MockOrdersRepository extends Mock implements OrdersRepository {}

void main() {
  const order = Order(
    id: 'order-1',
    number: 'A-1',
    total: 120.5,
    itemsCount: 2,
    status: OrderStatus.placed,
    isPaid: false,
    tags: ['gift'],
    customer: Customer(id: 'customer-1', name: 'Ada'),
  );

  late OrdersRepository ordersRepository;

  setUp(() {
    ordersRepository = _MockOrdersRepository();
  });

  OrdersCubit build() => OrdersCubit(
    ordersRepository: ordersRepository,
    customerId: 'customer-1',
    managerId: 'manager-1',
  );

  group('OrdersCubit', () {
    blocTest<OrdersCubit, OrdersState>(
      'load emits the unpaid orders of the customer',
      setUp: () {
        when(
          () => ordersRepository.getUnpaidOrders(customerId: 'customer-1'),
        ).thenAnswer((_) async => [order]);
      },
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        OrdersState(status: OrdersStatus.loading),
        OrdersState(status: OrdersStatus.success, orders: [order]),
      ],
    );

    blocTest<OrdersCubit, OrdersState>(
      'load emits forbidden when the repository denies access',
      setUp: () {
        when(
          () => ordersRepository.getUnpaidOrders(customerId: 'customer-1'),
        ).thenThrow(const OrdersAccessDenied());
      },
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        OrdersState(status: OrdersStatus.loading),
        OrdersState(
          status: OrdersStatus.failure,
          error: OrdersError.forbidden,
        ),
      ],
    );

    blocTest<OrdersCubit, OrdersState>(
      'markPaid removes the order from the list',
      setUp: () {
        when(
          () => ordersRepository.markPaid('order-1'),
        ).thenAnswer((_) async => order);
      },
      build: build,
      seed: () =>
          const OrdersState(status: OrdersStatus.success, orders: [order]),
      act: (cubit) => cubit.markPaid('order-1'),
      expect: () => const [OrdersState(status: OrdersStatus.success)],
    );

    blocTest<OrdersCubit, OrdersState>(
      'delete emits notFound when the order is gone',
      setUp: () {
        when(
          () => ordersRepository.deleteOrder('order-1'),
        ).thenThrow(const OrderNotFound());
      },
      build: build,
      seed: () =>
          const OrdersState(status: OrdersStatus.success, orders: [order]),
      act: (cubit) => cubit.delete('order-1'),
      expect: () => const [
        OrdersState(
          status: OrdersStatus.failure,
          orders: [order],
          error: OrdersError.notFound,
        ),
      ],
    );
  });
}
