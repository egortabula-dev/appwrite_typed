import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

const _at = '2026-12-10T10:00:00.000+00:00';

extension type const _UserId(String value) implements Object {}

enum _Role implements TeamRoleValue {
  owner('owner'),
  agent('agent');

  const _Role(this.value);

  @override
  final String value;
}

typedef _Prefs = ({String plan});

Map<String, dynamic> _team({Map<String, dynamic> prefs = const {}}) => {
  r'$id': 'team1',
  r'$createdAt': _at,
  r'$updatedAt': _at,
  'name': 'Team',
  'total': 2,
  'prefs': prefs,
};

Map<String, dynamic> _membership({List<String> roles = const ['agent']}) => {
  r'$id': 'm1',
  r'$createdAt': _at,
  r'$updatedAt': _at,
  'userId': 'u1',
  'userName': 'Ann',
  'userEmail': 'ann@example.com',
  'userPhone': '',
  'teamId': 'team1',
  'teamName': 'Team',
  'invited': _at,
  'joined': _at,
  'confirm': true,
  'mfa': false,
  'userAccessedAt': '',
  'roles': roles,
};

/// Records each call with its named arguments and answers it, or throws
/// [error].
class _FakeTeams implements Teams {
  _FakeTeams({this.prefs = const {'plan': 'free', 'theirs': 1}, this.error});

  final Map<String, dynamic> prefs;
  final Object? error;
  final calls = <String, Map<Symbol, Object?>>{};

