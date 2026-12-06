import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/observe.dart';
import 'package:test/test.dart';

const _empty = Snapshot(appwrite: '2.7', tables: []);

const _auth = '''
auth:
  methods: [emailPassword]
''';

Map<String, String> _generate(String rest, {bool testing = false}) => generate(
  Spec.fromYaml(
    'appwrite: "2.7"\n'
    'package: {name: team_client${testing ? ', testing: true' : ''}}\n'
    '$rest',
  ),
  _empty,
);

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (error) => error.message,
    'message',
    contains(fragment),
  ),
);

/// [source] without whitespace, so a check does not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

void main() {
  group('teams', () {
    test('with nothing declared have only the owner and no preferences', () {
      // Act
      final files = _generate('${_auth}teams: {}\n');

      // Assert
      final roles = files['lib/src/models/team_role.dart']!;
      expect(roles, contains('enum TeamRole implements TeamRoleValue {'));
      expect(_squashed(roles), contains("owner('owner');"));
      expect(files.keys, isNot(contains('lib/src/models/team_prefs.dart')));
      expect(
        files['lib/src/models/team.dart'],
        contains('typedef Team = AuthTeam<Unit>;'),
      );
      final client = files['lib/src/teams_client.dart']!;
      expect(client, isNot(contains('getTeamPrefs')));
      expect(_squashed(client), contains('toPrefs:(_)=>unit,'));
      expect(files['lib/team_client.dart'], contains('src/teams_client.dart'));
    });

    test('list the roles after the owner, once', () {
      // Act
      final roles = _generate(
        '${_auth}teams:\n  roles: [agent, owner, support-lead, 2nd]\n',
      )['lib/src/models/team_role.dart']!;

      // Assert
      final squashed = _squashed(roles);
      expect(
        squashed,
        contains(
          "owner('owner'),///`agent`agent('agent'),"
          "///`support-lead`supportLead('support-lead'),"
          "///`2nd`value2nd('2nd');",
        ),
      );
    });

    test('with preferences have a class of them and an enum each', () {
      // Act
      final files = _generate('''
${_auth}teams:
  prefs:
    plan: { type: enum, values: [free, pro], default: free }
    color: string
''');

      // Assert
      final prefs = files['lib/src/models/team_prefs.dart']!;
      expect(prefs, contains('class TeamPrefs with TeamPrefsMappable'));
      expect(prefs, contains('The preferences of a team.'));
      expect(prefs, contains('give `updateTeamPrefs` of the client'));
      expect(prefs, contains("source: 'team.prefs.plan'"));
      expect(prefs, contains('`color`, when the team has set it.'));
      expect(files['lib/src/models/team_plan.dart'], contains('enum TeamPlan'));
      expect(
        files['lib/src/models/team.dart'],
        contains('typedef Team = AuthTeam<TeamPrefs>;'),
      );
      final client = _squashed(files['lib/src/teams_client.dart']!);
      expect(client, contains('toPrefs:TeamPrefs.fromMap,'));
      expect(client, contains('updateTeamPrefs(TeamIdteamId,'));
    });

    test('get a client whose calls are observed as calls about teams', () {
      // Act
      final client = _squashed(
        _generate('${_auth}teams: {}\n')['lib/src/teams_client.dart']!,
      );

      // Assert
      expect(
        client,
        contains(
          "ClientCall(client:'TeamsClient',method:'getTeam',"
          "targetKind:CallTargetKind.team,target:'teams',"
          'itemId:Some(teamId.value),)',
        ),
      );
      // Only the reads are repeated.
      expect(client, contains('.retried(_retry,_observer,'));
      final invite = client.substring(
        client.indexOf('inviteByEmail('),
        client.indexOf('inviteUser('),
      );
      expect(invite, isNot(contains('retried')));
      expect(invite, contains('.timedOut(_timeout,InviteToTeamTimedOut.new)'));
    });

    test('add the acceptance of an invitation to the auth client', () {
      // Act
      final withTeams = _generate(
        '${_auth}teams: {}\n',
      )['lib/src/auth_client.dart']!;
      final without = _generate(_auth)['lib/src/auth_client.dart']!;

      // Assert
      expect(withTeams, contains('required Teams teams,'));
      expect(withTeams, contains('teams: Option.of(teams),'));
      expect(
        withTeams,
        contains('acceptTeamInvitation(\n    TeamInvitation invitation,'),
      );
      expect(without, isNot(contains('Teams')));
      expect(without, isNot(contains('acceptTeamInvitation')));
      expect(without, isNot(contains('getMemberships')));
    });

    test('have fakes for the tests of the application', () {
      // Act
      final testing = _generate(
        '${_auth}teams: {}\n',
        testing: true,
      )['lib/testing.dart']!;

      // Assert
      expect(testing, contains('Team fakeTeam({'));
      expect(testing, contains('TeamMember fakeTeamMember({'));
      expect(testing, contains('TeamMembership fakeTeamMembership({'));
      expect(testing, contains('Set<TeamRole> roles = const {TeamRole.owner}'));
      expect(
        testing,
        contains('Option<AuthUserId> userId = const Option.none()'),
      );
    });
  });

  group('the spec of teams', () {
    test('needs auth in the same package', () {
      expect(
        () => _generate('teams: {}\n'),
        _fails('`teams` needs `auth` in the same package'),
      );
    });

    test('takes a role once', () {
      expect(
        () => _generate('${_auth}teams:\n  roles: [agent, agent]\n'),
        _fails('`teams.roles` lists `agent` twice.'),
      );
    });

    test('takes only what the server takes for a role', () {
      for (final role in ['two words', 'x' * 33, 'é']) {
        expect(
          () => _generate('${_auth}teams:\n  roles: ["$role"]\n'),
          _fails('is not a role'),
          reason: role,
        );
      }
    });

    test('refuses two roles that come to one name', () {
      expect(
        () =>
            _generate('${_auth}teams:\n  roles: [in-progress, in_progress]\n'),
        _fails('come to one name in Dart, `inProgress`'),
      );
    });

    test('refuses a preference whose enum takes a name of a class', () {
      for (final (name, taken) in [
        ('role', 'TeamRole'),
        ('roleValue', 'TeamRoleValue'),
        ('id', 'TeamId'),
      ]) {
        expect(
          () => _generate(
            '${_auth}teams:\n  prefs:\n    $name: {type: enum, values: [a]}\n',
          ),
          _fails('`$taken` is the name of a class'),
          reason: name,
        );
      }
    });

    test('takes such a name for a preference without values', () {
      final prefs = _generate(
        '${_auth}teams:\n  prefs:\n    role: string\n',
      )['lib/src/models/team_prefs.dart']!;

      expect(prefs, contains('final Option<String> role;'));
    });

    test('tells where the memberships of the account went', () {
      expect(
        () => _generate('$_auth  features: [memberships]\n'),
        _fails('`memberships` is gone'),
      );
    });

    test('refuses a role in a permission that it does not declare', () {
      expect(
        () => generate(
          Spec.fromYaml('''
appwrite: "2.7"
package: {name: team_client}
${_auth}teams:
  roles: [agent]
tables:
  posts:
    permissions:
      read: [team:support/agnet]
'''),
          Snapshot.fromJson(
            r'{"appwrite": "2.7", "tables": [{"$id": "posts", "columns": '
            '[{"key": "title", "type": "varchar", "size": 9, '
            '"required": true}]}]}',
          ),
        ),
        _fails('the role `agnet` in a team'),
      );
    });

    test('refuses classes that take the names of the teams', () {
      final snapshot = Snapshot.fromJson(
        r'{"appwrite": "2.7", "tables": [{"$id": "posts", "columns": '
        '[{"key": "title", "type": "varchar", "size": 9, '
        '"required": true}]}]}',
      );
      Map<String, String> withModel(
        String model, {
        String rest = '',
        String table = '',
      }) => generate(
        Spec.fromYaml('''
appwrite: "2.7"
package: {name: team_client}
${rest}tables:
  posts:
    model: $model
$table'''),
        snapshot,
      );

      // `GetTeamsException` is a class of the runtime package.
      expect(
        () => withModel('Team'),
        _fails('which the runtime package appwrite_typed declares'),
      );
      // `TeamRole` is generated for the teams.
      expect(
        () => withModel(
          'Post',
          rest: '${_auth}teams: {}\nstructs:\n  TeamRole:\n    a: string\n',
          table: '    json:\n      title: TeamRole\n',
        ),
        _fails('the package already has `TeamRole`'),
      );
    });

    test('refuses one parameter used as two kinds of id', () {
      expect(
        () => Spec.fromYaml(r'''
appwrite: "2.7"
package: {name: team_client}
tables:
  posts:
    permissions:
      read: [team:$x, member:$x]
'''),
        _fails(r'`$x` is used as a TeamId and as a MembershipId'),
      );
    });
  });

  group('the observer', () {
    test('does not take the id of a team for the row', () {
      // Act
      final observed = _squashed(
        observe(
          '''
class PostsClient {
  const PostsClient({required this._db});

  final Db _db;

  TaskEither<CreatePostException, Post> createPost({
    required TeamId teamId,
    required PostId postId,
  }) => _create(teamId, postId);
}
''',
          clients: const {
            'PostsClient': ObservedTarget(kind: 'table', id: 'posts'),
          },
        ),
      );

      // Assert
      expect(observed, contains('itemId:Some(postId.value)'));
      expect(observed, isNot(contains('itemId:Some(teamId.value)')));
    });
  });
}
