import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockTeams extends Mock implements Teams {}

class _MockAccount extends Mock implements Account {}

class _MockRealtime extends Mock implements Realtime {}

extension type const _UserId(String value) implements Object {}

enum _Role implements TeamRoleValue {
  owner('owner'),
  agent('agent'),
  viewer('viewer');

  const _Role(this.value);

  @override
  final String value;
}

typedef _Prefs = ({String plan, String color});

const _date = '2026-01-02T03:04:05.000+00:00';

models.Team _team({
  String id = 't1',
  String name = 'Support',
  Map<String, dynamic> prefs = const {'plan': 'pro'},
}) => models.Team(
  $id: id,
  $createdAt: _date,
  $updatedAt: _date,
  name: name,
  total: 2,
  prefs: models.Preferences(data: prefs),
);

models.Membership _member({
  String id = 'm1',
  String userId = '',
  List<String> roles = const ['agent'],
  bool confirm = true,
}) => models.Membership(
  $id: id,
  $createdAt: _date,
  $updatedAt: _date,
  userId: userId,
  userName: '',
  userEmail: '',
  userPhone: '',
  teamId: 't1',
  teamName: 'Support',
  invited: _date,
  joined: confirm ? _date : '',
  confirm: confirm,
  mfa: false,
  userAccessedAt: '',
  roles: roles,
);

models.MembershipList _members(List<models.Membership> memberships) =>
    models.MembershipList(total: memberships.length, memberships: memberships);

