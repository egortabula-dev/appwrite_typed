/// Why an operation of the repository did not succeed.
sealed class OrdersFailure implements Exception {
  const OrdersFailure();
}

/// The order does not exist any more.
class OrderNotFound extends OrdersFailure {
  const OrderNotFound();
}

/// The signed-in user may not do this.
class OrdersAccessDenied extends OrdersFailure {
  const OrdersAccessDenied();
}

/// Everything else.
class OrdersUnknownFailure extends OrdersFailure {
  const OrdersUnknownFailure(this.error);

  final Object error;
}
