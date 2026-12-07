import 'dart:typed_data';

/// What a [RouteResponse] carries.
enum RouteResponseType {
  /// A JSON value.
  json,

  /// Plain text.
  text,

  /// Raw bytes.
  bytes,

  /// No body: 204.
  empty,

  /// A redirect to a location.
  redirect,
}

/// The answer of a route: a status, headers and a body, as a value.
///
/// A handler returns one instead of calling `ctx.res`, so a test or a
/// middleware sees the answer before it is sent.
final class RouteResponse {
  const RouteResponse._(this.type, this.status, this.body, this.headers);

  /// A JSON answer: [body] is any value `jsonEncode` takes, sent with
  /// `content-type: application/json`.
  const RouteResponse.json(
    Object? body, {
    int status = 200,
    Map<String, String> headers = const {},
  }) : this._(RouteResponseType.json, status, body, headers);

  /// A plain text answer.
  const RouteResponse.text(
    String body, {
    int status = 200,
    Map<String, String> headers = const {},
  }) : this._(RouteResponseType.text, status, body, headers);

  /// An answer of raw bytes; set its `content-type` in [headers].
  RouteResponse.bytes(
    List<int> body, {
    int status = 200,
    Map<String, String> headers = const {},
  }) : this._(
         RouteResponseType.bytes,
         status,
         body is Uint8List ? body : Uint8List.fromList(body),
         headers,
       );

  /// An answer with no body: 204.
  const RouteResponse.empty({Map<String, String> headers = const {}})
    : this._(RouteResponseType.empty, 204, null, headers);

  /// A redirect to [location].
  const RouteResponse.redirect(
    String location, {
    int status = 302,
    Map<String, String> headers = const {},
  }) : this._(RouteResponseType.redirect, status, location, headers);

  /// What the body is.
  final RouteResponseType type;

  /// The status code.
  final int status;

  /// The body: the JSON value, the text, the bytes as a [Uint8List], the
  /// location of a redirect, or null when [type] is
  /// [RouteResponseType.empty].
  final Object? body;

  /// Headers to send.
  final Map<String, String> headers;

  /// This answer with [headers] added; a name given here replaces the same
  /// name, in any case, that the answer had.
  RouteResponse withHeaders(Map<String, String> headers) {
    final names = {for (final name in headers.keys) name.toLowerCase()};
    return RouteResponse._(type, status, body, {
      for (final MapEntry(:key, :value) in this.headers.entries)
        if (!names.contains(key.toLowerCase())) key: value,
      ...headers,
    });
  }

  @override
  String toString() => 'RouteResponse($status, ${type.name})';
}
