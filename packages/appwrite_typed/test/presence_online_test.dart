import 'package:appwrite/appwrite.dart';
import 'package:appwrite/src/enums.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/realtime_server.dart';

class _MockClient extends Mock implements Client {}

class _Observer extends ClientObserver {
  final events = <String>[];

  @override
  void onListen(ClientCall call) => events.add('listen ${call.method}');

  @override
  void onStreamFailure(ClientCall call, Object failure) =>
      events.add('${call.method} $failure');

  @override
  void onClose(ClientCall call, Duration lasted) =>
      events.add('close ${call.method}');
}

Map<String, dynamic> _presence({String status = 'online'}) => {
  r'$id': 'p1',
  r'$createdAt': '2026-01-01T00:00:00.000+00:00',
  r'$updatedAt': '2026-01-01T00:00:00.000+00:00',
  r'$permissions': ['read("users")'],
  'userId': 'u1',
  'status': status,
  'source': 'rest',
  'expiresAt': '2099-01-01T00:00:00.000+00:00',
  'metadata': <String, Object?>{},
};

void main() {
  useRealConnections();

  late RealtimeServer server;
  late _MockClient rest;
  late _Observer observer;
  late PresenceClient presence;
  late Object? Function(HttpMethod method, String path) answer;
  late List<String> requests;

  setUpAll(() => registerFallbackValue(HttpMethod.get));

  setUp(() async {
    server = await RealtimeServer.start();
    rest = _MockClient();
    observer = _Observer();
    requests = [];
    answer = (method, path) => switch (path) {
      '/account' => {r'$id': 'u1'},
      '/presences' => {'total': 0, 'presences': <Object>[]},
      // The server removed the presence of the connection that closed.
      _ when method == HttpMethod.get && path.startsWith('/presences/') =>
        throw AppwriteException('', 404, 'presence_not_found'),
      _ => null,
    };
    when(() => rest.config).thenReturn({'project': 'p'});
    when(
      () => rest.call(
        any(),
        path: any(named: 'path'),
        params: any(named: 'params'),
        headers: any(named: 'headers'),
        responseType: any(named: 'responseType'),
      ),
    ).thenAnswer((invocation) async {
      final method = invocation.positionalArguments.first as HttpMethod;
      final path = invocation.namedArguments[#path] as String;
      requests.add('${method.name().toLowerCase()} $path');
      return Response<dynamic>(data: answer(method, path));
    });
    final shared = server.client;
    presence = PresenceClient(
      presences: Presences(rest),
      account: Account(rest),
      realtime: Realtime(shared),
      observer: Some(observer),
      openConnection: (_) => Realtime(server.client),
    );
  });

  tearDown(() async {
    await presence.goOffline();
    await server.stop();
  });

  group('goOnline', () {
    test('sends the whole presence on a connection of its own, and gives the '
        'answer of the server', () async {
      // Act
      final result = await presence
          .goOnline(
            status: 'online',
            visibleTo: PresenceAudience.signedInUsers,
            metadata: {'page': '/a'},
          )
          .run();

      // Assert
      expect(result, Either<SetPresenceException, Unit>.right(unit));
      expect(requests, ['get /account']);
      expect(server.presences.single.data, {
        'status': 'online',
        'presenceId': isA<String>(),
        'permissions': ['read("users")'],
        'metadata': {'page': '/a'},
      });
      expect(observer.events, ['listen online']);
    });

    test('changes what is shown on the same connection, and keeps what is '
        'not changed', () async {
      // Arrange
      await presence
          .goOnline(
            status: 'online',
            visibleTo: PresenceAudience.signedInUsers,
            metadata: {'page': '/a'},
          )
          .run();

      // Act
      final again = await presence
          .goOnline(status: 'away', visibleTo: PresenceAudience.signedInUsers)
          .run();
      final updated = await presence.update(status: const Some('busy')).run();

      // Assert
      expect(again.isRight(), isTrue);
      expect(updated.isRight(), isTrue);
      expect(server.sockets, hasLength(1));
      expect(server.presences.map((sent) => sent.data['status']), [
        'online',
        'away',
        'busy',
      ]);
      expect(server.presences.map((sent) => sent.data['metadata']), [
        {'page': '/a'},
        isEmpty,
        isEmpty,
      ]);
      // Sent to the presence the server named.
      expect(server.presences.last.data['presenceId'], 'p1');
      expect(requests.where((r) => r.startsWith('patch')), isEmpty);
    });

    test('closes the connection first when who sees it changes', () async {
      // Arrange
      await presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.signedInUsers)
          .run();

      // Act
      await presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.onlyMe)
          .run();

      // Assert
      expect(server.sockets, hasLength(2));
      await until(() => server.sockets.first.closeCode != null);
      expect(server.presences.last.data.containsKey('permissions'), isFalse);
    });

    test('sends the presence again after the connection is back', () async {
      // Arrange
      await presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.signedInUsers)
          .run();

      // Act
      await server.drop();
      await until(() => server.presences.length == 2);

      // Assert
      expect(server.sockets, hasLength(2));
      expect(
        identical(server.presences.last.socket, server.sockets.last),
        isTrue,
      );
      expect(observer.events, contains('online WatchNoConnection()'));
    });

    test('stops when the server refuses the presence, and tells why', () async {
      // Arrange
      server.refusePresence = {
        'code': 401,
        'message': 'User must be authorized',
      };

      // Act
      final result = await presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.signedInUsers)
          .run();
      await until(() => server.sockets.single.closeCode != null);
      await Future<void>.delayed(const Duration(seconds: 2));

      // Assert
      expect(result.getLeft().toNullable(), isA<SetPresenceNotSignedIn>());
      // Not sent again and again.
      expect(server.presences, hasLength(1));
      expect(server.sockets, hasLength(1));
      expect(observer.events, [
        'listen online',
        'online WatchRejected(Some(User must be authorized))',
        'close online',
      ]);
    });

    test('takes a refusal with a code of the socket for a rejection', () async {
      // Arrange
      server.refusePresence = {'code': '1003', 'message': 'Server Error'};

      // Act
      final result = await presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.signedInUsers)
          .run();

      // Assert
      expect(
        result.getLeft().toNullable(),
        isA<SetPresenceRejected>().having(
          (r) => r.message,
          'message',
          const Some('Server Error'),
        ),
      );
    });

    test('a goOffline made before goOnline has started ends what it '
        'starts', () async {
      // Act
      final online = presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.signedInUsers)
          .run();
      final offline = presence.goOffline();
      final result = await online;
      await offline;
      await Future<void>.delayed(const Duration(seconds: 1));

      // Assert
      expect(result.isRight(), isTrue);
      expect(observer.events, ['listen online', 'close online']);
      // No connection is left open.
      expect(
        server.sockets.every((socket) => socket.closeCode != null),
        isTrue,
      );
    });

    test('a goOffline made while goOnline waits for the answer ends the '
        'wait', () async {
      // Arrange
      server.answersPresence = false;
      final online = presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.signedInUsers)
          .run();
      await until(() => server.presences.isNotEmpty);

      // Act
      await presence.goOffline();

      // Assert
      expect(await online, Either<SetPresenceException, Unit>.right(unit));
      await until(() => server.sockets.single.closeCode != null);
    });

    test('removes a presence written by set first when who sees it '
        'changes', () async {
      // Arrange
      answer = (method, path) => switch ((method, path)) {
        (HttpMethod.put, _) => _presence(),
        (_, '/account') => {r'$id': 'u1'},
        _ => null,
      };
      await presence
          .set(status: 'rest', visibleTo: PresenceAudience.signedInUsers)
          .run();

      // Act
      final result = await presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.onlyMe)
          .run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(requests.sublist(1), ['get /account', 'delete /presences/p1']);
    });

    test('ends with goOffline, after which nothing is sent', () async {
      // Arrange
      await presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.signedInUsers)
          .run();

      // The server removes the presence with the connection.
      answer = (method, path) => switch ((method, path)) {
        (HttpMethod.patch, _) => throw AppwriteException(
          '',
          404,
          'presence_not_found',
        ),
        (_, '/account') => {r'$id': 'u1'},
        _ => {'total': 0, 'presences': <Object>[]},
      };

      // Act
      await presence.goOffline();
      await presence.goOffline();
      await until(() => server.sockets.single.closeCode != null);
      final update = await presence.update(status: const Some('x')).run();

      // Assert
      expect(server.presences, hasLength(1));
      expect(observer.events, ['listen online', 'close online']);
      // A change goes to the server once nothing holds the presence.
      expect(update.getLeft().toNullable(), isA<UpdatePresenceNotSet>());
    });

    test('set and clear end it, and write once the server has removed the '
        'presence of the connection', () async {
      // Arrange: the server removes it at the second look.
      var looks = 0;
      answer = (method, path) => switch ((method, path)) {
        (HttpMethod.put, _) => _presence(),
        (_, '/account') => {r'$id': 'u1'},
        (HttpMethod.delete, _) => null,
        (HttpMethod.get, '/presences/p1') when (++looks).isOdd => _presence(),
        (HttpMethod.get, '/presences/p1') => throw AppwriteException(
          '',
          404,
          'presence_not_found',
        ),
        _ => {'total': 0, 'presences': <Object>[]},
      };
      await presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.signedInUsers)
          .run();

      // Act
      final set = await presence
          .set(status: 'rest', visibleTo: PresenceAudience.signedInUsers)
          .run();
      await until(() => server.sockets.first.closeCode != null);
      await presence
          .goOnline(status: 'on', visibleTo: PresenceAudience.signedInUsers)
          .run();
      final cleared = await presence.clear().run();
      await until(() => server.sockets.last.closeCode != null);

      // Assert
      expect(set.isRight(), isTrue);
      expect(cleared.isRight(), isTrue);
      expect(requests, [
        'get /account',
        'get /presences/p1',
        'get /presences/p1',
        startsWith('put /presences/'),
        'get /account',
        'get /presences/p1',
        'get /presences/p1',
        // Nothing is left to remove.
        'get /account',
        'get /presences',
      ]);
    });
  });

  group('watch on a real connection', () {
    test('reads once the server confirmed its own subscription, not one '
        'sent before', () async {
      // Arrange
      server.holdsConfirmations = true;
      final first = <PresenceRosterResult>[];
      final second = <PresenceRosterResult>[];
      final one = presence.watch(refreshEvery: const None()).listen(first.add);
      addTearDown(one.cancel);
      await until(() => server.subscribed.length == 1);
      final two = presence.watch(refreshEvery: const None()).listen(second.add);
      addTearDown(two.cancel);
      await until(() => server.subscribed.length == 2);

      // Act
      server.releaseConfirmation();
      await until(() => first.isNotEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final readsAfterFirst = requests.length;
      server.releaseConfirmation();
      await until(() => second.isNotEmpty);

      // Assert
      expect(readsAfterFirst, 1);
      expect(requests, ['get /presences', 'get /presences']);
    });

    test('reads after 5 seconds when the server does not confirm the '
        'subscription', () async {
      // Arrange
      server.holdsConfirmations = true;
      final results = <PresenceRosterResult>[];
      final listening = presence
          .watch(refreshEvery: const None())
          .listen(results.add);
      addTearDown(listening.cancel);

      // Act
      await Future<void>.delayed(const Duration(seconds: 4));
      final early = results.length;
      await until(() => results.isNotEmpty);

      // Assert
      expect(early, 0);
      expect(requests, ['get /presences']);
    });

    test('reads once the subscription is in place, says when the connection '
        'is lost, and reads again when it is back', () async {
      // Arrange
      var online = <Map<String, dynamic>>[];
      answer = (method, path) => switch (path) {
        '/presences' => {'total': online.length, 'presences': online},
        _ => null,
      };
      final results = <PresenceRosterResult>[];
      final listening = presence
          .watch(refreshEvery: const None())
          .listen(results.add);
      addTearDown(listening.cancel);
      await until(() => results.isNotEmpty);
      final subscribedBeforeRead = server.subscribed.isNotEmpty;

      // Act
      server.send(
        ['presences.p1.upsert', 'presences.*.upsert'],
        _presence(status: 'typing'),
      );
      await until(() => results.length == 2);
      online = [_presence(status: 'back')];
      await server.drop();
      await until(() => results.length == 4);

      // Assert
      expect(subscribedBeforeRead, isTrue);
      expect(
        results.map(
          (result) => result.match(
            (failure) => '$failure',
            (roster) => roster.entries.map((p) => p.status).join(','),
          ),
        ),
        ['', 'typing', 'WatchNoConnection()', 'back'],
      );
    });
  });
}
