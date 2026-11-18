import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:orders_repository/orders_repository.dart';

part 'orders_state.dart';

class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit({
    required this._ordersRepository,
    required this._customerId,
    required this._managerId,
  }) : super(const OrdersState());

  final OrdersRepository _ordersRepository;
  final String _customerId;
  final String _managerId;

  /// Loads the unpaid orders of the customer.
  Future<void> load() async {
    emit(state.copyWith(status: OrdersStatus.loading, error: () => null));
    try {
      final orders = await _ordersRepository.getUnpaidOrders(
        customerId: _customerId,
      );
      emit(state.copyWith(status: OrdersStatus.success, orders: orders));
    } on OrdersFailure catch (failure) {
      emit(_failed(failure));
    }
  }

  /// Places a new order for the customer and puts it on top of the list.
  Future<void> placeOrder({
    required String number,
    required double total,
    required int itemsCount,
  }) async {
    try {
      final order = await _ordersRepository.placeOrder(
        number: number,
        total: total,
        itemsCount: itemsCount,
        customerId: _customerId,
        ownerId: _managerId,
      );
      emit(
        state.copyWith(
          status: OrdersStatus.success,
          orders: [order, ...state.orders],
        ),
      );
    } on OrdersFailure catch (failure) {
      emit(_failed(failure));
    }
  }

  /// Marks the order paid: it leaves the list of the unpaid ones.
  Future<void> markPaid(String orderId) async {
    try {
      await _ordersRepository.markPaid(orderId);
      emit(state.copyWith(orders: _without(orderId)));
    } on OrdersFailure catch (failure) {
      emit(_failed(failure));
    }
  }

  Future<void> delete(String orderId) async {
    try {
      await _ordersRepository.deleteOrder(orderId);
      emit(state.copyWith(orders: _without(orderId)));
    } on OrdersFailure catch (failure) {
      emit(_failed(failure));
    }
  }

  List<Order> _without(String orderId) => [
    for (final order in state.orders)
      if (order.id != orderId) order,
  ];

  OrdersState _failed(OrdersFailure failure) => state.copyWith(
    status: OrdersStatus.failure,
    error: () => switch (failure) {
      OrderNotFound() => OrdersError.notFound,
      OrdersAccessDenied() => OrdersError.forbidden,
      OrdersUnknownFailure() => OrdersError.unknown,
    },
  );
}
