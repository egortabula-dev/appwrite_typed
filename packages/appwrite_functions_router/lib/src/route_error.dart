import 'package:appwrite_functions_router/src/route_response.dart';

/// A refusal: a handler or a middleware throws it, and the router answers
/// with its [status].
///
/// With a [body], the body is sent as it is, encoded as JSON. Without one,
/// the router sends `{"type": ..., "message": ...}`.
///
/// ```dart
/// final class ReportNotFound extends RouteError {
///   const ReportNotFound(String id)
///     : super(404, type: 'report_not_found', message: 'No report $id');
/// }
/// ```
class RouteError implements Exception {
  /// A refusal with [status], which must be from 400 to 599.
  const RouteError(
    this.status, {
    this.type,
    this.message,
    this.body,
    this.headers = const {},
  }) : assert(status >= 400 && status <= 599, 'status must be 4xx or 5xx');

  /// 400: the request is malformed.
  const RouteError.badRequest([String? message])
    : this(400, type: 'bad_request', message: message);

  /// 401: the caller must sign in.
  const RouteError.unauthorized([String? message])
    : this(401, type: 'unauthorized', message: message);

  /// 403: the caller may not do this.
  const RouteError.forbidden([String? message])
    : this(403, type: 'forbidden', message: message);

  /// 404: what the request is about does not exist.
  const RouteError.notFound([String? message])
    : this(404, type: 'not_found', message: message);

  /// The status code of the answer.
  final int status;

  /// The `type` of the default body; when null, one is picked by [status].
  final String? type;

  /// The `message` of the default body; when null, one is picked by
  /// [status].
  final String? message;

  /// The body to send instead of the default one: any value `jsonEncode`
  /// takes.
  final Object? body;

  /// Headers to send with the answer.
  final Map<String, String> headers;

  /// The body that goes out: [body], or the default one.
  Object? get responseBody =>
      body ??
      {
        'type': type ?? defaultType(status),
        'message': message ?? defaultMessage(status),
      };

  /// The answer this refusal is sent as: [responseBody] as JSON, with
  /// [status] and [headers].
  RouteResponse toResponse() =>
      RouteResponse.json(responseBody, status: status, headers: headers);

  /// The `type` the default body has for [status].
  static String defaultType(int status) => switch (status) {
    400 => 'bad_request',
    401 => 'unauthorized',
    403 => 'forbidden',
    404 => 'not_found',
    405 => 'method_not_allowed',
    409 => 'conflict',
    422 => 'unprocessable_entity',
    429 => 'too_many_requests',
    500 => 'internal_error',
    503 => 'unavailable',
    _ => 'error',
  };

  /// The `message` the default body has for [status].
  static String defaultMessage(int status) => switch (status) {
    400 => 'Bad request',
    401 => 'Unauthorized',
    403 => 'Forbidden',
    404 => 'Not found',
    405 => 'Method not allowed',
    409 => 'Conflict',
    422 => 'Unprocessable entity',
    429 => 'Too many requests',
    500 => 'Internal error',
    503 => 'Unavailable',
    _ => 'Error $status',
  };

  @override
  String toString() =>
      'RouteError($status, ${type ?? defaultType(status)}'
      '${message == null ? '' : ': $message'})';
}
