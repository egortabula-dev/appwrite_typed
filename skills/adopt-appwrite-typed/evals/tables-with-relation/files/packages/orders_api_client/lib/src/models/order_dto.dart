import 'package:orders_api_client/src/models/customer_dto.dart';

/// A row of the `orders` table.
class OrderDto {
  const OrderDto({
    required this.id,
    required this.createdAt,
    required this.number,
    required this.total,
    required this.itemsCount,
    required this.status,
    required this.isPaid,
    required this.tags,
    this.comment,
    this.deliverAt,
    this.customer,
  });

  factory OrderDto.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'];
    return OrderDto(
      id: json[r'$id'] as String,
      createdAt: DateTime.parse(json[r'$createdAt'] as String),
      number: json['number'] as String,
      total: (json['total'] as num).toDouble(),
      itemsCount: json['itemsCount'] as int,
      // draft | placed | shipped | cancelled
      status: json['status'] as String,
      isPaid: json['isPaid'] as bool? ?? false,
      tags: [...?(json['tags'] as List<dynamic>?)?.cast<String>()],
      comment: json['comment'] as String?,
      deliverAt: switch (json['deliverAt']) {
        final String value => DateTime.parse(value),
        _ => null,
      },
      // The relation comes as a whole row when it is selected, as an id
      // otherwise.
      customer: switch (customer) {
        final Map<String, dynamic> row => CustomerDto.fromJson(row),
        _ => null,
      },
    );
  }

  final String id;
  final DateTime createdAt;
  final String number;
  final double total;
  final int itemsCount;
  final String status;
  final bool isPaid;
  final List<String> tags;
  final String? comment;
  final DateTime? deliverAt;
  final CustomerDto? customer;
}
