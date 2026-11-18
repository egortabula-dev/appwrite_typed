part of 'orders_cubit.dart';

enum OrdersStatus { initial, loading, success, failure }

/// What went wrong, in the terms the page can show.
enum OrdersError { notFound, forbidden, unknown }

class OrdersState extends Equatable {
  const OrdersState({
    this.status = OrdersStatus.initial,
    this.orders = const [],
    this.error,
  });

  final OrdersStatus status;
  final List<Order> orders;
  final OrdersError? error;

  OrdersState copyWith({
    OrdersStatus? status,
    List<Order>? orders,
    OrdersError? Function()? error,
  }) {
    return OrdersState(
      status: status ?? this.status,
      orders: orders ?? this.orders,
      error: error != null ? error() : this.error,
    );
  }

  @override
  List<Object?> get props => [status, orders, error];
}
