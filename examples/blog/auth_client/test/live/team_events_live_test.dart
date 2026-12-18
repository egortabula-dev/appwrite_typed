// Watches teams, their members and the executions of a function on a real
// Appwrite server, through Realtime.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates two accounts, an
// owner and a member, and deletes them afterwards; the owner creates a team
// and deletes it. The function `appwrite-typed-auth` runs once, and its
// execution is deleted at the end.

import 'dart:async';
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

T _right<L, T>(Either<L, T> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

const _endpoint = 'https://appwrite.egortabula.dev/v1';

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

/// What a stream gave so far, and a way to wait for what is still to come.
final class _Heard<T> {
  _Heard(Stream<Either<WatchException, T>> stream) {
    _listening = stream.listen((value) {
      value.match(problems.add, events.add);
      _changed.add(null);
    });
  }

  final events = <T>[];
  final problems = <WatchException>[];
  final _changed = StreamController<void>.broadcast();
  late final StreamSubscription<void> _listening;

  /// Waits until an event [matches], and gives it.
  Future<E> next<E extends T>([bool Function(E event)? matches]) async {
    E? found() => events
        .whereType<E>()
        .where((e) => matches?.call(e) ?? true)
        .firstOrNull;
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    while (found() == null) {
      final left = deadline.difference(DateTime.now());
      if (left.isNegative) fail('no $E among $events, problems $problems');
      await _changed.stream.first.timeout(left, onTimeout: () {});
    }
    return found()!;
  }

  Future<void> cancel() => _listening.cancel();
}

final class _Device {
  _Device() : this._(Client().setEndpoint(_endpoint).setProject('testproject'));

  _Device._(this.client)
    : auth = AuthClient(
        account: Account(client),
        realtime: Realtime(client),
        teams: Teams(client),
      ),
      teams = TeamsClient(teams: Teams(client), account: Account(client)),
      realtime = Realtime(client);

  final Client client;
  final AuthClient auth;
  final TeamsClient teams;
  final Realtime realtime;
}

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  final run = DateTime.now().millisecondsSinceEpoch;
  final teamId = TeamId('events-$run');
  const password = 'first-Passw0rd';
  final ids = {
    for (final who in ['owner', 'member']) who: AuthUserId('ev-$who-$run'),
  };
  final owner = _Device();
  final member = _Device();
  final executionIds = <String>[];

  setUpAll(() async {
    for (final MapEntry(key: who, value: id) in ids.entries) {
      final (status, _) = await _asServer(
        'POST',
        '/users',
        apiKey,
        body: {
          'userId': id.value,
          'email': 'test-ev-$who-$run@example.com',
          'password': password,
          'name': who,
        },
      );
      expect(status, 201);
    }
    for (final (device, who) in [(owner, 'owner'), (member, 'member')]) {
      _right(
        await device.auth
            .signInWithEmailPassword(
              email: 'test-ev-$who-$run@example.com',
              password: password,
            )
            .run(),
      );
    }
  });

  tearDownAll(() async {
    await _asServer('DELETE', '/teams/${teamId.value}', apiKey);
    for (final id in executionIds) {
      await _asServer(
        'DELETE',
        '/functions/appwrite-typed-auth/executions/$id',
        apiKey,
      );
    }
    for (final id in ids.values) {
      await _asServer('DELETE', '/users/${id.value}', apiKey);
    }
    for (final device in [owner, member]) {
      await device.auth.close();
    }
  });

  test(
    'a team and its members are watched from creation to deletion',
    () async {
      final teams = _Heard(owner.teams.watchTeams(realtime: owner.realtime));
      await Future<void>.delayed(const Duration(seconds: 2));

      // The creation reaches the account that created the team.
      _right(
        await owner.teams
            .createTeam(name: 'Events $run', teamId: Some(teamId))
            .run(),
      );
      final created = await teams.next<TeamCreated<TeamPrefs>>();
      expect(created.team.id, teamId);
      expect(created.team.prefs.plan, const KnownValue(TeamPlan.free));

      final one = _Heard(
        owner.teams.watchTeam(realtime: owner.realtime, teamId: teamId),
      );
      final members = _Heard(
        owner.teams.watchMembers(realtime: owner.realtime, teamId: teamId),
      );
      await Future<void>.delayed(const Duration(seconds: 2));

      _right(
        await owner.teams
            .renameTeam(teamId: teamId, name: 'Renamed $run')
            .run(),
      );
      expect(
        (await one.next<TeamUpdated<TeamPrefs>>()).team.name,
        'Renamed $run',
      );

      // A change of the preferences carries only them.
      _right(
        await owner.teams
            .updateTeamPrefs(
              teamId,
              (prefs) => prefs.copyWith(plan: const KnownValue(TeamPlan.pro)),
            )
            .run(),
      );
      final prefs = await one.next<TeamPrefsUpdated<TeamPrefs>>();
      expect(prefs.teamId, teamId);
      expect(prefs.prefs.plan, const KnownValue(TeamPlan.pro));

      // The server adds a member at once; the owner hears it without the
      // account behind it.
      final (status, added) = await _asServer(
        'POST',
        '/teams/${teamId.value}/memberships',
        apiKey,
        body: {
          'userId': ids['member']!.value,
          'roles': ['viewer'],
        },
      );
      expect(status, 201);
      final membershipId = MembershipId((added! as Map)[r'$id'] as String);
      final joined = await members
          .next<TeamMemberAdded<AuthUserId, TeamRole>>();
      expect(joined.member.id, membershipId);
      expect(joined.member.roles, {TeamRole.viewer});
      expect(joined.member.isConfirmed, isTrue);
      expect(joined.member.userId, const None());

      // The member hears the change of their own membership.
      final own = _Heard(
        member.teams.watchMembers(realtime: member.realtime, teamId: teamId),
      );
      await Future<void>.delayed(const Duration(seconds: 2));
      _right(
        await owner.teams
            .updateMemberRoles(
              teamId: teamId,
              membershipId: membershipId,
              roles: {TeamRole.agent},
            )
            .run(),
      );
      final changed = await members
          .next<TeamMemberUpdated<AuthUserId, TeamRole>>();
      expect(changed.member.roles, {TeamRole.agent});
      final ownChange = await own
          .next<TeamMemberUpdated<AuthUserId, TeamRole>>();
      expect(ownChange.member.id, membershipId);
      expect(ownChange.member.userId, const None());

      // Leaving reaches the owner and the member who left.
      _right(await member.teams.leaveTeam(teamId).run());
      expect(
        (await members.next<TeamMemberRemoved<AuthUserId, TeamRole>>()).id,
        membershipId,
      );
      expect(
        (await own.next<TeamMemberRemoved<AuthUserId, TeamRole>>()).id,
        membershipId,
      );

      _right(await owner.teams.deleteTeam(teamId).run());
      expect((await teams.next<TeamDeleted<TeamPrefs>>()).id, teamId);
      expect((await one.next<TeamDeleted<TeamPrefs>>()).id, teamId);

      for (final heard in [teams, one, members, own]) {
        expect(heard.problems, isEmpty);
        await heard.cancel();
      }
    },
  );

  test(
    'an execution started in the background is watched to its end',
    () async {
      final executions = FunctionExecutions(
        Functions(owner.client),
        functionId: 'appwrite-typed-auth',
      );
      final all = _Heard(executions.watch(realtime: owner.realtime));
      await Future<void>.delayed(const Duration(seconds: 2));

      final id = _right(
        await executions.start(method: ExecutionMethod.pOST, path: '/').run(),
      );
      executionIds.add(id.value);

      final created = await all.next<ExecutionCreated>(
        (e) => e.execution.id == id,
      );
      expect(created.execution.state, ExecutionState.waiting);
      final ended = await all.next<ExecutionUpdated>(
        (e) =>
            e.execution.id == id &&
            {
              ExecutionState.completed,
              ExecutionState.failed,
            }.contains(e.execution.state),
      );
      expect(ended.execution.statusCode, isA<Some<int>>());

      // What the event said is what the server keeps.
      // It is written a moment after the event.
      var read = _right(await executions.get(id).run());
      for (var i = 0; i < 20 && read.state != ended.execution.state; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        read = _right(await executions.get(id).run());
      }
      expect(read.state, ended.execution.state);

      expect(all.problems, isEmpty);
      await all.cancel();
    },
  );
}
