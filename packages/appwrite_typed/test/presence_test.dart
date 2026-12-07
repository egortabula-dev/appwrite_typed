import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/src/enums.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fake_async/fake_async.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockClient extends Mock implements Client {}

class _MockRealtime extends Mock implements Realtime {}

class _Observer extends ClientObserver {
  final calls = <String>[];
  final failures = <Object>[];

  @override
  void onCall(ClientCall call) => calls.add('$call');

  @override
  void onRetry(ClientCall call, int attempt, Object failure) =>
      calls.add('retry $call');

  @override
  void onStreamFailure(ClientCall call, Object failure) =>
      failures.add(failure);
}

typedef _Request = ({
  HttpMethod method,
  String path,
  Map<String, dynamic> params,
});

final _start = DateTime.utc(2026, 1, 1, 12);

String _at(DateTime time) =>
    time.toUtc().toIso8601String().replaceFirst('Z', '+00:00');

/// A presence as the server sends it.
Map<String, dynamic> _presence({
  String id = 'p1',
  String userId = 'u1',
  String status = 'online',
  Duration expiresIn = const Duration(minutes: 15),
  DateTime? updatedAt,
  Object? metadata = const <String, Object?>{},
  String source = 'rest',
  List<String> permissions = const ['read("users")'],
}) {
  final updated = updatedAt ?? _start;
  return {
    r'$id': id,
    r'$createdAt': _at(updated),
    r'$updatedAt': _at(updated),
    r'$permissions': permissions,
    'userId': userId,
    'status': status,
    'source': source,
    'expiresAt': _at(updated.add(expiresIn)),
    'metadata': metadata,
  };
}

Map<String, dynamic> _list(List<Map<String, dynamic>> presences) => {
  'total': presences.length,
  'presences': presences,
};

