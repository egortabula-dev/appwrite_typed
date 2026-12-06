// Checks the teams client against a real Appwrite server: a team, its
// preferences, its members and their roles, the guard of the last owner and
// the invitations.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates three accounts:
// an owner, a member and one to invite, and deletes them and the team
// afterwards.
//
// The server lets one address send 10 invitations an hour, for all the
// accounts together. This file sends three; a scenario that runs into the
// limit is skipped, not failed.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

/// Thrown out of a scenario the server refused for its rate limit.
class _Limited implements Exception {
  const _Limited();
}

bool _isLimit(Object? failure) =>
    '${failure.runtimeType}'.endsWith('RateLimited');

T _right<L, T>(Either<L, T> result) => result.getOrElse(
  (l) =>
      _isLimit(l) ? throw const _Limited() : fail('expected a success, got $l'),
);

L _left<L, T>(Either<L, T> result) => switch (result.swap().getOrElse(
  (r) => fail('expected a failure, got $r'),
)) {
  final failure when _isLimit(failure) => throw const _Limited(),
  final failure => failure,
};

void _scenario(String description, Future<void> Function() body) =>
    test(description, () async {
      try {
        await body();
      } on _Limited {
        markTestSkipped('the server limits how often this can be asked');
      }
    });

const _endpoint = 'https://appwrite.egortabula.dev/v1';

/// A platform of the project: the server sends the invitations to it.
final Uri _returnTo = Uri.parse('appwrite-callback-testproject://join');

Future<(int, Object?)> _asServer(
  String method,
  String path,
  String apiKey, {
  Map<String, dynamic>? body,
}) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(method, Uri.parse('$_endpoint$path'));
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', apiKey)
      ..contentType = ContentType.json;
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    return (response.statusCode, text.isEmpty ? null : jsonDecode(text));
  } finally {
    client.close();
  }
}

/// One user on one device: the auth client and the teams client share a
/// session.
final class _Device {
  _Device() : this._(Client().setEndpoint(_endpoint).setProject('testproject'));

  _Device._(Client client)
    : auth = AuthClient(
        account: Account(client),
        realtime: Realtime(client),
        teams: Teams(client),
      ),
      teams = TeamsClient(teams: Teams(client), account: Account(client));

