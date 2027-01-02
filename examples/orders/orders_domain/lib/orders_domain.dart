/// What the application knows of an order, whatever keeps it: nothing here
/// comes from Appwrite. The client takes these enums in place of the ones it
/// would generate.
library;

/// Where an order is on its way.
enum OrderStatus {
  /// The customer is still choosing.
  draft,

  /// The customer has sent it.
  placed,

  /// It is on its way to the customer.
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
