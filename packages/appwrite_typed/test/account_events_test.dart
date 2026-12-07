import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/realtime_server.dart';

class _MockAccount extends Mock implements Account {}

typedef _User = AuthAccount<String, Unit, Never>;

models.User _user({
  String id = 'u1',
  String name = 'Ann',
  String updatedAt = '2026-01-01T00:00:00.000+00:00',
}) => models.User.fromMap({
  r'$id': id,
  r'$createdAt': '2026-01-01T00:00:00.000+00:00',
  r'$updatedAt': updatedAt,
  'name': name,
  'registration': '2026-01-01T00:00:00.000+00:00',
  'status': true,
  'labels': <String>[],
  'passwordUpdate': '',
  'email': 'ann@example.com',
  'phone': '',
  'emailVerification': true,
  'phoneVerification': false,
  'mfa': false,
  'prefs': {'data': <String, dynamic>{}},
  'targets': <Map<String, dynamic>>[],
  'accessedAt': '',
});

final _ended = AppwriteException('no', 401, 'general_unauthorized_scope');

void main() {
  late RealtimeServer server;
  late Realtime realtime;
  late _MockAccount account;
  late AccountAuth<String, Unit, Never> auth;
  late List<AuthState<_User>> states;
  late List<WatchException> problems;

  int asked() {
    final count = verify(() => account.get()).callCount;
    return count;
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  void answer(FutureOr<models.User> Function() user) =>
      when(() => account.get()).thenAnswer((_) async => user());

  setUp(() async {
    useRealConnections();
    server = await RealtimeServer.start();
    realtime = Realtime(server.client);
    account = _MockAccount();
    when(
      () => account.createAnonymousSession(),
    ).thenAnswer((_) async => _MockSession());
    when(
      () => account.deleteSession(sessionId: 'current'),
    ).thenAnswer((_) async => '');
    answer(_user);
    auth = AccountAuth(
      account: account,
      realtime: Option.of(realtime),
      toId: (id) => id,
      toPrefs: (_) => unit,
      fromPrefs: (_) => const {},
      toLabel: (_) => const Option.none(),
    );
    states = [];
    problems = [];
    auth.state.listen(states.add);
  });

  tearDown(() async {
    await auth.close();
    await realtime.disconnect();
    await server.stop();
  });

  /// Signs in by [AccountAuth.restore], starts to watch and forgets what that
  /// took.
  Future<StreamSubscription<WatchException>> watched() async {
    await auth.restore().run();
    final watching = auth.watch().listen(problems.add);
    await until(() => server.subscribed.isNotEmpty);
    await settle();
    clearInteractions(account);
    states.clear();
    return watching;
  }

  test('holds no connection without a listener, or for a guest', () async {
    // Act
    await auth.restore().run();
    auth.watch();
    await settle();
    final unheard = server.sockets.length;
    await auth.signOut().run();
    auth.watch().listen(problems.add);
    await settle();

    // Assert
    expect(unheard, 0);
    expect(server.sockets, isEmpty);
  });

  test('asks once when it starts, and announces nothing that is not '
      'news', () async {
    // Arrange
    await auth.restore().run();
    clearInteractions(account);
    await pumpEventQueue();
    states.clear();

    // Act
    auth.watch().listen(problems.add);
    await until(() => server.subscribed.isNotEmpty);
    await settle();

    // Assert
    expect(asked(), 1);
    expect(states, isEmpty);
    expect(server.subscribed.single.single['channels'], ['account']);
  });

  test('announces signed out when the session is ended elsewhere, and closes '
      'the connection', () async {
    // Arrange
    await watched();
    when(() => account.get()).thenThrow(_ended);

    // Act
    server.send(
      ['users.u1.sessions.s1.delete', 'users.*.sessions.*.delete'],
      {r'$id': 's1'},
    );
    await until(() => states.isNotEmpty);
    await until(() => server.sockets.single.closeCode != null);

    // Assert
    expect(states, [isA<SignedOut<_User>>()]);
    expect(problems, isEmpty);
  });

  test('goes on when another session is ended', () async {
    // Arrange
    await watched();

    // Act
    server.send(
      ['users.u1.sessions.s2.delete', 'users.*.sessions.*.delete'],
      {r'$id': 's2'},
    );
    await settle();

    // Assert
    expect(asked(), 1);
    expect(states, isEmpty);
  });

  test('announces signed out when the account is blocked', () async {
    // Arrange
    await watched();
    when(
      () => account.get(),
    ).thenThrow(AppwriteException('no', 403, 'user_blocked'));

    // Act
    server.send(
      ['users.u1.update.status', 'users.*.update.status'],
      {r'$updatedAt': '2026-01-02T00:00:00.000+00:00'},
    );
    await until(() => states.isNotEmpty);

    // Assert
    expect(states, [isA<SignedOut<_User>>()]);
  });

  test('announces what is changed elsewhere', () async {
    // Arrange
    await watched();
    const later = '2026-01-02T00:00:00.000+00:00';
    answer(() => _user(name: 'Bo', updatedAt: later));

    // Act
    server.send(
      ['users.u1.update.name', 'users.*.update.name'],
      {r'$updatedAt': later},
    );
    await until(() => states.isNotEmpty);

    // Assert
    expect(
      states.single,
      isA<SignedIn<_User>>().having(
        (state) => state.user.name,
        'name',
        const Option.of('Bo'),
      ),
    );
  });

  test('does not ask about a change it has seen, nor about what does not '
      'touch the account', () async {
    // Arrange
    await watched();

    // Act
    server
      ..send(
        ['users.u1.update.name', 'users.*.update.name'],
        {r'$updatedAt': '2026-01-01T00:00:00.000+00:00'},
      )
      ..send(
        ['users.u1.recovery.r1.create', 'users.*.recovery.*.create'],
        {r'$id': 'r1'},
      );
    await settle();

    // Assert
    verifyNever(() => account.get());
  });

  test('asks at most twice about a burst of events', () async {
    // Arrange
    await watched();
    answer(
      () => Future.delayed(const Duration(milliseconds: 200), _user),
    );

    // Act
    for (var i = 0; i < 10; i++) {
      server.send(
        ['users.u1.sessions.s$i.delete', 'users.*.sessions.*.delete'],
        {r'$id': 's$i'},
      );
    }
    await settle();
    await settle();

    // Assert
    expect(asked(), 2);
  });

  test('gives a failure to learn and leaves the state alone', () async {
    // Arrange
    await watched();
    when(
      () => account.get(),
    ).thenThrow(AppwriteException('down', 503, '', '{}'));

    // Act
    server.send(
      ['users.u1.sessions.s2.delete', 'users.*.sessions.*.delete'],
      {r'$id': 's2'},
    );
    await until(() => problems.isNotEmpty);

    // Assert
    expect(
      problems.single,
      isA<WatchReadFailed>().having(
        (problem) => problem.cause,
        'cause',
        isA<GetAuthUserServerError>(),
      ),
    );
    expect(states, isEmpty);
  });

  test('gives a read without network and a bug as what they are', () async {
    // Arrange
    await watched();
    final bug = StateError('bug');
    var calls = 0;
    when(() => account.get()).thenAnswer(
      (_) async => calls++ == 0
          ? throw AppwriteException('SocketException: Connection refused')
          : throw bug,
    );

    // Act
    for (final id in ['s2', 's3']) {
      server.send(
        ['users.u1.sessions.$id.delete', 'users.*.sessions.*.delete'],
        {r'$id': id},
      );
      await until(() => problems.length == (id == 's2' ? 1 : 2));
    }

    // Assert
    // Not a lost realtime connection: the read failed, and says why.
    expect(
      problems.first,
      isA<WatchReadFailed>().having(
        (problem) => problem.cause,
        'cause',
        isA<NoConnectionFailure>(),
      ),
    );
    expect(
      problems.last,
      isA<WatchUnexpected>().having((problem) => problem.error, 'error', bug),
    );
  });

  test('says the connection is lost, and asks again once it is back', () async {
    // Arrange
    await watched();
    answer(() => _user(name: 'Bo'));

    // Act
    await server.drop();
    await until(() => problems.isNotEmpty);
    await until(() => server.subscribed.length == 2);
    await until(() => states.isNotEmpty);

    // Assert
    expect(problems, [isA<WatchNoConnection>()]);
    expect(asked(), 1);
    expect(
      states.single,
      isA<SignedIn<_User>>().having(
        (state) => state.user.name,
        'name',
        const Some('Bo'),
      ),
    );
  });

  test('follows the next one to sign in, over a connection of their '
      'own', () async {
    // Arrange
    await watched();
    await auth.signOut().run();
    await until(() => server.sockets.single.closeCode != null);

    // Act
    answer(() => _user(id: 'u2'));
    await auth.signInAnonymously().run();
    await until(() => server.subscribed.length == 2);

    // Assert
    expect(server.sockets, hasLength(2));
    expect(server.subscribed.last.single['channels'], ['account']);
  });

  test('stops with its listener, and with the client', () async {
    // Arrange
    final watching = await watched();

    // Act
    await watching.cancel();
    await until(() => server.sockets.last.closeCode != null);
    final done = Completer<void>();
    auth.watch().listen(problems.add, onDone: done.complete);
    await until(() => server.sockets.length == 2);
    await auth.close();

    // Assert
    await done.future;
    await until(() => server.sockets.last.closeCode != null);
  });

  test('gives nothing without a Realtime', () {
    // Arrange
    final bare = AccountAuth<String, Unit, Never>(
      account: account,
      toId: (id) => id,
      toPrefs: (_) => unit,
      fromPrefs: (_) => const {},
      toLabel: (_) => const Option.none(),
    );
    addTearDown(bare.close);

    // Assert
    expect(bare.watch(), emitsDone);
  });
}

class _MockSession extends Mock implements models.Session {}
