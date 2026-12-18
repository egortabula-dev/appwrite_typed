import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:appwrite_functions_context/src/enums/enums.dart';
import 'package:appwrite_functions_context/src/models/server_event.dart';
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
  /// [event] say what started the execution; see [schedule], [event] and
  /// [email] for the usual shapes. A trigger [AppwriteTrigger] does not
  /// know is sent as a header: `headers: {'x-appwrite-trigger': 'webhook'}`.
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
          // Appwrite sends neither with an email.
          if (trigger != AppwriteTrigger.email) ...{
            'x-appwrite-execution-id': 'test-execution',
            'x-appwrite-client-ip': '127.0.0.1',
          },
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
        (output['body'] is! List<int> && output['stream'] is! Stream)) {
      throw StateError(
        'The function answered with ${output.runtimeType}, not with a '
        'response: return the result of one of the context.res builders.',
      );
    }
    var status = output['statusCode'] as int;
    var headersOut = output['headers'] as Map? ?? const {};
    final parts = <Uint8List>[];
    var brokeOff = false;
    if (output['stream'] case final Stream<dynamic> stream) {
      try {
        await for (final part in stream) {
          parts.add(
            Uint8List.fromList(
              part is String ? utf8.encode(part) : part as List<int>,
            ),
          );
        }
      } catch (error, stackTrace) {
        context
          ..error('$error')
          ..error('$stackTrace');
        if (parts.isEmpty) {
          // Nothing is sent yet, so the runtime can still answer 500.
          status = 500;
          headersOut = const {};
        } else {
          brokeOff = true;
        }
      }
    } else {
      parts.add(Uint8List.fromList(output['body'] as List<int>));
    }
    return TestResponse(
      status: status,
      headers: {
        for (final MapEntry(:key, :value) in headersOut.entries)
          '$key'.toLowerCase(): '$value',
      },
      bytes: Uint8List.fromList([for (final part in parts) ...part]),
      parts: List.unmodifiable(parts),
      brokeOff: brokeOff,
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
  /// `tablesdb.main.tables.orders.rows.r1.create`: a POST to `/` whose
  /// body is [payload], the resource the event is about.
  Future<TestResponse> event(String event, {Object? payload}) => request(
    HttpMethod.post,
    '/',
    json: payload,
    trigger: AppwriteTrigger.event,
    event: event,
  );

  /// Runs the function as an email that arrives at its address [recipient]
  /// does on Appwrite Cloud: a POST to `/` whose `multipart/form-data`
  /// body has a part `email` with [email] as JSON, then one part for each
  /// of [attachments], named by its id, with its bytes.
  ///
  /// [email] has the fields Appwrite documents, such as `id`, `envelope`,
  /// `from`, `subject`, `text` and `attachments`; give only those the
  /// function reads. `x-appwrite-email-id` is its `id`, or `test-email`.
  ///
  /// ```dart
  /// final response = await tester.email({
  ///   'id': 'd1',
  ///   'from': 'Walter <walter@example.net>',
  ///   'subject': 'Order 1042',
  ///   'text': 'It did not arrive.',
  ///   'attachments': <Object>[],
  /// });
  /// ```
  Future<TestResponse> email(
    Map<String, Object?> email, {
    Map<String, List<int>> attachments = const {},
    String recipient = 'contact@function-project.appwrite.email',
    Map<String, String> headers = const {},
  }) {
    const boundary = 'appwrite-email-test-boundary';
    final body = BytesBuilder(copy: false)
      ..add(
        utf8.encode(
          '--$boundary\r\n'
          'Content-Disposition: form-data; name="email"\r\n'
          'Content-Type: application/json\r\n\r\n'
          '${jsonEncode(email)}',
        ),
      );
    for (final MapEntry(key: id, value: bytes) in attachments.entries) {
      body
        ..add(
          utf8.encode(
            '\r\n--$boundary\r\n'
            'Content-Disposition: form-data; name="$id"\r\n'
            'Content-Type: application/octet-stream\r\n\r\n',
          ),
        )
        ..add(bytes);
    }
    body.add(utf8.encode('\r\n--$boundary--\r\n'));
    final at = recipient.lastIndexOf('@');
    return request(
      HttpMethod.post,
      '/',
      bytes: body.takeBytes(),
      trigger: AppwriteTrigger.email,
      headers: {
        'content-type': 'multipart/form-data; boundary=$boundary',
        'x-appwrite-email-id': '${email['id'] ?? 'test-email'}',
        'x-appwrite-email-recipient': recipient,
        'x-appwrite-email-domain': at < 0 ? '' : recipient.substring(at + 1),
        ...headers,
      },
    );
  }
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
    this.parts = const [],
    this.brokeOff = false,
  });

  /// The status code.
  final int status;

  /// The headers, by lowercase name.
  final Map<String, String> headers;

  /// The body as it would be sent; the whole of it when it is a stream.
  final Uint8List bytes;

  /// The parts the body is sent in: one for each value of a stream, and a
  /// single one for any other answer.
  final List<Uint8List> parts;

  /// Whether the stream of the body failed after its first part: the caller
  /// got [bytes] and then a broken connection.
  final bool brokeOff;

  /// The lines the function logged with `ctx.log`, in order.
  final List<String> logs;

  /// The lines the function logged with `ctx.error`, in order.
  final List<String> errors;

  /// The body as text.
  String get text => utf8.decode(bytes);

  /// The body as the events of `ctx.res.events`.
  List<ServerEvent> get events => ServerEvent.parse(text);

  /// The body decoded as JSON; throws [FormatException] when it is not.
  Object? get json => jsonDecode(text);

  @override
  String toString() => 'TestResponse($status, $text)';
}
