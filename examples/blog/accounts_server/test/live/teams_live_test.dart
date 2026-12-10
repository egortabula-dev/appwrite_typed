// The generated client of the teams of the project against the test
// server, through dart_appwrite, as a function would use it.
//
// Skipped unless APPWRITE_API_KEY is set. The test creates a team
// `frl392_<random>`, a user `frl392_<random>` and the user the server makes
// for the email `frl392-<random>-new@example.com`, and deletes them all at
// the end.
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
final TeamId _team = TeamId('frl392_$_suffix');
final AuthUserId _user = AuthUserId('frl392_$_suffix');
final String _newEmail = 'frl392-$_suffix-new@example.com';

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

/// The failure of [task], or a failed test with its value.
Future<E> _failure<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).fold((failure) => failure, (value) => fail('$value'));

void main() {
  late Users users;
  late Teams sdk;
  late ProjectTeamsClient teams;
  var teamMade = false;
  final usersMade = <String>[];
  late MembershipId membership;

  setUpAll(() async {
    if (_key == null) return;
    final server = AppwriteServer.connect(
      endpoint: _endpoint,
      project: _project,
      apiKey: _key!,
    );
    users = Users(server.client);
    sdk = Teams(server.client);
    teams = ProjectTeamsClient(teams: sdk);
    await users.create(
      userId: _user.value,
      email: 'frl392-$_suffix@example.com',
      name: 'FRL-392',
    );
    usersMade.add(_user.value);
  });

  tearDownAll(() async {
    if (teamMade) {
      await sdk.delete(teamId: _team.value).catchError((Object _) {});
    }
    for (final id in usersMade) {
      await users.delete(userId: id);
    }
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    test('creates a team with no member and reads it back', () async {
      // Act
      final made = await _value(
        teams.createTeam(name: 'FRL-392', teamId: Some(_team)),
      );
      teamMade = true;
      final read = await _value(teams.getTeam(_team));
      final page = await _value(teams.getTeams(search: Some(_team.value)));
      final again = await _failure(
        teams.createTeam(name: 'again', teamId: Some(_team)),
      );

      // Assert
      expect(made.id, _team);
      expect(made.memberCount, 0);
      expect(read.prefs, const TeamPrefs());
      expect(page.items.map((team) => team.id), [_team]);
      expect(again, isA<CreateProjectTeamAlreadyExists>());
    });

    test('renames the team; a blank name is rejected', () async {
      // Act
      final renamed = await _value(
        teams.renameTeam(teamId: _team, name: 'FRL-392 renamed'),
      );
      final blank = await _failure(teams.renameTeam(teamId: _team, name: ''));

      // Assert
      expect(renamed.name, 'FRL-392 renamed');
      expect(blank, isA<UpdateProjectTeamRejected>());
    });

    test(
      'changes the preferences and keeps a key the spec does not list',
      () async {
        // Arrange
        await sdk.updatePrefs(teamId: _team.value, prefs: {'theirs': 1});

        // Act
        final changed = await _value(
          teams.updateTeamPrefs(
            _team,
            (prefs) => prefs.copyWith(plan: const KnownValue(TeamPlan.pro)),
          ),
        );
        final read = await _value(teams.getTeamPrefs(_team));
        final raw = await sdk.getPrefs(teamId: _team.value);

        // Assert
        expect(changed.plan, const KnownValue(TeamPlan.pro));
        expect(read.plan, const KnownValue(TeamPlan.pro));
        expect(raw.data['theirs'], 1);
      },
    );

    test('adds a user at once with roles of the spec and others; once only; '
        'a user that is not there is not found', () async {
      // Act
      final member = await _value(
        teams.addMember(
          teamId: _team,
          who: NewTeamMember.user(_user),
          roles: {TeamRole.agent},
          unknownRoles: {'auditor'},
        ),
      );
      membership = member.id;
      final again = await _failure(
        teams.addMember(teamId: _team, who: NewTeamMember.user(_user)),
      );
      final missing = await _failure(
        teams.addMember(
          teamId: _team,
          who: const NewTeamMember.user(AuthUserId('frl392_missing')),
        ),
      );

      // Assert
      expect(member.isConfirmed, isTrue);
      expect(member.userId, Some(_user));
      expect(member.name, const Some('FRL-392'));
      expect(member.email, Some('frl392-$_suffix@example.com'));
      expect(member.roles, {TeamRole.agent});
      expect(member.unknownRoles, {'auditor'});
      expect(member.joinedAt.isSome(), isTrue);
      expect(again, isA<AddTeamMemberAlreadyMember>());
      expect(missing, isA<AddTeamMemberNotFound>());
    });

    test('adds a new email, which makes a user', () async {
      // Act
      final member = await _value(
        teams.addMember(
          teamId: _team,
          who: NewTeamMember.email(_newEmail, name: const Some('New')),
          roles: {TeamRole.viewer},
        ),
      );
      member.userId.match(() {}, (id) => usersMade.add(id.value));
      final page = await _value(teams.getMembers(teamId: _team));
      final team = await _value(teams.getTeam(_team));

      // Assert
      expect(member.userId.isSome(), isTrue);
      expect(member.email, Some(_newEmail));
      expect(member.isConfirmed, isTrue);
      expect(page.items, hasLength(2));
      expect(team.memberCount, 2);
    });

    test('makes the member an owner; a wrong secret is told apart', () async {
      // Act
      final owner = await _value(
        teams.updateMemberRoles(
          teamId: _team,
          membershipId: membership,
          roles: {TeamRole.owner},
        ),
      );
      final read = await _value(
        teams.getMember(teamId: _team, membershipId: membership),
      );
      final secret = await _failure(
        teams.confirmMembership(
          teamId: _team,
          membershipId: membership,
          userId: _user,
          secret: 'frl392-wrong',
        ),
      );

      // Assert
      expect(owner.isOwner, isTrue);
      expect(owner.unknownRoles, isEmpty);
      expect(read.roles, {TeamRole.owner});
      expect(secret, isA<ConfirmTeamMembershipInvalidSecret>());
    });

    test('removes the member; the user stays', () async {
      // Act
      await _value(teams.removeMember(teamId: _team, membershipId: membership));
      final read = await _failure(
        teams.getMember(teamId: _team, membershipId: membership),
      );
      final again = await _failure(
        teams.removeMember(teamId: _team, membershipId: membership),
      );
      final user = await users.get(userId: _user.value);

      // Assert
      expect(read, isA<GetProjectTeamNotFound>());
      expect(again, isA<DeleteProjectTeamNotFound>());
      expect(user.$id, _user.value);
    });

    test('deletes the team; then it and its members are not found', () async {
      // Act
      await _value(teams.deleteTeam(_team));
      teamMade = false;
      final read = await _failure(teams.getTeam(_team));
      final members = await _failure(teams.getMembers(teamId: _team));
      final again = await _failure(teams.deleteTeam(_team));

      // Assert
      expect(read, isA<GetProjectTeamNotFound>());
      expect(members, isA<ListProjectTeamsNotFound>());
      expect(again, isA<DeleteProjectTeamNotFound>());
    });
  });
}
