import 'dart:async';
import 'dart:convert';

import 'package:appwrite_functions_router/appwrite_functions_router.dart';
import 'package:appwrite_functions_router/testing.dart';
import 'package:test/test.dart';

void main() {
  FunctionTester testerOf(Stream<ServerEvent> Function(RouteRequest) events) =>
      FunctionTester(
        (FunctionRouter(logRequests: true)
              ..get('/x', (req) => RouteResponse.events(events(req)))
              ..beforeSend((_, res) => res.withHeaders({'x-hook': 'yes'})))
            .handle,
      );

  test('events go out one by one', () async {
    final got = await testerOf(
      (_) => Stream.fromIterable([
        ServerEvent('a\nb', event: 'word', id: '1'),
        ServerEvent(''),
      ]),
    ).get('/x');

    expect(got.status, 200);
    expect(got.headers['content-type'], 'text/event-stream');
    expect(got.headers['x-hook'], 'yes');
    expect(got.parts.map(utf8.decode), [
      'event: word\nid: 1\ndata: a\ndata: b\n\n',
      'data: \n\n',
    ]);
    expect(got.events.map((event) => (event.event, event.id, event.data)), [
      ('word', '1', 'a\nb'),
      (null, null, ''),
    ]);
    expect(got.brokeOff, isFalse);
  });

  test('bytes keep the status and the headers of the route', () async {
    final tester = FunctionTester(
      (FunctionRouter()..get(
            '/x',
            (_) => RouteResponse.stream(
              Stream.fromIterable([
                [1, 2],
                [3],
              ]),
              status: 206,
              headers: {'content-type': 'audio/mpeg'},
            ),
          ))
          .handle,
    );
    final got = await tester.get('/x');
    expect(got.status, 206);
    expect(got.headers['content-type'], 'audio/mpeg');
    expect(got.parts, [
      [1, 2],
      [3],
    ]);
  });

  test('a stream with nothing in it answers with an empty body', () async {
    final got = await testerOf((_) => const Stream.empty()).get('/x');
    expect(got.status, 200);
    expect(got.bytes, isEmpty);
  });

  test('a refusal before the first event is an answer like any', () async {
    final got = await testerOf((_) async* {
      throw const RouteError(429, body: {'limit': 1});
    }).get('/x');
    expect(got.status, 429);
    expect(got.json, {'limit': 1});
    expect(got.headers['x-hook'], 'yes');
  });

  test('another error before the first event is a 500', () async {
    final got = await testerOf((_) async* {
      throw StateError('boom');
    }).get('/x');
    expect(got.status, 500);
    expect(got.json, containsPair('type', 'internal_error'));
    expect(got.errors.join(), contains('Unhandled error in GET /x'));
  });

  test('an error after it breaks the answer off and is logged', () async {
    final got = await testerOf((_) async* {
      yield ServerEvent('a');
      throw StateError('boom');
    }).get('/x');
    expect(got.status, 200);
    expect(got.events.single.data, 'a');
    expect(got.brokeOff, isTrue);
    expect(got.errors.join('\n'), contains('GET /x broke off'));
    expect(got.errors.join('\n'), contains('boom'));
  });

  test('the source is cancelled when the caller goes', () async {
    final cancelled = Completer<void>();
    final source = StreamController<List<int>>(onCancel: cancelled.complete)
      ..add([1])
      ..add([2]);
    Stream<List<int>>? body;
    final router = FunctionRouter()
      ..get('/x', (_) => RouteResponse.stream(source.stream))
      ..beforeSend((_, response) {
        body = response.body! as Stream<List<int>>;
        return const RouteResponse.empty();
      });
    await FunctionTester(router.handle).get('/x');

    expect(await body!.first, [1]);
    await cancelled.future.timeout(const Duration(seconds: 1));
  });

  test('a field of an event holds no line break', () {
    expect(() => ServerEvent('a', event: 'x\ny'), throwsArgumentError);
    expect(() => ServerEvent('a', id: 'x\r'), throwsArgumentError);
  });

  test('an event the text breaks off in is left out', () {
    final events = ServerEvent.parse(': note\r\ndata:a\r\n\r\ndata: b\n');
    expect(events.map((event) => event.data), ['a']);
  });

  group('callerJwt', () {
    final tester = FunctionTester(
      (FunctionRouter()..get('/x', (req) => RouteResponse.json(req.callerJwt)))
          .handle,
    );
    Future<Object?> of(String? authorization, {String? userJwt}) async =>
        (await tester.get(
          '/x',
          headers: {'authorization': ?authorization},
          userJwt: userJwt,
        )).json;

    test('is the token of Appwrite, then the one of the header', () async {
      expect(await of('Bearer sent', userJwt: 'set'), 'set');
      expect(await of('bearer sent'), 'sent');
      for (final none in [null, 'Bearer ', 'Basic YTpi', 'sent']) {
        expect(await of(none), isNull, reason: '$none');
      }
    });
  });
}
