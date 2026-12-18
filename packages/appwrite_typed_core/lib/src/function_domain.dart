import 'dart:async';
import 'dart:convert';

import 'package:appwrite_typed_core/src/executions.dart';
import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:appwrite_typed_core/src/no_connection.dart';
import 'package:fpdart/fpdart.dart';
import 'package:http/http.dart' as http;

/// The domain of a function: where the routes that answer in parts are
/// called.
///
/// Appwrite passes an answer on in parts only there. A call through the
/// executions API, which every other route is called by, gets its answer
/// whole.
///
/// ```dart
/// final domain = FunctionDomain(
///   Uri.parse('https://assistant.example.com'),
///   jwt: Some(() => auth.createJwt()...),
/// );
/// ```
///
/// Appwrite lets anybody call a domain and tells the function nothing of
/// who calls: the roles of the function must have `any` or `guests`, and a
/// route that needs the user checks the token of [jwt] itself.
final class FunctionDomain {
  /// The domain at [url], such as `https://assistant.example.com`.
  ///
  /// [client] makes the requests; without one, each call has its own.
  FunctionDomain(
    this.url, {
    this.jwt = const Option.none(),
    Option<http.Client> client = const Option.none(),
  }) : _client = client;

  /// Where the function answers: a scheme and a host, without a path.
  final Uri url;

  /// Gives the JWT of the signed-in user, sent with each call as
  /// `authorization: Bearer <token>`; `None` from it calls as a guest.
  ///
  /// A JWT lives 15 minutes, and the server limits how many are made in an
  /// hour, so keep one while it is fresh.
  final Option<Future<Option<String>> Function()> jwt;

  final Option<http.Client> _client;

  /// Calls the function: a request with [method] to [path], with [body] and
  /// [headers]. The body goes as JSON unless [headers] give its
  /// `content-type`.
  ///
  /// The stream ends after a part that is not a [FunctionItem], and without
  /// one when the function has said all it had to. It never emits an error.
  /// Each wait for the server, for the first part and for every next one,
  /// is limited by [timeout]. Cancelling the stream closes the connection.
  Stream<FunctionPart> call({
    required String method,
    required String path,
    Option<String> body = const Option.none(),
    Map<String, String> headers = const {},
    Option<Duration> timeout = const Option.none(),
  }) {
    final call = _DomainCall(this, timeout);
    final controller = StreamController<FunctionPart>();
    call.parts = controller;
    controller
      ..onListen = () {
        unawaited(call.run(method, path, body, headers));
      }
      ..onPause = call.pause
      ..onResume = call.resume
      ..onCancel = call.close;
    return controller.stream;
  }
}

/// One value of an answer in parts: an item, or why there are no more.
sealed class FunctionPart {
  const FunctionPart();
}

/// The function gave one more item.
final class FunctionItem extends FunctionPart {
  /// Creates a [FunctionItem].
  const FunctionItem(this.executionId, this.data);

  /// The execution that answers.
  final ExecutionId executionId;

  /// The item as JSON.
  final String data;

  /// The item read as JSON by [read]. What does not read is a
  /// [MappingFailure] named by the execution.
  Either<MappingFailure, T> decode<T>(T Function(Object? json) read) =>
      FunctionResponse(
        executionId: executionId,
        statusCode: 200,
        body: data,
      ).decode(read);
}

/// The function answered, and not with a stream: its refusal, or that it
/// did not finish.
final class FunctionAnswered extends FunctionPart {
  /// Creates a [FunctionAnswered].
  const FunctionAnswered(this.response);

  /// What it answered.
  final FunctionResponse response;
}

/// The answer broke off before its end: the function threw or ran out of
/// its time, or the connection was lost.
final class FunctionBrokeOff extends FunctionPart {
  /// Creates a [FunctionBrokeOff].
  const FunctionBrokeOff(this.executionId);

  /// The execution that answered.
  final ExecutionId executionId;
}

/// The function was not asked, or its answer did not come in time.
final class FunctionNotAsked extends FunctionPart {
  /// Creates a [FunctionNotAsked].
  const FunctionNotAsked(this.failure);

  /// Why.
  final ExecutionFailure failure;
}

/// The name of the event that ends the answer of a route in parts. Without
/// it the answer broke off: a connection can close as if all were well.
const functionStreamEnd = 'end';

final class _DomainCall {
  _DomainCall(this._domain, this._timeout);

  final FunctionDomain _domain;
  final Option<Duration> _timeout;
  final _abort = Completer<void>();
  late final StreamController<FunctionPart> parts;
  http.Client? _own;
  StreamSubscription<String>? _lines;
  Timer? _timer;
  var _closed = false;