  final AuthClient auth;
  final TeamsClient teams;
}

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  final run = DateTime.now().millisecondsSinceEpoch;
  final teamId = TeamId('team-$run');
  const password = 'first-Passw0rd';
  final ids = {
    for (final who in ['owner', 'member', 'invitee'])
      who: AuthUserId('$who-$run'),
  };
  final owner = _Device();
  final member = _Device();
  final invitee = _Device();
  late MembershipId ownership;
  late MembershipId membership;
  // None while the server limits the invitations: what needs one is skipped.
  MembershipId? invitation;

  setUpAll(() async {
    for (final MapEntry(key: who, value: id) in ids.entries) {
      final (status, _) = await _asServer(
        'POST',
        '/users',
        apiKey,
        body: {
          'userId': id.value,
          'email': 'test-$who-$run@example.com',
          'password': password,
          'name': who,
        },
      );
      expect(status, 201);
    }
    for (final (device, who) in [
      (owner, 'owner'),
      (member, 'member'),
      (invitee, 'invitee'),
    ]) {
      _right(
        await device.auth
            .signInWithEmailPassword(
              email: 'test-$who-$run@example.com',
              password: password,
            )
            .run(),
      );
    }
  });

  tearDownAll(() async {
    await _asServer('DELETE', '/teams/${teamId.value}', apiKey);
    for (final id in ids.values) {
      await _asServer('DELETE', '/users/${id.value}', apiKey);
    }
    for (final device in [owner, member, invitee]) {
      await device.auth.close();
    }
  });

  _scenario('a team is created with the creator as its owner', () async {
    final team = _right(
      await owner.teams
          .createTeam(name: 'Live team $run', teamId: Some(teamId))
          .run(),
    );

    expect(team.id, teamId);
    expect(team.name, 'Live team $run');
    expect(team.memberCount, 1);
    expect(team.prefs.plan, const KnownValue(TeamPlan.free));

    final members = _right(
      await owner.teams.getMembers(teamId: teamId).run(),
    ).items;
    final own = members.single;
    expect(own.userId, Some(ids['owner']!));
    expect(own.roles, {TeamRole.owner});
    expect(own.isOwner, isTrue);
    expect(own.isConfirmed, isTrue);
    ownership = own.id;
  });

  _scenario('a taken id and a blank name are refused', () async {
    expect(
      _left(
        await owner.teams.createTeam(name: 'Again', teamId: Some(teamId)).run(),
      ),
      isA<CreateTeamAlreadyExists>(),
    );
    expect(
      _left(await owner.teams.createTeam(name: '  ').run()),
      isA<CreateTeamInvalidName>(),
    );
  });

  _scenario(
    'a member added by a server sees the team, not the others',
    () async {
      final (status, added) = await _asServer(
        'POST',
        '/teams/${teamId.value}/memberships',
        apiKey,
        body: {
          'userId': ids['member']!.value,
          'roles': ['agent'],
        },
      );
      expect(status, 201);
      membership = MembershipId(
        (added! as Map<String, dynamic>)[r'$id'] as String,
      );

      final team = _right(await member.teams.getTeam(teamId).run());
      expect(team.name, 'Live team $run');

      final seen = _right(
        await owner.teams
            .getMember(teamId: teamId, membershipId: membership)
            .run(),
      );
      expect(seen.roles, {TeamRole.agent});
      expect(seen.isOwner, isFalse);
      // The server shows the account behind a membership to its holder only.
      expect(seen.userId, const Option<AuthUserId>.none());
      expect(seen.email, const Option<String>.none());
    },
  );

  _scenario('the teams of the account are listed and searched', () async {
    final page = _right(
      await owner.teams.getTeams(search: Some('Live team $run')).run(),
    );

    expect(page.items.map((team) => team.id), [teamId]);
    expect(page.total, const Some(1));

    final memberships = _right(await member.teams.getMemberships().run());
    final mine = memberships.items.singleWhere((m) => m.teamId == teamId);
    expect(mine.userId, ids['member']);
    expect(mine.roles, {TeamRole.agent});
    expect(mine.isConfirmed, isTrue);
  });

  _scenario('an outsider does not find the team', () async {
    expect(
      _left(await invitee.teams.getTeam(teamId).run()),
      isA<GetTeamNotFound>(),
    );
    expect(
      _left(await invitee.teams.leaveTeam(teamId).run()),
      isA<LeaveTeamNotMember>(),
    );
  });

  _scenario('a member who is not an owner cannot manage the team', () async {
    expect(
      _left(
        await member.teams.renameTeam(teamId: teamId, name: 'Mine').run(),
      ),
      isA<UpdateTeamForbidden>(),
    );
    expect(
      _left(await member.teams.deleteTeam(teamId).run()),
      isA<DeleteTeamForbidden>(),
    );
    expect(
      _left(
        await member.teams
            .updateMemberRoles(
              teamId: teamId,
              membershipId: ownership,
              roles: {TeamRole.viewer},
            )
            .run(),
      ),
      isA<UpdateTeamMemberRolesForbidden>(),
    );
  });

  _scenario('the owner renames the team', () async {
    final team = _right(
      await owner.teams.renameTeam(teamId: teamId, name: 'Renamed $run').run(),
    );

    expect(team.name, 'Renamed $run');
  });

  _scenario(
    'the preferences change what the call changes and keep the rest',
    () async {
      // A newer build has written a preference this one does not know.
      final (status, _) = await _asServer(
        'PUT',
        '/teams/${teamId.value}/prefs',
        apiKey,
        body: {
          'prefs': {'plan': 'free', 'later': 1},
        },
      );
      expect(status, 200);

      final prefs = _right(
        await owner.teams
            .updateTeamPrefs(
              teamId,
              (prefs) => prefs.copyWith(
                plan: const KnownValue(TeamPlan.pro),
                color: const Some('red'),
              ),
            )
            .run(),
      );

      expect(prefs.plan, const KnownValue(TeamPlan.pro));
      expect(prefs.color, const Some('red'));
      expect(_right(await member.teams.getTeamPrefs(teamId).run()), prefs);
      final (_, stored) = await _asServer(
        'GET',
        '/teams/${teamId.value}/prefs',
        apiKey,
      );
      expect(stored, {'plan': 'pro', 'later': 1, 'color': 'red'});
      expect(
        _left(
          await member.teams
              .updateTeamPrefs(teamId, (prefs) => prefs.copyWith(color: none()))
              .run(),
        ),
        isA<UpdateTeamForbidden>(),
      );
    },
  );

  _scenario('the last owner keeps the role and cannot leave', () async {
    expect(
      _left(
        await owner.teams
            .updateMemberRoles(
              teamId: teamId,
              membershipId: ownership,
              roles: {TeamRole.agent},
            )
            .run(),
      ),
      isA<UpdateTeamMemberRolesLastOwner>(),
    );
    expect(
      _left(await owner.teams.leaveTeam(teamId).run()),
      isA<LeaveTeamLastOwner>(),
    );
    expect(
      _left(
        await owner.teams
            .removeMember(teamId: teamId, membershipId: ownership)
            .run(),
      ),
      isA<RemoveTeamMemberLastOwner>(),
    );
  });

  _scenario('with a second owner, one owner can leave', () async {
    final promoted = _right(
      await owner.teams
          .updateMemberRoles(
            teamId: teamId,
            membershipId: membership,
            roles: {TeamRole.owner, TeamRole.agent},
          )
          .run(),
    );
    expect(promoted.isOwner, isTrue);

    _right(await member.teams.leaveTeam(teamId).run());

    expect(
      _right(await member.teams.getMemberships().run()).items.where(
        (m) => m.teamId == teamId,
      ),
      isEmpty,
    );
    expect(
      _left(await member.teams.getTeam(teamId).run()),
      isA<GetTeamNotFound>(),
    );
  });

  _scenario('an invited account waits until it accepts', () async {
    // Client invitation 1 of 3.
    final invited = _right(
      await owner.teams
          .inviteUser(
            teamId: teamId,
            userId: ids['invitee']!,
            roles: {TeamRole.viewer},
            returnTo: _returnTo,
          )
          .run(),
    );
    invitation = invited.id;
    expect(invited.isConfirmed, isFalse);
    expect(invited.joinedAt, const Option<DateTime>.none());
    expect(invited.roles, {TeamRole.viewer});

    final pending = _right(
      await invitee.teams.getMemberships().run(),
    ).items.singleWhere((m) => m.teamId == teamId);
    expect(pending.id, invitation);
    expect(pending.isConfirmed, isFalse);
    expect(
      _left(await invitee.teams.getTeam(teamId).run()),
      isA<GetTeamNotFound>(),
    );
  });

  _scenario('inviting again sends the same invitation', () async {
    final invited = invitation ?? (throw const _Limited());
    // Client invitation 2 of 3.
    final again = _right(
      await owner.teams
          .inviteUser(
            teamId: teamId,
            userId: ids['invitee']!,
            roles: {TeamRole.agent},
            returnTo: _returnTo,
          )
          .run(),
    );

    expect(again.id, invited);
    expect(again.roles, {TeamRole.viewer});
  });

  _scenario('an address that is not a platform is refused', () async {
    // Client invitation 3 of 3.
    expect(
      _left(
        await owner.teams
            .inviteByEmail(
              teamId: teamId,
              email: 'test-nobody-$run@example.com',
              roles: {TeamRole.viewer},
              returnTo: Uri.parse('https://elsewhere.example.com/join'),
            )
            .run(),
      ),
      isA<InviteToTeamUrlNotAllowed>(),
    );
  });

  _scenario(
    'the roles of an invitation change before it is accepted',
    () async {
      final invited = invitation ?? (throw const _Limited());
      final changed = _right(
        await owner.teams
            .updateMemberRoles(
              teamId: teamId,
              membershipId: invited,
              roles: {TeamRole.agent},
            )
            .run(),
      );

      expect(changed.roles, {TeamRole.agent});
      expect(changed.isConfirmed, isFalse);
    },
  );

  _scenario('an invitation with a wrong secret, or for another account, is '
      'not accepted', () async {
    final invited = invitation ?? (throw const _Limited());
    final wrong = TeamInvitation(
      teamId: teamId,
      membershipId: invited,
      userId: ids['invitee']!.value,
      secret: 'not-the-secret',
    );

    expect(
      _left(await invitee.auth.acceptTeamInvitation(wrong).run()),
      isA<AcceptTeamInvitationInvalidSecret>(),
    );
    expect(invitee.auth.state.value, isA<SignedIn<AuthUser>>());
    expect(
      _left(await member.auth.acceptTeamInvitation(wrong).run()),
      isA<AcceptTeamInvitationOtherAccount>(),
    );
  });

  _scenario('the owner cancels an invitation', () async {
    final invited = invitation ?? (throw const _Limited());
    _right(
      await owner.teams
          .removeMember(teamId: teamId, membershipId: invited)
          .run(),
    );

    expect(
      _right(await invitee.teams.getMemberships().run()).items.where(
        (m) => m.teamId == teamId,
      ),
      isEmpty,
    );
    expect(
      _left(
        await owner.teams
            .getMember(teamId: teamId, membershipId: invited)
            .run(),
      ),
      isA<GetTeamMembersMemberNotFound>(),
    );
  });

  _scenario('the owner deletes the team', () async {
    _right(await owner.teams.deleteTeam(teamId).run());

    expect(
      _left(await owner.teams.getTeam(teamId).run()),
      isA<GetTeamNotFound>(),
    );
  });
}
