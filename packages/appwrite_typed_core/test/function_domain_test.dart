import 'dart:async';
import 'dart:convert';

import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  const events = {
    'content-type': 'text/event-stream; charset=utf-8',
    'x-appwrite-execution-id': 'e1',
  };
  final requests = <http.BaseRequest>[];
  final bodies = <String>[];

  setUp(() {
    requests.clear();
    bodies.clear();
  });

  FunctionDomain domain(
    FutureOr<http.StreamedResponse> Function() answer, {
    Option<Future<Option<String>> Function()> jwt = const Option.none(),
  }) => FunctionDomain(
    Uri.parse('https://chat.test'),
    jwt: jwt,
    client: Some(
      MockClient.streaming((request, body) async {
        requests.add(request);
        bodies.add(await body.bytesToString());
        return answer();
      }),
    ),
  );

  http.StreamedResponse streamed(Stream<String> body) =>
      http.StreamedResponse(body.transform(utf8.encoder), 200, headers: events);

  http.StreamedResponse whole(
    int status,
    String body, {
    String type = 'application/json',
    String? execution = 'e1',
  }) => http.StreamedResponse(
    Stream.value(utf8.encode(body)),
    status,
    headers: {'content-type': type, 'x-appwrite-execution-id': ?execution},
  );

  Future<List<FunctionPart>> partsOf(
    FutureOr<http.StreamedResponse> Function() answer,
  ) => domain(answer).call(method: 'GET', path: '/x').toList();

  /// What the parts are, in short.
  List<String> brief(List<FunctionPart> parts) => [
    for (final part in parts)
      switch (part) {
        FunctionItem(:final data) => data,
        FunctionAnswered(:final response) =>
          '${response.statusCode} ${response.finished}',
        FunctionBrokeOff(:final executionId) => 'broke ${executionId.value}',
        FunctionNotAsked(:final failure) => '${failure.runtimeType}',
      },
  ];

  test('sends the request with the token, the body and the headers', () async {
    await domain(
          () => streamed(Stream.value('event: end\ndata:\n\n')),
          jwt: Some(() async => const Some('token')),
        )
        .call(
          method: 'POST',
          path: '/chats/a%2Fb?x=1',
          body: const Some('{"q":"да"}'),
          headers: {'Accept-Language': 'ru'},
        )
        .drain<void>();

    expect(requests.single.method, 'POST');
    expect('${requests.single.url}', 'https://chat.test/chats/a%2Fb?x=1');
    expect(bodies.single, '{"q":"да"}');
    expect(requests.single.headers, {
      'authorization': 'Bearer token',
      'content-type': 'application/json',
      'accept-language': 'ru',
    });
  });

  test('a guest sends no token', () async {
    await domain(
      () => streamed(Stream.value('event: end\ndata:\n\n')),
      jwt: Some(() async => const Option.none()),
    ).call(method: 'GET', path: '/x').drain<void>();
    expect(requests.single.headers, isNot(contains('authorization')));
  });

  test('gives items as they come, however the bytes are cut', () async {
    final source = StreamController<List<int>>();
    final got = <String>[];
    final done =
        domain(
          () => http.StreamedResponse(source.stream, 200, headers: events),
        ).call(method: 'GET', path: '/x').listen((part) {
          got.addAll(brief([part]));
        }).asFuture<void>();
    final bytes = utf8.encode('data: "да"\n\ndata: {\ndata: }\r\n\r\n');
    for (final byte in bytes.take(bytes.length - 2)) {
      source.add([byte]);
    }
    await pumpEventQueue();
    expect(got, ['"да"']);
    source.add(bytes.sublist(bytes.length - 2));
    await pumpEventQueue();
    expect(got, ['"да"', '{\n}']);
    source.add(utf8.encode('event: end\ndata:\n\n'));
    await done;
    expect(got, hasLength(2));
  });

  test('an answer that stops without its end broke off', () async {
    expect(brief(await partsOf(() => streamed(Stream.value('data: 1\n\n')))), [
      '1',
      'broke e1',
    ]);
    Stream<String> failing() async* {
      yield 'data: 1\n\n';
      throw http.ClientException('Connection closed');
    }

    expect(brief(await partsOf(() => streamed(failing()))), ['1', 'broke e1']);
  });

  test('a refusal of the function is its answer', () async {
    final parts = await partsOf(() => whole(429, '{"limit":1}'));
    final response = (parts.single as FunctionAnswered).response;
    expect(response.statusCode, 429);
    expect(response.body, '{"limit":1}');
    expect(response.executionId.value, 'e1');
    expect(response.finished, isTrue);
  });

  test('a page of Appwrite with an execution is no answer', () async {
    expect(
      brief(await partsOf(() => whole(500, '<html>', type: 'text/html'))),
      ['500 false'],
    );
    expect(brief(await partsOf(() => whole(500, ''))), ['500 false']);
    expect(brief(await partsOf(() => whole(500, '{}'))), ['500 true']);
  });

  test('a page with no execution says why it was not asked', () async {
    for (final (status, failure) in [
      (400, 'ExecutionUnavailable'),
      (404, 'ExecutionUnavailable'),
      (401, 'ExecutionForbidden'),
      (408, 'ExecutionTimedOut'),
      (429, 'ExecutionRateLimited'),
      (503, 'ExecutionServerError'),
      (302, 'ExecutionUnexpected'),
    ]) {
      expect(
        brief(
          await partsOf(
            () => whole(status, '<html>', type: 'text/html', execution: null),
          ),
        ),
        [failure],
        reason: '$status',
      );
    }
  });

  test('no network and a failed token arrive as values', () async {
    expect(
      brief(await partsOf(() => throw http.ClientException('no network'))),
      ['ExecutionNoConnection'],
    );
    final noToken = await domain(
      () => fail('not asked'),
      jwt: Some(() async => throw StateError('no session')),
    ).call(method: 'GET', path: '/x').toList();
    expect(brief(noToken), ['ExecutionUnexpected']);
  });

  test('the limit is on each silence of the server', () async {
    Stream<String> slow() async* {
      for (var i = 0; i < 4; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 60));
        yield 'data: $i\n\n';
      }
      await Completer<void>().future;
    }

    final got = await domain(() => streamed(slow()))
        .call(
          method: 'GET',
          path: '/x',
          timeout: const Some(Duration(milliseconds: 180)),
        )
        .toList();
    expect(brief(got), ['0', '1', '2', '3', 'ExecutionTimedOut']);

    final silent = await domain(() => Completer<http.StreamedResponse>().future)
        .call(
          method: 'GET',
          path: '/x',
          timeout: const Some(Duration(milliseconds: 20)),
        )
        .toList();
    expect(brief(silent), ['ExecutionTimedOut']);
  });

  test('cancelling closes the connection', () async {
    final cancelled = Completer<void>();
    final source = StreamController<List<int>>(onCancel: cancelled.complete)
      ..add(utf8.encode('data: 1\n\n'));
    final first = await domain(
      () => http.StreamedResponse(source.stream, 200, headers: events),
    ).call(method: 'GET', path: '/x').first;
    expect(first, isA<FunctionItem>());
    await cancelled.future.timeout(const Duration(seconds: 1));
  });
}
