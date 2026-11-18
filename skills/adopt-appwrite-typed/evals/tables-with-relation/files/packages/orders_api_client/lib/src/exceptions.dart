/// Base class of everything `OrdersApiClient` throws.
sealed class OrdersApiException implements Exception {
  const OrdersApiException();
}

/// The server has no such order, or the user may not read it.
class OrderNotFoundException extends OrdersApiException {
  const OrderNotFoundException();
}

/// The server answered 401 or 403.
class OrdersForbiddenException extends OrdersApiException {
  const OrdersForbiddenException();
}

/// Any other failure of a request, the network included.
class OrdersRequestException extends OrdersApiException {
  const OrdersRequestException(this.error, {this.code});

  final Object error;
  final int? code;

  @override
  String toString() => 'OrdersRequestException($code, $error)';
}

/// The row came back in a shape the client does not understand.
class OrdersDecodingException extends OrdersApiException {
  const OrdersDecodingException(this.error);

  final Object error;
}
