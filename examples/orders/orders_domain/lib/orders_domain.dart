/// What the application knows of an order, whatever keeps it: nothing here
/// comes from Appwrite. The client takes these enums in place of the ones it
/// would generate.
library;

import 'package:dart_mappable/dart_mappable.dart';

part 'orders_domain.mapper.dart';

/// Where an order is on its way.
@MappableEnum()
enum OrderStatus {
  /// The customer is still choosing.
  draft,

  /// The customer has sent it.
  placed,

  /// It is on its way to the customer. The application keeps it as `sent` in
  /// its own files, whatever the value on the server is.
  @MappableValue('sent')
  shipped,

  /// It will not be delivered.
  cancelled;

  /// Whether the customer can still change the order.
  bool get isEditable => this == draft || this == placed;
}

/// What is done for an order besides the delivery.
enum OrderService {
  /// It is wrapped as a gift.
  wrapping,

  /// It is delivered the same day.
  express,

  /// It is insured on the way.
  insurance,
}
