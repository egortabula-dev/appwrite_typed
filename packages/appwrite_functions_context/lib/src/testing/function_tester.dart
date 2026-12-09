import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:appwrite_functions_context/src/enums/enums.dart';
import 'package:appwrite_functions_context/src/testing/fake_runtime.dart';

/// The entry point of a function: its `main`.
typedef FunctionEntryPoint = FutureOr<dynamic> Function(dynamic context);

/// Runs a function the way Appwrite runs it, with no Appwrite.
///
/// The tester builds the same context the Dart runtime builds, calls the
/// function's entry point with it, and hands back what the function
/// answered, together with what it logged.
///
/// ```dart
/// final tester = FunctionTester(main);
///
/// final response = await tester.post('/reports', json: {'period': 'week'});
///
/// expect(response.status, 201);
/// expect(response.json, containsPair('period', 'week'));
/// ```
final class FunctionTester {
  /// A tester of the function whose entry point is [entryPoint].
  ///
  /// [environment], when given, is what `ctx.env` reads in place of the
  /// variables of the process: the variables of the function, as its
  /// settings on the server would set them.
  const FunctionTester(this.entryPoint, {this.environment});

  /// The function under test.
  final FunctionEntryPoint entryPoint;

  /// The variables of the function, or null for those of the process.
  final Map<String, String>? environment;

  /// Sends an HTTP request and returns the function's answer.
  ///
  /// [path] is the path as it arrives, percent-encoded, and may carry a
  /// query string: `/reports/a%2Fb?limit=10`. [query] adds to it.
  ///
  /// At most one body is sent: [json] is encoded and sent with
  /// `content-type: application/json`, [text] and [bytes] are sent as they
  /// are. [headers] are sent as given, their names in lower case.
  ///
  /// [userId] and [userJwt] stand for a signed-in caller. [trigger] and
  /// [event] say what started the execution; see [schedule] and [event] for
  /// the usual shapes.
  Future<TestResponse> request(
    HttpMethod method,
    String path, {
    Object? json,
    String? text,
    List<int>? bytes,
    Map<String, String> headers = const {},
    Map<String, String> query = const {},
    String? userId,
    String? userJwt,
    AppwriteTrigger trigger = AppwriteTrigger.http,
    String? event,
  }) => send(
    method.value,
    path,
    json: json,
    text: text,
    bytes: bytes,
    headers: headers,
    query: query,
    userId: userId,
    userJwt: userJwt,
    trigger: trigger,
    event: event,
  );

  /// As [request], with a method given by name, which may be one that
  /// [HttpMethod] does not know, such as `PROPFIND`.
  Future<TestResponse> send(
    String method,
    String path, {
    Object? json,
    String? text,
    List<int>? bytes,
    Map<String, String> headers = const {},
    Map<String, String> query = const {},
    String? userId,
    String? userJwt,
    AppwriteTrigger trigger = AppwriteTrigger.http,
    String? event,
  }) async {
    final bodies = [json, text, bytes].where((body) => body != null);
    if (bodies.length > 1) {
      throw ArgumentError('Send one body at most: json, text or bytes.');
    }

    final question = path.indexOf('?');
    final rawPath = question < 0 ? path : path.substring(0, question);
    final pathQuery = question < 0 ? '' : path.substring(question + 1);
    final queryString = [
      if (pathQuery.isNotEmpty) pathQuery,
      if (query.isNotEmpty) Uri(queryParameters: query).query,
    ].join('&');

    final body = switch ((json, text, bytes)) {
      (final Object json, _, _) => utf8.encode(jsonEncode(json)),
      (_, final String text, _) => utf8.encode(text),
      (_, _, final List<int> bytes) => bytes,
      _ => <int>[],
    };

    final context = FakeRuntimeContext(
      FakeRuntimeRequest(
        method: method.toUpperCase(),
        path: rawPath.isEmpty ? '/' : rawPath,
        queryString: queryString,
        query: queryString.isEmpty ? {} : Uri.splitQueryString(queryString),
        bodyBinary: body,
        headers: {
          'x-appwrite-trigger': trigger.name,
          'x-appwrite-event': event ?? '',
          'x-appwrite-key': 'test-key',
          'x-appwrite-user-id': userId ?? '',
          'x-appwrite-user-jwt': userJwt ?? '',
          'x-appwrite-execution-id': 'test-execution',
          'x-appwrite-client-ip': '127.0.0.1',
          if (json != null) 'content-type': 'application/json',
          'content-length': '${body.length}',
          for (final MapEntry(:key, :value) in headers.entries)
            key.toLowerCase(): value,
        },
      ),
      environment: environment,
    );

    final output = await entryPoint(context);
    if (output is! Map ||
        output['statusCode'] is! int ||
        output['body'] is! List<int>) {
      throw StateError(
        'The function answered with ${output.runtimeType}, not with a '
        'response: return the result of one of the context.res builders.',
      );
    }
    final headersOut = output['headers'] as Map? ?? const {};
    return TestResponse(
      status: output['statusCode'] as int,
      headers: {
        for (final MapEntry(:key, :value) in headersOut.entries)
          '$key'.toLowerCase(): '$value',
      },
      bytes: Uint8List.fromList(output['body'] as List<int>),
      logs: List.unmodifiable(context.logs),
      errors: List.unmodifiable(context.errors),
    );
  }