  Future<void> run(
    String method,
    String path,
    Option<String> body,
    Map<String, String> headers,
  ) async {
    _wait();
    try {
      final token = await _domain.jwt.match(
        () async => const Option<String>.none(),
        (jwt) => jwt(),
      );
      if (_closed) return;
      final request = http.AbortableRequest(
        method,
        _domain.url.resolve(path),
        abortTrigger: _abort.future,
      );
      if (body case Some(:final value)) {
        request
          ..bodyBytes = utf8.encode(value)
          ..headers['content-type'] = 'application/json';
      }
      request.headers.addAll({
        if (token case Some(:final value)) 'authorization': 'Bearer $value',
        for (final MapEntry(:key, :value) in headers.entries)
          key.toLowerCase(): value,
      });
      final client = _domain._client.getOrElse(() => _own = http.Client());
      final response = await client.send(request);
      if (_closed) return;
      final id = response.headers['x-appwrite-execution-id'];
      final type = response.headers['content-type'] ?? '';
      if (response.statusCode == 200 && type.startsWith('text/event-stream')) {
        _read(response, ExecutionId(id ?? ''));
        return;
      }
      final text = utf8.decode(
        await response.stream.toBytes(),
        allowMalformed: true,
      );
      // Only an answer of the function has an execution behind it: the rest
      // are the pages of Appwrite, which say why it was not asked.
      _end(
        id == null || response.statusCode == 408
            ? FunctionNotAsked(_failureOf(response.statusCode))
            : FunctionAnswered(
                FunctionResponse(
                  executionId: ExecutionId(id),
                  statusCode: response.statusCode,
                  body: text,
                  // Appwrite puts a page of its own in place of an answer
                  // with no body, as one of a function that threw.
                  finished:
                      response.statusCode != 500 ||
                      text.isNotEmpty && !type.startsWith('text/html'),
                  headers: response.headers,
                ),
              ),
      );
    } on Object catch (error, stackTrace) {
      _end(
        FunctionNotAsked(
          error is http.ClientException ||
                  error is TimeoutException ||
                  isNoConnectionMessage('$error')
              ? const ExecutionNoConnection()
              : ExecutionUnexpected(error, stackTrace),
        ),
      );
    }
  }

  void _read(http.StreamedResponse response, ExecutionId id) {
    var data = <String>[];
    String? event;
    _wait();
    _lines = response.stream
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(
          (line) {
            _wait();
            if (line.isEmpty) {
              if (event == functionStreamEnd) {
                _end();
              } else if (data.isNotEmpty) {
                parts.add(FunctionItem(id, data.join('\n')));
              }
              data = [];
              event = null;
              return;
            }
            final colon = line.indexOf(':');
            final name = colon < 0 ? line : line.substring(0, colon);
            final rest = colon < 0 ? '' : line.substring(colon + 1);
            final value = rest.startsWith(' ') ? rest.substring(1) : rest;
            if (name == 'data') data.add(value);
            if (name == 'event') event = value;
          },
          onError: (Object _) => _end(FunctionBrokeOff(id)),
          onDone: () => _end(FunctionBrokeOff(id)),
          cancelOnError: true,
        );
    if (parts.isPaused) _lines?.pause();
  }

  /// Starts the wait for the next thing the server sends.
  void _wait() {
    _timer?.cancel();
    if (_closed) return;
    if (_timeout case Some(:final value)) {
      _timer = Timer(
        value,
        () => _end(const FunctionNotAsked(ExecutionTimedOut())),
      );
    }
  }

  void pause() {
    // Nobody reads, so nothing comes: that is not the server's silence.
    _timer?.cancel();
    _lines?.pause();
  }

  void resume() {
    _lines?.resume();
    _wait();
  }

  /// Gives [last], when there is one, and ends the stream.
  void _end([FunctionPart? last]) {
    if (_closed) return;
    if (last != null) parts.add(last);
    unawaited(close());
    unawaited(parts.close());
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _timer?.cancel();
    if (!_abort.isCompleted) _abort.complete();
    unawaited(_lines?.cancel().catchError((Object _) {}));
    _own?.close();
  }

  static ExecutionFailure _failureOf(int statusCode) => switch (statusCode) {
    // 400 is a build that failed or is not ready, 404 no function there.
    400 || 404 => const ExecutionUnavailable(),
    401 || 403 => const ExecutionForbidden(),
    408 => const ExecutionTimedOut(),
    429 => const ExecutionRateLimited(),
    >= 500 && != 501 => ExecutionServerError(statusCode),
    _ => ExecutionUnexpected(
      StateError('The domain of the function answered $statusCode.'),
      StackTrace.current,
    ),
  };
}
