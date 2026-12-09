// The generated client of the users of the project against the test
// server, through dart_appwrite, as a function would use it.
//
// Skipped unless APPWRITE_API_KEY is set. The test creates one user of its
// own, `frl669_<random>`, and deletes it at the end.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';
import 'dart:math';

import 'package:accounts_server/accounts_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

final String _suffix = Random().nextInt(1 << 32).toRadixString(36);
final AuthUserId _id = AuthUserId('frl669_$_suffix');
final String _email = 'frl669-$_suffix@example.com';
final String _team = 'frl671_$_suffix';

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

/// The failure of [task], or a failed test with its value.
Future<E> _failure<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).fold((failure) => failure, (value) => fail('$value'));

void main() {
  late Users sdk;
  late Teams teams;
  var teamMade = false;
  late ProjectUsersClient users;
  var created = false;

  setUpAll(() {
    if (_key == null) return;
    final server = AppwriteServer.connect(
      endpoint: _endpoint,
      project: _project,
      apiKey: _key!,
    );
    sdk = Users(server.client);
    teams = Teams(server.client);
    users = ProjectUsersClient(users: sdk);
  });

  tearDownAll(() async {
    if (teamMade) await teams.delete(teamId: _team);
    if (created) await sdk.delete(userId: _id.value);
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    test('creates a user and reads it back', () async {
      // Act
      final user = await _value(
        users.createUser(
          userId: Some(_id),
          email: Some(_email),
          password: Some('frl669-$_suffix-Pass!'),
          name: const Some('FRL-669'),
        ),
      );
      created = true;
      final read = await _value(users.getUser(_id));

      // Assert
      expect(user.id, _id);
      expect(read.email, Some(_email));
      expect(read.name, const Some('FRL-669'));
      expect(read.isActive, isTrue);
      expect(read.prefs, const AuthPrefs());
    });

    test('a second user with the same id already exists', () async {
      // Act
      final failure = await _failure(
        users.createUser(userId: Some(_id), email: Some('x$_email')),
      );

      // Assert
      expect(failure, isA<CreateProjectUserAlreadyExists>());
    });

    test('finds the user by its email', () async {
      // Act
      final page = await _value(users.getUsers(search: Some(_email)));

      // Assert
      expect(page.items.map((user) => user.id), contains(_id));
      expect(page.total.toNullable(), greaterThanOrEqualTo(1));
    });

    test('changes the labels and keeps one the spec does not list', () async {
      // Arrange: a label only the server knows.
      await sdk.updateLabels(userId: _id.value, labels: ['vip']);

      // Act
      final user = await _value(
        users.updateLabels(_id, (labels) => {...labels, AuthLabel.premium}),
      );

      // Assert
      expect(user.labels, {AuthLabel.premium});
      expect(user.unknownLabels, {'vip'});
    });

    test('changes the prefs and keeps one the spec does not list', () async {
      // Arrange: a pref only the server knows.
      await sdk.updatePrefs(userId: _id.value, prefs: {'other': 1});

      // Act
      final prefs = await _value(
        users.updatePrefs(
          _id,
          (prefs) => prefs.copyWith(
            theme: const KnownValue(AuthTheme.dark),
            onboarded: true,
          ),
        ),
      );
      final stored = await sdk.getPrefs(userId: _id.value);

      // Assert
      expect(prefs.theme, const KnownValue(AuthTheme.dark));
      expect(prefs.onboarded, isTrue);
      expect(stored.data, containsPair('other', 1));
      expect(stored.data, containsPair('theme', 'dark'));
    });

    test('renames, verifies the email, blocks and unblocks', () async {
      // Act
      final renamed = await _value(users.updateName(_id, 'Renamed'));
      final verified = await _value(users.setEmailVerified(_id));
      final blocked = await _value(users.blockUser(_id));
      final unblocked = await _value(users.unblockUser(_id));

      // Assert
      expect(renamed.name, const Some('Renamed'));
      expect(verified.isEmailVerified, isTrue);
      expect(blocked.isActive, isFalse);
      expect(unblocked.isActive, isTrue);
    });

    test('a password that is too short is rejected', () async {
      // Act
      final failure = await _failure(users.updatePassword(_id, 'short'));

      // Assert
      expect(failure, isA<UpdateProjectUserRejected>());
    });

    test('creates sessions on the server and lists them', () async {
      // Act
      final first = await _value(users.createUserSession(_id));
      final second = await _value(users.createUserSession(_id));
      final sessions = await _value(users.getUserSessions(_id));

      // Assert
      expect(first.secret.isSome(), isTrue);
      expect(first.userId, _id);
      expect(
        sessions.map((session) => session.id),
        containsAll([first.id, second.id]),
      );
      // A listed session carries another value than the secret it was
      // created with.
      final listed = sessions.firstWhere((session) => session.id == first.id);
      expect(listed.secret, isNot(first.secret));
    });

    test('makes a JWT in a session, and in the latest one', () async {
      // Arrange
      final session = (await _value(users.getUserSessions(_id))).first;

      // Act
      final inSession = await _value(
        users.createUserJwt(
          _id,
          sessionId: Some(session.id),
          duration: const Some(Duration(minutes: 5)),
        ),
      );
      final latest = await _value(users.createUserJwt(_id));

      // Assert
      expect(inSession.userId, _id);
      expect(inSession.sessionId, session.id);
      expect(
        inSession.expiresAt.difference(DateTime.now()).inMinutes,
        inInclusiveRange(3, 5),
      );
      expect(latest.userId, _id);
    });

    test('a JWT longer than an hour is rejected', () async {
      // Act
      final failure = await _failure(
        users.createUserJwt(_id, duration: const Some(Duration(hours: 2))),
      );

      // Assert
      expect(failure, isA<UpdateProjectUserRejected>());
    });

    test('makes a token with its length and lifetime', () async {
      // Act
      final token = await _value(
        users.createUserToken(
          _id,
          length: const Some(8),
          expire: const Some(Duration(minutes: 5)),
        ),
      );

      // Assert
      expect(token.userId, _id);
      expect(token.secret, hasLength(8));
      expect(
        token.expiresAt.difference(DateTime.now()).inMinutes,
        inInclusiveRange(3, 5),
      );
    });

    test('ends one session, then all of them', () async {
      // Arrange
      final sessions = await _value(users.getUserSessions(_id));

      // Act
      await _value(users.deleteUserSession(_id, sessions.first.id));
      final left = await _value(users.getUserSessions(_id));
      await _value(users.deleteUserSessions(_id));
      final none = await _value(users.getUserSessions(_id));
      final missing = await _failure(
        users.deleteUserSession(_id, sessions.first.id),
      );

      // Assert
      expect(left, hasLength(sessions.length - 1));
      expect(none, isEmpty);
      expect(missing, isA<UpdateProjectUserNotFound>());
    });

    test('allows impersonation and takes it back', () async {
      // Act
      final allowed = await _value(users.setImpersonator(_id));
      final taken = await _value(users.setImpersonator(_id, allowed: false));

      // Assert
      expect(allowed.canImpersonate, isTrue);
      expect(taken.canImpersonate, isFalse);
    });

    test('turns MFA on and off', () async {
      // Act
      final on = await _value(users.setUserMfa(_id));
      final off = await _value(users.setUserMfa(_id, enabled: false));
      final factors = await _value(users.getUserMfaFactors(_id));

      // Assert
      expect(on.hasMfa, isTrue);
      expect(off.hasMfa, isFalse);
      expect(factors, isNot(contains(MfaFactor.totp)));
    });

    test('makes recovery codes once, reads and replaces them', () async {
      // Act
      final made = await _value(users.createUserMfaRecoveryCodes(_id));
      final again = await _failure(users.createUserMfaRecoveryCodes(_id));
      final read = await _value(users.getUserMfaRecoveryCodes(_id));
      final replaced = await _value(users.regenerateUserMfaRecoveryCodes(_id));

      // Assert
      expect(made, isNotEmpty);
      expect(again, isA<UpdateProjectUserAlreadyExists>());
      expect(read, made);
      expect(replaced, isNot(made));
    });

    test('an authenticator or a challenge that is not there', () async {
      // Act
      final authenticator = await _failure(
        users.deleteUserMfaAuthenticator(_id),
      );
      final challenge = await _failure(
        users.getUserMfaChallengeCode(_id, 'nochallenge'),
      );

      // Assert
      expect(authenticator, isA<UpdateProjectUserNotFound>());
      expect(challenge, isA<GetProjectUserNotFound>());
    });

    test('adds, reads, changes and removes a target', () async {
      // Arrange
      const phone = '+79990000001';
      final targetId = TargetId('t_$_suffix');

      // Act
      final email = (await _value(
        users.getUserTargets(_id),
      )).whereType<AuthUserEmailTarget>().single;
      final made = await _value(
        users.createUserTarget(
          _id,
          type: MessagingProviderType.sms,
          address: phone,
          targetId: Some(targetId),
        ),
      );
      final taken = await _failure(
        users.createUserTarget(
          _id,
          type: MessagingProviderType.sms,
          address: '+79990000002',
          targetId: Some(targetId),
        ),
      );
      final read = await _value(users.getUserTarget(_id, targetId));
      final changed = await _value(
        users.updateUserTarget(
          _id,
          targetId,
          address: const Some('+79990000003'),
        ),
      );
      await _value(users.deleteUserTarget(_id, targetId));
      final gone = await _failure(users.getUserTarget(_id, targetId));

      // Assert
      expect(email.email, _email);
      expect(made, isA<AuthUserSmsTarget>());
      expect((made as AuthUserSmsTarget).phone, phone);
      expect(taken, isA<UpdateProjectUserAlreadyExists>());
      expect(read.id, targetId);
      expect((changed as AuthUserSmsTarget).phone, '+79990000003');
      expect(gone, isA<GetProjectUserNotFound>());
    });

    test('reads the memberships of the user in teams', () async {
      // Arrange
      await teams.create(teamId: _team, name: 'FRL-671 live test');
      teamMade = true;
      await teams.createMembership(
        teamId: _team,
        roles: ['agent'],
        userId: _id.value,
      );

      // Act
      final memberships = await _value(users.getUserMemberships(_id));

      // Assert
      final membership = memberships.single;
      expect(membership.teamId, TeamId(_team));
      expect(membership.unknownRoles, contains('agent'));
      expect(membership.userId, _id);
    });

    test('has no identities or passkeys, and says what is missing', () async {
      // Act
      final identities = await _value(users.getUserIdentities(_id));
      final passkeys = await _value(users.getUserPasskeys(_id));
      final identity = await _failure(
        users.deleteUserIdentity(const IdentityId('noidentity')),
      );
      final passkey = await _failure(
        users.getUserPasskey(_id, const PasskeyId('nopasskey')),
      );

      // Assert
      expect(identities, isEmpty);
      expect(passkeys, isEmpty);
      expect(identity, isA<UpdateProjectUserNotFound>());
      expect(passkey, isA<GetProjectUserNotFound>());
    });

    test('deletes the user, after which it is not found', () async {
      // Act
      await _value(users.deleteUser(_id));
      created = false;
      final failure = await _failure(users.getUser(_id));

      // Assert
      expect(failure, isA<GetProjectUserNotFound>());
    });
  });
}
