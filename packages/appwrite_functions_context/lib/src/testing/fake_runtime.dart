// The fake mirrors the context the open-runtimes Dart server hands a
// function, member for member, so that a function talks to it through the
// same dynamic calls it makes in production.
// ignore_for_file: avoid_dynamic_calls

import 'dart:convert';

/// The context of one execution, shaped like the runtime's `RuntimeContext`.
final class FakeRuntimeContext {
  /// A context whose request is [req]. [environment], when given, stands
  /// for the variables of the function in place of those of the process.
  FakeRuntimeContext(this.req, {this.environment});

  /// The request, as `context.req`.
  final FakeRuntimeRequest req;

  /// The variables of the function the context gives `ctx.env`, or null
  /// for those of the process.
  final Map<String, String>? environment;

  /// The response builders, as `context.res`.
  final FakeRuntimeResponse res = FakeRuntimeResponse();

  /// Lines written with `context.log`.
  final List<String> logs = [];

  /// Lines written with `context.error`.
  final List<String> errors = [];

  /// As `context.log`.
  void log(dynamic message) => logs.add('$message');

  /// As `context.error`.
  void error(dynamic message) => errors.add('$message');
}

/// The request, shaped like the runtime's `RuntimeRequest`.
final class FakeRuntimeRequest {
  /// A request with the given parts. [headers] must have lowercase names,
  /// as the runtime gives them.
  FakeRuntimeRequest({
    required this.method,
    required this.path,
    required this.queryString,
    required this.query,
    required this.headers,
    required this.bodyBinary,
    this.scheme = 'https',
    this.host = 'function.test',
    this.port = 443,
  }) : url = Uri(
         scheme: scheme,
         host: host,
         port: port,
         path: path,
         query: queryString.isEmpty ? null : queryString,
       ).toString();

  /// As `context.req.method`.
  final String method;

  /// As `context.req.scheme`.
  final String scheme;

  /// As `context.req.host`.
  final String host;

  /// As `context.req.port`.
  final int port;

  /// As `context.req.path`: percent-encoded, like `Uri.path`.
  final String path;

  /// As `context.req.queryString`.
  final String queryString;

  /// As `context.req.query`.
  final Map<String, String> query;

  /// As `context.req.headers`.
  final Map<String, dynamic> headers;

  /// As `context.req.bodyBinary`.
  final List<int> bodyBinary;

  /// As `context.req.url`.
  final String url;

  /// As `context.req.bodyText`: throws on bytes that are not UTF-8.
  String get bodyText => utf8.decode(bodyBinary);

  /// As `context.req.bodyRaw`.
  String get bodyRaw => bodyText;

  /// As `context.req.bodyJson`: throws when the body is not JSON.
  dynamic get bodyJson => jsonDecode(bodyText);

  /// As `context.req.body`.
  dynamic get body {
    final contentType = '${headers['content-type'] ?? 'text/plain'}'
        .toLowerCase();
    if (contentType.startsWith('application/json')) {
      return bodyBinary.isEmpty ? <String, dynamic>{} : bodyJson;
    }
    return bodyText;
  }
}

/// The response builders, shaped like the runtime's `RuntimeResponse`.
///
/// Each returns the map the runtime turns into the HTTP answer.
final class FakeRuntimeResponse {
  /// As `context.res.binary`.
  Map<String, dynamic> binary(
    List<int> bytes, [
    int statusCode = 200,
    Map<String, dynamic> headers = const {},
  ]) => {'body': bytes, 'statusCode': statusCode, 'headers': headers};

  /// As `context.res.send`.
  Map<String, dynamic> send(
    String body, [
    int statusCode = 200,
    Map<String, dynamic> headers = const {},
  ]) => text(body, statusCode, headers);

  /// As `context.res.text`.
  Map<String, dynamic> text(
    String body, [
    int statusCode = 200,
    Map<String, dynamic> headers = const {},
  ]) => binary(utf8.encode(body), statusCode, headers);

  /// As `context.res.json`.
  Map<String, dynamic> json(
    Map<String, dynamic> json, [
    int statusCode = 200,
    Map<String, dynamic> headers = const {},
  ]) => text(jsonEncode(json), statusCode, {
    ...headers,
    'content-type': 'application/json',
  });

  /// As `context.res.empty`.
  Map<String, dynamic> empty() => text('', 204, const {});

  /// As `context.res.redirect`.
  Map<String, dynamic> redirect(
    String url, [
    int statusCode = 301,
    Map<String, dynamic> headers = const {},
  ]) => text('', statusCode, {...headers, 'location': url});

  /// As `context.res.sendStream`.
  Map<String, dynamic> sendStream(
    Stream<dynamic> source, [
    int statusCode = 200,
    Map<String, dynamic> headers = const {},
  ]) => {'stream': source, 'statusCode': statusCode, 'headers': headers};
}
