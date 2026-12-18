import 'dart:convert';
import 'dart:typed_data';

import 'package:appwrite_functions_context/appwrite_functions_context.dart';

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

  /// Bytes sent as they come.
  stream,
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

  /// An answer whose parts are sent as [body] gives them; set its
  /// `content-type` in [headers].
  ///
  /// Appwrite passes the parts on only to a call through the domain of the
  /// function, for 60 seconds at most. A call through the executions API,
  /// which is what the SDKs make, gets the whole body at the end.
  ///
  /// The router waits for the first part before it answers. What [body]
  /// throws before it is treated as thrown by the handler, so an `async*`
  /// function can refuse with a `RouteError`. What it throws later is
  /// logged, and the answer breaks off.
  RouteResponse.stream(
    Stream<List<int>> body, {
    int status = 200,
    Map<String, String> headers = const {},
  }) : this._(RouteResponseType.stream, status, body, headers);

  /// An answer of [events] sent as they come, as `text/event-stream`, which
  /// a browser reads with `EventSource`. See [RouteResponse.stream].
  RouteResponse.events(
    Stream<ServerEvent> events, {
    int status = 200,
    Map<String, String> headers = const {},
  }) : this.stream(
         events.map((event) => utf8.encode(event.encode())),
         status: status,
         headers: {
           'content-type': 'text/event-stream',
           'cache-control': 'no-cache',
           ...headers,
         },
       );

  /// What the body is.
  final RouteResponseType type;

  /// The status code.
  final int status;

  /// The body: the JSON value, the text, the bytes as a [Uint8List], the
  /// location of a redirect, the `Stream<List<int>>` of a stream, or null
  /// when [type] is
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