void main() {
  late _MockClient client;
  late _MockRealtime realtime;
  late List<_Request> requests;
  late Object? Function(_Request request) server;
  late PresenceClient presence;

  setUpAll(() => registerFallbackValue(HttpMethod.get));

  PresenceClient make({
    Option<ClientObserver> observer = const None(),
    Option<Duration> timeout = const Some(Duration(seconds: 30)),
    Option<RetryPolicy> retry = const None(),
  }) => PresenceClient(
    presences: Presences(client),
    account: Account(client),
    realtime: realtime,
    observer: observer,
    timeout: timeout,
    retry: retry,
  );

  setUp(() {
    client = _MockClient();
    realtime = _MockRealtime();
    requests = [];
    server = (_) => null;
    when(() => client.config).thenReturn({'project': 'p'});
    when(
      () => client.call(
        any(),
        path: any(named: 'path'),
        params: any(named: 'params'),
        headers: any(named: 'headers'),
        responseType: any(named: 'responseType'),
      ),
    ).thenAnswer((invocation) async {
      final request = (
        method: invocation.positionalArguments.first as HttpMethod,
        path: invocation.namedArguments[#path] as String,
        params: Map<String, dynamic>.of(
          invocation.namedArguments[#params] as Map<String, dynamic>,
        ),
      );
      requests.add(request);
      final answer = server(request);
      return Response<dynamic>(
        data: answer is Future<Object?> ? await answer : answer,
      );
    });
    presence = make();
  });

  Never refuse(int code, [String? type, String message = '']) =>
      throw AppwriteException(message, code, type, '{}');

  /// The server of one user who shows [shown], or nothing.
  void serve({Map<String, dynamic>? shown}) {
    var current = shown;
    server = (request) => switch (request) {
      (method: HttpMethod.get, path: '/account', params: _) => {r'$id': 'u1'},
      (method: HttpMethod.get, path: '/presences', params: _) => _list([
        ?current,
      ]),
      (method: HttpMethod.put, path: _, :final params) => current = _presence(
        id: current?[r'$id'] as String? ?? 'p1',
        status: params['status'] as String,
        metadata: params['metadata'],
      ),
      (method: HttpMethod.patch, :final path, params: _) =>
        current == null || current![r'$id'] != path.split('/').last
            ? refuse(404, 'presence_not_found')
            : current,
      (method: HttpMethod.delete, :final path, params: _) =>
        current == null || current![r'$id'] != path.split('/').last
            ? refuse(404, 'presence_not_found')
            : current = null,
      _ => fail('unexpected $request'),
    };
  }

  Iterable<String> sent() => requests.map(
    (request) => '${request.method.name().toLowerCase()} ${request.path}',
  );

  group('list', () {
    test('reads every field, and keeps a presence that does not read out of '
        'the page', () async {
      // Arrange
      server = (_) => _list([
        _presence(metadata: {'page': '/a'}),
        _presence(id: 'p2', userId: 'u2', source: 'realtime', metadata: null),
        {..._presence(id: 'p3', userId: 'u3')}..remove('expiresAt'),
      ]);

      // Act
      final page = (await presence.list().run()).getOrElse(
        (failure) => fail('$failure'),
      );

      // Assert
      final first = page.items.first;
      expect(first.id, const PresenceId('p1'));
      expect(first.userId, 'u1');
      expect(first.status, 'online');
      expect(first.metadata, {'page': '/a'});
      expect(first.source, PresenceSource.rest);
      expect(first.expiresAt, _start.add(const Duration(minutes: 15)));
      expect(first.updatedAt, _start);
      expect(first.permissions, ['read("users")']);
      expect(page.items.last.source, PresenceSource.realtime);
      expect(page.items.last.metadata, isEmpty);
      expect(page.failures.map((failure) => failure.itemId), ['p3']);
    });

    test('sends the filters, the order, the limit and the cursor', () async {
      // Arrange
      server = (_) => _list([_presence(), _presence(id: 'p2', userId: 'u2')]);

      // Act
      final page = await presence
          .list(
            where: [PresenceFields.status.equal('typing')],
            orderBy: [PresenceFields.updatedAt.desc],
            limit: 2,
            after: const Some(PresenceId('p0')),
          )
          .run();

      // Assert
      expect(requests.single.params['queries'], [
        Query.equal('status', 'typing'),
        Query.orderDesc(r'$updatedAt'),
        Query.limit(2),
        Query.cursorAfter('p0'),
      ]);
      expect(
        page.map((page) => page.nextCursor),
        Either<GetPresencesException, Option<PresenceId>>.right(
          const Some(PresenceId('p2')),
        ),
      );
    });

    test('repeats a read that failed for a passing reason', () async {
      // Arrange
      final observer = _Observer();
      presence = make(
        observer: Some(observer),
        retry: const Some(RetryPolicy(firstPause: Duration.zero)),
      );
      var calls = 0;
      server = (_) => calls++ == 0 ? refuse(503) : _list([]);

      // Act
      final result = await presence.list().run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(observer.calls, [
        'PresenceClient.list(presence presences)',
        'retry PresenceClient.list(presence presences)',
      ]);
    });
  });

  group('getOf', () {
    test('asks for the presence of the user, and says whether there is '
        'one', () async {
      // Arrange
      final observer = _Observer();
      presence = make(observer: Some(observer));
      var answer = _list([_presence()]);
      server = (_) => answer;

      // Act
      final found = await presence.getOf(userId: 'u1').run();
      answer = _list([]);
      final none = await presence.getOf(userId: 'u1').run();
      answer = _list([
        {..._presence()}..remove('status'),
      ]);
      final malformed = await presence.getOf(userId: 'u1').run();

      // Assert
      expect(requests.first.params['queries'], [
        Query.equal('userId', 'u1'),
        Query.limit(1),
      ]);
      expect(
        found.getOrElse((l) => fail('$l')).map((p) => p.userId),
        const Some('u1'),
      );
      expect(
        none.getOrElse((l) => fail('$l')),
        const Option<UserPresence>.none(),
      );
      expect(malformed.getLeft().toNullable(), isA<GetPresencesMalformed>());
      expect(
        observer.calls.first,
        'PresenceClient.getOf(presence presences, u1)',
      );
    });
  });

  group('set', () {
    test('writes everything every time, and who sees it as the server takes '
        'it', () async {
      // Arrange
      serve();

      // Act
      final shown = await presence
          .set(
            status: 'online',
            visibleTo: PresenceAudience.signedInUsers,
            metadata: {'page': '/a'},
          )
          .run();
      await presence
          .set(status: 'away', visibleTo: PresenceAudience.signedInUsers)
          .run();

      // Assert
      expect(
        shown.map((p) => p.status),
        Either<SetPresenceException, String>.right('online'),
      );
      final puts = requests.where((r) => r.method == HttpMethod.put).toList();
      expect(puts.first.params, {
        'status': 'online',
        'permissions': ['read("users")'],
        'metadata': {'page': '/a'},
      });
      expect(puts.last.params, {
        'status': 'away',
        'permissions': ['read("users")'],
        'metadata': <String, Object?>{},
      });
      // The second write goes to the presence the server named.
      expect(puts.last.path, '/presences/p1');
      expect(sent().where((line) => line.startsWith('delete')), isEmpty);
    });

    test(
      'sends no permissions for only the user: never an empty list',
      () async {
        // Arrange
        serve();

        // Act
        await presence
            .set(status: 'me', visibleTo: PresenceAudience.onlyMe)
            .run();

        // Assert
        expect(requests.single.params.containsKey('permissions'), isFalse);
      },
    );

    test('counts the lifetime from the time of the server', () {
      fakeAsync((async) {
        // Arrange: the server is a minute ahead of the device.
        serve();
        unawaited(
          presence.set(status: 'a', visibleTo: PresenceAudience.onlyMe).run(),
        );
        async.flushMicrotasks();
        server = (request) =>
            _presence(updatedAt: _start.add(const Duration(minutes: 1)));
        unawaited(
          presence.set(status: 'a', visibleTo: PresenceAudience.onlyMe).run(),
        );
        async.flushMicrotasks();

        // Act
        unawaited(
          presence
              .set(
                status: 'b',
                visibleTo: PresenceAudience.onlyMe,
                lifetime: const Some(Duration(minutes: 5)),
              )
              .run(),
        );
        async.flushMicrotasks();

        // Assert
        expect(requests.first.params.containsKey('expiresAt'), isFalse);
        expect(
          DateTime.parse(requests.last.params['expiresAt'] as String),
          _start.add(const Duration(minutes: 6)),
        );
      }, initialTime: _start);
    });

    test('removes the presence first when who sees it changes', () async {
      // Arrange
      serve();
      await presence
          .set(status: 'a', visibleTo: PresenceAudience.signedInUsers)
          .run();
      requests.clear();

      // Act
      await presence.set(status: 'b', visibleTo: PresenceAudience.onlyMe).run();

      // Assert
      expect(sent().first, 'delete /presences/p1');
      expect(sent().last, startsWith('put /presences/'));
      expect(sent(), hasLength(2));
    });

    test(
      'writes with a new id when the one it knew is of another user',
      () async {
        // Arrange
        serve();
        await presence
            .set(status: 'a', visibleTo: PresenceAudience.onlyMe)
            .run();
        final writes = <String>[];
        server = (request) {
          writes.add(request.path);
          return writes.length == 1
              ? refuse(409, 'presence_already_exists')
              : _presence(id: 'p9', userId: 'u2');
        };

        // Act
        final result = await presence
            .set(status: 'b', visibleTo: PresenceAudience.onlyMe)
            .run();

        // Assert
        expect(
          result.map((p) => p.userId),
          Either<SetPresenceException, String>.right('u2'),
        );
        expect(writes.first, '/presences/p1');
        expect(writes.last, isNot('/presences/p1'));
      },
    );

    test(
      'refuses a status the server would refuse, and sends nothing',
      () async {
        // Act
        final results = [
          await presence
              .set(status: '', visibleTo: PresenceAudience.onlyMe)
              .run(),
          await presence
              .set(status: 'x' * 256, visibleTo: PresenceAudience.onlyMe)
              .run(),
        ];

        // Assert
        expect(
          results.map((result) => result.getLeft().toNullable()),
          everyElement(isA<SetPresenceRejected>()),
        );
        expect(requests, isEmpty);
      },
    );

    test('refuses what the server would refuse, and sends nothing', () async {
      // Act
      final results = [
        await presence
            .set(
              status: 'a',
              visibleTo: PresenceAudience.onlyMe,
              metadata: {'at': DateTime(2026)},
            )
            .run(),
        await presence
            .set(
              status: 'a',
              visibleTo: PresenceAudience.onlyMe,
              lifetime: const Some(Duration.zero),
            )
            .run(),
        await presence
            .set(
              status: 'a',
              visibleTo: PresenceAudience.onlyMe,
              lifetime: const Some(Duration(days: 31)),
            )
            .run(),
        await presence
            .goOnline(
              status: 'a',
              visibleTo: PresenceAudience.onlyMe,
              metadata: {'at': DateTime(2026)},
            )
            .run(),
      ];
      final update = await presence
          .update(metadata: Some({'at': DateTime(2026)}))
          .run();

      // Assert
      expect(
        results.map((result) => result.getLeft().toNullable()),
        everyElement(isA<SetPresenceRejected>()),
      );
      expect(
        results.first.getLeft().toNullable(),
        isA<SetPresenceRejected>().having(
          (r) => r.message,
          'message',
          const Some('The metadata must be JSON: a DateTime is not.'),
        ),
      );
      expect(update.getLeft().toNullable(), isA<UpdatePresenceRejected>());
      expect(requests, isEmpty);
    });

    test('runs one write after another, in the order they were made', () {
      fakeAsync((async) {
        // Arrange: the first write is answered late.
        serve();
        final first = Completer<Object?>();
        final answer = server;
        server = (request) {
          if (request.method != HttpMethod.put || first.isCompleted) {
            return answer(request);
          }
          return first.future.then((_) => answer(request));
        };

        // Act
        final order = <String>[];
        unawaited(
          presence
              .set(status: 'a', visibleTo: PresenceAudience.onlyMe)
              .run()
              .then((_) => order.add('set')),
        );
        unawaited(presence.clear().run().then((_) => order.add('clear')));
        async.flushMicrotasks();
        final beforeAnswer = sent().toList();
        first.complete();
        async.flushMicrotasks();

        // Assert
        expect(beforeAnswer, [startsWith('put /presences/')]);
        expect(order, ['set', 'clear']);
        expect(sent().last, 'delete /presences/p1');
      }, initialTime: _start);
    });

    test('is not repeated after a passing failure', () async {
      // Arrange
      presence = make(
        retry: const Some(RetryPolicy(firstPause: Duration.zero)),
      );
      server = (_) => refuse(503);

      // Act
      final result = await presence
          .set(status: 'a', visibleTo: PresenceAudience.onlyMe)
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isA<SetPresenceServerError>());
      expect(requests, hasLength(1));
    });
  });

  group('update', () {
    test('sends only what is given, and never who sees it', () async {
      // Arrange
      serve();
      await presence
          .set(status: 'a', visibleTo: PresenceAudience.signedInUsers)
          .run();
      requests.clear();

      // Act
      final result = await presence.update(status: const Some('b')).run();

      // Assert
      expect(result, Either<UpdatePresenceException, Unit>.right(unit));
      expect(requests.single.method, HttpMethod.patch);
      expect(requests.single.params, {'status': 'b'});
    });

    test('finds the presence of the user when the client knows none', () async {
      // Arrange
      serve(shown: _presence(id: 'p7'));

      // Act
      final result = await presence
          .update(
            metadata: const Some({'k': 1}),
            lifetime: const Some(Duration(minutes: 2)),
          )
          .run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(sent(), ['get /account', 'get /presences', 'patch /presences/p7']);
      expect(requests[1].params['queries'], [
        Query.equal('userId', 'u1'),
        Query.limit(1),
      ]);
      expect(
        requests.last.params.keys,
        unorderedEquals(['metadata', 'expiresAt']),
      );
    });

    test('looks again when the presence it knew is gone', () async {
      // Arrange
      serve();
      await presence.set(status: 'a', visibleTo: PresenceAudience.onlyMe).run();
      serve(shown: _presence(id: 'p8'));
      requests.clear();

      // Act
      final result = await presence.update(status: const Some('b')).run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(sent(), [
        'patch /presences/p1',
        'get /account',
        'get /presences',
        'patch /presences/p8',
      ]);
    });

    test('is NotSet when the user shows nothing', () async {
      // Arrange
      serve();

      // Act
      final result = await presence.update(status: const Some('b')).run();

      // Assert
      expect(result.getLeft().toNullable(), isA<UpdatePresenceNotSet>());
    });
  });

  group('clear', () {
    test('removes the presence the client knows, or the one it finds, and is '
        'done when there is none', () async {
      // Arrange
      serve();
      await presence.set(status: 'a', visibleTo: PresenceAudience.onlyMe).run();
      requests.clear();

      // Act
      final known = await presence.clear().run();
      serve(shown: _presence(id: 'p5'));
      final found = await presence.clear().run();
      final nothing = await presence.clear().run();

      // Assert
      expect([
        known,
        found,
        nothing,
      ], everyElement(isA<Right<ClearPresenceException, Unit>>()));
      expect(sent(), [
        'delete /presences/p1',
        'get /account',
        'get /presences',
        'delete /presences/p5',
        'get /account',
        'get /presences',
      ]);
    });
  });

  group('failures', () {
    for (final (error, matchers) in <(Object, List<Matcher>)>[
      (
        AppwriteException('', 401, 'general_unauthorized_scope'),
        [
          isA<GetPresencesNotSignedIn>(),
          isA<SetPresenceNotSignedIn>(),
          isA<UpdatePresenceNotSignedIn>(),
          isA<ClearPresenceNotSignedIn>(),
        ],
      ),
      (
        AppwriteException('', 401, 'user_blocked'),
        [
          isA<GetPresencesBlocked>(),
          isA<SetPresenceBlocked>(),
          isA<UpdatePresenceBlocked>(),
          isA<ClearPresenceBlocked>(),
        ],
      ),
      (
        AppwriteException('', 401, 'user_more_factors_required'),
        [
          isA<GetPresencesMfaRequired>(),
          isA<SetPresenceMfaRequired>(),
          isA<UpdatePresenceMfaRequired>(),
          isA<ClearPresenceMfaRequired>(),
        ],
      ),
      (
        AppwriteException(
          'Invalid `status` param',
          400,
          'general_argument_invalid',
        ),
        [
          isA<GetPresencesRejected>(),
          isA<SetPresenceRejected>(),
          isA<UpdatePresenceRejected>(),
          isA<ClearPresenceRejected>(),
        ],
      ),
      (
        AppwriteException('', 429),
        [
          isA<GetPresencesRateLimited>(),
          isA<SetPresenceRateLimited>(),
          isA<UpdatePresenceRateLimited>(),
          isA<ClearPresenceRateLimited>(),
        ],
      ),
      (
        AppwriteException('', 503, 'general_server_error', '{}'),
        [
          isA<GetPresencesServerError>(),
          isA<SetPresenceServerError>(),
          isA<UpdatePresenceServerError>(),
          isA<ClearPresenceServerError>(),
        ],
      ),
      (
        AppwriteException('SocketException: Connection refused'),
        [
          isA<GetPresencesNoConnection>(),
          isA<SetPresenceNoConnection>(),
          isA<UpdatePresenceNoConnection>(),
          isA<ClearPresenceNoConnection>(),
        ],
      ),
      (
        StateError('bug'),
        [
          isA<GetPresencesUnexpected>(),
          isA<SetPresenceUnexpected>(),
          isA<UpdatePresenceUnexpected>(),
          isA<ClearPresenceUnexpected>(),
        ],
      ),
    ]) {
      test('$error is what it is in every operation', () async {
        // Arrange
        server = (_) => Error.throwWithStackTrace(error, StackTrace.current);

        // Act
        final results = [
          (await presence.list().run()).getLeft().toNullable(),
          (await presence
                  .set(status: 'a', visibleTo: PresenceAudience.onlyMe)
                  .run())
              .getLeft()
              .toNullable(),
          (await presence.update(status: const Some('a')).run())
              .getLeft()
              .toNullable(),
          (await presence.clear().run()).getLeft().toNullable(),
        ];

        // Assert
        for (var at = 0; at < results.length; at++) {
          expect(results[at], matchers[at]);
        }
      });
    }

    test('a presence not found is NotSet to a change', () {
      expect(
        UpdatePresenceException.fromError(
          AppwriteException('', 404, 'presence_not_found'),
          StackTrace.current,
        ),
        isA<UpdatePresenceNotSet>(),
      );
    });

    test('gives up waiting at the time limit', () async {
      // Arrange
      presence = make(timeout: const Some(Duration(milliseconds: 10)));
      when(
        () => client.call(
          any(),
          path: any(named: 'path'),
          params: any(named: 'params'),
          headers: any(named: 'headers'),
          responseType: any(named: 'responseType'),
        ),
      ).thenAnswer((_) => Completer<Response<dynamic>>().future);

      // Act
      final results = [
        (await presence.list().run()).getLeft().toNullable(),
        (await presence
                .set(status: 'a', visibleTo: PresenceAudience.onlyMe)
                .run())
            .getLeft()
            .toNullable(),
        (await presence.update(status: const Some('a')).run())
            .getLeft()
            .toNullable(),
        (await presence.clear().run()).getLeft().toNullable(),
      ];

      // Assert
      expect(results, [
        isA<GetPresencesTimedOut>(),
        isA<SetPresenceTimedOut>(),
        isA<UpdatePresenceTimedOut>(),
        isA<ClearPresenceTimedOut>(),
      ]);
    });

    test('tells the observer the operations, never what is shown', () async {
      // Arrange
      final observer = _Observer();
      presence = make(observer: Some(observer));
      serve();

      // Act
      await presence
          .set(status: 'secret', visibleTo: PresenceAudience.onlyMe)
          .run();
      await presence.update(status: const Some('secret')).run();
      await presence.clear().run();

      // Assert
      expect(observer.calls, [
        'PresenceClient.set(presence presences)',
        'PresenceClient.update(presence presences)',
        'PresenceClient.clear(presence presences)',
      ]);
    });
  });

  group('watch', () {
    late StreamController<RealtimeMessage> source;
    late int closed;

    setUp(() {
      source = StreamController<RealtimeMessage>.broadcast();
      closed = 0;
      when(
        () => realtime.subscribe(any(), queries: any(named: 'queries')),
      ).thenAnswer(
        (invocation) => RealtimeSubscription(
          close: () async => closed++,
          unsubscribe: () async {},
          update: ({channels, queries}) async {},
          channels: const ['presences'],
          queries: const [],
          controller: source,
        ),
      );
    });

    void event(String kind, Map<String, dynamic> payload) => source.add(
      RealtimeMessage(
        events: [
          'presences.${payload[r'$id']}.$kind',
          'presences.*.$kind',
          'presences.${payload[r'$id']}',
          'presences.*',
        ],
        payload: payload,
        channels: const ['presences'],
        timestamp: _at(_start),
      ),
    );

    /// Who is in each roster the stream gave, or the failure.
    List<Object> shown(List<PresenceRosterResult> results) => [
      for (final result in results)
        result.match(
          (failure) => failure,
          (roster) => [
            for (final presence in roster.entries)
              '${presence.userId} ${presence.status}',
          ],
        ),
    ];

    void watching(
      void Function(FakeAsync async, List<PresenceRosterResult> results) body, {
      List<EventFilter<UserPresence>> where = const [],
      Option<Duration> refreshEvery = const None(),
      int maxEntries = 1000,
    }) => fakeAsync((async) {
      final results = <PresenceRosterResult>[];
      final listening = presence
          .watch(
            where: where,
            refreshEvery: refreshEvery,
            maxEntries: maxEntries,
          )
          .listen(results.add);
      async.flushMicrotasks();
      body(async, results);
      unawaited(listening.cancel());
      async.flushMicrotasks();
      expect(closed, 1);
      expect(async.pendingTimers, isEmpty);
    }, initialTime: _start);

    test('reads who is online, then follows the events', () {
      // Arrange
      server = (_) => _list([_presence()]);

      watching((async, results) {
        // Act
        event('upsert', _presence(id: 'p2', userId: 'u2', status: 'away'));
        event(
          'update',
          _presence(
            status: 'typing',
            updatedAt: _start.add(const Duration(seconds: 1)),
          ),
        );
        event('delete', _presence(id: 'p2', userId: 'u2'));
        event('delete', _presence(id: 'other'));
        async.flushMicrotasks();

        // Assert
        expect(shown(results), [
          ['u1 online'],
          ['u1 online', 'u2 away'],
          ['u1 typing', 'u2 away'],
          ['u1 typing'],
        ]);
      });
    });

    test('keeps what came during the read, unless the read is newer', () {
      // Arrange
      // Made in the zone of the fake time, where it is awaited.
      Completer<Object?>? answer;
      when(
        () => client.call(
          any(),
          path: any(named: 'path'),
          params: any(named: 'params'),
          headers: any(named: 'headers'),
          responseType: any(named: 'responseType'),
        ),
      ).thenAnswer(
        (_) async =>
            Response<dynamic>(data: await (answer ??= Completer()).future),
      );

      watching((async, results) {
        // Act
        event('upsert', _presence(id: 'p2', userId: 'u2'));
        event(
          'upsert',
          _presence(
            status: 'old',
            updatedAt: _start.subtract(const Duration(minutes: 1)),
          ),
        );
        async.flushMicrotasks();
        answer!.complete(_list([_presence()]));
        async.flushMicrotasks();

        // Assert
        expect(shown(results), [
          ['u1 online', 'u2 online'],
        ]);
      });
    });

    test('drops a presence that no longer matches, and one that expired, '
        'without a word from the server', () {
      // Arrange
      server = (_) => _list([
        _presence(status: 'typing', expiresIn: const Duration(seconds: 10)),
        _presence(id: 'p2', userId: 'u2', status: 'typing'),
      ]);

      watching(where: [PresenceFields.status.equal('typing')], (
        async,
        results,
      ) {
        // Act
        event(
          'update',
          _presence(
            id: 'p2',
            userId: 'u2',
            status: 'idle',
            updatedAt: _start.add(const Duration(seconds: 1)),
          ),
        );
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 12));

        // Assert
        expect(shown(results), [
          ['u1 typing', 'u2 typing'],
          ['u1 typing'],
          <String>[],
        ]);
        expect(
          requests.first.params['queries'],
          contains(Query.equal('status', 'typing')),
        );
      });
    });

    test(
      'counts expiry by the clock of the server, learned from the events',
      () {
        // Arrange
        server = (_) => _list([]);

        watching((async, results) {
          // Act: the server is a minute behind the device.
          event(
            'upsert',
            _presence(
              updatedAt: _start.subtract(const Duration(minutes: 1)),
              expiresIn: const Duration(seconds: 30),
            ),
          );
          async
            ..flushMicrotasks()
            ..elapse(const Duration(seconds: 25));
          final before = shown(results).last;
          async.elapse(const Duration(seconds: 10));

          // Assert
          expect(before, ['u1 online']);
          expect(shown(results).last, <String>[]);
        });
      },
    );

    test('gives nothing new when a presence only lasts longer', () {
      // Arrange
      server = (_) => _list([_presence()]);

      watching((async, results) {
        // Act
        event(
          'upsert',
          _presence(updatedAt: _start.add(const Duration(minutes: 1))),
        );
        async.flushMicrotasks();

        // Assert
        expect(results, hasLength(1));
      });
    });

    test('reads again at each refresh, which drops what the server did not '
        'tell', () {
      // Arrange
      var answer = _list([_presence()]);
      server = (_) => answer;

      watching(refreshEvery: const Some(Duration(minutes: 1)), (
        async,
        results,
      ) {
        // Act
        answer = _list([]);
        async.elapse(const Duration(minutes: 1));

        // Assert
        expect(shown(results), [
          ['u1 online'],
          <String>[],
        ]);
      });
    });

    test('gives a failed read as a value, and recovers at the next read', () {
      // Arrange
      var calls = 0;
      server = (_) => calls++ == 0
          ? refuse(401, 'general_unauthorized_scope')
          : _list([_presence()]);

      watching((async, results) {
        // Act
        async.elapse(const Duration(seconds: 30));

        // Assert
        expect(
          results.first.getLeft().toNullable(),
          isA<WatchReadFailed>().having(
            (f) => f.cause,
            'cause',
            isA<GetPresencesNotSignedIn>(),
          ),
        );
        expect(shown(results).last, ['u1 online']);
      });
    });

    test('gives an event that does not read as a value, and goes on', () {
      // Arrange
      server = (_) => _list([]);

      watching((async, results) {
        // Act
        event('upsert', {..._presence()}..remove('status'));
        event('upsert', _presence(id: 'p2', userId: 'u2'));
        async.flushMicrotasks();

        // Assert
        expect(results[1].getLeft().toNullable(), isA<WatchMalformed>());
        expect(shown(results).last, ['u2 online']);
      });
    });

    test('holds exactly maxEntries without saying there are more, and says '
        'so when an event brings one more', () {
      // Arrange
      server = (request) => _list([
        for (var i = 0; i < 2; i++) _presence(id: 'p$i', userId: 'u$i'),
      ]);

      watching(maxEntries: 2, (async, results) {
        // Act
        event('upsert', _presence(id: 'p9', userId: 'u9'));
        async.flushMicrotasks();

        // Assert
        final rosters = results.map((r) => r.getOrElse((l) => fail('$l')));
        expect(rosters.map((r) => r.isTruncated), [false, true]);
        expect(rosters.last.isOnline('u9'), isFalse);
      });
    });

    test('tries a failed first read again at the refresh, when that comes '
        'sooner than 30 seconds, and only once', () {
      // Arrange
      var calls = 0;
      server = (_) => calls++ == 0 ? refuse(503) : _list([_presence()]);

      watching(refreshEvery: const Some(Duration(seconds: 10)), (
        async,
        results,
      ) {
        // Act
        async.elapse(const Duration(seconds: 10));

        // Assert
        expect(shown(results).last, ['u1 online']);
        expect(requests, hasLength(2));
      });
    });

    test('keeps what the server gives on a device whose clock is an hour '
        'ahead, and drops it when it expires by the clock of the server', () {
      // Arrange: written an hour and a minute ago by the device; the
      // server says it has not expired. The device takes the server for
      // as late as the write at least: the presence lasts 15 minutes more
      // at most.
      server = (_) => _list([
        _presence(
          updatedAt: _start.subtract(const Duration(hours: 1, minutes: 1)),
        ),
      ]);

      watching((async, results) {
        // Act
        async.elapse(const Duration(minutes: 10));
        final later = shown(results).last;
        async.elapse(const Duration(minutes: 6));

        // Assert
        expect(shown(results).first, ['u1 online']);
        expect(later, ['u1 online']);
        expect(shown(results).last, isEmpty);
      });
    });

    test('gives nothing once cancelled during a read', () {
      fakeAsync((async) {
        // Arrange
        final answer = Completer<Object?>();
        server = (_) => answer.future;
        final results = <PresenceRosterResult>[];
        final listening = presence
            .watch(refreshEvery: const None())
            .listen(results.add);
        async.flushMicrotasks();

        // Act
        unawaited(listening.cancel());
        async.flushMicrotasks();
        answer.complete(_list([_presence()]));
        async
          ..flushMicrotasks()
          ..elapse(const Duration(minutes: 1));

        // Assert
        expect(requests, hasLength(1));
        expect(results, isEmpty);
        expect(closed, 1);
        expect(async.pendingTimers, isEmpty);
      }, initialTime: _start);
    });

    test('holds at most maxEntries, and says there are more', () {
      // Arrange
      server = (request) => {
        ..._list([
          for (var i = 0; i < 2; i++) _presence(id: 'p$i', userId: 'u$i'),
        ]),
        'total': 3,
      };

      watching(maxEntries: 2, (async, results) {
        // Assert
        final roster = results.single.getOrElse((l) => fail('$l'));
        expect(roster.isTruncated, isTrue);
        expect(roster.entries, hasLength(2));
        expect(requests.single.params['queries'], contains(Query.limit(2)));
      });
    });
  });

  group('goOnline without a connection to watch', () {
    test('asks the server for the user first, and sends nothing for a '
        'guest', () async {
      // Arrange
      server = (_) => refuse(401, 'general_unauthorized_scope');

      // Act
      final result = await presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.signedInUsers)
          .run();

      // Assert
      expect(result.getLeft().toNullable(), isA<SetPresenceNotSignedIn>());
      verifyNever(
        () => realtime.upsertPresence(
          status: any(named: 'status'),
          presenceId: any(named: 'presenceId'),
        ),
      );
    });
  });
}