  @override
  Object? noSuchMethod(Invocation invocation) {
    final name = invocation.memberName.toString().split('"')[1];
    calls[name] = invocation.namedArguments;
    if (error case final error?) return Future<Never>.error(error);
    return switch (name) {
      'create' ||
      'get' ||
      'updateName' => Future.value(models.Team.fromMap(_team(prefs: prefs))),
      'list' => Future.value(
        models.TeamList.fromMap({
          'total': 1,
          'teams': [_team(prefs: prefs)],
        }),
      ),
      'getPrefs' => Future.value(models.Preferences.fromMap(prefs)),
      'updatePrefs' => Future.value(
        models.Preferences.fromMap(
          Map<String, dynamic>.from(invocation.namedArguments[#prefs]! as Map),
        ),
      ),
      'createMembership' ||
      'getMembership' ||
      'updateMembership' ||
      'updateMembershipStatus' => Future.value(
        models.Membership.fromMap(
          _membership(
            roles: [
              for (final role
                  in invocation.namedArguments[#roles] as List? ?? ['agent'])
                '$role',
            ],
          ),
        ),
      ),
      'listMemberships' => Future.value(
        models.MembershipList.fromMap({
          'total': 1,
          'memberships': [_membership()],
        }),
      ),
      'delete' || 'deleteMembership' => Future<void>.value(),
      _ => throw UnimplementedError(name),
    };
  }
}

ProjectTeams<_UserId, _Role, _Prefs> _teams(_FakeTeams teams) => ProjectTeams(
  teams: teams,
  toId: _UserId.new,
  idOf: (id) => id.value,
  roles: _Role.values,
  toPrefs: (prefs) => (plan: prefs['plan'] as String? ?? 'free'),
  fromPrefs: (prefs) => {'plan': prefs.plan},
);

void main() {
  test('a team is read with its typed preferences', () async {
    // Arrange
    final teams = _FakeTeams(prefs: {'plan': 'pro'});

    // Act
    final read = await _teams(teams).get(const TeamId('team1')).run();

    // Assert
    final team = read.getOrElse((failure) => fail('$failure'));
    expect(team.id, const TeamId('team1'));
    expect(team.memberCount, 2);
    expect(team.prefs, (plan: 'pro'));
  });

  test('a team is created with no member and the id given', () async {
    // Arrange
    final teams = _FakeTeams();

    // Act
    await _teams(
      teams,
    ).create(name: 'Team', id: const Some(TeamId('team1'))).run();

    // Assert
    final call = teams.calls['create']!;
    expect(call[#teamId], 'team1');
    expect(call[#roles], isNull);
  });

  test('a change of the preferences keeps the keys the spec does not list, '
      'and one that changes nothing writes nothing', () async {
    // Arrange
    final teams = _FakeTeams();
    final client = _teams(teams);

    // Act
    final changed = await client
        .updatePrefs(const TeamId('team1'), (prefs) => (plan: 'pro'))
        .run();
    final written = teams.calls['updatePrefs']![#prefs];
    teams.calls.remove('updatePrefs');
    await client.updatePrefs(const TeamId('team1'), (prefs) => prefs).run();

    // Assert
    expect(changed.getOrElse((failure) => fail('$failure')), (plan: 'pro'));
    expect(written, {'plan': 'pro', 'theirs': 1});
    expect(teams.calls, isNot(contains('updatePrefs')));
  });

  test('a member is added by user, email or phone with its roles', () async {
    // Arrange
    final teams = _FakeTeams();
    final client = _teams(teams);

    // Act
    final added = await client
        .addMember(
          const TeamId('team1'),
          who: const NewTeamMember.user(_UserId('u1')),
          roles: {_Role.agent},
          unknownRoles: {'auditor'},
        )
        .run();
    final byUser = teams.calls['createMembership']!;
    await client
        .addMember(
          const TeamId('team1'),
          who: const NewTeamMember.email('a@example.com', name: Some('A')),
        )
        .run();
    final byEmail = teams.calls['createMembership']!;
    await client
        .addMember(
          const TeamId('team1'),
          who: const NewTeamMember.phone('+10000000000'),
        )
        .run();
    final byPhone = teams.calls['createMembership']!;

    // Assert
    expect(byUser[#userId], 'u1');
    expect(byUser[#roles], ['agent', 'auditor']);
    expect(byUser[#email], isNull);
    expect(byEmail[#email], 'a@example.com');
    expect(byEmail[#name], 'A');
    expect(byPhone[#phone], '+10000000000');
    final member = added.getOrElse((failure) => fail('$failure'));
    expect(member.userId, const Some(_UserId('u1')));
    expect(member.email, const Some('ann@example.com'));
    expect(member.phone, const None());
    expect(member.roles, {_Role.agent});
    expect(member.unknownRoles, {'auditor'});
    expect(member.isOwner, isFalse);
  });

  test('roles are replaced; a page of members has its cursor', () async {
    // Arrange
    final teams = _FakeTeams();
    final client = _teams(teams);

    // Act
    final updated = await client
        .updateRoles(
          const TeamId('team1'),
          membershipId: const MembershipId('m1'),
          roles: {_Role.owner},
        )
        .run();
    final page = await client.members(const TeamId('team1'), limit: 1).run();

    // Assert
    expect(updated.getOrElse((failure) => fail('$failure')).isOwner, isTrue);
    expect(teams.calls['updateMembership']![#roles], ['owner']);
    expect(
      page.getOrElse((failure) => fail('$failure')).nextCursor,
      const Some(MembershipId('m1')),
    );
  });

  test('the failures of teams are told apart', () async {
    // Arrange
    Future<Object?> run<E, T>(
      AppwriteException error,
      TaskEither<E, T> Function(ProjectTeams<_UserId, _Role, _Prefs>) call,
    ) async => (await call(
      _teams(_FakeTeams(error: error)),
    ).run()).getLeft().toNullable();

    // Act
    final taken = await run(
      AppwriteException('taken', 409, 'team_already_exists'),
      (teams) => teams.create(name: 'T'),
    );
    final missing = await run(
      AppwriteException('missing', 404, 'team_not_found'),
      (teams) => teams.get(const TeamId('t')),
    );
    final noMember = await run(
      AppwriteException('missing', 404, 'membership_not_found'),
      (teams) => teams.removeMember(
        const TeamId('t'),
        membershipId: const MembershipId('m'),
      ),
    );
    final again = await run(
      AppwriteException('again', 409, 'membership_already_confirmed'),
      (teams) => teams.addMember(
        const TeamId('t'),
        who: const NewTeamMember.user(_UserId('u1')),
      ),
    );
    final noUser = await run(
      AppwriteException('missing', 404, 'user_not_found'),
      (teams) => teams.addMember(
        const TeamId('t'),
        who: const NewTeamMember.user(_UserId('u9')),
      ),
    );
    final blank = await run(
      AppwriteException('blank', 400, 'general_argument_invalid'),
      (teams) => teams.rename(const TeamId('t'), name: ''),
    );
    final secret = await run(
      AppwriteException('secret', 401, 'team_invalid_secret'),
      (teams) => teams.confirmMembership(
        const TeamId('t'),
        membershipId: const MembershipId('m'),
        userId: const _UserId('u1'),
        secret: 'x',
      ),
    );

    // Assert
    expect(taken, isA<CreateProjectTeamAlreadyExists>());
    expect(missing, isA<GetProjectTeamNotFound>());
    expect(noMember, isA<DeleteProjectTeamNotFound>());
    expect(again, isA<AddTeamMemberAlreadyMember>());
    expect(noUser, isA<AddTeamMemberNotFound>());
    expect(blank, isA<UpdateProjectTeamRejected>());
    expect(secret, isA<ConfirmTeamMembershipInvalidSecret>());
  });
}
