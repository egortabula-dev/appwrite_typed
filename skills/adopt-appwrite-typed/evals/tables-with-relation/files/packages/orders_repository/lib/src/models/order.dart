import 'package:equatable/equatable.dart';
import 'package:orders_repository/src/models/customer.dart';

enum OrderStatus { draft, placed, shipped, cancelled }

class Order extends Equatable {
  const Order({
    required this.id,
    required this.number,
    required this.total,
    required this.itemsCount,
    required this.status,
    required this.isPaid,
    this.tags = const [],
    this.comment,
    this.deliverAt,
    this.customer,
  });

  final String id;
  final String number;
  final double total;
  final int itemsCount;
  final OrderStatus status;
  final bool isPaid;
  final List<String> tags;
  final String? comment;
  final DateTime? deliverAt;
  final Customer? customer;

  @override
  List<Object?> get props => [
    id,
    number,
    total,
    itemsCount,
    status,
    isPaid,
    tags,
    comment,
    deliverAt,
    customer,
  ];
}