  /// Sends a GET request; see [request].
  Future<TestResponse> get(
    String path, {
    Map<String, String> headers = const {},
    Map<String, String> query = const {},
    String? userId,
    String? userJwt,
  }) => request(
    HttpMethod.get,
    path,
    headers: headers,
    query: query,
    userId: userId,
    userJwt: userJwt,
  );

  /// Sends a POST request; see [request].
  Future<TestResponse> post(
    String path, {
    Object? json,
    String? text,
    List<int>? bytes,
    Map<String, String> headers = const {},
    Map<String, String> query = const {},
    String? userId,
    String? userJwt,
  }) => request(
    HttpMethod.post,
    path,
    json: json,
    text: text,
    bytes: bytes,
    headers: headers,
    query: query,
    userId: userId,
    userJwt: userJwt,
  );

  /// Sends a PUT request; see [request].
  Future<TestResponse> put(
    String path, {
    Object? json,
    String? text,
    List<int>? bytes,
    Map<String, String> headers = const {},
    Map<String, String> query = const {},
    String? userId,
    String? userJwt,
  }) => request(
    HttpMethod.put,
    path,
    json: json,
    text: text,
    bytes: bytes,
    headers: headers,
    query: query,
    userId: userId,
    userJwt: userJwt,
  );

  /// Sends a PATCH request; see [request].
  Future<TestResponse> patch(
    String path, {
    Object? json,
    String? text,
    List<int>? bytes,
    Map<String, String> headers = const {},
    Map<String, String> query = const {},
    String? userId,
    String? userJwt,
  }) => request(
    HttpMethod.patch,
    path,
    json: json,
    text: text,
    bytes: bytes,
    headers: headers,
    query: query,
    userId: userId,
    userJwt: userJwt,
  );

  /// Sends a DELETE request; see [request].
  Future<TestResponse> delete(
    String path, {
    Map<String, String> headers = const {},
    Map<String, String> query = const {},
    String? userId,
    String? userJwt,
  }) => request(
    HttpMethod.delete,
    path,
    headers: headers,
    query: query,
    userId: userId,
    userJwt: userJwt,
  );

  /// Runs the function as its schedule does: a POST to `/` with no body.
  Future<TestResponse> schedule() =>
      request(HttpMethod.post, '/', trigger: AppwriteTrigger.schedule);

  /// Runs the function as the Appwrite [event] does, such as
  /// `databases.main.tables.orders.rows.r1.create`: a POST to `/` whose
  /// body is [payload], the resource the event is about.
  Future<TestResponse> event(String event, {Object? payload}) => request(
    HttpMethod.post,
    '/',
    json: payload,
    trigger: AppwriteTrigger.event,
    event: event,
  );
}

/// What a function answered under [FunctionTester].
final class TestResponse {
  /// An answer with the given parts.
  const TestResponse({
    required this.status,
    required this.headers,
    required this.bytes,
    required this.logs,
    required this.errors,
  });

  /// The status code.
  final int status;

  /// The headers, by lowercase name.
  final Map<String, String> headers;

  /// The body as it would be sent.
  final Uint8List bytes;

  /// The lines the function logged with `ctx.log`, in order.
  final List<String> logs;

  /// The lines the function logged with `ctx.error`, in order.
  final List<String> errors;

  /// The body as text.
  String get text => utf8.decode(bytes);

  /// The body decoded as JSON; throws [FormatException] when it is not.
  Object? get json => jsonDecode(text);

  @override
  String toString() => 'TestResponse($status, $text)';
}
