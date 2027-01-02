import 'dart:async';
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart'
    show AuthenticationFactor, AuthenticatorType, Browser, IdTokenProvider;
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:flutter/services.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockAccount extends Mock implements Account {}

class _MockTeams extends Mock implements Teams {}

class _MockClient extends Mock implements Client {}

extension type const _UserId(String value) implements Object {}

enum _Label { admin, premium }

typedef _Prefs = ({String theme});

typedef _User = AuthAccount<_UserId, _Prefs, _Label>;

models.User _user({
  String name = 'Ann',
  String email = 'ann@example.com',
  List<String> labels = const [],
  Map<String, dynamic> prefs = const {'theme': 'dark'},
  String registration = '2026-01-02T03:04:05.000+00:00',
  List<Map<String, dynamic>> targets = const [],
}) => models.User.fromMap({
  r'$id': 'u1',
  r'$createdAt': registration,
  r'$updatedAt': registration,
  'name': name,
  'registration': registration,
  'status': true,
  'labels': labels,
  'passwordUpdate': registration,
  'email': email,
  'phone': '',
  'emailVerification': true,
  'phoneVerification': false,
  'mfa': false,
  'prefs': prefs,
  'targets': targets,
  'accessedAt': registration,
});

models.Session _session({String id = 's1', String provider = 'email'}) =>
    models.Session.fromMap({
      r'$id': id,
      r'$createdAt': '2026-01-02T03:04:05.000+00:00',
      r'$updatedAt': '2026-01-02T03:04:05.000+00:00',
      'userId': 'u1',
      'expire': '2027-01-02T03:04:05.000+00:00',
      'provider': provider,
      'providerUid': 'ann@example.com',
      'providerAccessToken': '',
      'providerAccessTokenExpiry': '',
      'providerRefreshToken': '',
      'ip': '10.0.0.1',
      'osCode': '',
      'osName': 'iOS',
      'osVersion': '',
      'clientType': id == 's1' ? 'browser' : 'library',
      'clientCode': id == 's1' ? 'ch' : 'CH',
      'clientName': '',
      'clientVersion': '',
      'clientEngine': '',
      'clientEngineVersion': '',
      'deviceName': '',
      'deviceBrand': '',
      'deviceModel': '',
      'countryCode': id == 's1' ? 'de' : '--',
      'countryName': 'Germany',
      'current': id == 's1',
      'factors': ['password'],
      'secret': '',
      'mfaUpdatedAt': '',
    });