L _left<L, R>(Either<L, R> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

R _right<L, R>(Either<L, R> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

AppwriteException _error(int code, String type, [String message = 'no']) =>
    AppwriteException(message, code, type, '{}');

void main() {
  late _MockTeams teams;
  late _MockAccount account;
  late AccountTeams<_UserId, _Role, _Prefs> client;

  setUp(() {
    teams = _MockTeams();
    account = _MockAccount();
    client = AccountTeams(
      teams: teams,
      account: account,
      toId: _UserId.new,
      roles: _Role.values,
      toPrefs: (prefs) => (
        plan: prefs['plan'] as String? ?? 'free',
        color: prefs['color'] as String? ?? '',
      ),
      fromPrefs: (prefs) => {
        'plan': prefs.plan,
        if (prefs.color.isNotEmpty) 'color': prefs.color,
      },
    );
  });

  group('a team', () {
    test('is read with its preferences', () async {
      // Arrange
      when(() => teams.get(teamId: 't1')).thenAnswer((_) async => _team());

      // Act
      final team = _right(await client.getTeam(const TeamId('t1')).run());

      // Assert
      expect(team.id, const TeamId('t1'));
      expect(team.name, 'Support');
      expect(team.memberCount, 2);
      expect(team.prefs, (plan: 'pro', color: ''));
      expect(team.createdAt, DateTime.utc(2026, 1, 2, 3, 4, 5));
      expect(team.unknownValues, isEmpty);
    });

    test('is created with an id of its own unless one is given', () async {
      // Arrange
      when(
        () => teams.create(
          teamId: any(named: 'teamId'),
          name: any(named: 'name'),
        ),
      ).thenAnswer((_) async => _team());

      // Act
      await client.createTeam(name: 'Support').run();
      await client
          .createTeam(name: 'Support', teamId: const Some(TeamId('mine')))
          .run();

      // Assert
      final ids = verify(
        () => teams.create(
          teamId: captureAny(named: 'teamId'),
          name: 'Support',
        ),
      ).captured;
      expect(ids.first, matches(RegExp(r'^[0-9a-f]{20}$')));
      expect(ids.last, 'mine');
    });

    test('with a name that is blank or too long, sends nothing', () async {
      for (final name in ['', '   ', 'x' * 129]) {
        expect(
          _left(await client.createTeam(name: name).run()),
          isA<CreateTeamInvalidName>(),
        );
        expect(
          _left(
            await client
                .renameTeam(teamId: const TeamId('t1'), name: name)
                .run(),
          ),
          isA<UpdateTeamInvalidName>(),
        );
      }
      verifyZeroInteractions(teams);
    });

    test('of a list is decoded one by one, with the cursor', () async {
      // Arrange
      when(
        () => teams.list(
          queries: any(named: 'queries'),
          search: any(named: 'search'),
        ),
      ).thenAnswer(
        (_) async => models.TeamList(
          total: 3,
          teams: [
            _team(),
            models.Team.fromMap({r'$id': 't2', 'prefs': <String, dynamic>{}}),
          ],
        ),
      );

      // Act
      final page = _right(
        await client
            .getTeams(
              search: const Some('sup'),
              limit: 2,
              after: const Some(TeamId('t0')),
            )
            .run(),
      );

      // Assert
      expect(page.items.map((team) => team.id), [const TeamId('t1')]);
      expect(page.failures.single.itemId, 't2');
      expect(page.total, const Some(3));
      expect(page.nextRowId, const Some('t2'));
      final queries =
          verify(
                () => teams.list(
                  queries: captureAny(named: 'queries'),
                  search: 'sup',
                ),
              ).captured.single
              as List<String>;
      expect(queries, [
        Query.limit(2),
        Query.cursorAfter('t0'),
      ]);
    });
  });

  group('the failures', () {
    test('of reading a team are told apart', () async {
      for (final (error, matcher) in [
        (_error(404, 'team_not_found'), isA<GetTeamNotFound>()),
        (_error(401, 'user_blocked'), isA<GetTeamBlocked>()),
        (
          _error(401, 'user_more_factors_required'),
          isA<GetTeamMfaRequired>(),
        ),
        (_error(401, 'general_unauthorized_scope'), isA<GetTeamNotSignedIn>()),
        (_error(429, 'general_rate_limit_exceeded'), isA<GetTeamRateLimited>()),
        (_error(503, 'general_server_error'), isA<GetTeamServerError>()),
        (_error(501, 'general_not_implemented'), isA<GetTeamUnexpected>()),
      ]) {
        // Arrange
        when(() => teams.get(teamId: 't1')).thenThrow(error);

        // Act
        final failure = _left(await client.getTeam(const TeamId('t1')).run());

        // Assert
        expect(failure, matcher, reason: error.type);
      }
    });

    test('of creating a team are told apart', () async {
      for (final (error, matcher) in [
        (_error(409, 'team_already_exists'), isA<CreateTeamAlreadyExists>()),
        (_error(400, 'general_argument_invalid'), isA<CreateTeamRejected>()),
        (
          _error(401, 'general_unauthorized_scope'),
          isA<CreateTeamNotSignedIn>(),
        ),
      ]) {
        when(
          () => teams.create(
            teamId: any(named: 'teamId'),
            name: any(named: 'name'),
          ),
        ).thenThrow(error);

        expect(
          _left(await client.createTeam(name: 'Support').run()),
          matcher,
          reason: error.type,
        );
      }
    });

    test('of changing a team: a member who is not an owner', () async {
      for (final (error, matcher) in [
        (_error(401, 'user_unauthorized'), isA<UpdateTeamForbidden>()),
        (_error(403, 'general_access_forbidden'), isA<UpdateTeamForbidden>()),
        (_error(404, 'team_not_found'), isA<UpdateTeamNotFound>()),
        (
          _error(401, 'general_unauthorized_scope'),
          isA<UpdateTeamNotSignedIn>(),
        ),
      ]) {
        when(
          () => teams.updateName(teamId: 't1', name: 'New'),
        ).thenThrow(error);

        expect(
          _left(
            await client
                .renameTeam(teamId: const TeamId('t1'), name: 'New')
                .run(),
          ),
          matcher,
          reason: error.type,
        );
      }
    });

    test('of deleting a team are told apart', () async {
      for (final (error, matcher) in [
        (_error(401, 'user_unauthorized'), isA<DeleteTeamForbidden>()),
        (_error(404, 'team_not_found'), isA<DeleteTeamNotFound>()),
      ]) {
        when(() => teams.delete(teamId: 't1')).thenThrow(error);

        expect(
          _left(await client.deleteTeam(const TeamId('t1')).run()),
          matcher,
          reason: error.type,
        );
      }
    });

    test('of reading members are told apart', () async {
      for (final (error, matcher) in [
        (_error(404, 'team_not_found'), isA<GetTeamMembersTeamNotFound>()),
        (
          _error(404, 'membership_not_found'),
          isA<GetTeamMembersMemberNotFound>(),
        ),
        (
          _error(404, 'team_membership_mismatch'),
          isA<GetTeamMembersMemberNotFound>(),
        ),
      ]) {
        when(
          () => teams.getMembership(teamId: 't1', membershipId: 'm1'),
        ).thenThrow(error);

        expect(
          _left(
            await client
                .getMember(
                  teamId: const TeamId('t1'),
                  membershipId: const MembershipId('m1'),
                )
                .run(),
          ),
          matcher,
          reason: error.type,
        );
      }
    });

    test('of inviting are told apart', () async {
      for (final (error, matcher) in [
        (_error(401, 'user_unauthorized'), isA<InviteToTeamForbidden>()),
        (
          _error(409, 'membership_already_confirmed'),
          isA<InviteToTeamAlreadyMember>(),
        ),
        (
          _error(409, 'membership_already_exists'),
          isA<InviteToTeamAlreadyMember>(),
        ),
        (_error(404, 'user_not_found'), isA<InviteToTeamUserNotFound>()),
        (_error(404, 'team_not_found'), isA<InviteToTeamTeamNotFound>()),
        (
          _error(503, 'general_smtp_disabled'),
          isA<InviteToTeamEmailUnavailable>(),
        ),
        (
          _error(503, 'general_phone_disabled'),
          isA<InviteToTeamSmsUnavailable>(),
        ),
        (
          _error(400, 'user_count_exceeded'),
          isA<InviteToTeamUserLimitReached>(),
        ),
        (
          _error(
            400,
            'general_argument_invalid',
            'Invalid `url` param: URL host must be one of: localhost',
          ),
          isA<InviteToTeamUrlNotAllowed>(),
        ),
        (
          _error(400, 'general_argument_invalid', 'Invalid `name` param'),
          isA<InviteToTeamRejected>(),
        ),
        (
          _error(429, 'general_rate_limit_exceeded'),
          isA<InviteToTeamRateLimited>(),
        ),
      ]) {
        when(
          () => teams.createMembership(
            teamId: 't1',
            roles: ['agent'],
            email: 'bo@example.com',
            url: 'app://join',
          ),
        ).thenThrow(error);

        expect(
          _left(
            await client
                .inviteByEmail(
                  teamId: const TeamId('t1'),
                  email: 'bo@example.com',
                  roles: {_Role.agent},
                  returnTo: Uri.parse('app://join'),
                )
                .run(),
          ),
          matcher,
          reason: '${error.type} ${error.message}',
        );
      }
    });

    test('of leaving are told apart', () async {
      for (final (error, matcher) in [
        (_error(404, 'team_not_found'), isA<LeaveTeamNotMember>()),
        (
          _error(400, 'membership_deletion_prohibited'),
          isA<LeaveTeamLastOwner>(),
        ),
      ]) {
        when(
          () => account.listMemberships(queries: any(named: 'queries')),
        ).thenAnswer((_) async => _members([_member()]));
        when(
          () => teams.deleteMembership(teamId: 't1', membershipId: 'm1'),
        ).thenThrow(error);

        expect(
          _left(await client.leaveTeam(const TeamId('t1')).run()),
          matcher,
          reason: error.type,
        );
      }
    });
  });

  group('a member', () {
    test('of another account shows no account', () async {
      // Arrange
      when(
        () => teams.getMembership(teamId: 't1', membershipId: 'm1'),
      ).thenAnswer(
        (_) async => _member(roles: ['owner', 'agent', 'support-lead']),
      );

      // Act
      final member = _right(
        await client
            .getMember(
              teamId: const TeamId('t1'),
              membershipId: const MembershipId('m1'),
            )
            .run(),
      );

      // Assert
      expect(member.userId, const Option<_UserId>.none());
      expect(member.name, const Option<String>.none());
      expect(member.email, const Option<String>.none());
      expect(member.roles, {_Role.owner, _Role.agent});
      expect(member.unknownRoles, {'support-lead'});
      expect(member.isOwner, isTrue);
      expect(member.joinedAt, Some(DateTime.utc(2026, 1, 2, 3, 4, 5)));
    });

    test('invited and not there yet has not joined', () async {
      // Arrange
      when(
        () => teams.getMembership(teamId: 't1', membershipId: 'm1'),
      ).thenAnswer((_) async => _member(userId: 'u2', confirm: false));

      // Act
      final member = _right(
        await client
            .getMember(
              teamId: const TeamId('t1'),
              membershipId: const MembershipId('m1'),
            )
            .run(),
      );

      // Assert
      expect(member.userId, const Some(_UserId('u2')));
      expect(member.isConfirmed, isFalse);
      expect(member.isOwner, isFalse);
      expect(member.joinedAt, const Option<DateTime>.none());
    });

    test('of a page is read after the cursor', () async {
      // Arrange
      when(
        () => teams.listMemberships(
          teamId: 't1',
          queries: any(named: 'queries'),
        ),
      ).thenAnswer((_) async => _members([_member(), _member(id: 'm2')]));

      // Act
      final page = _right(
        await client
            .getMembers(
              teamId: const TeamId('t1'),
              limit: 2,
              after: const Some(MembershipId('m0')),
            )
            .run(),
      );

      // Assert
      expect(page.items.map((member) => member.id), [
        const MembershipId('m1'),
        const MembershipId('m2'),
      ]);
      expect(page.nextCursor, const Some(MembershipId('m2')));
      expect(
        verify(
          () => teams.listMemberships(
            teamId: 't1',
            queries: captureAny(named: 'queries'),
          ),
        ).captured.single,
        [Query.limit(2), Query.cursorAfter('m0')],
      );
    });
  });

  group('the memberships of the account', () {
    test('are listed with the roles in each', () async {
      // Arrange
      when(
        () => account.listMemberships(queries: any(named: 'queries')),
      ).thenAnswer(
        (_) async => _members([
          _member(userId: 'u1', roles: ['owner', 'agent']),
          _member(id: 'm2', userId: 'u1', confirm: false, roles: ['boss']),
        ]),
      );

      // Act
      final memberships = _right(
        await client.getMemberships().run(),
      ).items;

      // Assert
      expect(memberships.first.id, const MembershipId('m1'));
      expect(memberships.first.userId, const _UserId('u1'));
      expect(memberships.first.teamId, const TeamId('t1'));
      expect(memberships.first.teamName, 'Support');
      expect(memberships.first.roles, {_Role.owner, _Role.agent});
      expect(memberships.first.isOwner, isTrue);
      expect(memberships.first.isConfirmed, isTrue);
      expect(memberships.last.roles, isEmpty);
      expect(memberships.last.unknownRoles, {'boss'});
      expect(memberships.last.isConfirmed, isFalse);
      expect(memberships.last.joinedAt, const Option<DateTime>.none());
    });

    test('a guest is told nobody is signed in', () async {
      // Arrange
      when(
        () => account.listMemberships(queries: any(named: 'queries')),
      ).thenThrow(_error(401, 'general_unauthorized_scope'));

      // Act
      final failure = _left(await client.getMemberships().run());

      // Assert
      expect(failure, isA<GetMembershipsNotSignedIn>());
    });

    test('of a page are read after the cursor', () async {
      // Arrange
      when(
        () => account.listMemberships(queries: any(named: 'queries')),
      ).thenAnswer((_) async => _members([_member(), _member(id: 'm2')]));

      // Act
      final page = _right(
        await client
            .getMemberships(limit: 2, after: const Some(MembershipId('m0')))
            .run(),
      );

      // Assert
      expect(page.nextCursor, const Some(MembershipId('m2')));
      expect(
        verify(
          () => account.listMemberships(queries: captureAny(named: 'queries')),
        ).captured.single,
        [Query.limit(2), Query.cursorAfter('m0')],
      );
    });

    test('a query the server does not take is rejected', () async {
      // Arrange
      when(
        () => account.listMemberships(queries: any(named: 'queries')),
      ).thenThrow(_error(400, 'general_query_invalid', 'Invalid query'));

      // Act
      final failure = _left(await client.getMemberships(limit: 0).run());

      // Assert
      expect(
        failure,
        isA<GetMembershipsRejected>().having(
          (failure) => failure.message,
          'message',
          const Some('Invalid query'),
        ),
      );
    });
  });

  group('an invitation', () {
    test('without roles or an absolute address sends nothing', () async {
      // Act
      final noRoles = _left(
        await client
            .inviteUser(
              teamId: const TeamId('t1'),
              userId: const _UserId('u2'),
              roles: {},
              returnTo: Uri.parse('app://join'),
            )
            .run(),
      );
      final relative = _left(
        await client
            .inviteByPhone(
              teamId: const TeamId('t1'),
              phone: '+15550100',
              roles: {_Role.agent},
              returnTo: Uri.parse('/join'),
            )
            .run(),
      );

      // Assert
      expect(noRoles, isA<InviteToTeamNoRoles>());
      expect(relative, isA<InviteToTeamUrlNotAllowed>());
      verifyZeroInteractions(teams);
    });

    test('of an account sends its id, the roles and the address', () async {
      // Arrange
      when(
        () => teams.createMembership(
          teamId: any(named: 'teamId'),
          roles: any(named: 'roles'),
          userId: any(named: 'userId'),
          url: any(named: 'url'),
        ),
      ).thenAnswer((_) async => _member(userId: 'u2', confirm: false));

      // Act
      final member = _right(
        await client
            .inviteUser(
              teamId: const TeamId('t1'),
              userId: const _UserId('u2'),
              roles: {_Role.viewer},
              returnTo: Uri.parse('app://join'),
            )
            .run(),
      );

      // Assert
      expect(member.isConfirmed, isFalse);
      verify(
        () => teams.createMembership(
          teamId: 't1',
          roles: ['viewer'],
          userId: 'u2',
          url: 'app://join',
        ),
      ).called(1);
    });

    test('by email can name the account it creates', () async {
      // Arrange
      when(
        () => teams.createMembership(
          teamId: any(named: 'teamId'),
          roles: any(named: 'roles'),
          email: any(named: 'email'),
          url: any(named: 'url'),
          name: any(named: 'name'),
        ),
      ).thenAnswer((_) async => _member(confirm: false));

      // Act
      await client
          .inviteByEmail(
            teamId: const TeamId('t1'),
            email: 'bo@example.com',
            roles: {_Role.agent},
            returnTo: Uri.parse('app://join'),
            name: const Some('Bo'),
          )
          .run();

      // Assert
      verify(
        () => teams.createMembership(
          teamId: 't1',
          roles: ['agent'],
          email: 'bo@example.com',
          url: 'app://join',
          name: 'Bo',
        ),
      ).called(1);
    });

    group('in a link', () {
      test('is read when all four parts are there', () {
        // Act
        final invitation = TeamInvitation.parse(
          Uri.parse(
            'app://join?teamId=t1&membershipId=m1&userId=u2&secret=s3',
          ),
        );

        // Assert
        final read = invitation.getOrElse(() => fail('not read'));
        expect(read.teamId, const TeamId('t1'));
        expect(read.membershipId, const MembershipId('m1'));
        expect(read.userId, 'u2');
        expect(read.secret, 's3');
        expect(read.toString(), isNot(contains('s3')));
      });

      test('is not there when a part is missing or empty', () {
        for (final link in [
          'app://join',
          'app://join?teamId=t1&membershipId=m1&userId=u2',
          'app://join?teamId=t1&membershipId=m1&userId=u2&secret=',
          'app://join?userId=u2&secret=s3',
        ]) {
          expect(
            TeamInvitation.parse(Uri.parse(link)),
            isA<None>(),
            reason: link,
          );
        }
      });
    });
  });

  group('the last owner', () {
    void owners(List<models.Membership> page, [List<models.Membership>? next]) {
      var calls = 0;
      when(
        () => teams.listMemberships(
          teamId: 't1',
          queries: any(named: 'queries'),
        ),
      ).thenAnswer(
        (_) async => calls++ == 0 ? _members(page) : _members(next!),
      );
    }

    test('is not looked for when the roles keep owner', () async {
      // Arrange
      when(
        () => teams.updateMembership(
          teamId: 't1',
          membershipId: 'm1',
          roles: ['owner', 'agent'],
        ),
      ).thenAnswer((_) async => _member(roles: ['owner', 'agent']));

      // Act
      final member = _right(
        await client
            .updateMemberRoles(
              teamId: const TeamId('t1'),
              membershipId: const MembershipId('m1'),
              roles: {_Role.owner, _Role.agent},
            )
            .run(),
      );

      // Assert
      expect(member.roles, {_Role.owner, _Role.agent});
      verifyNever(
        () => teams.getMembership(
          teamId: any(named: 'teamId'),
          membershipId: any(named: 'membershipId'),
        ),
      );
    });

    test('is not looked for further when the member is no owner', () async {
      // Arrange
      when(
        () => teams.getMembership(teamId: 't1', membershipId: 'm1'),
      ).thenAnswer((_) async => _member());
      when(
        () => teams.deleteMembership(teamId: 't1', membershipId: 'm1'),
      ).thenAnswer((_) async => null);

      // Act
      final done = await client
          .removeMember(
            teamId: const TeamId('t1'),
            membershipId: const MembershipId('m1'),
          )
          .run();

      // Assert
      expect(done, const Right<RemoveTeamMemberException, Unit>(unit));
      verifyNever(
        () => teams.listMemberships(
          teamId: any(named: 'teamId'),
          queries: any(named: 'queries'),
        ),
      );
    });

    test('cannot lose the role, and nothing is changed', () async {
      // Arrange
      when(
        () => teams.getMembership(teamId: 't1', membershipId: 'm1'),
      ).thenAnswer((_) async => _member(roles: ['owner']));
      owners([
        _member(roles: ['owner']),
        _member(id: 'm2', roles: ['owner'], confirm: false),
        _member(id: 'm3'),
      ]);
      when(
        () => account.listMemberships(queries: any(named: 'queries')),
      ).thenAnswer(
        (_) async => _members([
          _member(roles: ['owner']),
        ]),
      );

      // Act
      final failure = _left(
        await client
            .updateMemberRoles(
              teamId: const TeamId('t1'),
              membershipId: const MembershipId('m1'),
              roles: {_Role.agent},
            )
            .run(),
      );

      // Assert
      expect(failure, isA<UpdateTeamMemberRolesLastOwner>());
      verifyNever(
        () => teams.updateMembership(
          teamId: any(named: 'teamId'),
          membershipId: any(named: 'membershipId'),
          roles: any(named: 'roles'),
        ),
      );
    });

    test('of somebody else is left to the server to refuse', () async {
      // Arrange
      when(
        () => teams.getMembership(teamId: 't1', membershipId: 'm1'),
      ).thenAnswer((_) async => _member(roles: ['owner']));
      owners([
        _member(roles: ['owner']),
        _member(id: 'm3'),
      ]);
      when(
        () => account.listMemberships(queries: any(named: 'queries')),
      ).thenAnswer((_) async => _members([_member(id: 'm3')]));
      when(
        () => teams.updateMembership(
          teamId: 't1',
          membershipId: 'm1',
          roles: ['agent'],
        ),
      ).thenThrow(_error(401, 'user_unauthorized'));

      // Act
      final failure = _left(
        await client
            .updateMemberRoles(
              teamId: const TeamId('t1'),
              membershipId: const MembershipId('m1'),
              roles: {_Role.agent},
            )
            .run(),
      );

      // Assert
      expect(failure, isA<UpdateTeamMemberRolesForbidden>());
      expect(
        verify(
          () => account.listMemberships(queries: captureAny(named: 'queries')),
        ).captured.single,
        [Query.equal('teamId', 't1')],
      );
    });

    test('is found on a later page', () async {
      // Arrange
      when(
        () => teams.getMembership(teamId: 't1', membershipId: 'm1'),
      ).thenAnswer((_) async => _member(roles: ['owner']));
      owners(
        [
          _member(roles: ['owner']),
          for (var i = 0; i < 99; i++) _member(id: 'x$i'),
        ],
        [
          _member(id: 'm9', roles: ['owner']),
        ],
      );
      when(
        () => teams.deleteMembership(teamId: 't1', membershipId: 'm1'),
      ).thenAnswer((_) async => null);

      // Act
      final done = await client
          .removeMember(
            teamId: const TeamId('t1'),
            membershipId: const MembershipId('m1'),
          )
          .run();

      // Assert
      expect(done.isRight(), isTrue);
      final queries = verify(
        () => teams.listMemberships(
          teamId: 't1',
          queries: captureAny(named: 'queries'),
        ),
      ).captured;
      expect(queries.last, [Query.limit(100), Query.cursorAfter('x98')]);
    });

    test('cannot leave', () async {
      // Arrange
      when(
        () => account.listMemberships(queries: any(named: 'queries')),
      ).thenAnswer(
        (_) async => _members([
          _member(userId: 'u1', roles: ['owner']),
        ]),
      );
      owners([
        _member(userId: 'u1', roles: ['owner']),
      ]);

      // Act
      final failure = _left(await client.leaveTeam(const TeamId('t1')).run());

      // Assert
      expect(failure, isA<LeaveTeamLastOwner>());
      verifyNever(
        () => teams.deleteMembership(
          teamId: any(named: 'teamId'),
          membershipId: any(named: 'membershipId'),
        ),
      );
    });

    test('is not there when the account is not a member', () async {
      // Arrange
      when(
        () => account.listMemberships(queries: any(named: 'queries')),
      ).thenAnswer((_) async => _members([]));

      // Act
      final failure = _left(await client.leaveTeam(const TeamId('t1')).run());

      // Assert
      expect(failure, isA<LeaveTeamNotMember>());
      expect(
        verify(
          () => account.listMemberships(queries: captureAny(named: 'queries')),
        ).captured.single,
        [Query.equal('teamId', 't1')],
      );
    });
  });

  group('the preferences of a team', () {
    test('write only what the change changed, and keep the rest', () async {
      // Arrange
      when(() => teams.getPrefs(teamId: 't1')).thenAnswer(
        (_) async => models.Preferences(
          data: {'plan': 'free', 'color': 'red', 'later': 1},
        ),
      );
      when(
        () => teams.updatePrefs(
          teamId: 't1',
          prefs: any(named: 'prefs'),
        ),
      ).thenAnswer(
        (invocation) async => models.Preferences(
          data: Map<String, dynamic>.from(
            invocation.namedArguments[#prefs] as Map,
          ),
        ),
      );

      // Act
      final prefs = _right(
        await client
            .updateTeamPrefs(
              const TeamId('t1'),
              (prefs) => (plan: 'pro', color: prefs.color),
            )
            .run(),
      );

      // Assert
      expect(prefs, (plan: 'pro', color: 'red'));
      verify(
        () => teams.updatePrefs(
          teamId: 't1',
          prefs: {'plan': 'pro', 'color': 'red', 'later': 1},
        ),
      ).called(1);
    });

    test('that do not change are not written', () async {
      // Arrange
      when(
        () => teams.getPrefs(teamId: 't1'),
      ).thenAnswer((_) async => models.Preferences(data: {'plan': 'pro'}));

      // Act
      final prefs = _right(
        await client.updateTeamPrefs(const TeamId('t1'), (p) => p).run(),
      );

      // Assert
      expect(prefs, (plan: 'pro', color: ''));
      verifyNever(
        () => teams.updatePrefs(
          teamId: any(named: 'teamId'),
          prefs: any(named: 'prefs'),
        ),
      );
    });

    test('changed at once are changed one after another', () async {
      // Arrange
      var stored = <String, dynamic>{'plan': 'free'};
      final firstRead = Completer<void>();
      var reads = 0;
      when(() => teams.getPrefs(teamId: 't1')).thenAnswer((_) async {
        // What the server has when the read arrives, not when it answers.
        final read = models.Preferences(data: Map.of(stored));
        if (reads++ == 0) await firstRead.future;
        return read;
      });
      when(
        () => teams.updatePrefs(
          teamId: 't1',
          prefs: any(named: 'prefs'),
        ),
      ).thenAnswer((invocation) async {
        stored = Map<String, dynamic>.from(
          invocation.namedArguments[#prefs] as Map,
        );
        return models.Preferences(data: Map.of(stored));
      });

      // Act
      final plan = client
          .updateTeamPrefs(
            const TeamId('t1'),
            (p) => (plan: 'pro', color: p.color),
          )
          .run();
      final color = client
          .updateTeamPrefs(
            const TeamId('t1'),
            (p) => (plan: p.plan, color: 'blue'),
          )
          .run();
      firstRead.complete();
      await Future.wait([plan, color]);

      // Assert
      expect(stored, {'plan': 'pro', 'color': 'blue'});
    });

    test('a member who is not an owner cannot change', () async {
      // Arrange
      when(
        () => teams.getPrefs(teamId: 't1'),
      ).thenAnswer((_) async => models.Preferences(data: {'plan': 'pro'}));
      when(
        () => teams.updatePrefs(
          teamId: 't1',
          prefs: any(named: 'prefs'),
        ),
      ).thenThrow(_error(401, 'user_unauthorized'));

      // Act
      final failure = _left(
        await client
            .updateTeamPrefs(
              const TeamId('t1'),
              (p) => (plan: 'free', color: p.color),
            )
            .run(),
      );

      // Assert
      expect(failure, isA<UpdateTeamForbidden>());
      expect(failure, isA<ForbiddenFailure>());
    });
  });

  group('watching', () {
    late _MockRealtime realtime;
    late StreamController<RealtimeMessage> source;
    late List<List<Object>> channels;

    // As the server sends them: a team with its preferences as they are,
    // the preferences alone when they change, a membership without the
    // account behind it.
    const team = {
      r'$id': 't1',
      r'$createdAt': _date,
      r'$updatedAt': _date,
      'name': 'Support',
      'total': 1,
      'prefs': {'plan': 'pro'},
    };
    Map<String, dynamic> membership({String teamId = 't1'}) => {
      r'$id': 'm1',
      r'$createdAt': _date,
      r'$updatedAt': _date,
      'teamId': teamId,
      'teamName': 'Support',
      'invited': _date,
      'joined': _date,
      'confirm': true,
      'roles': ['agent', 'auditor'],
    };

    RealtimeMessage message(
      List<String> events,
      Map<String, dynamic> payload,
    ) => RealtimeMessage(
      events: events,
      payload: payload,
      channels: const [],
      timestamp: '',
    );

    setUp(() {
      realtime = _MockRealtime();
      source = StreamController<RealtimeMessage>.broadcast();
      channels = [];
      when(
        () => realtime.subscribe(any(), queries: any(named: 'queries')),
      ).thenAnswer((invocation) {
        channels.add(invocation.positionalArguments.first as List<Object>);
        return RealtimeSubscription(
          close: () async {},
          unsubscribe: () async {},
          update: ({channels, queries}) async {},
          channels: const [],
          queries: const [],
          controller: source,
        );
      });
    });

    Future<List<T>> collect<T>(
      Stream<T> stream,
      List<RealtimeMessage> sent,
    ) async {
      final got = <T>[];
      final listening = stream.listen(got.add);
      await pumpEventQueue();
      sent.forEach(source.add);
      await pumpEventQueue();
      await listening.cancel();
      return got;
    }

    test('turns the messages of teams into typed events', () async {
      // Act
      final got = await collect(client.watchTeams(realtime: realtime), [
        message(['teams.t1.create', 'teams.t1', 'teams.*.create'], team),
        message(['teams.t1.update', 'teams.t1'], {...team, 'name': 'Help'}),
        message(
          ['teams.t1.update.prefs', 'teams.t1.update', 'teams.t1'],
          {'plan': 'free', 'color': 'red'},
        ),
        message(['teams.t1.delete', 'teams.t1'], team),
      ]);

      // Assert
      expect(channels.single, ['teams']);
      final events = got.map(_right).toList();
      expect(
        events[0],
        isA<TeamCreated<_Prefs>>()
            .having((e) => e.team.id, 'id', const TeamId('t1'))
            .having((e) => e.team.prefs.plan, 'plan', 'pro'),
      );
      expect(
        events[1],
        isA<TeamUpdated<_Prefs>>().having((e) => e.team.name, 'name', 'Help'),
      );
      expect(
        events[2],
        isA<TeamPrefsUpdated<_Prefs>>()
            .having((e) => e.teamId, 'teamId', const TeamId('t1'))
            .having((e) => e.prefs, 'prefs', (plan: 'free', color: 'red')),
      );
      expect(
        events[3],
        isA<TeamDeleted<_Prefs>>().having(
          (e) => e.id,
          'id',
          const TeamId('t1'),
        ),
      );
    });

    test(
      'reads the id of a team with dots out of its preferences event',
      () async {
        // Act
        final got = await collect(
          client.watchTeams(
            realtime: realtime,
            teamId: const Some(TeamId('a.b')),
          ),
          [
            message(
              [
                'teams.a.b.update.prefs',
                'teams.a.b.update',
                'teams.*.update.prefs',
              ],
              {'plan': 'pro'},
            ),
          ],
        );

        // Assert
        expect(channels.single, ['teams.a.b']);
        expect(
          _right(got.single),
          isA<TeamPrefsUpdated<_Prefs>>().having(
            (e) => e.teamId,
            'teamId',
            const TeamId('a.b'),
          ),
        );
      },
    );

    test('reports a team that cannot be read and keeps going', () async {
      // Act
      final got = await collect(client.watchTeams(realtime: realtime), [
        message(['teams.t1.update'], {...team, r'$createdAt': 'yesterday'}),
        message(['teams.t1.update'], team),
      ]);

      // Assert
      expect(_left(got[0]), isA<WatchMalformed>());
      expect(_right(got[1]), isA<TeamUpdated<_Prefs>>());
    });

    test('gives the members of one team, with the roles of the spec', () async {
      // Act
      final got = await collect(
        client.watchMembers(realtime: realtime, teamId: const TeamId('t1')),
        [
          message(['teams.t2.memberships.m1.create'], membership(teamId: 't2')),
          message(['teams.t1.memberships.m1.create'], membership()),
          message(['teams.t1.memberships.m1.update'], membership()),
          message([
            'teams.t1.memberships.m1.update.status',
            'teams.t1.memberships.m1.update',
          ], membership()),
          message(['teams.t1.memberships.m1.delete'], membership()),
        ],
      );

      // Assert
      expect(channels.single, ['memberships']);
      final events = got.map(_right).toList();
      expect(events, hasLength(4));
      expect(
        events[0],
        isA<TeamMemberAdded<_UserId, _Role>>()
            .having((e) => e.member.id, 'id', const MembershipId('m1'))
            .having((e) => e.member.userId, 'userId', const None())
            .having((e) => e.member.roles, 'roles', {_Role.agent})
            .having((e) => e.member.unknownRoles, 'unknown', {'auditor'}),
      );
      expect(events[1], isA<TeamMemberUpdated<_UserId, _Role>>());
      expect(events[2], isA<TeamMemberUpdated<_UserId, _Role>>());
      expect(
        events[3],
        isA<TeamMemberRemoved<_UserId, _Role>>().having(
          (e) => e.id,
          'id',
          const MembershipId('m1'),
        ),
      );
    });
  });
}
