// The generated client of the account of the caller against the test
// server, through dart_appwrite, as a function a signed-in user called
// would use it: with the JWT of that user.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates two users,
// `frl661a_<random>` and `frl661b_<random>`, signs them in on the server and
// makes their JWTs, and deletes both users at the end, with their sessions.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';
import 'dart:math';

import 'package:accounts_server/accounts_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

final String _suffix = Random().nextInt(1 << 32).toRadixString(36);
final AuthUserId _ann = AuthUserId('frl661a_$_suffix');
final AuthUserId _bob = AuthUserId('frl661b_$_suffix');
const _password = 'frl661-First-Pass!';

String _emailOf(AuthUserId id) =>
    '${id.value.replaceAll('_', '-')}@example.com';

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

/// The failure of [task], or a failed test with its value.
Future<E> _failure<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).fold((failure) => failure, (value) => fail('$value'));

void main() {
  late ProjectUsersClient users;
  final created = <AuthUserId>[];

  /// The account of [id] as a function they called sees it: a new session,
  /// and the JWT of that session.
  Future<(CallerAccountClient, SessionId)> signedIn(AuthUserId id) async {
    final session = await _value(users.createUserSession(id));
    final jwt = await _value(
      users.createUserJwt(id, sessionId: Some(session.id)),
    );
    final server = AppwriteServer.connect(
      endpoint: _endpoint,
      project: _project,
      apiKey: _key!,
      userJwt: Some(jwt.value),
    );
    final account = server.asUser.match(
      () => fail('the server has no client of the user'),
      Account.new,
    );
    return (CallerAccountClient(account: account), session.id);
  }

  CallerAccountClient withJwt(String jwt) => CallerAccountClient(
    account: Account(
      Client().setEndpoint(_endpoint).setProject(_project).setJWT(jwt),
    ),
  );

  setUpAll(() async {
    if (_key == null) return;
    final server = AppwriteServer.connect(
      endpoint: _endpoint,
      project: _project,
      apiKey: _key!,
    );
    users = ProjectUsersClient(users: Users(server.client));
    for (final id in [_ann, _bob]) {
      await _value(
        users.createUser(
          userId: Some(id),
          email: Some(_emailOf(id)),
          password: const Some(_password),
          name: const Some('FRL-661'),
        ),
      );
      created.add(id);
    }
  });

  tearDownAll(() async {
    for (final id in created) {
      await _value(users.deleteUser(id));
    }
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    test('reads and changes the account of the caller', () async {
      // Arrange
      final (caller, _) = await signedIn(_ann);

      // Act
      final read = await _value(caller.get());
      final named = await _value(caller.updateName('Ann'));
      final moved = await _value(
        caller.updateEmail(
          email: 'moved-${_emailOf(_ann)}',
          password: _password,
        ),
      );
      final prefs = await _value(
        caller.updatePrefs(
          const AuthPrefs(theme: KnownValue(AuthTheme.dark), onboarded: true),
        ),
      );
      await _value(
        caller.updatePassword(
          password: 'frl661-Second-Pass!',
          oldPassword: const Some(_password),
        ),
      );

      // Assert
      expect(read.id, _ann);
      expect(named.name, const Some('Ann'));
      expect(moved.email, Some('moved-${_emailOf(_ann)}'));
      expect(prefs.prefs.theme, const KnownValue(AuthTheme.dark));
      expect(
        (await _value(users.getUser(_ann))).prefs.onboarded,
        isTrue,
        reason: 'the key sees what the caller changed',
      );
    });

    test('tells a wrong password, a taken email and a bad value', () async {
      // Arrange
      final (caller, _) = await signedIn(_bob);

      // Act and assert
      expect(
        await _failure(
          caller.updateEmail(
            email: 'other-${_emailOf(_bob)}',
            password: 'wrong-Pass-123!',
          ),
        ),
        isA<UpdateCallerWrongPassword>(),
      );
      expect(
        await _failure(
          caller.updateEmail(email: _emailOf(_bob), password: _password),
        ),
        isA<UpdateCallerAlreadyExists>(),
      );
      expect(
        await _failure(
          caller.updatePassword(
            password: 'short',
            oldPassword: const Some(_password),
          ),
        ),
        isA<UpdateCallerRejected>(),
      );
      expect(
        await _failure(caller.removeIdentity(const IdentityId('none'))),
        isA<UpdateCallerNotFound>(),
      );
      expect(
        await _failure(caller.session(id: const Some(SessionId('none')))),
        isA<GetCallerNotFound>(),
      );
    });

    test('reads its sessions, identities and factors, and ends '
        'sessions', () async {
      // Arrange
      final (other, otherSession) = await signedIn(_bob);
      final (caller, session) = await signedIn(_bob);

      // Act
      final sessions = await _value(caller.sessions());
      final current = await _value(caller.session());
      final identities = await _value(caller.identities());
      final factors = await _value(caller.mfaFactors());
      final withMfa = await _value(caller.enableMfa());
      final withoutMfa = await _value(caller.disableMfa());
      await _value(caller.endOtherSessions());

      // Assert
      expect(
        sessions.map((session) => session.id),
        containsAll([session, otherSession]),
      );
      expect(current.id, session);
      expect(current.isCurrent, isTrue);
      expect(identities, isEmpty);
      expect(factors, isEmpty);
      expect(withMfa.hasMfa, isTrue);
      expect(withoutMfa.hasMfa, isFalse);
      expect(await _failure(other.get()), isA<GetCallerNotSignedIn>());
      expect((await _value(caller.get())).id, _bob);

      // Act: the session of the JWT ends.
      await _value(caller.endSession());

      // Assert
      expect(await _failure(caller.get()), isA<GetCallerNotSignedIn>());
    });

    test('without a valid JWT nobody is signed in, and a blocked caller is '
        'told so', () async {
      // Arrange
      final (caller, _) = await signedIn(_bob);

      // Act and assert
      expect(
        await _failure(withJwt('not.a.jwt').get()),
        isA<GetCallerNotSignedIn>(),
      );

      // Act: the caller deactivates their account.
      await _value(caller.deactivate());

      // Assert
      expect(await _failure(caller.get()), isA<GetCallerBlocked>());
      expect((await _value(users.getUser(_bob))).isActive, isFalse);
    });
  });
}