L _left<L, R>(Either<L, R> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

R _right<L, R>(Either<L, R> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

void main() {
  late _MockAccount account;
  late AccountAuth<_UserId, _Prefs, _Label> auth;

  setUp(() {
    account = _MockAccount();
    auth = AccountAuth(
      account: account,
      toId: _UserId.new,
      toPrefs: (prefs) => (theme: prefs['theme'] as String),
      fromPrefs: (prefs) => {'theme': prefs.theme},
      toLabel: (label) => Option.fromNullable(
        _Label.values.where((known) => known.name == label).firstOrNull,
      ),
    );
  });

  tearDown(() => auth.close());

  group('state', () {
    test('is unknown until something asks the server', () {
      expect(auth.state.value, isA<AuthUnknown<_User>>());
    });

    test('gives a late listener the current state at once', () async {
      // Arrange
      when(() => account.get()).thenAnswer((_) async => _user());
      await auth.restore().run();

      // Act
      final first = await auth.state.first;

      // Assert
      expect(first, isA<SignedIn<_User>>());
    });
  });

  group('restore', () {
    test('returns the account and announces it as signed in', () async {
      // Arrange
      when(() => account.get()).thenAnswer(
        (_) async => _user(labels: ['admin', 'beta']),
      );

      // Act
      final user = _right(await auth.restore().run()).toNullable()!;

      // Assert
      expect(user.id, const _UserId('u1'));
      expect(user.name, const Option.of('Ann'));
      expect(user.email, const Option.of('ann@example.com'));
      expect(user.phone, const Option<String>.none());
      expect(user.isEmailVerified, isTrue);
      expect(user.prefs.theme, 'dark');
      expect(user.labels, {_Label.admin});
      expect(user.unknownLabels, {'beta'});
      expect(user.registeredAt, DateTime.utc(2026, 1, 2, 3, 4, 5));
      expect(
        auth.state.value,
        isA<SignedIn<_User>>().having((s) => s.user, 'user', same(user)),
      );
    });

    test('lists the targets of the account by what they are an address '
        'of', () async {
      // Arrange
      Map<String, dynamic> target(String id, String type, String address) => {
        r'$id': id,
        r'$createdAt': '2026-01-02T03:04:05.000+00:00',
        r'$updatedAt': '2026-01-02T03:04:05.000+00:00',
        'name': '',
        'userId': 'u1',
        'providerId': type == 'push' ? 'fcm' : null,
        'providerType': type,
        'identifier': address,
        'expired': type == 'push',
      };
      when(() => account.get()).thenAnswer(
        (_) async => _user(
          targets: [
            target('t-mail', 'email', 'ann@example.com'),
            target('t-phone', 'sms', '+1666'),
            target('t-device', 'push', 'token'),
            target('t-new', 'pigeon', 'loft 4'),
          ],
        ),
      );

      // Act
      final user = _right(await auth.restore().run()).toNullable()!;

      // Assert
      expect(user.targets.map((target) => target.id.value), [
        't-mail',
        't-phone',
        't-device',
        't-new',
      ]);
      final email = user.emailTargets.single;
      expect(email.email, 'ann@example.com');
      expect(email.userId, const _UserId('u1'));
      expect(email.providerId, const Option<String>.none());
      expect(email.isExpired, isFalse);
      expect(email.registeredAt, DateTime.utc(2026, 1, 2, 3, 4, 5));
      expect(user.smsTargets.single.phone, '+1666');
      // The target of a device comes with the id the push target methods
      // take.
      final device = user.pushTargets.single;
      expect(device.id, const PushTargetId('t-device'));
      expect(device.token, 'token');
      expect(device.providerId, const Option.of('fcm'));
      expect(device.isExpired, isTrue);
      // A kind a newer server adds does not cost the account.
      expect(
        user.targets.last,
        isA<AuthOtherTarget<_UserId>>()
            .having((target) => target.kind, 'kind', 'pigeon')
            .having((target) => target.address, 'address', 'loft 4'),
      );
    });

    test('reports an account with a target that cannot be read', () async {
      // Arrange
      when(() => account.get()).thenAnswer(
        (_) async => _user(
          targets: [
            {
              r'$id': 't1',
              r'$createdAt': 'not a date',
              'userId': 'u1',
              'providerType': 'email',
              'identifier': 'ann@example.com',
            },
          ],
        ),
      );

      // Act
      final failure = _left(await auth.restore().run());

      // Assert
      expect(failure, isA<GetAuthUserMalformedUser>());
    });

    test('answers None and announces signed out when nobody is signed '
        'in', () async {
      // Arrange
      when(() => account.get()).thenThrow(
        AppwriteException('guests', 401, 'general_unauthorized_scope'),
      );

      // Act
      final result = _right(await auth.restore().run());

      // Assert
      expect(result, const Option<_User>.none());
      expect(auth.state.value, isA<SignedOut<_User>>());
    });

    test('reports a blocked account and announces signed out', () async {
      // Arrange
      when(() => account.get()).thenThrow(
        AppwriteException('blocked', 401, 'user_blocked'),
      );

      // Act
      final blocked = _left(await auth.restore().run());

      // Assert
      expect(blocked, isA<GetAuthUserBlocked>());
      expect(auth.state.value, isA<SignedOut<_User>>());
    });

    test('reports a lost connection and leaves the state alone', () async {
      // Arrange
      when(() => account.get()).thenThrow(StateError('offline'));

      // Act
      final offline = _left(await auth.restore().run());

      // Assert
      expect(offline, isA<GetAuthUserUnexpected>());
      expect(auth.state.value, isA<AuthUnknown<_User>>());
    });

    test('reports an account that cannot be read', () async {
      // Arrange
      when(() => account.get()).thenAnswer(
        (_) async => _user(prefs: {'theme': 7}),
      );

      // Act
      final failure = _left(await auth.restore().run());

      // Assert
      expect(
        failure,
        isA<GetAuthUserMalformedUser>().having(
          (e) => e.failure.itemId,
          'itemId',
          'u1',
        ),
      );
    });
  });

  group('signUp', () {
    test('creates the account and signs nobody in', () async {
      // Arrange
      when(
        () => account.create(
          userId: 'u1',
          email: 'ann@example.com',
          password: 'long-enough',
          name: 'Ann',
        ),
      ).thenAnswer((_) async => _user());

      // Act
      final user = _right(
        await auth
            .signUp(
              email: 'ann@example.com',
              password: 'long-enough',
              name: const Option.of('Ann'),
              userId: const Option.of(_UserId('u1')),
            )
            .run(),
      );

      // Assert
      expect(user.id, const _UserId('u1'));
      expect(auth.state.value, isA<AuthUnknown<_User>>());
    });

    test('refuses a password of a wrong length without a request', () async {
      // Act
      final short = _left(
        await auth.signUp(email: 'a@b.c', password: '1234567').run(),
      );
      final long = _left(
        await auth.signUp(email: 'a@b.c', password: 'x' * 257).run(),
      );

      // Assert
      expect(short, isA<SignUpInvalidPassword>());
      expect(long, isA<SignUpInvalidPassword>());
      verifyZeroInteractions(account);
    });

    for (final (type, code, matcher) in [
      ('user_already_exists', 409, isA<SignUpAlreadyExists>()),
      ('general_argument_invalid', 400, isA<SignUpRejected>()),
      ('general_rate_limit_exceeded', 429, isA<SignUpRateLimited>()),
      ('general_unknown', 500, isA<SignUpUnexpected>()),
    ]) {
      test('classifies $type', () async {
        // Arrange
        when(
          () => account.create(
            userId: any(named: 'userId'),
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(
          await auth.signUp(email: 'a@b.c', password: 'long-enough').run(),
        );

        // Assert
        expect(failure, matcher);
      });
    }
  });

  group('signInWithEmailPassword', () {
    void stubSession() => when(
      () => account.createEmailPasswordSession(
        email: any(named: 'email'),
        password: any(named: 'password'),
        duration: any(named: 'duration'),
      ),
    ).thenAnswer((_) async => _session());

    test('starts a session, reads the account and announces it', () async {
      // Arrange
      stubSession();
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final user = _right(
        await auth
            .signInWithEmailPassword(
              email: 'ann@example.com',
              password: 'secret-word',
              duration: const Option.of(Duration(hours: 1)),
            )
            .run(),
      );

      // Assert
      expect(user.id, const _UserId('u1'));
      expect(auth.state.value, isA<SignedIn<_User>>());
      verifyInOrder([
        () => account.createEmailPasswordSession(
          email: 'ann@example.com',
          password: 'secret-word',
          duration: 3600,
        ),
        () => account.get(),
      ]);
    });

    for (final (type, matcher) in [
      ('user_invalid_credentials', isA<SignInInvalidCredentials>()),
      ('user_blocked', isA<SignInBlocked>()),
      ('user_session_already_exists', isA<SignInAlreadySignedIn>()),
    ]) {
      test('classifies $type and leaves the state alone', () async {
        // Arrange
        when(
          () => account.createEmailPasswordSession(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenThrow(AppwriteException('no', 401, type));

        // Act
        final failure = _left(
          await auth
              .signInWithEmailPassword(email: 'a@b.c', password: 'whatever')
              .run(),
        );

        // Assert
        expect(failure, matcher);
        expect(auth.state.value, isA<AuthUnknown<_User>>());
      });
    }
  });

  group('signing out', () {
    setUp(() async {
      when(() => account.get()).thenAnswer((_) async => _user());
      await auth.restore().run();
    });

    test('ends the current session and announces it', () async {
      // Arrange
      when(
        () => account.deleteSession(sessionId: 'current'),
      ).thenAnswer((_) async => '');

      // Act
      final result = await auth.signOut().run();

      // Assert
      expect(result, const Right<SignOutException, Unit>(unit));
      expect(auth.state.value, isA<SignedOut<_User>>());
    });

    test('everywhere ends every session and announces it', () async {
      // Arrange
      when(() => account.deleteSessions()).thenAnswer((_) async => '');

      // Act
      await auth.signOutEverywhere().run();

      // Assert
      expect(auth.state.value, isA<SignedOut<_User>>());
    });

    test('of another session leaves the state alone', () async {
      // Arrange
      when(
        () => account.deleteSession(sessionId: 's2'),
      ).thenAnswer((_) async => '');

      // Act
      await auth.endSession(sessionId: const SessionId('s2')).run();

      // Assert
      expect(auth.state.value, isA<SignedIn<_User>>());
    });

    test('of the other sessions ends all but the current one', () async {
      // Arrange
      when(() => account.listSessions()).thenAnswer(
        (_) async => models.SessionList(
          total: 3,
          sessions: [
            _session(),
            _session(id: 's2'),
            _session(id: 's3'),
          ],
        ),
      );
      when(
        () => account.deleteSession(sessionId: any(named: 'sessionId')),
      ).thenAnswer((_) async => '');

      // Act
      final ended = _right(await auth.signOutOtherSessions().run());

      // Assert
      expect(ended, 2);
      verifyInOrder([
        () => account.deleteSession(sessionId: 's2'),
        () => account.deleteSession(sessionId: 's3'),
      ]);
      verifyNever(() => account.deleteSession(sessionId: 's1'));
      expect(auth.state.value, isA<SignedIn<_User>>());
    });

    test('of the other sessions stops at the first failure', () async {
      // Arrange
      when(() => account.listSessions()).thenAnswer(
        (_) async => models.SessionList(
          total: 3,
          sessions: [
            _session(),
            _session(id: 's2'),
            _session(id: 's3'),
          ],
        ),
      );
      when(
        () => account.deleteSession(sessionId: 's2'),
      ).thenThrow(AppwriteException('slow down', 429));

      // Act
      final failure = _left(await auth.signOutOtherSessions().run());

      // Assert
      expect(failure, isA<SignOutRateLimited>());
      verifyNever(() => account.deleteSession(sessionId: 's3'));
    });

    test('of the other sessions by a guest is reported', () async {
      // Arrange
      when(
        () => account.listSessions(),
      ).thenThrow(AppwriteException('no', 401, 'general_unauthorized_scope'));

      // Act
      final failure = _left(await auth.signOutOtherSessions().run());

      // Assert
      expect(failure, isA<SignOutNotSignedIn>());
    });

    test('succeeds when the session has ended already', () async {
      // Arrange
      when(
        () => account.deleteSession(sessionId: 'current'),
      ).thenThrow(AppwriteException('no', 401, 'general_unauthorized_scope'));

      // Act
      final result = await auth.signOut().run();

      // Assert
      expect(result, const Right<SignOutException, Unit>(unit));
      expect(auth.state.value, isA<SignedOut<_User>>());
    });

    test('is refused when a 401 says something else', () async {
      // Arrange
      when(
        () => account.deleteSession(sessionId: 'current'),
      ).thenThrow(AppwriteException('no', 401, 'user_more_factors_required'));

      // Act
      final failure = _left(await auth.signOut().run());

      // Assert
      expect(failure, isA<SignOutNotSignedIn>());
      expect(auth.state.value, isA<SignedIn<_User>>());
    });

    test('everywhere does not succeed when the session has ended already: '
        'the others go on', () async {
      // Arrange
      when(
        () => account.deleteSessions(),
      ).thenThrow(AppwriteException('no', 401, 'general_unauthorized_scope'));

      // Act
      final failure = _left(await auth.signOutEverywhere().run());

      // Assert
      expect(failure, isA<SignOutNotSignedIn>());
      expect(auth.state.value, isA<SignedOut<_User>>());
    });
  });

  group('a session that ended elsewhere', () {
    final ended = AppwriteException('no', 401, 'general_unauthorized_scope');
    final blocked = AppwriteException('no', 403, 'user_blocked');

    setUp(() async {
      when(() => account.get()).thenAnswer((_) async => _user());
      await auth.restore().run();
    });

    for (final (what, error, failure) in [
      ('has ended', ended, isA<GetSessionsNotSignedIn>()),
      ('is of a blocked account', blocked, isA<GetSessionsBlocked>()),
    ]) {
      test('that $what signs out, and the failure is returned', () async {
        // Arrange
        when(() => account.listSessions()).thenThrow(error);

        // Act
        final result = _left(await auth.getSessions().run());

        // Assert
        expect(result, failure);
        expect(auth.state.value, isA<SignedOut<_User>>());
      });
    }

    final requests = <String, (void Function(), Future<void> Function())>{
      'updateName': (
        () => when(() => account.updateName(name: 'Bo')).thenThrow(ended),
        () => auth.updateName(name: 'Bo').run(),
      ),
      'updatePrefs': (
        () => when(() => account.get()).thenThrow(ended),
        () => auth.updatePrefs((prefs) => prefs).run(),
      ),
      'endSession': (
        () => when(
          () => account.deleteSession(sessionId: 's2'),
        ).thenThrow(ended),
        () => auth.endSession(sessionId: const SessionId('s2')).run(),
      ),
      'signOutOtherSessions': (
        () => when(() => account.listSessions()).thenThrow(ended),
        () => auth.signOutOtherSessions().run(),
      ),
      'getSession': (
        () => when(
          () => account.getSession(sessionId: 'current'),
        ).thenThrow(ended),
        () => auth.getSession().run(),
      ),
      'refreshSession': (
        () => when(
          () => account.updateSession(sessionId: 'current'),
        ).thenThrow(ended),
        () => auth.refreshSession().run(),
      ),
      'createJwt': (
        () => when(() => account.createJWT()).thenThrow(ended),
        () => auth.createJwt().run(),
      ),
      'deactivateAccount': (
        () => when(() => account.updateStatus()).thenThrow(ended),
        () => auth.deactivateAccount().run(),
      ),
      'getIdentities': (
        () => when(() => account.listIdentities()).thenThrow(ended),
        () => auth.getIdentities().run(),
      ),
      'removeIdentity': (
        () => when(
          () => account.deleteIdentity(identityId: 'i1'),
        ).thenThrow(ended),
        () => auth.removeIdentity(identityId: const IdentityId('i1')).run(),
      ),
      'removePushTarget': (
        () => when(
          () => account.deletePushTarget(targetId: 't1'),
        ).thenThrow(ended),
        () => auth.removePushTarget(targetId: const PushTargetId('t1')).run(),
      ),
      'updatePushTarget': (
        () => when(
          () => account.updatePushTarget(targetId: 't1', identifier: 'x'),
        ).thenThrow(ended),
        () => auth
            .updatePushTarget(targetId: const PushTargetId('t1'), token: 'x')
            .run(),
      ),
      'getMfaFactors': (
        () => when(() => account.listMFAFactors()).thenThrow(ended),
        () => auth.getMfaFactors().run(),
      ),
      'enableMfa': (
        () => when(() => account.updateMFA(mfa: true)).thenThrow(ended),
        () => auth.enableMfa().run(),
      ),
      'getMfaRecoveryCodes': (
        () => when(() => account.getMFARecoveryCodes()).thenThrow(ended),
        () => auth.getMfaRecoveryCodes().run(),
      ),
      'sendEmailVerificationCode': (
        () => when(
          () => account.createEmailVerificationOTP(phrase: false),
        ).thenThrow(ended),
        () => auth.sendEmailVerificationCode().run(),
      ),
      'sendPhoneVerificationCode': (
        () => when(() => account.createPhoneVerification()).thenThrow(ended),
        () => auth.sendPhoneVerificationCode().run(),
      ),
    };
    for (final MapEntry(key: name, value: (arrange, act)) in requests.entries) {
      test('is noticed by $name', () async {
        // Arrange
        arrange();

        // Act
        await act();

        // Assert
        expect(auth.state.value, isA<SignedOut<_User>>());
      });
    }

    test('is not what a wrong password, a lost connection or a second factor '
        'to pass means', () async {
      for (final error in [
        AppwriteException('no', 401, 'user_invalid_credentials'),
        AppwriteException('no', 401, 'user_more_factors_required'),
        AppwriteException('no', 429, 'general_rate_limit_exceeded'),
        AppwriteException('no', 500, 'general_unknown'),
        StateError('offline'),
      ]) {
        // Arrange
        when(() => account.updateName(name: 'Bo')).thenThrow(error);

        // Act
        await auth.updateName(name: 'Bo').run();

        // Assert
        expect(auth.state.value, isA<SignedIn<_User>>(), reason: '$error');
      }
    });

    test('is announced once when several requests notice it', () async {
      // Arrange
      when(() => account.listSessions()).thenAnswer((_) async => throw ended);
      final states = <AuthState<_User>>[];
      final listening = auth.state.skip(1).listen(states.add);

      // Act
      await Future.wait([
        auth.getSessions().run(),
        auth.getSessions().run(),
      ]);
      await auth.getSessions().run();
      await pumpEventQueue();
      await listening.cancel();

      // Assert
      expect(states, [isA<SignedOut<_User>>()]);
    });

    test('does not sign out the one who signed in meanwhile', () async {
      // Arrange
      final answer = Completer<models.SessionList>();
      when(() => account.listSessions()).thenAnswer((_) => answer.future);
      when(
        () => account.createAnonymousSession(),
      ).thenAnswer((_) async => _session());

      // Act
      final late = auth.getSessions().run();
      await auth.signInAnonymously().run();
      answer.completeError(ended);
      await late;

      // Assert
      expect(auth.state.value, isA<SignedIn<_User>>());
    });

    test('of a blocked account is noticed by restore', () async {
      // Arrange
      when(() => account.get()).thenThrow(blocked);

      // Act
      final failure = _left(await auth.restore().run());

      // Assert
      expect(failure, isA<GetAuthUserBlocked>());
      expect(auth.state.value, isA<SignedOut<_User>>());
    });
  });

  group('getSessions', () {
    test('describes the sessions with typed fields', () async {
      // Arrange
      when(() => account.listSessions()).thenAnswer(
        (_) async => models.SessionList(
          total: 2,
          sessions: [
            _session(),
            _session(id: 's2', provider: 'google'),
          ],
        ),
      );

      // Act
      final sessions = _right(await auth.getSessions().run());

      // Assert
      expect(sessions.first.id, const SessionId('s1'));
      expect(sessions.first.userId, const _UserId('u1'));
      expect(sessions.first.kind, SessionKind.emailPassword);
      expect(sessions.first.isCurrent, isTrue);
      expect(sessions.first.factors, {'password'});
      expect(sessions.first.osName, const Option.of('iOS'));
      expect(sessions.first.clientName, const Option<String>.none());
      expect(sessions.first.countryCode, const Some(CountryCode('DE')));
      expect(sessions.first.browser, const Some(Browser.googleChrome));
      // Not a browser: the code is not read as one.
      expect(sessions.last.browser, const Option<Browser>.none());
      // `--` is how the server writes an address it does not know.
      expect(sessions.last.countryCode, const Option<CountryCode>.none());
      expect(sessions.first.expiresAt, DateTime.utc(2027, 1, 2, 3, 4, 5));
      expect(sessions.last.kind, SessionKind.other);
      expect(sessions.last.provider, 'google');
      expect(sessions.last.isCurrent, isFalse);
    });
  });

  group('AuthCallback.parse', () {
    test('reads a verification link and a recovery link', () {
      // Act
      final verification = AuthCallback.parse(
        Uri.parse(
          'https://app.example/back?authAction=verifyEmail&userId=u1'
          '&secret=s3cret&expire=2026-01-02T03%3A04%3A05.000%2B00%3A00',
        ),
      );
      final recovery = AuthCallback.parse(
        Uri.parse('myapp://back?authAction=recoverPassword&userId=u1&secret=x'),
      );

      // Assert
      expect(
        verification.toNullable(),
        isA<EmailVerificationCallback>()
            .having((c) => c.userId, 'userId', 'u1')
            .having((c) => c.secret, 'secret', 's3cret')
            .having(
              (c) => c.expiresAt,
              'expiresAt',
              Option.of(DateTime.utc(2026, 1, 2, 3, 4, 5)),
            ),
      );
      expect(
        recovery.toNullable(),
        isA<RecoveryCallback>().having(
          (c) => c.expiresAt,
          'expiresAt',
          const Option<DateTime>.none(),
        ),
      );
    });

    test('a link is made from its id and secret, when a site read it', () {
      // Act
      const recovery = RecoveryCallback(userId: 'u1', secret: 's3cret');
      const verification = EmailVerificationCallback(
        userId: 'u1',
        secret: 's3cret',
      );

      // Assert
      for (final callback in <AuthCallback>[recovery, verification]) {
        expect(callback.userId, 'u1');
        expect(callback.secret, 's3cret');
        expect(callback.expiresAt, const Option<DateTime>.none());
        expect('$callback', isNot(contains('s3cret')));
      }
    });

    test('does not show the secret', () {
      // Act
      final callback = AuthCallback.parse(
        Uri.parse(
          'myapp://back?authAction=verifyEmail&userId=u1&secret=s3cret',
        ),
      );

      // Assert
      expect('${callback.toNullable()}', isNot(contains('s3cret')));
    });

    test('answers None for any other address', () {
      for (final address in [
        'myapp://back',
        'myapp://back?userId=u1&secret=x',
        'myapp://back?authAction=dance&userId=u1&secret=x',
        'myapp://back?authAction=verifyEmail&userId=u1',
        'myapp://back?authAction=verifyEmail&userId=&secret=x',
      ]) {
        expect(
          AuthCallback.parse(Uri.parse(address)),
          const Option<AuthCallback>.none(),
          reason: address,
        );
      }
    });
  });

  group('email verification', () {
    models.Token token({String phrase = ''}) => models.Token(
      $id: 't1',
      $createdAt: '2026-01-02T03:04:05.000+00:00',
      userId: 'u1',
      secret: '',
      expire: '2026-01-02T03:19:05.000+00:00',
      phrase: phrase,
    );

    test('a code is sent, and the challenge carries the phrase and the '
        'expiry', () async {
      // Arrange
      when(
        () => account.createEmailVerificationOTP(phrase: true),
      ).thenAnswer((_) async => token(phrase: 'Loyal lighthouse'));

      // Act
      final challenge = _right(
        await auth.sendEmailVerificationCode(withPhrase: true).run(),
      );

      // Assert
      expect(challenge.userId, const _UserId('u1'));
      expect(challenge.phrase, const Option.of('Loyal lighthouse'));
      expect(challenge.expiresAt, DateTime.utc(2026, 1, 2, 3, 19, 5));
    });

    test('the code is confirmed for its challenge and the account is '
        'announced again', () async {
      // Arrange
      when(
        () =>
            account.updateEmailVerificationOTP(userId: 'u1', secret: '123456'),
      ).thenAnswer((_) async => token());
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final result = await auth
          .confirmEmailVerificationCode(
            EmailVerificationChallenge(
              userId: const _UserId('u1'),
              expiresAt: DateTime.utc(2026),
              phrase: const Option.none(),
            ),
            code: '123456',
          )
          .run();

      // Assert
      expect(
        result,
        const Right<ConfirmEmailVerificationException, Unit>(unit),
      );
      expect(auth.state.value, isA<SignedIn<_User>>());
    });

    test('the confirmation stands when the account cannot be read '
        'afterwards', () async {
      // Arrange
      when(
        () => account.updateEmailVerification(userId: 'u1', secret: 's'),
      ).thenAnswer((_) async => token());
      when(() => account.get()).thenThrow(StateError('offline'));
      final callback =
          AuthCallback.parse(
                Uri.parse('a://b?authAction=verifyEmail&userId=u1&secret=s'),
              ).toNullable()!
              as EmailVerificationCallback;

      // Act
      final result = await auth.confirmEmailVerification(callback).run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(auth.state.value, isA<AuthUnknown<_User>>());
    });

    test('a link is sent to the address marked as a verification', () async {
      // Arrange
      when(
        () => account.createEmailVerification(url: any(named: 'url')),
      ).thenAnswer((_) async => token());

      // Act
      final expiresAt = _right(
        await auth
            .sendEmailVerificationLink(
              returnTo: Uri.parse('https://app.example/back?lang=ru'),
            )
            .run(),
      );

      // Assert
      final url =
          verify(
                () => account.createEmailVerification(
                  url: captureAny(named: 'url'),
                ),
              ).captured.single
              as String;
      expect(Uri.parse(url).queryParameters, {
        'lang': 'ru',
        'authAction': 'verifyEmail',
      });
      expect(expiresAt, DateTime.utc(2026, 1, 2, 3, 19, 5));
    });

    for (final (type, code, matcher) in [
      (
        'user_email_already_verified',
        409,
        isA<RequestEmailVerificationAlreadyVerified>(),
      ),
      (
        'general_unauthorized_scope',
        401,
        isA<RequestEmailVerificationNotSignedIn>(),
      ),
      (
        'general_argument_invalid',
        400,
        isA<RequestEmailVerificationRejected>(),
      ),
    ]) {
      test('asking classifies $type', () async {
        // Arrange
        when(
          () => account.createEmailVerificationOTP(phrase: false),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(await auth.sendEmailVerificationCode().run());

        // Assert
        expect(failure, matcher);
      });
    }

    test('a wrong code is an invalid token', () async {
      // Arrange
      when(
        () =>
            account.updateEmailVerificationOTP(userId: 'u1', secret: '000000'),
      ).thenThrow(AppwriteException('no', 401, 'user_invalid_token'));

      // Act
      final failure = _left(
        await auth
            .confirmEmailVerificationCode(
              EmailVerificationChallenge(
                userId: const _UserId('u1'),
                expiresAt: DateTime.utc(2026),
                phrase: const Option.none(),
              ),
              code: '000000',
            )
            .run(),
      );

      // Assert
      expect(failure, isA<ConfirmEmailVerificationInvalidToken>());
    });
  });

  group('password recovery', () {
    models.Token token() => models.Token(
      $id: 't1',
      $createdAt: '',
      userId: 'u1',
      secret: '',
      expire: '2026-01-02T03:19:05.000+00:00',
      phrase: '',
    );
    final challenge = RecoveryChallenge<_UserId>(
      tokenId: 'u1',
      expiresAt: DateTime.utc(2026),
      phrase: const Option.none(),
    );

    test('a code is sent to the email and confirmed with the new '
        'password', () async {
      // Arrange
      when(
        () =>
            account.createRecoveryOTP(email: 'ann@example.com', phrase: false),
      ).thenAnswer((_) async => token());
      when(
        () => account.updateRecoveryOTP(
          tokenId: 't1',
          secret: '123456',
          password: 'new-password',
        ),
      ).thenAnswer((_) async => token());

      // Act
      final sent = _right(
        await auth.sendRecoveryCode(email: 'ann@example.com').run(),
      );
      final result = await auth
          .confirmRecoveryCode(
            sent,
            code: '123456',
            newPassword: 'new-password',
          )
          .run();

      // Assert
      expect(sent.tokenId, 't1');
      expect(result, const Right<ConfirmRecoveryException, Unit>(unit));
      expect(auth.state.value, isA<AuthUnknown<_User>>());
    });

    test('a link is sent to the address marked as a recovery and confirmed '
        'with the callback', () async {
      // Arrange
      when(
        () => account.createRecovery(
          email: 'ann@example.com',
          url: 'myapp://back?authAction=recoverPassword',
        ),
      ).thenAnswer((_) async => token());
      when(
        () => account.updateRecovery(
          userId: 'u1',
          secret: 's',
          password: 'new-password',
        ),
      ).thenAnswer((_) async => token());
      final callback =
          AuthCallback.parse(
                Uri.parse(
                  'myapp://back?authAction=recoverPassword&userId=u1'
                  '&secret=s',
                ),
              ).toNullable()!
              as RecoveryCallback;

      // Act
      final sent = await auth
          .sendRecoveryLink(
            email: 'ann@example.com',
            returnTo: Uri.parse('myapp://back'),
          )
          .run();
      final result = await auth
          .confirmRecovery(callback, newPassword: 'new-password')
          .run();

      // Assert
      expect(sent.isRight(), isTrue);
      expect(result.isRight(), isTrue);
    });

    test('a new password of a wrong length is refused without a '
        'request', () async {
      // Act
      final failure = _left(
        await auth
            .confirmRecoveryCode(
              challenge,
              code: '123456',
              newPassword: 'short',
            )
            .run(),
      );

      // Assert
      expect(failure, isA<ConfirmRecoveryInvalidPassword>());
      verifyZeroInteractions(account);
    });

    for (final type in ['user_invalid_token', 'user_not_found']) {
      test('$type is an invalid token', () async {
        // Arrange
        when(
          () => account.updateRecoveryOTP(
            tokenId: any(named: 'tokenId'),
            secret: any(named: 'secret'),
            password: any(named: 'password'),
          ),
        ).thenThrow(AppwriteException('no', 401, type));

        // Act
        final failure = _left(
          await auth
              .confirmRecoveryCode(
                challenge,
                code: '000000',
                newPassword: 'new-password',
              )
              .run(),
        );

        // Assert
        expect(failure, isA<ConfirmRecoveryInvalidToken>());
      });
    }

    test('an address the project does not know is rejected', () async {
      // Arrange
      when(
        () => account.createRecovery(
          email: any(named: 'email'),
          url: any(named: 'url'),
        ),
      ).thenThrow(AppwriteException('no', 400, 'general_argument_invalid'));

      // Act
      final failure = _left(
        await auth
            .sendRecoveryLink(
              email: 'ann@example.com',
              returnTo: Uri.parse('https://elsewhere.example'),
            )
            .run(),
      );

      // Assert
      expect(failure, isA<RequestRecoveryRejected>());
    });
  });

  group('signing in without a password', () {
    models.Token token({String userId = 'u1', String phrase = ''}) =>
        models.Token(
          $id: 't1',
          $createdAt: '',
          userId: userId,
          secret: '',
          expire: '2026-01-02T03:19:05.000+00:00',
          phrase: phrase,
        );

    test('a code is sent and the challenge carries the id the server '
        'chose', () async {
      // Arrange
      when(
        () => account.createEmailToken(
          userId: 'wanted',
          email: 'ann@example.com',
          phrase: true,
        ),
      ).thenAnswer((_) async => token(phrase: 'Honest quiver'));

      // Act
      final challenge = _right(
        await auth
            .sendSignInCode(
              email: 'ann@example.com',
              withPhrase: true,
              userId: const Option.of(_UserId('wanted')),
            )
            .run(),
      );

      // Assert
      expect(challenge.tokenId, 't1');
      expect(challenge.phrase, const Option.of('Honest quiver'));
    });

    test('the code signs in for its challenge and announces the '
        'account', () async {
      // Arrange
      when(
        () => account.createSession(tokenId: 'u1', secret: '123456'),
      ).thenAnswer((_) async => _session(provider: 'token'));
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final user = _right(
        await auth
            .signInWithEmailCode(
              EmailSignInChallenge(
                tokenId: 'u1',
                expiresAt: DateTime.utc(2026),
                phrase: const Option.none(),
              ),
              code: '123456',
            )
            .run(),
      );

      // Assert
      expect(user.id, const _UserId('u1'));
      expect(auth.state.value, isA<SignedIn<_User>>());
    });

    test('a wrong code is an invalid token and leaves the state '
        'alone', () async {
      // Arrange
      when(
        () => account.createSession(
          tokenId: any(named: 'tokenId'),
          secret: any(named: 'secret'),
        ),
      ).thenThrow(AppwriteException('no', 401, 'user_invalid_token'));

      // Act
      final failure = _left(
        await auth
            .signInWithEmailCode(
              EmailSignInChallenge(
                tokenId: 'u1',
                expiresAt: DateTime.utc(2026),
                phrase: const Option.none(),
              ),
              code: '000000',
            )
            .run(),
      );

      // Assert
      expect(failure, isA<SignInInvalidToken>());
      expect(auth.state.value, isA<AuthUnknown<_User>>());
    });

    test('a link is sent to the address marked as a magic link and signs '
        'in with its callback', () async {
      // Arrange
      when(
        () => account.createMagicURLToken(
          userId: any(named: 'userId'),
          email: 'ann@example.com',
          url: 'myapp://back?authAction=magicLink',
          phrase: false,
        ),
      ).thenAnswer((_) async => token());
      when(
        () => account.createSession(tokenId: 'u1', secret: 's'),
      ).thenAnswer((_) async => _session(provider: 'magic-url'));
      when(() => account.get()).thenAnswer((_) async => _user());
      final callback =
          AuthCallback.parse(
                Uri.parse(
                  'myapp://back?authAction=magicLink&userId=u1&secret=s',
                ),
              ).toNullable()!
              as MagicLinkCallback;

      // Act
      final sent = _right(
        await auth
            .sendMagicLink(
              email: 'ann@example.com',
              returnTo: Uri.parse('myapp://back'),
            )
            .run(),
      );
      final user = _right(await auth.signInWithMagicLink(callback).run());

      // Assert
      expect(sent.expiresAt, DateTime.utc(2026, 1, 2, 3, 19, 5));
      expect(sent.phrase, const Option<String>.none());
      expect(user.id, const _UserId('u1'));
    });

    test('a link of a server of 2.8 signs in with its token id', () async {
      // Arrange
      when(
        () => account.createSession(tokenId: 't1', secret: 's'),
      ).thenAnswer((_) async => _session(provider: 'magic-url'));
      when(() => account.get()).thenAnswer((_) async => _user());
      final callback =
          AuthCallback.parse(
                Uri.parse(
                  'myapp://back?authAction=magicLink&userId=u1&tokenId=t1'
                  '&secret=s',
                ),
              ).toNullable()!
              as MagicLinkCallback;

      // Act
      final user = _right(await auth.signInWithMagicLink(callback).run());

      // Assert
      expect(callback.tokenId, 't1');
      expect(callback.userId, 'u1');
      expect(user.id, const _UserId('u1'));
    });

    test('asking for a code classifies what the server answers', () async {
      for (final (type, code, matcher) in [
        ('general_smtp_disabled', 503, isA<RequestSignInMailUnavailable>()),
        (
          'user_auth_method_unsupported',
          501,
          isA<RequestSignInMethodDisabled>(),
        ),
        ('user_count_exceeded', 400, isA<RequestSignInUserLimitReached>()),
        ('general_rate_limit_exceeded', 429, isA<RequestSignInRateLimited>()),
        ('general_argument_invalid', 400, isA<RequestSignInRejected>()),
      ]) {
        // Arrange
        when(
          () => account.createEmailToken(
            userId: any(named: 'userId'),
            email: any(named: 'email'),
            phrase: any(named: 'phrase'),
          ),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(await auth.sendSignInCode(email: 'a@b.c').run());

        // Assert
        expect(failure, matcher, reason: type);
      }
    });

    test('signing in anonymously announces an account without an '
        'email', () async {
      // Arrange
      when(
        () => account.createAnonymousSession(),
      ).thenAnswer((_) async => _session(provider: 'anonymous'));
      when(
        () => account.get(),
      ).thenAnswer((_) async => _user(name: '', email: ''));

      // Act
      final user = _right(await auth.signInAnonymously().run());

      // Assert
      expect(user.email, const Option<String>.none());
      expect(user.name, const Option<String>.none());
      expect(auth.state.value, isA<SignedIn<_User>>());
    });
  });

  group('a sign-in that would create an account over the user limit', () {
    final full = AppwriteException('full', 400, 'user_count_exceeded');

    for (final (name, arrange, signIn)
        in <
          (
            String,
            void Function(),
            TaskEither<SignInException, _User> Function(),
          )
        >[
          (
            'anonymously',
            () => when(() => account.createAnonymousSession()).thenThrow(full),
            () => auth.signInAnonymously(),
          ),
          (
            'through the browser',
            () => when(
              () => account.createOAuth2Session(provider: OAuthProvider.google),
            ).thenThrow(full),
            () => auth.signInWithOAuth(provider: OAuthProvider.google),
          ),
          (
            'with a Google token',
            () => when(
              () => account.createIdTokenSession(
                provider: IdTokenProvider.google,
                idToken: 'x',
              ),
            ).thenThrow(full),
            () => auth.signInWithGoogle(idToken: 'x'),
          ),
          (
            'with an Apple token',
            () => when(
              () => account.createIdTokenSession(
                provider: IdTokenProvider.apple,
                idToken: 'x',
                nonce: 'n',
              ),
            ).thenThrow(full),
            () => auth.signInWithApple(idToken: 'x', nonce: 'n'),
          ),
        ]) {
      test('$name is UserLimitReached', () async {
        arrange();

        final failure = _left(await signIn().run());

        expect(failure, isA<SignInUserLimitReached>());
        expect(auth.state.value, isA<AuthUnknown<_User>>());
      });
    }
  });

  group('signInWithOAuth', () {
    test('opens the provider, reads the account and announces it', () async {
      // Arrange
      when(
        () => account.createOAuth2Session(
          provider: OAuthProvider.yandex,
          scopes: ['login:email'],
        ),
      ).thenAnswer((_) async => null);
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final user = _right(
        await auth
            .signInWithOAuth(
              provider: OAuthProvider.yandex,
              scopes: ['login:email'],
            )
            .run(),
      );

      // Assert
      expect(user.id, const _UserId('u1'));
      expect(auth.state.value, isA<SignedIn<_User>>());
    });

    test('asks for no scopes when none are given', () async {
      // Arrange
      when(
        () => account.createOAuth2Session(provider: OAuthProvider.google),
      ).thenAnswer((_) async => null);
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final result = await auth
          .signInWithOAuth(provider: OAuthProvider.google)
          .run();

      // Assert
      expect(result.isRight(), isTrue);
    });

    for (final (thrown, matcher) in <(Object, Matcher)>[
      (
        PlatformException(code: 'CANCELED', message: 'User canceled login'),
        isA<SignInCancelled>(),
      ),
      (
        AppwriteException('denied', 401, 'user_oauth2_unauthorized'),
        isA<SignInProviderFailed>().having(
          (e) => e.message,
          'message',
          const Option.of('denied'),
        ),
      ),
      (
        AppwriteException('late', 401, 'user_oauth2_state_invalid'),
        isA<SignInProviderFailed>(),
      ),
      (
        AppwriteException('boom', 424, 'user_oauth2_provider_error'),
        isA<SignInProviderFailed>(),
      ),
      (
        AppwriteException('boom', 424, 'user_oauth2_provider_failure'),
        isA<SignInProviderFailed>(),
      ),
      (
        AppwriteException('taken', 409, 'user_already_exists'),
        isA<SignInAccountExists>(),
      ),
      (AppwriteException('blocked', 401, 'user_blocked'), isA<SignInBlocked>()),
      (
        AppwriteException('Invalid OAuth2 Response.', 500),
        isA<SignInUnexpected>(),
      ),
    ]) {
      test('reports $thrown and leaves the state alone', () async {
        // Arrange
        when(
          () => account.createOAuth2Session(provider: OAuthProvider.google),
        ).thenThrow(thrown);

        // Act
        final failure = _left(
          await auth.signInWithOAuth(provider: OAuthProvider.google).run(),
        );

        // Assert
        expect(failure, matcher);
        expect(auth.state.value, isA<AuthUnknown<_User>>());
      });
    }
  });

  group('createOAuthToken', () {
    late List<({String url, String callbackUrlScheme})> opened;
    late String Function(String url) browser;
    late AccountAuth<_UserId, _Prefs, _Label> tokens;

    setUp(() {
      final client = _MockClient();
      when(() => client.config).thenReturn({'project': 'p1'});
      when(() => client.endPoint).thenReturn('https://aw.example.com/v1');
      when(() => account.client).thenReturn(client);
      opened = [];
      browser = (_) =>
          'appwrite-callback-p1://oauth?userId=u1&tokenId=t1&secret=s1';
      tokens = AccountAuth(
        account: account,
        toId: _UserId.new,
        toPrefs: (prefs) => (theme: prefs['theme'] as String),
        fromPrefs: (prefs) => {'theme': prefs.theme},
        toLabel: (_) => const Option.none(),
        browser: ({required url, required callbackUrlScheme}) async {
          opened.add((url: url, callbackUrlScheme: callbackUrlScheme));
          return browser(url);
        },
        oauthReturn: (project) async => (
          address: 'appwrite-callback-$project://oauth',
          callbackUrlScheme: 'appwrite-callback-$project',
        ),
      );
    });

    tearDown(() => tokens.close());

    test(
      'opens the token page and gives the secret, signing nobody in',
      () async {
        // Act
        final token = _right(
          await tokens
              .createOAuthToken(
                provider: OAuthProvider.github,
                scopes: ['user:email', 'read:org'],
              )
              .run(),
        );

        // Assert
        expect(token.userId, const _UserId('u1'));
        expect(token.tokenId, 't1');
        expect(token.secret, 's1');
        final url = Uri.parse(opened.single.url);
        expect(url.host, 'aw.example.com');
        expect(url.path, '/v1/account/tokens/oauth2/github');
        expect(url.queryParametersAll, {
          'project': ['p1'],
          'success': ['appwrite-callback-p1://oauth'],
          'failure': ['appwrite-callback-p1://oauth'],
          'scopes[]': ['user:email', 'read:org'],
        });
        expect(opened.single.callbackUrlScheme, 'appwrite-callback-p1');
        expect(tokens.state.value, isA<AuthUnknown<_User>>());
        verifyNever(() => account.get());
      },
    );

    test('takes the account id for the token id of a server older than '
        '2.8', () async {
      // Arrange
      browser = (_) => 'appwrite-callback-p1://oauth?userId=u1&secret=s1';

      // Act
      final token = _right(
        await tokens.createOAuthToken(provider: OAuthProvider.github).run(),
      );

      // Assert
      expect(token.tokenId, 'u1');
    });

    for (final (name, back, matcher) in [
      (
        'an error the server sent back',
        'appwrite-callback-p1://oauth?error=${Uri.encodeComponent(jsonEncode({'message': 'Blocked', 'type': 'user_blocked', 'code': 401}))}',
        isA<SignInBlocked>(),
      ),
      (
        'a failure of the provider',
        'appwrite-callback-p1://oauth?error=${Uri.encodeComponent(jsonEncode({'message': 'Denied', 'type': 'user_oauth2_provider_error', 'code': '412'}))}',
        isA<SignInProviderFailed>().having(
          (f) => f.message,
          'message',
          const Some('Denied'),
        ),
      ),
      (
        'an error that is not JSON',
        'appwrite-callback-p1://oauth?error=broken',
        isA<SignInUnexpected>(),
      ),
      (
        'an address without a token',
        'appwrite-callback-p1://oauth',
        isA<SignInUnexpected>(),
      ),
    ]) {
      test('reads $name', () async {
        // Arrange
        browser = (_) => back;

        // Act
        final failure = _left(
          await tokens.createOAuthToken(provider: OAuthProvider.github).run(),
        );

        // Assert
        expect(failure, matcher);
      });
    }

    test('a closed browser is cancelled', () async {
      // Arrange
      browser = (_) => throw PlatformException(code: 'CANCELED');

      // Act
      final failure = _left(
        await tokens.createOAuthToken(provider: OAuthProvider.github).run(),
      );

      // Assert
      expect(failure, isA<SignInCancelled>());
    });
  });

  group('passkeys', () {
    const options = {
      'challenge': 'c',
      'rp': {'id': 'example.com'},
    };
    models.Passkey passkey({String id = 'pk1', String accessedAt = ''}) =>
        models.Passkey(
          $id: id,
          $createdAt: '2026-01-02T03:04:05.000+00:00',
          $updatedAt: '2026-01-02T03:04:05.000+00:00',
          name: 'Phone',
          accessedAt: accessedAt,
        );
    final challenge = models.PasskeyChallenge(
      $id: 'ch1',
      $createdAt: '2026-01-02T03:04:05.000+00:00',
      passkeyId: 'pk1',
      expire: '2026-01-02T03:09:05.000+00:00',
      publicKey: options,
    );
    const credential = {'id': 'cred', 'type': 'public-key'};

    test('are listed', () async {
      // Arrange
      when(() => account.listPasskeys()).thenAnswer(
        (_) async => models.PasskeyList(
          total: 2,
          passkeys: [
            passkey(),
            passkey(id: 'pk2', accessedAt: '2026-02-01T00:00:00.000+00:00'),
          ],
        ),
      );

      // Act
      final passkeys = _right(await auth.getPasskeys().run());

      // Assert
      expect(passkeys.map((p) => p.id), [
        const PasskeyId('pk1'),
        const PasskeyId('pk2'),
      ]);
      expect(passkeys.first.lastUsedAt, const None());
      expect(passkeys.last.lastUsedAt.isSome(), isTrue);
    });

    test('one is added through the ceremony of the device', () async {
      // Arrange
      when(
        () => account.createPasskey(name: 'Phone'),
      ).thenAnswer((_) async => challenge);
      when(
        () => account.updatePasskeyVerification(
          passkeyId: 'pk1',
          credential: credential,
        ),
      ).thenAnswer((_) async => passkey());
      final seen = <Map<String, dynamic>>[];

      // Act
      final added = _right(
        await auth
            .addPasskey(
              ceremony: (publicKey) async {
                seen.add(publicKey);
                return const Some(credential);
              },
              name: const Some('Phone'),
            )
            .run(),
      );

      // Assert
      expect(seen.single, options);
      expect(added.id, const PasskeyId('pk1'));
    });

    test('a cancelled ceremony adds nothing', () async {
      // Arrange
      when(
        () => account.createPasskey(),
      ).thenAnswer((_) async => challenge);

      // Act
      final failure = _left(
        await auth.addPasskey(ceremony: (_) async => const None()).run(),
      );

      // Assert
      expect(failure, isA<PasskeyCancelled>());
      verifyNever(
        () => account.updatePasskeyVerification(
          passkeyId: any(named: 'passkeyId'),
          credential: any(named: 'credential'),
        ),
      );
    });

    for (final (type, code, matcher) in [
      ('user_auth_method_unsupported', 501, isA<PasskeyDisabled>()),
      (
        'user_reauthentication_required',
        401,
        isA<PasskeyReauthenticationRequired>(),
      ),
      ('user_passkey_limit_exceeded', 400, isA<PasskeyLimitReached>()),
      ('user_passkey_already_exists', 409, isA<PasskeyAlreadyExists>()),
      ('user_unauthorized', 401, isA<PasskeyNotSignedIn>()),
    ]) {
      test('$type on adding is told apart', () async {
        // Arrange
        when(
          () => account.createPasskey(),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(
          await auth.addPasskey(ceremony: (_) async => const None()).run(),
        );

        // Assert
        expect(failure, matcher);
      });
    }

    test('a credential the server cannot verify is invalid', () async {
      // Arrange
      when(() => account.createPasskey()).thenAnswer((_) async => challenge);
      when(
        () => account.updatePasskeyVerification(
          passkeyId: 'pk1',
          credential: credential,
        ),
      ).thenThrow(AppwriteException('bad', 401, 'user_passkey_invalid'));

      // Act
      final failure = _left(
        await auth
            .addPasskey(ceremony: (_) async => const Some(credential))
            .run(),
      );

      // Assert
      expect(failure, isA<PasskeyInvalid>());
      expect(auth.state.value, isA<AuthUnknown<_User>>());
    });

    test('one is renamed and removed; a missing one is not found', () async {
      // Arrange
      when(
        () => account.updatePasskey(passkeyId: 'pk1', name: 'Laptop'),
      ).thenAnswer((_) async => passkey());
      when(
        () => account.deletePasskey(passkeyId: 'pk1'),
      ).thenAnswer((_) async => null);
      when(
        () => account.deletePasskey(passkeyId: 'nope'),
      ).thenThrow(AppwriteException('no', 404, 'user_passkey_not_found'));

      // Act
      final renamed = await auth
          .renamePasskey(passkeyId: const PasskeyId('pk1'), name: 'Laptop')
          .run();
      final removed = await auth
          .removePasskey(passkeyId: const PasskeyId('pk1'))
          .run();
      final missing = await auth
          .removePasskey(passkeyId: const PasskeyId('nope'))
          .run();

      // Assert
      expect(_right(renamed).id, const PasskeyId('pk1'));
      expect(_right(removed), unit);
      expect(_left(missing), isA<PasskeyNotFound>());
    });

    test(
      'signing in trades the token for a session and announces it',
      () async {
        // Arrange
        when(
          () => account.createPasskeyToken(),
        ).thenAnswer((_) async => challenge);
        when(
          () => account.updatePasskeyToken(
            challengeId: 'ch1',
            credential: credential,
          ),
        ).thenAnswer(
          (_) async => models.TokenSecret(
            $id: 't1',
            $createdAt: '2026-01-02T03:04:05.000+00:00',
            userId: 'u1',
            secret: 's1',
            expire: '2026-01-02T03:05:05.000+00:00',
            phrase: '',
          ),
        );
        when(
          () => account.createSession(tokenId: 't1', secret: 's1'),
        ).thenAnswer((_) async => _session(provider: 'passkey'));
        when(() => account.get()).thenAnswer((_) async => _user());

        // Act
        final user = _right(
          await auth
              .signInWithPasskey(ceremony: (_) async => const Some(credential))
              .run(),
        );

        // Assert
        expect(auth.state.value, isA<SignedIn<_User>>());
        expect(user.id, const _UserId('u1'));
      },
    );

    for (final (name, arrange, matcher) in [
      (
        'a cancelled ceremony',
        () => when(
          () => account.createPasskeyToken(),
        ).thenAnswer((_) async => challenge),
        isA<SignInCancelled>(),
      ),
      (
        'passkeys turned off',
        () => when(() => account.createPasskeyToken()).thenThrow(
          AppwriteException('off', 501, 'user_auth_method_unsupported'),
        ),
        isA<SignInMethodDisabled>(),
      ),
    ]) {
      test('signing in with $name fails as such', () async {
        // Arrange
        arrange();

        // Act
        final failure = _left(
          await auth
              .signInWithPasskey(ceremony: (_) async => const None())
              .run(),
        );

        // Assert
        expect(failure, matcher);
        verifyNever(
          () => account.createSession(
            tokenId: any(named: 'tokenId'),
            secret: any(named: 'secret'),
          ),
        );
      });
    }
  });

  group('signing in with a token of a provider', () {
    test('a Google token is sent with its nonce', () async {
      // Arrange
      when(
        () => account.createIdTokenSession(
          provider: IdTokenProvider.google,
          idToken: 'g-token',
          nonce: 'n1',
        ),
      ).thenAnswer((_) async => _session(provider: 'google'));
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final user = _right(
        await auth
            .signInWithGoogle(
              idToken: 'g-token',
              nonce: const Option.of('n1'),
            )
            .run(),
      );

      // Assert
      expect(user.id, const _UserId('u1'));
      expect(auth.state.value, isA<SignedIn<_User>>());
    });

    test('an Apple token is sent with its nonce and the name', () async {
      // Arrange
      when(
        () => account.createIdTokenSession(
          provider: IdTokenProvider.apple,
          idToken: 'a-token',
          nonce: 'n2',
          name: 'Ann',
        ),
      ).thenAnswer((_) async => _session(provider: 'apple'));
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final result = await auth
          .signInWithApple(
            idToken: 'a-token',
            nonce: 'n2',
            name: const Option.of('Ann'),
          )
          .run();

      // Assert
      expect(result.isRight(), isTrue);
    });

    test('a provider with native sign-in turned off is told apart', () async {
      // Arrange
      when(
        () => account.createIdTokenSession(
          provider: IdTokenProvider.google,
          idToken: any(named: 'idToken'),
        ),
      ).thenThrow(AppwriteException('off', 412, 'project_provider_disabled'));

      // Act
      final failure = _left(
        await auth.signInWithGoogle(idToken: 'x').run(),
      );

      // Assert
      expect(failure, isA<SignInProviderDisabled>());
      expect(auth.state.value, isA<AuthUnknown<_User>>());
    });

    test('a token of the application server is traded for a '
        'session', () async {
      // Arrange
      when(
        () => account.createSession(tokenId: 'u1', secret: 'issued'),
      ).thenAnswer((_) async => _session(provider: 'token'));
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final user = _right(
        await auth
            .signInWithCustomToken(
              tokenId: 'u1',
              secret: 'issued',
            )
            .run(),
      );

      // Assert
      expect(user.id, const _UserId('u1'));
    });
  });

  group('errors the documentation of the server lists', () {
    AppwriteException error(String type, int code) =>
        AppwriteException('no', code, type);

    test('an unsafe password is told apart by its problem', () {
      for (final (type, problem) in [
        ('password_recently_used', PasswordProblem.recentlyUsed),
        ('password_personal_data', PasswordProblem.containsPersonalData),
        ('password_pwned', PasswordProblem.breached),
      ]) {
        final thrown = error(type, 400);
        expect(
          SignUpException.fromError(thrown, StackTrace.empty),
          isA<SignUpWeakPassword>().having(
            (e) => e.problem,
            'problem',
            problem,
          ),
        );
        expect(
          UpdateAuthUserException.fromError(thrown, StackTrace.empty),
          isA<UpdateAuthUserWeakPassword>().having(
            (e) => e.problem,
            'problem',
            problem,
          ),
        );
        expect(
          ConfirmRecoveryException.fromError(thrown, StackTrace.empty),
          isA<ConfirmRecoveryWeakPassword>().having(
            (e) => e.problem,
            'problem',
            problem,
          ),
        );
      }
    });

    test('signing in and up name what the project forbids', () {
      const trace = StackTrace.empty;
      expect(
        SignInException.fromError(
          error('user_password_reset_required', 412),
          trace,
        ),
        isA<SignInPasswordResetRequired>(),
      );
      expect(
        SignInException.fromError(
          error('user_auth_method_unsupported', 501),
          trace,
        ),
        isA<SignInMethodDisabled>(),
      );
      expect(
        SignUpException.fromError(
          error('user_auth_method_unsupported', 501),
          trace,
        ),
        isA<SignUpMethodDisabled>(),
      );
      expect(
        SignUpException.fromError(error('user_count_exceeded', 400), trace),
        isA<SignUpUserLimitReached>(),
      );
    });

    test('a server without mail says so', () {
      const trace = StackTrace.empty;
      final thrown = error('general_smtp_disabled', 503);
      expect(
        RequestEmailVerificationException.fromError(thrown, trace),
        isA<RequestEmailVerificationMailUnavailable>(),
      );
      expect(
        RequestRecoveryException.fromError(thrown, trace),
        isA<RequestRecoveryMailUnavailable>(),
      );
    });

    test('a blocked account is blocked everywhere, not signed out', () {
      const trace = StackTrace.empty;
      final thrown = error('user_blocked', 401);
      expect(
        GetAuthUserException.fromError(thrown, trace),
        isA<GetAuthUserBlocked>(),
      );
      expect(SignInException.fromError(thrown, trace), isA<SignInBlocked>());
      expect(SignOutException.fromError(thrown, trace), isA<SignOutBlocked>());
      expect(
        GetSessionsException.fromError(thrown, trace),
        isA<GetSessionsBlocked>(),
      );
      expect(
        UpdateAuthUserException.fromError(thrown, trace),
        isA<UpdateAuthUserBlocked>(),
      );
      expect(
        RequestEmailVerificationException.fromError(thrown, trace),
        isA<RequestEmailVerificationBlocked>(),
      );
    });
  });

  group('updates', () {
    test('of the name and the email announce the changed account', () async {
      // Arrange
      when(
        () => account.updateName(name: 'Bea'),
      ).thenAnswer((_) async => _user(name: 'Bea'));
      when(
        () => account.updateEmail(email: 'bea@example.com', password: 'pw'),
      ).thenAnswer((_) async => _user(email: 'bea@example.com'));

      // Act
      final renamed = _right(await auth.updateName(name: 'Bea').run());
      final afterName = auth.state.value;
      final moved = _right(
        await auth.updateEmail(email: 'bea@example.com', password: 'pw').run(),
      );

      // Assert
      expect(renamed.name, const Option.of('Bea'));
      expect(
        afterName,
        isA<SignedIn<_User>>().having((s) => s.user, 'user', same(renamed)),
      );
      expect(moved.email, const Option.of('bea@example.com'));
    });

    group('of the preferences', () {
      late Map<String, dynamic> stored;
      late List<Map<String, dynamic>> sent;
      late AccountAuth<_UserId, Map<String, Object?>, _Label> auth;

      setUp(() {
        stored = {'theme': 'dark'};
        sent = [];
        // Knows the theme, light until it is set, and the locale, which may
        // have no value.
        auth = AccountAuth(
          account: account,
          toId: _UserId.new,
          toPrefs: (prefs) => {
            'theme': prefs['theme'] ?? 'light',
            'locale': prefs['locale'],
          },
          fromPrefs: (prefs) => prefs,
          toLabel: (_) => const Option<_Label>.none(),
        );
        when(() => account.get()).thenAnswer((_) async => _user(prefs: stored));
        when(
          () => account.updatePrefs(prefs: any(named: 'prefs')),
        ).thenAnswer((call) async {
          stored = (call.namedArguments[#prefs] as Map).cast();
          sent.add(stored);
          return _user(prefs: stored);
        });
      });

      tearDown(() => auth.close());

      test('keep the ones this build does not know', () async {
        stored = {'theme': 'dark', 'fontSize': 18, 'layout': null};

        final user = _right(
          await auth.updatePrefs((p) => {...p, 'theme': 'light'}).run(),
        );

        expect(sent, [
          {'theme': 'light', 'fontSize': 18, 'layout': null},
        ]);
        expect(user.prefs['theme'], 'light');
        expect(
          auth.state.value,
          isA<SignedIn<Object?>>().having((s) => s.user, 'user', same(user)),
        );
      });

      test('start from what the server has now, not from what was read '
          'before', () async {
        await auth.restore().run();
        stored = {'theme': 'sepia'};

        await auth.updatePrefs((p) => {...p, 'locale': 'ru'}).run();

        expect(sent, [
          {'theme': 'sepia', 'locale': 'ru'},
        ]);
      });

      test('do not write the default of one that is not set', () async {
        stored = {};

        await auth.updatePrefs((p) => {...p, 'locale': 'ru'}).run();

        expect(sent, [
          {'locale': 'ru'},
        ]);
      });

      test('take out one that has no value any more', () async {
        stored = {'theme': 'dark', 'locale': 'ru', 'fontSize': 18};

        await auth.updatePrefs((p) => {...p, 'locale': null}).run();
        stored = {'theme': 'dark', 'locale': 'ru'};
        await auth.updatePrefs((p) => {...p}..remove('locale')).run();

        expect(sent, [
          {'theme': 'dark', 'fontSize': 18},
          {'theme': 'dark'},
        ]);
      });

      test('leave the last one without a value: the server refuses an empty '
          'object', () async {
        stored = {'locale': 'ru'};

        await auth.updatePrefs((p) => {...p, 'locale': null}).run();

        expect(sent, [
          {'locale': null},
        ]);
      });

      test('write nothing when nothing changes, and announce what was '
          'read', () async {
        final user = _right(await auth.updatePrefs((p) => {...p}).run());

        expect(sent, isEmpty);
        expect(
          auth.state.value,
          isA<SignedIn<Object?>>().having((s) => s.user, 'user', same(user)),
        );
      });

      test('made at once are all kept', () async {
        await Future.wait([
          auth.updatePrefs((p) => {...p, 'theme': 'light'}).run(),
          auth.updatePrefs((p) => {...p, 'locale': 'ru'}).run(),
        ]);

        expect(stored, {'theme': 'light', 'locale': 'ru'});
      });

      test('go on after one that failed', () async {
        final thrown = auth.updatePrefs((_) => throw StateError('no')).run();
        final next = auth.updatePrefs((p) => {...p, 'locale': 'ru'}).run();

        await expectLater(thrown, throwsStateError);
        _right(await next);
        expect(stored, {'theme': 'dark', 'locale': 'ru'});
      });

      test('write nothing when they cannot be read first', () async {
        when(
          () => account.get(),
        ).thenThrow(AppwriteException('no', 401, 'general_unauthorized_scope'));

        expect(
          _left(await auth.updatePrefs((p) => p).run()),
          isA<UpdateAuthUserNotSignedIn>(),
        );
        expect(sent, isEmpty);
      });
    });

    test('of the password check its length first and report a wrong '
        'current password', () async {
      // Arrange
      when(
        () => account.updatePassword(
          password: 'new-password',
          oldPassword: 'wrong',
        ),
      ).thenThrow(AppwriteException('no', 401, 'user_invalid_credentials'));

      // Act
      final short = _left(
        await auth
            .updatePassword(newPassword: 'short', currentPassword: 'x')
            .run(),
      );
      final wrong = _left(
        await auth
            .updatePassword(
              newPassword: 'new-password',
              currentPassword: 'wrong',
            )
            .run(),
      );

      // Assert
      expect(short, isA<UpdateAuthUserInvalidPassword>());
      expect(wrong, isA<UpdateAuthUserWrongPassword>());
    });

    test('by a guest are reported as not signed in', () async {
      // Arrange
      when(
        () => account.updateName(name: 'Bea'),
      ).thenThrow(AppwriteException('no', 401, 'general_unauthorized_scope'));

      // Act
      final failure = _left(await auth.updateName(name: 'Bea').run());

      // Assert
      expect(failure, isA<UpdateAuthUserNotSignedIn>());
    });
  });

  group('sign-in by a code sent by SMS', () {
    models.Token token() => models.Token(
      $id: 't1',
      $createdAt: '2026-01-02T03:04:05.000+00:00',
      userId: 'u1',
      secret: '',
      expire: '2026-01-02T03:19:05.000+00:00',
      phrase: '',
    );

    test('the code is sent to the phone, for a new id by default', () async {
      // Arrange
      when(
        () => account.createPhoneToken(
          userId: any(named: 'userId'),
          phone: '+16665552791',
        ),
      ).thenAnswer((_) async => token());

      // Act
      final challenge = _right(
        await auth.sendPhoneSignInCode(phone: '+16665552791').run(),
      );

      // Assert
      expect(challenge.tokenId, 't1');
      expect(challenge.expiresAt, DateTime.utc(2026, 1, 2, 3, 19, 5));
      final sentId =
          verify(
                () => account.createPhoneToken(
                  userId: captureAny(named: 'userId'),
                  phone: '+16665552791',
                ),
              ).captured.single
              as String;
      expect(sentId, isNotEmpty);
    });

    test('the code is sent for the id that is asked for', () async {
      // Arrange
      when(
        () => account.createPhoneToken(userId: 'wanted', phone: '+1666'),
      ).thenAnswer((_) async => token());

      // Act
      await auth
          .sendPhoneSignInCode(
            phone: '+1666',
            userId: const Option.of(_UserId('wanted')),
          )
          .run();

      // Assert
      verify(
        () => account.createPhoneToken(userId: 'wanted', phone: '+1666'),
      ).called(1);
    });

    test('the code signs in for its challenge and announces the '
        'account', () async {
      // Arrange
      when(
        () => account.createSession(tokenId: 'u1', secret: '233217'),
      ).thenAnswer((_) async => _session(provider: 'phone'));
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final user = _right(
        await auth
            .signInWithPhoneCode(
              PhoneSignInChallenge(
                tokenId: 'u1',
                expiresAt: DateTime.utc(2026),
              ),
              code: '233217',
            )
            .run(),
      );

      // Assert
      expect(user.id, const _UserId('u1'));
      expect(auth.state.value, isA<SignedIn<_User>>());
    });

    test('a wrong code is an invalid token and signs nobody in', () async {
      // Arrange
      when(
        () => account.createSession(
          tokenId: any(named: 'tokenId'),
          secret: any(named: 'secret'),
        ),
      ).thenThrow(AppwriteException('no', 401, 'user_invalid_token'));

      // Act
      final failure = _left(
        await auth
            .signInWithPhoneCode(
              PhoneSignInChallenge(
                tokenId: 'u1',
                expiresAt: DateTime.utc(2026),
              ),
              code: '000000',
            )
            .run(),
      );

      // Assert
      expect(failure, isA<SignInInvalidToken>());
    });

    test('a refusal to send is classified', () async {
      for (final (code, type, matcher) in <(int, String, Matcher)>[
        (503, 'general_phone_disabled', isA<RequestSignInSmsUnavailable>()),
        (
          501,
          'user_auth_method_unsupported',
          isA<RequestSignInMethodDisabled>(),
        ),
        (400, 'general_argument_invalid', isA<RequestSignInRejected>()),
        (429, 'general_rate_limit_exceeded', isA<RequestSignInRateLimited>()),
      ]) {
        // Arrange
        when(
          () => account.createPhoneToken(
            userId: any(named: 'userId'),
            phone: any(named: 'phone'),
          ),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(
          await auth.sendPhoneSignInCode(phone: 'x').run(),
        );

        // Assert
        expect(failure, matcher, reason: type);
      }
    });
  });

  group('the phone of the account', () {
    models.Token token() => models.Token(
      $id: 't1',
      $createdAt: '2026-01-02T03:04:05.000+00:00',
      userId: 'u1',
      secret: '',
      expire: '2026-01-02T03:19:05.000+00:00',
      phrase: '',
    );
    final challenge = PhoneVerificationChallenge<_UserId>(
      userId: const _UserId('u1'),
      expiresAt: DateTime.utc(2026),
    );

    test('is changed with the password and announced', () async {
      // Arrange
      when(
        () => account.updatePhone(phone: '+1666', password: 'secret-1'),
      ).thenAnswer((_) async => _user(name: 'With phone'));

      // Act
      final user = _right(
        await auth.updatePhone(phone: '+1666', password: 'secret-1').run(),
      );

      // Assert
      expect(user.name, const Option.of('With phone'));
      expect(auth.state.value, isA<SignedIn<_User>>());
    });

    test('is not changed with a wrong password or to a taken number', () async {
      for (final (code, type, matcher) in <(int, String, Matcher)>[
        (401, 'user_invalid_credentials', isA<UpdateAuthUserWrongPassword>()),
        (409, 'user_phone_already_exists', isA<UpdateAuthUserAlreadyExists>()),
        (400, 'general_argument_invalid', isA<UpdateAuthUserRejected>()),
      ]) {
        // Arrange
        when(
          () => account.updatePhone(
            phone: any(named: 'phone'),
            password: any(named: 'password'),
          ),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(
          await auth.updatePhone(phone: 'x', password: 'y').run(),
        );

        // Assert
        expect(failure, matcher, reason: type);
      }
    });

    test('gets a verification code', () async {
      // Arrange
      when(
        () => account.createPhoneVerification(),
      ).thenAnswer((_) async => token());

      // Act
      final sent = _right(await auth.sendPhoneVerificationCode().run());

      // Assert
      expect(sent.userId, const _UserId('u1'));
      expect(sent.expiresAt, DateTime.utc(2026, 1, 2, 3, 19, 5));
    });

    test('a refusal to send the code is classified', () async {
      for (final (code, type, matcher) in <(int, String, Matcher)>[
        (400, 'user_phone_not_found', isA<RequestPhoneVerificationNoPhone>()),
        (
          409,
          'user_phone_already_verified',
          isA<RequestPhoneVerificationAlreadyVerified>(),
        ),
        (
          503,
          'general_phone_disabled',
          isA<RequestPhoneVerificationSmsUnavailable>(),
        ),
        (
          401,
          'general_unauthorized_scope',
          isA<RequestPhoneVerificationNotSignedIn>(),
        ),
        (401, 'user_blocked', isA<RequestPhoneVerificationBlocked>()),
        (
          429,
          'general_rate_limit_exceeded',
          isA<RequestPhoneVerificationRateLimited>(),
        ),
      ]) {
        // Arrange
        when(
          () => account.createPhoneVerification(),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(await auth.sendPhoneVerificationCode().run());

        // Assert
        expect(failure, matcher, reason: type);
      }
    });

    test('is verified with the code, and the account is read again', () async {
      // Arrange
      when(
        () => account.updatePhoneVerification(userId: 'u1', secret: '233217'),
      ).thenAnswer((_) async => token());
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final result = await auth
          .confirmPhoneVerificationCode(challenge, code: '233217')
          .run();

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => account.get()).called(1);
    });

    test('is not verified with a wrong code', () async {
      // Arrange
      when(
        () => account.updatePhoneVerification(
          userId: any(named: 'userId'),
          secret: any(named: 'secret'),
        ),
      ).thenThrow(AppwriteException('no', 401, 'user_invalid_token'));

      // Act
      final failure = _left(
        await auth
            .confirmPhoneVerificationCode(challenge, code: '000000')
            .run(),
      );

      // Assert
      expect(failure, isA<ConfirmPhoneVerificationInvalidToken>());
    });
  });

  group('the second factor', () {
    setUpAll(() => registerFallbackValue(AuthenticationFactor.totp));

    models.MfaFactors factors({bool totp = true, bool recovery = true}) =>
        models.MfaFactors(
          totp: totp,
          phone: false,
          email: false,
          recoveryCode: recovery,
          custom: false,
        );
    final moreFactors = AppwriteException(
      'More factors are required',
      401,
      'user_more_factors_required',
    );
    final challenge = MfaChallenge(
      id: 'c1',
      factor: MfaFactor.totp,
      expiresAt: DateTime.utc(2026),
    );

    test(
      'a session that ends while one is awaited announces signed out',
      () async {
        // Arrange
        when(() => account.get()).thenThrow(moreFactors);
        when(() => account.listMFAFactors()).thenAnswer((_) async => factors());
        await auth.restore().run();
        final before = auth.state.value;
        when(
          () => account.createMFAChallenge(factor: AuthenticationFactor.totp),
        ).thenThrow(AppwriteException('no', 401, 'general_unauthorized_scope'));

        // Act
        await auth.startMfaChallenge(factor: MfaFactor.totp).run();

        // Assert
        expect(before, isA<MfaRequired<_User>>());
        expect(auth.state.value, isA<SignedOut<_User>>());
      },
    );

    test('a sign-in that needs one fails with the factors and announces '
        'MfaRequired', () async {
      // Arrange
      await auth.signOut().run();
      when(
        () => account.createEmailPasswordSession(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => _session());
      when(() => account.get()).thenThrow(moreFactors);
      when(() => account.listMFAFactors()).thenAnswer((_) async => factors());

      // Act
      final failure = _left(
        await auth
            .signInWithEmailPassword(email: 'a@b.c', password: 'secret-12')
            .run(),
      );

      // Assert
      expect(
        failure,
        isA<SignInMfaRequired>().having((it) => it.factors, 'factors', {
          MfaFactor.totp,
          MfaFactor.recoveryCode,
        }),
      );
      expect(
        auth.state.value,
        isA<MfaRequired<_User>>().having((it) => it.factors, 'factors', {
          MfaFactor.totp,
          MfaFactor.recoveryCode,
        }),
      );
    });

    test('restore of a session that waits for one says the same', () async {
      // Arrange
      when(() => account.get()).thenThrow(moreFactors);
      when(
        () => account.listMFAFactors(),
      ).thenAnswer((_) async => factors(recovery: false));

      // Act
      final failure = _left(await auth.restore().run());

      // Assert
      expect(
        failure,
        isA<GetAuthUserMfaRequired>().having((it) => it.factors, 'factors', {
          MfaFactor.totp,
        }),
      );
      expect(auth.state.value, isA<MfaRequired<_User>>());
    });

    test('is still announced when the factors cannot be read', () async {
      // Arrange
      when(() => account.get()).thenThrow(moreFactors);
      when(() => account.listMFAFactors()).thenThrow(Exception('offline'));

      // Act
      final failure = _left(await auth.restore().run());

      // Assert
      expect(
        failure,
        isA<GetAuthUserMfaRequired>().having(
          (it) => it.factors,
          'factors',
          isEmpty,
        ),
      );
      expect(auth.state.value, isA<MfaRequired<_User>>());
    });

    test('a challenge is started for the factor', () async {
      // Arrange
      when(
        () => account.createMFAChallenge(factor: AuthenticationFactor.totp),
      ).thenAnswer(
        (_) async => models.MfaChallenge(
          $id: 'c1',
          $createdAt: '',
          userId: 'u1',
          expire: '2026-01-02T03:19:05.000+00:00',
        ),
      );

      // Act
      final started = _right(
        await auth.startMfaChallenge(factor: MfaFactor.totp).run(),
      );

      // Assert
      expect(started.id, 'c1');
      expect(started.factor, MfaFactor.totp);
      expect(started.expiresAt, DateTime.utc(2026, 1, 2, 3, 19, 5));
    });

    test('a recovery code challenge uses the name the server gives '
        'it', () async {
      // Arrange
      when(
        () => account.createMFAChallenge(factor: any(named: 'factor')),
      ).thenThrow(AppwriteException('no', 429));

      // Act
      await auth.startMfaChallenge(factor: MfaFactor.recoveryCode).run();

      // Assert
      verify(
        () => account.createMFAChallenge(
          factor: AuthenticationFactor.recoverycode,
        ),
      ).called(1);
    });

    test('a refusal to start a challenge is classified', () async {
      for (final (code, type, matcher) in <(int, String, Matcher)>[
        (400, 'user_phone_not_found', isA<StartMfaChallengeNoPhone>()),
        (
          400,
          'user_email_not_verified',
          isA<StartMfaChallengeEmailNotVerified>(),
        ),
        (503, 'general_phone_disabled', isA<StartMfaChallengeSmsUnavailable>()),
        (503, 'general_smtp_disabled', isA<StartMfaChallengeMailUnavailable>()),
        (
          401,
          'general_unauthorized_scope',
          isA<StartMfaChallengeNotSignedIn>(),
        ),
        (
          429,
          'general_rate_limit_exceeded',
          isA<StartMfaChallengeRateLimited>(),
        ),
      ]) {
        // Arrange
        when(
          () => account.createMFAChallenge(factor: any(named: 'factor')),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(
          await auth.startMfaChallenge(factor: MfaFactor.phone).run(),
        );

        // Assert
        expect(failure, matcher, reason: type);
      }
    });

    test('the right code finishes the sign-in and announces the '
        'account', () async {
      // Arrange
      when(
        () => account.updateMFAChallenge(challengeId: 'c1', otp: '123456'),
      ).thenAnswer((_) async => _session());
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final user = _right(
        await auth.confirmMfaChallenge(challenge, code: '123456').run(),
      );

      // Assert
      expect(user.id, const _UserId('u1'));
      expect(auth.state.value, isA<SignedIn<_User>>());
    });

    test('a wrong code is an invalid code and changes nothing', () async {
      // Arrange
      when(() => account.get()).thenThrow(moreFactors);
      when(() => account.listMFAFactors()).thenAnswer((_) async => factors());
      await auth.restore().run();
      when(
        () => account.updateMFAChallenge(
          challengeId: any(named: 'challengeId'),
          otp: any(named: 'otp'),
        ),
      ).thenThrow(AppwriteException('no', 401, 'user_invalid_token'));

      // Act
      final failure = _left(
        await auth.confirmMfaChallenge(challenge, code: '000000').run(),
      );

      // Assert
      expect(failure, isA<ConfirmMfaChallengeInvalidCode>());
      expect(auth.state.value, isA<MfaRequired<_User>>());
    });

    test('is turned on and off through the account', () async {
      // Arrange
      when(
        () => account.updateMFA(mfa: any(named: 'mfa')),
      ).thenAnswer((_) async => _user());

      // Act
      await auth.enableMfa().run();
      await auth.disableMfa().run();

      // Assert
      verifyInOrder([
        () => account.updateMFA(mfa: true),
        () => account.updateMFA(mfa: false),
      ]);
    });

    test('an authenticator is added, confirmed and removed', () async {
      // Arrange
      when(
        () => account.createMFAAuthenticator(type: AuthenticatorType.totp),
      ).thenAnswer(
        (_) async => models.MfaType(
          secret: 'ABCD',
          uri: 'otpauth://totp/Shop:ann?secret=ABCD',
        ),
      );
      when(
        () => account.updateMFAAuthenticator(
          type: AuthenticatorType.totp,
          otp: '123456',
        ),
      ).thenAnswer((_) async => _user());
      when(
        () => account.deleteMFAAuthenticator(type: AuthenticatorType.totp),
      ).thenAnswer((_) async => '');
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final setup = _right(await auth.addMfaAuthenticator().run());
      final confirmed = await auth
          .confirmMfaAuthenticator(code: '123456')
          .run();
      final removed = await auth.removeMfaAuthenticator().run();

      // Assert
      expect(setup.secret, 'ABCD');
      expect(setup.uri.scheme, 'otpauth');
      expect(confirmed.isRight(), isTrue);
      expect(removed.isRight(), isTrue);
    });

    test('a refusal about the authenticator is classified', () async {
      for (final (code, type, matcher) in <(int, String, Matcher)>[
        (401, 'user_invalid_token', isA<MfaAuthenticatorInvalidCode>()),
        (404, 'user_authenticator_not_found', isA<MfaAuthenticatorNotFound>()),
        (
          400,
          'user_authenticator_last_factor',
          isA<MfaAuthenticatorLastFactor>(),
        ),
        (
          401,
          'user_challenge_required',
          isA<MfaAuthenticatorChallengeRequired>(),
        ),
        (
          401,
          'user_more_factors_required',
          isA<MfaAuthenticatorMfaRequired>(),
        ),
        (401, 'general_unauthorized_scope', isA<MfaAuthenticatorNotSignedIn>()),
      ]) {
        // Arrange
        when(
          () => account.deleteMFAAuthenticator(type: AuthenticatorType.totp),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(await auth.removeMfaAuthenticator().run());

        // Assert
        expect(failure, matcher, reason: type);
      }
    });

    test('the recovery codes are created, read and regenerated', () async {
      // Arrange
      models.MfaRecoveryCodes codes(String code) =>
          models.MfaRecoveryCodes(recoveryCodes: [code]);
      when(
        () => account.createMFARecoveryCodes(),
      ).thenAnswer((_) async => codes('a'));
      when(
        () => account.getMFARecoveryCodes(),
      ).thenAnswer((_) async => codes('b'));
      when(
        () => account.updateMFARecoveryCodes(),
      ).thenAnswer((_) async => codes('c'));

      // Act
      final created = _right(await auth.createMfaRecoveryCodes().run());
      final read = _right(await auth.getMfaRecoveryCodes().run());
      final fresh = _right(await auth.regenerateMfaRecoveryCodes().run());

      // Assert
      expect(
        [created, read, fresh],
        [
          ['a'],
          ['b'],
          ['c'],
        ],
      );
    });

    test('a refusal about the recovery codes is classified', () async {
      for (final (code, type, matcher) in <(int, String, Matcher)>[
        (
          409,
          'user_recovery_codes_already_exists',
          isA<MfaRecoveryCodesAlreadyExist>(),
        ),
        (
          401,
          'user_challenge_required',
          isA<MfaRecoveryCodesChallengeRequired>(),
        ),
        (
          401,
          'user_more_factors_required',
          isA<MfaRecoveryCodesMfaRequired>(),
        ),
        (401, 'general_unauthorized_scope', isA<MfaRecoveryCodesNotSignedIn>()),
      ]) {
        // Arrange
        when(
          () => account.createMFARecoveryCodes(),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(await auth.createMfaRecoveryCodes().run());

        // Assert
        expect(failure, matcher, reason: type);
      }
    });
  });

  group('the identities of the account', () {
    models.Identity identity({
      String id = 'i1',
      String created = '2026-01-02T03:04:05.000+00:00',
      String email = 'ann@github.test',
      String token = 'gho_secret',
      String expiry = '2026-01-02T11:04:05.000+00:00',
    }) => models.Identity(
      $id: id,
      $createdAt: created,
      $updatedAt: created,
      userId: 'u1',
      provider: 'github',
      providerUid: '4242',
      providerEmail: email,
      providerAccessToken: token,
      providerAccessTokenExpiry: expiry,
      providerRefreshToken: '',
      providerIdToken: '',
    );

    test('are listed with typed fields', () async {
      // Arrange
      when(() => account.listIdentities()).thenAnswer(
        (_) async => models.IdentityList(
          total: 2,
          identities: [
            identity(),
            identity(id: 'i2', email: '', token: '', expiry: ''),
          ],
        ),
      );

      // Act
      final identities = _right(await auth.getIdentities().run());

      // Assert
      expect(identities.first.id, const IdentityId('i1'));
      expect(identities.first.userId, const _UserId('u1'));
      expect(identities.first.provider, 'github');
      expect(identities.first.providerUid, '4242');
      expect(identities.first.providerEmail, const Some('ann@github.test'));
      expect(identities.first.accessToken, const Some('gho_secret'));
      expect(
        identities.first.accessTokenExpiresAt,
        Some(DateTime.utc(2026, 1, 2, 11, 4, 5)),
      );
      expect(identities.first.refreshToken, const Option<String>.none());
      expect(identities.first.linkedAt, DateTime.utc(2026, 1, 2, 3, 4, 5));
      expect(identities.last.providerEmail, const Option<String>.none());
      expect(identities.last.accessToken, const Option<String>.none());
      expect(
        identities.last.accessTokenExpiresAt,
        const Option<DateTime>.none(),
      );
    });

    test('keep their tokens out of the text they print as', () {
      // Act
      final text = AuthIdentity<_UserId>(
        id: const IdentityId('i1'),
        userId: const _UserId('u1'),
        provider: 'github',
        providerUid: '4242',
        providerEmail: const Option.none(),
        accessToken: const Some('gho_secret'),
        accessTokenExpiresAt: const Option.none(),
        refreshToken: const Some('ghr_secret'),
        linkedAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ).toString();

      // Assert
      expect(text, 'AuthIdentity(id: i1, provider: github)');
    });

    test('one that cannot be read fails the list with its id', () async {
      // Arrange
      when(() => account.listIdentities()).thenAnswer(
        (_) async => models.IdentityList(
          total: 1,
          identities: [identity(id: 'broken', created: 'not a date')],
        ),
      );

      // Act
      final failure = _left(await auth.getIdentities().run());

      // Assert
      expect(
        failure,
        isA<GetIdentitiesMalformedIdentity>().having(
          (it) => it.failure.itemId,
          'itemId',
          'broken',
        ),
      );
    });

    test('a refusal to list is classified', () async {
      for (final (code, type, matcher) in <(int, String, Matcher)>[
        (401, 'general_unauthorized_scope', isA<GetIdentitiesNotSignedIn>()),
        (401, 'user_more_factors_required', isA<GetIdentitiesMfaRequired>()),
        (401, 'user_blocked', isA<GetIdentitiesBlocked>()),
        (429, 'general_rate_limit_exceeded', isA<GetIdentitiesRateLimited>()),
      ]) {
        // Arrange
        when(
          () => account.listIdentities(),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(await auth.getIdentities().run());

        // Assert
        expect(failure, matcher, reason: type);
      }
    });

    test('one is removed by its id, and the state is left alone', () async {
      // Arrange
      when(
        () => account.deleteIdentity(identityId: 'i1'),
      ).thenAnswer((_) async => '');

      // Act
      final result = await auth
          .removeIdentity(identityId: const IdentityId('i1'))
          .run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(auth.state.value, isA<AuthUnknown<_User>>());
    });

    test('a refusal to remove is classified', () async {
      for (final (code, type, matcher) in <(int, String, Matcher)>[
        (404, 'user_identity_not_found', isA<RemoveIdentityNotFound>()),
        (401, 'general_unauthorized_scope', isA<RemoveIdentityNotSignedIn>()),
        (401, 'user_more_factors_required', isA<RemoveIdentityMfaRequired>()),
      ]) {
        // Arrange
        when(
          () => account.deleteIdentity(identityId: any(named: 'identityId')),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(
          await auth.removeIdentity(identityId: const IdentityId('x')).run(),
        );

        // Assert
        expect(failure, matcher, reason: type);
      }
    });
  });

  group('a JWT', () {
    String jwt(Map<String, dynamic> payload) => [
      'eyJhbGciOiJIUzI1NiJ9',
      base64Url.encode(utf8.encode(jsonEncode(payload))).replaceAll('=', ''),
      'signature',
    ].join('.');

    test('is created and tells who it is for and until when', () async {
      // Arrange
      final token = jwt({
        'userId': 'u1',
        'sessionId': 's1',
        'projectId': 'shop',
        'exp': 1767322800,
      });
      when(
        () => account.createJWT(duration: any(named: 'duration')),
      ).thenAnswer((_) async => models.Jwt(jwt: token));

      // Act
      final created = _right(await auth.createJwt().run());

      // Assert
      expect(created.value, token);
      expect(created.userId, const _UserId('u1'));
      expect(created.sessionId, const SessionId('s1'));
      expect(
        created.expiresAt,
        DateTime.fromMillisecondsSinceEpoch(1767322800000, isUtc: true),
      );
      expect('$created', isNot(contains(token)));
      verify(() => account.createJWT()).called(1);
    });

    test('is asked for the lifetime in seconds', () async {
      // Arrange
      when(
        () => account.createJWT(duration: 120),
      ).thenAnswer(
        (_) async => models.Jwt(
          jwt: jwt({'userId': 'u1', 'sessionId': 's1', 'exp': 1}),
        ),
      );

      // Act
      await auth.createJwt(lifetime: const Some(Duration(minutes: 2))).run();

      // Assert
      verify(() => account.createJWT(duration: 120)).called(1);
    });

    test('is not asked for with a lifetime the server does not give', () async {
      for (final lifetime in [
        Duration.zero,
        const Duration(seconds: -1),
        const Duration(hours: 1, seconds: 1),
      ]) {
        // Act
        final failure = _left(
          await auth.createJwt(lifetime: Some(lifetime)).run(),
        );

        // Assert
        expect(failure, isA<CreateJwtInvalidLifetime>(), reason: '$lifetime');
      }
      verifyNever(() => account.createJWT(duration: any(named: 'duration')));
    });

    test('that cannot be read is malformed', () async {
      for (final token in [
        'not-a-jwt',
        'a.%%%.c',
        jwt({'userId': 'u1'}),
      ]) {
        // Arrange
        when(
          () => account.createJWT(duration: any(named: 'duration')),
        ).thenAnswer((_) async => models.Jwt(jwt: token));

        // Act
        final failure = _left(await auth.createJwt().run());

        // Assert
        expect(failure, isA<CreateJwtMalformed>(), reason: token);
      }
    });

    test('a refusal is classified', () async {
      for (final (code, type, matcher) in <(int, String, Matcher)>[
        (401, 'general_unauthorized_scope', isA<CreateJwtNotSignedIn>()),
        (401, 'user_more_factors_required', isA<CreateJwtMfaRequired>()),
        (401, 'user_blocked', isA<CreateJwtBlocked>()),
        (429, 'general_rate_limit_exceeded', isA<CreateJwtRateLimited>()),
      ]) {
        // Arrange
        when(
          () => account.createJWT(duration: any(named: 'duration')),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(await auth.createJwt().run());

        // Assert
        expect(failure, matcher, reason: type);
      }
    });
  });

  group('one session', () {
    test('is read by its id, or the current one by default', () async {
      // Arrange
      when(
        () => account.getSession(sessionId: any(named: 'sessionId')),
      ).thenAnswer((_) async => _session(id: 's2'));

      // Act
      final byId = _right(
        await auth.getSession(sessionId: const Some(SessionId('s2'))).run(),
      );
      await auth.getSession().run();

      // Assert
      expect(byId.id, const SessionId('s2'));
      verifyInOrder([
        () => account.getSession(sessionId: 's2'),
        () => account.getSession(sessionId: 'current'),
      ]);
    });

    test('that is not there is not found', () async {
      // Arrange
      when(
        () => account.getSession(sessionId: any(named: 'sessionId')),
      ).thenThrow(AppwriteException('no', 404, 'user_session_not_found'));

      // Act
      final failure = _left(await auth.getSession().run());

      // Assert
      expect(failure, isA<GetSessionNotFound>());
    });

    test('is refreshed, and a refusal is classified', () async {
      // Arrange
      when(
        () => account.updateSession(sessionId: 'current'),
      ).thenAnswer((_) async => _session(provider: 'github'));

      // Act
      final refreshed = _right(await auth.refreshSession().run());

      // Assert
      expect(refreshed.provider, 'github');
      for (final (code, type, matcher) in <(int, String, Matcher)>[
        (404, 'user_session_not_found', isA<RefreshSessionNotFound>()),
        (
          424,
          'user_oauth2_provider_error',
          isA<RefreshSessionProviderFailed>(),
        ),
        (401, 'general_unauthorized_scope', isA<RefreshSessionNotSignedIn>()),
        (429, 'general_rate_limit_exceeded', isA<RefreshSessionRateLimited>()),
      ]) {
        when(
          () => account.updateSession(sessionId: any(named: 'sessionId')),
        ).thenThrow(AppwriteException('no', code, type));
        expect(
          _left(await auth.refreshSession().run()),
          matcher,
          reason: type,
        );
      }
    });
  });

  group('deactivating the account', () {
    test('blocks it and announces SignedOut', () async {
      // Arrange
      when(() => account.updateStatus()).thenAnswer((_) async => _user());

      // Act
      final result = await auth.deactivateAccount().run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(auth.state.value, isA<SignedOut<_User>>());
    });

    test('by a guest is reported and announces signed out', () async {
      // Arrange
      when(
        () => account.updateStatus(),
      ).thenThrow(AppwriteException('no', 401, 'general_unauthorized_scope'));

      // Act
      final failure = _left(await auth.deactivateAccount().run());

      // Assert
      expect(failure, isA<DeactivateAccountNotSignedIn>());
      expect(auth.state.value, isA<SignedOut<_User>>());
    });
  });

  group('a push target', () {
    models.Target target({String? providerId, String id = 't1'}) =>
        models.Target(
          $id: id,
          $createdAt: '2026-01-02T03:04:05.000+00:00',
          $updatedAt: '2026-01-02T03:04:05.000+00:00',
          name: ' ',
          userId: 'u1',
          providerId: providerId,
          providerType: 'push',
          identifier: 'fcm-token',
          expired: false,
        );

    test('is registered with the token, for a new id by default', () async {
      // Arrange
      when(
        () => account.createPushTarget(
          targetId: any(named: 'targetId'),
          identifier: 'fcm-token',
          providerId: any(named: 'providerId'),
        ),
      ).thenAnswer((_) async => target());

      // Act
      final registered = _right(
        await auth.registerPushTarget(token: 'fcm-token').run(),
      );

      // Assert
      expect(registered.id, const PushTargetId('t1'));
      expect(registered.userId, const _UserId('u1'));
      expect(registered.token, 'fcm-token');
      expect(registered.providerId, const Option<String>.none());
      expect(registered.isExpired, isFalse);
      expect(registered.registeredAt, DateTime.utc(2026, 1, 2, 3, 4, 5));
    });

    test('shows in the account on the state once registered, and no more '
        'once removed', () async {
      // Arrange
      var onServer = <models.Target>[];
      when(() => account.get()).thenAnswer(
        (_) async => _user(
          targets: [for (final target in onServer) target.toMap()],
        ),
      );
      when(
        () => account.createPushTarget(
          targetId: any(named: 'targetId'),
          identifier: 'fcm-token',
          providerId: any(named: 'providerId'),
        ),
      ).thenAnswer((_) async => (onServer = [target()]).single);
      when(() => account.deletePushTarget(targetId: 't1')).thenAnswer((
        _,
      ) async {
        onServer = [];
        return '';
      });
      List<PushTargetId> onState() => [
        if (auth.state.value case SignedIn(:final user))
          for (final target in user.pushTargets) target.id,
      ];

      // Act
      await auth.registerPushTarget(token: 'fcm-token').run();
      final afterRegistering = onState();
      await auth.removePushTarget(targetId: const PushTargetId('t1')).run();

      // Assert
      expect(afterRegistering, [const PushTargetId('t1')]);
      expect(onState(), isEmpty);
    });

    test('is registered for the id and the provider asked for', () async {
      // Arrange
      when(
        () => account.createPushTarget(
          targetId: 'mine',
          identifier: 'fcm-token',
          providerId: 'fcm',
        ),
      ).thenAnswer((_) async => target(providerId: 'fcm', id: 'mine'));

      // Act
      final registered = _right(
        await auth
            .registerPushTarget(
              token: 'fcm-token',
              providerId: const Some('fcm'),
              targetId: const Some(PushTargetId('mine')),
            )
            .run(),
      );

      // Assert
      expect(registered.providerId, const Some('fcm'));
      expect(registered.id, const PushTargetId('mine'));
    });

    test('gets a new token and is removed', () async {
      // Arrange
      when(
        () => account.updatePushTarget(targetId: 't1', identifier: 'new'),
      ).thenAnswer((_) async => target());
      when(
        () => account.deletePushTarget(targetId: 't1'),
      ).thenAnswer((_) async => '');

      // Act
      final updated = await auth
          .updatePushTarget(targetId: const PushTargetId('t1'), token: 'new')
          .run();
      final removed = await auth
          .removePushTarget(targetId: const PushTargetId('t1'))
          .run();

      // Assert
      expect(updated.isRight(), isTrue);
      expect(removed.isRight(), isTrue);
    });

    test('a refusal is classified', () async {
      for (final (code, type, matcher) in <(int, String, Matcher)>[
        (409, 'user_target_already_exists', isA<PushTargetAlreadyExists>()),
        (404, 'user_target_not_found', isA<PushTargetNotFound>()),
        (401, 'general_unauthorized_scope', isA<PushTargetNotSignedIn>()),
        (400, 'general_argument_invalid', isA<PushTargetRejected>()),
      ]) {
        // Arrange
        when(
          () => account.deletePushTarget(targetId: any(named: 'targetId')),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(
          await auth.removePushTarget(targetId: const PushTargetId('x')).run(),
        );

        // Assert
        expect(failure, matcher, reason: type);
      }
    });
  });

  group('an invitation to a team', () {
    late _MockTeams teams;
    late AccountAuth<_UserId, _Prefs, _Label> invited;

    const invitation = TeamInvitation(
      teamId: TeamId('t1'),
      membershipId: MembershipId('m1'),
      userId: 'u1',
      secret: 's1',
    );

    setUp(() {
      teams = _MockTeams();
      invited = AccountAuth(
        account: account,
        teams: Option.of(teams),
        toId: _UserId.new,
        toPrefs: (prefs) => (theme: prefs['theme'] as String),
        fromPrefs: (prefs) => {'theme': prefs.theme},
        toLabel: (label) => const Option.none(),
      );
    });

    tearDown(() => invited.close());

    test('accepted signs in as the invited account', () async {
      // Arrange
      when(
        () => teams.updateMembershipStatus(
          teamId: 't1',
          membershipId: 'm1',
          userId: 'u1',
          secret: 's1',
        ),
      ).thenAnswer(
        (_) async =>
            models.Membership.fromMap({r'$id': 'm1', 'roles': <String>[]}),
      );
      when(() => account.get()).thenAnswer((_) async => _user());

      // Act
      final user = _right(
        await invited.acceptTeamInvitation(invitation).run(),
      );

      // Assert
      expect(user.id, const _UserId('u1'));
      expect(
        invited.state.value,
        isA<SignedIn<_User>>().having((s) => s.user.id, 'id', user.id),
      );
    });

    test('for another account than the signed-in one sends nothing', () async {
      // Arrange
      when(() => account.get()).thenAnswer((_) async => _user());
      await invited.restore().run();

      // Act
      final failure = _left(
        await invited
            .acceptTeamInvitation(
              const TeamInvitation(
                teamId: TeamId('t1'),
                membershipId: MembershipId('m1'),
                userId: 'u2',
                secret: 's1',
              ),
            )
            .run(),
      );

      // Assert
      expect(failure, isA<AcceptTeamInvitationOtherAccount>());
      verifyZeroInteractions(teams);
    });

    test('with a wrong secret is told apart', () async {
      for (final (type, code, matcher) in [
        ('team_invalid_secret', 401, isA<AcceptTeamInvitationInvalidSecret>()),
        ('team_invite_mismatch', 401, isA<AcceptTeamInvitationOtherAccount>()),
        ('team_invite_not_found', 404, isA<AcceptTeamInvitationNotFound>()),
        (
          'membership_already_confirmed',
          409,
          isA<AcceptTeamInvitationAlreadyAccepted>(),
        ),
      ]) {
        // Arrange
        when(
          () => teams.updateMembershipStatus(
            teamId: any(named: 'teamId'),
            membershipId: any(named: 'membershipId'),
            userId: any(named: 'userId'),
            secret: any(named: 'secret'),
          ),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(
          await invited.acceptTeamInvitation(invitation).run(),
        );

        // Assert
        expect(failure, matcher, reason: type);
        expect(invited.state.value, isA<AuthUnknown<_User>>());
      }
    });

    test('without teams fails and sends nothing', () async {
      // Act
      final failure = _left(await auth.acceptTeamInvitation(invitation).run());

      // Assert
      expect(failure, isA<AcceptTeamInvitationUnexpected>());
      verifyZeroInteractions(account);
    });
  });

  group('account switching', () {
    models.Device device({
      String active = 's1',
      List<String> sessions = const ['s1', 's2'],
    }) => models.Device.fromMap({
      r'$id': 'd1',
      r'$createdAt': '2026-01-02T03:04:05.000+00:00',
      r'$updatedAt': '2026-01-02T03:04:05.000+00:00',
      'expire': '2027-01-02T03:04:05.000+00:00',
      'activeSessionId': active,
      'secret': '',
      'sessions': [
        for (final id in sessions)
          {..._session(id: id).toMap(), 'userName': id == 's1' ? 'Ann' : ''},
      ],
    });
    final noDevice = AppwriteException(
      'The requested account switching device could not be found.',
      404,
      'user_device_not_found',
    );

    test('opens the device and reads its accounts', () async {
      // Arrange
      when(() => account.createDevice()).thenAnswer((_) async => device());

      // Act
      final opened = _right(await auth.openDevice().run());

      // Assert
      expect(opened.id, const DeviceId('d1'));
      expect(opened.expiresAt, DateTime.utc(2027, 1, 2, 3, 4, 5));
      expect(opened.activeSessionId, const Some(SessionId('s1')));
      expect(
        opened.sessions.map((session) => (session.id, session.userName)),
        [
          (const SessionId('s1'), const Some('Ann')),
          (const SessionId('s2'), const None()),
        ],
      );
      expect(
        opened.active.map((session) => session.id),
        const Some(SessionId('s1')),
      );
    });

    test('reads a device with no active account', () async {
      // Arrange
      when(
        () => account.getDevice(deviceId: 'current'),
      ).thenAnswer((_) async => device(active: '', sessions: ['s2']));

      // Act
      final read = _right(await auth.getDevice().run());

      // Assert
      expect(read.activeSessionId, const None());
      expect(read.active, const None());
    });

    test('without a device is not found', () async {
      // Arrange
      when(() => account.getDevice(deviceId: 'current')).thenThrow(noDevice);

      // Act
      final failure = _left(await auth.getDevice().run());

      // Assert
      expect(failure, isA<GetDeviceNotFound>());
    });

    test('switches to an account and announces it', () async {
      // Arrange
      when(
        () => account.updateDeviceSession(deviceId: 'current', sessionId: 's2'),
      ).thenAnswer((_) async => _session(id: 's2'));
      when(() => account.get()).thenAnswer((_) async => _user(name: 'Bob'));

      // Act
      final switched = _right(
        await auth.switchAccount(sessionId: const SessionId('s2')).run(),
      );

      // Assert
      expect(switched.name, const Some('Bob'));
      expect(
        auth.state.value,
        isA<SignedIn<_User>>().having(
          (state) => state.user.name,
          'name',
          const Some('Bob'),
        ),
      );
    });

    test('to a session the device does not hold is not found', () async {
      // Arrange
      when(
        () => account.updateDeviceSession(deviceId: 'current', sessionId: 'x'),
      ).thenThrow(
        AppwriteException('not held', 404, 'user_device_session_not_found'),
      );

      // Act
      final failure = _left(
        await auth.switchAccount(sessionId: const SessionId('x')).run(),
      );

      // Assert
      expect(failure, isA<SwitchAccountSessionNotFound>());
      expect(auth.state.value, isA<AuthUnknown<_User>>());
    });

    test('to an account that owes a second factor announces it', () async {
      // Arrange
      when(
        () => account.updateDeviceSession(deviceId: 'current', sessionId: 's2'),
      ).thenAnswer((_) async => _session(id: 's2'));
      when(() => account.get()).thenThrow(
        AppwriteException('More factors', 401, 'user_more_factors_required'),
      );
      when(() => account.listMFAFactors()).thenAnswer(
        (_) async => models.MfaFactors(
          totp: true,
          phone: false,
          email: false,
          recoveryCode: false,
          custom: false,
        ),
      );

      // Act
      final failure = _left(
        await auth.switchAccount(sessionId: const SessionId('s2')).run(),
      );

      // Assert
      expect(
        failure,
        isA<SwitchAccountMfaRequired>().having(
          (failure) => failure.factors,
          'factors',
          {MfaFactor.totp},
        ),
      );
      expect(auth.state.value, isA<MfaRequired<_User>>());
    });

    test('signs everyone out on the device', () async {
      // Arrange
      when(
        () => account.deleteDevice(deviceId: 'current'),
      ).thenAnswer((_) async => '');

      // Act
      _right(await auth.signOutOnDevice().run());

      // Assert
      expect(auth.state.value, isA<SignedOut<_User>>());
      verifyNever(
        () => account.deleteSession(sessionId: any(named: 'sessionId')),
      );
    });

    test('signing out on the device without one signs out', () async {
      // Arrange
      when(() => account.deleteDevice(deviceId: 'current')).thenThrow(noDevice);
      when(
        () => account.deleteSession(sessionId: 'current'),
      ).thenAnswer((_) async => '');

      // Act
      _right(await auth.signOutOnDevice().run());

      // Assert
      verify(() => account.deleteSession(sessionId: 'current')).called(1);
      expect(auth.state.value, isA<SignedOut<_User>>());
    });
  });
}
