import 'package:appwrite_typed_gen/src/emit/prefs.dart';
import 'package:appwrite_typed_gen/src/emit/read_only.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/observe.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

const _core = 'package:appwrite_typed/appwrite_typed.dart';
const _fpdart = 'package:fpdart/fpdart.dart';

/// The `teams` section of a package translated to Dart.
///
/// Teams have no schema to read: the spec lists the roles and the
/// preferences, and the logic is the one of the runtime package. What is
/// generated is the enum of the roles, the class of the preferences and a
/// client that fixes the types.
class TeamsIR {
  /// Translates [spec]: for a package with `target: server` when
  /// [server], whose `users` section, when [hasUsers], declares the id of a
  /// user already.
  const TeamsIR(this.spec, {this.server = false, this.hasUsers = false});

  /// The `teams` section of the spec.
  final TeamsSpec spec;

  /// Whether the package runs on a server: its client manages any team with
  /// an API key.
  final bool server;

  /// Whether the `users` section of the package generates `AuthUserId`.
  final bool hasUsers;

  /// The preferences of a team.
  PrefsIR get prefs => PrefsIR(
    prefs: spec.prefs,
    prefix: 'Team',
    holder: 'team',
    change: 'updateTeamPrefs',
  );

  /// The names of the methods of the client.
  List<String> get methods => [
    'createTeam',
    'getTeams',
    'getTeam',
    'renameTeam',
    'deleteTeam',
    if (prefs.isNotEmpty) ...['getTeamPrefs', 'updateTeamPrefs'],
    'getMembers',
    'getMember',
    'updateMemberRoles',
    'removeMember',
    'leaveTeam',
    'getMemberships',
    'inviteByEmail',
    'inviteUser',
    'inviteByPhone',
  ];

  /// The failures of the methods of the client of a server that only read.
  static const _serverReads = {'GetProjectTeam', 'ListProjectTeams'};

  /// The generated files, path to source.
  Map<String, String> emit(String package) => {
    'lib/src/models/team_role.dart': _emitRoles(),
    ...prefs.emit(package),
    'lib/src/models/team.dart': _emitModels(package),
    if (server && !hasUsers)
      'lib/src/models/auth_user_id.dart': '''
/// The id of a user of the project.
extension type const AuthUserId(String value) implements Object {}
''',
    if (server)
      'lib/src/project_teams_client.dart': observe(
        spec.readOnly
            ? withoutWrites(
                _emitServerClient(package),
                client: 'ProjectTeamsClient',
                reads: _serverReads,
              )
            : _emitServerClient(package),
        clients: const {
          'ProjectTeamsClient': ObservedTarget(
            kind: 'team',
            id: 'teams',
            reads: _serverReads,
          ),
        },
        publicNamed: true,
      )
    else
      'lib/src/teams_client.dart': observe(
        _emitClient(package),
        clients: const {
          'TeamsClient': ObservedTarget(
            kind: 'team',
            id: 'teams',
            reads: {'GetTeams', 'GetTeam', 'GetTeamMembers', 'GetMemberships'},
          ),
        },
      ),
  };

  String _emitRoles() {
    final constants = enumConstants(
      spec.roles,
      members: TeamsSpec.enumMembers,
    );
    final values = [
      for (final role in spec.roles)
        [
          if (role == 'owner')
            '/// `owner`: manages the team. It renames and deletes it, '
                'invites,\n/// changes the roles and removes members. The '
                'creator of a team is one.'
          else
            '/// `$role`',
          '${constants[role]}(${literal(role)})',
        ].join('\n'),
    ].join(',\n\n');
    return '''
${imports({_core})}

/// The roles of the members of the teams of the project, as the spec lists
/// them.
///
/// A member can have roles this build does not know, given by a newer one
/// or by a server: they are in `unknownRoles` of the member.
enum TeamRole implements TeamRoleValue {
$values;

  const TeamRole(this.value);

  /// The role as the server keeps it.
  @override
  final String value;
}
''';
  }

  String _emitModels(String package) =>
      '''
${imports({_core, if (prefs.isNotEmpty) 'package:$package/src/models/team_prefs.dart' else _fpdart, 'package:$package/src/models/auth_user_id.dart', 'package:$package/src/models/team_role.dart'})}

/// ${server ? 'A team of the project' : 'A team the signed-in account is a member of'}.
typedef Team = AuthTeam<${prefs.type}>;

/// A member of a team, or somebody invited to it.
typedef TeamMember = AuthTeamMember<AuthUserId, TeamRole>;

/// The place of the signed-in account in a team, or an invitation to it.
typedef TeamMembership = AuthMembership<AuthUserId, TeamRole>;
''';

  String _emitClient(String package) {
    final prefsMethods = prefs.isNotEmpty
        ? '''
  /// Reads the preferences of the team [teamId].
  TaskEither<GetTeamException, TeamPrefs> getTeamPrefs(TeamId teamId) =>
      _teams.getTeamPrefs(teamId);

  /// Changes the preferences of the team [teamId]. Only an owner can.
  ///
  /// [change] gets the preferences as they are on the server now and returns
  /// them as they should be, for example with `copyWith`. Only what it
  /// changes is written: the preferences this build does not know and the
  /// ones another member has changed since stay as they are. Calls made at
  /// once for one team are carried out one after another.
  TaskEither<UpdateTeamException, TeamPrefs> updateTeamPrefs(
    TeamId teamId,
    TeamPrefs Function(TeamPrefs current) change,
  ) => _teams.updateTeamPrefs(teamId, change);
'''
        : '';
    return '''
${imports({'package:appwrite/appwrite.dart', _core, _fpdart, 'package:$package/src/models/models.dart'})}

/// Client for the teams of the signed-in account: creating them, their
/// members and the invitations to them.
///
/// Accepting an invitation signs the user in, so it is
/// `acceptTeamInvitation` of the auth client.
///
/// The server shows the account behind a membership only to its holder:
/// [TeamMember.userId], `name` and `email` of another member are `None`,
/// for an owner too. Tell members apart by their membership id.
class TeamsClient {
  /// Creates a [TeamsClient].
  TeamsClient({required Teams teams, required Account account})
    : _teams = AccountTeams(
        teams: teams,
        account: account,
        toId: AuthUserId.new,
        roles: TeamRole.values,
        toPrefs: ${prefs.isNotEmpty ? 'TeamPrefs.fromMap' : '(_) => unit'},
        fromPrefs: ${prefs.isNotEmpty ? '(prefs) => prefs.toMap()' : '(_) => const {}'},
      );

  /// The longest name of a team the server accepts.
  static const int maximumNameLength = AccountTeams.maximumNameLength;

  final AccountTeams<AuthUserId, TeamRole, ${prefs.type}> _teams;

  /// Creates a team with the signed-in account as its owner.
  ///
  /// Without [teamId] the server makes one. The name is checked before
  /// anything is sent.
  TaskEither<CreateTeamException, Team> createTeam({
    required String name,
    Option<TeamId> teamId = const Option.none(),
  }) => _teams.createTeam(name: name, teamId: teamId);

  /// Reads the teams the signed-in account is a confirmed member of, [limit]
  /// at a time, after the team [after] when given. With [search] only those
  /// whose name matches it.
  TaskEither<GetTeamsException, PartialList<Team>> getTeams({
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<TeamId> after = const Option.none(),
  }) => _teams.getTeams(search: search, limit: limit, after: after);

  /// Reads the team [teamId].
  TaskEither<GetTeamException, Team> getTeam(TeamId teamId) =>
      _teams.getTeam(teamId);

  /// Renames the team [teamId]. Only an owner can.
  TaskEither<UpdateTeamException, Team> renameTeam({
    required TeamId teamId,
    required String name,
  }) => _teams.renameTeam(teamId: teamId, name: name);

  /// Deletes the team [teamId] with all its memberships. Only an owner can.
  TaskEither<DeleteTeamException, Unit> deleteTeam(TeamId teamId) =>
      _teams.deleteTeam(teamId);

$prefsMethods
  /// Reads the members of the team [teamId], [limit] at a time, after the
  /// membership [after] when given. Invitations that are not accepted yet
  /// are members too, with `isConfirmed` false.
  TaskEither<GetTeamMembersException, PartialList<TeamMember>> getMembers({
    required TeamId teamId,
    int limit = 25,
    Option<MembershipId> after = const Option.none(),
  }) => _teams.getMembers(teamId: teamId, limit: limit, after: after);

  /// Reads the membership [membershipId] of the team [teamId].
  TaskEither<GetTeamMembersException, TeamMember> getMember({
    required TeamId teamId,
    required MembershipId membershipId,
  }) => _teams.getMember(teamId: teamId, membershipId: membershipId);

  /// Gives the member [membershipId] of the team [teamId] the [roles], in
  /// place of the ones they have. Only an owner can. Roles of the member
  /// that the spec does not list are lost. It works on an invitation that is
  /// not accepted yet too.
  ///
  /// Taking `owner` from the last confirmed owner fails with
  /// [UpdateTeamMemberRolesLastOwner]: a team without an owner cannot be
  /// managed by anybody. The check reads the members first, so two owners
  /// who take the role from each other at once can still leave the team
  /// without one.
  TaskEither<UpdateTeamMemberRolesException, TeamMember> updateMemberRoles({
    required TeamId teamId,
    required MembershipId membershipId,
    required Set<TeamRole> roles,
  }) => _teams.updateMemberRoles(
    teamId: teamId,
    membershipId: membershipId,
    roles: roles,
  );

  /// Removes the member [membershipId] from the team [teamId], or cancels
  /// the invitation when it is not accepted yet. Only an owner can.
  ///
  /// Removing the last confirmed owner fails with
  /// [RemoveTeamMemberLastOwner], as [updateMemberRoles] explains.
  TaskEither<RemoveTeamMemberException, Unit> removeMember({
    required TeamId teamId,
    required MembershipId membershipId,
  }) => _teams.removeMember(teamId: teamId, membershipId: membershipId);

  /// Takes the signed-in account out of the team [teamId].
  ///
  /// The last confirmed owner cannot leave: it fails with
  /// [LeaveTeamLastOwner]. Make another member an owner first, or delete the
  /// team. An invitation that is not accepted yet is not a place in the team:
  /// leaving it fails with [LeaveTeamNotMember].
  TaskEither<LeaveTeamException, Unit> leaveTeam(TeamId teamId) =>
      _teams.leaveTeam(teamId);

  /// Reads the teams the signed-in account is a member of or is invited
  /// to, with its roles in each, [limit] at a time, after the membership
  /// [after] when given. An invitation cannot be declined: the server does
  /// not let the invitee touch it.
  TaskEither<GetMembershipsException, PartialList<TeamMembership>>
  getMemberships({
    int limit = 25,
    Option<MembershipId> after = const Option.none(),
  }) => _teams.getMemberships(limit: limit, after: after);

  /// Watches the teams of the signed-in account: emits an event every time
  /// one is created, renamed, has its preferences changed or is deleted.
  ///
  /// The server sends the events of a team to its members, the invited ones
  /// too, and the creation of a team to the account that created it. The
  /// subscription opens when the stream is listened to and closes when the
  /// listener cancels. Failures arrive as values: the stream itself never
  /// emits an error. When the connection is lost the stream gives
  /// [WatchNoConnection] and goes on; once it is back it gives
  /// [TeamEventsMissed]: read again what the screen shows.
  Stream<TeamEventResult<${prefs.type}>> watchTeams({
    required Realtime realtime,
  }) => _teams.watchTeams(realtime: realtime);

  /// Watches the team [teamId]: emits an event every time it is renamed,
  /// has its preferences changed or is deleted. See [watchTeams].
  Stream<TeamEventResult<${prefs.type}>> watchTeam({
    required Realtime realtime,
    required TeamId teamId,
  }) => _teams.watchTeams(realtime: realtime, teamId: Option.of(teamId));

  /// Watches the members of the team [teamId], the invited ones too: emits
  /// an event every time one is invited or added, changed or removed.
  ///
  /// The server sends them to the members of the team; a member who is
  /// removed gets the removal, then nothing more. It shows the account
  /// behind a membership to nobody here: [TeamMember.userId], `name` and
  /// `email` are `None`. Tell members apart by their membership id, and read
  /// them again with [getMember] for the rest.
  ///
  /// The subscription opens when the stream is listened to and closes when
  /// the listener cancels. Failures arrive as values: the stream itself
  /// never emits an error. When the connection is lost the stream gives
  /// [WatchNoConnection] and goes on; once it is back it gives
  /// [TeamMemberEventsMissed]: read the members again.
  Stream<TeamMemberEventResult<AuthUserId, TeamRole>> watchMembers({
    required Realtime realtime,
    required TeamId teamId,
  }) => _teams.watchMembers(realtime: realtime, teamId: teamId);

  /// Invites [email] to the team [teamId] with [roles]. Only an owner can.
  ///
  /// The server sends an email with a link to [returnTo], which must be a
  /// platform of the project; the link brings back what
  /// `TeamInvitation.parse` reads. An email that has no account gets one,
  /// named [name]. Inviting somebody whose invitation is still open sends
  /// it again and returns the same membership, with the roles it had.
  ///
  /// The server allows 10 invitations an hour from one address.
  TaskEither<InviteToTeamException, TeamMember> inviteByEmail({
    required TeamId teamId,
    required String email,
    required Set<TeamRole> roles,
    required Uri returnTo,
    Option<String> name = const Option.none(),
  }) => _teams.inviteByEmail(
    teamId: teamId,
    email: email,
    roles: roles,
    returnTo: returnTo,
    name: name,
  );

  /// Invites the account [userId] to the team [teamId] with [roles], as
  /// [inviteByEmail] does: the server sends the email to the account.
  TaskEither<InviteToTeamException, TeamMember> inviteUser({
    required TeamId teamId,
    required AuthUserId userId,
    required Set<TeamRole> roles,
    required Uri returnTo,
  }) => _teams.inviteUser(
    teamId: teamId,
    userId: userId,
    roles: roles,
    returnTo: returnTo,
  );

  /// Invites the phone number [phone] to the team [teamId] with [roles], by
  /// SMS, as [inviteByEmail] does by email.
  TaskEither<InviteToTeamException, TeamMember> inviteByPhone({
    required TeamId teamId,
    required String phone,
    required Set<TeamRole> roles,
    required Uri returnTo,
    Option<String> name = const Option.none(),
  }) => _teams.inviteByPhone(
    teamId: teamId,
    phone: phone,
    roles: roles,
    returnTo: returnTo,
    name: name,
  );
}
''';
  }

  String _emitServerClient(String package) {
    final prefsMethods = prefs.isNotEmpty
        ? '''
  /// Reads the preferences of the team [teamId].
  TaskEither<GetProjectTeamException, TeamPrefs> getTeamPrefs(TeamId teamId) =>
      _teams.getPrefs(teamId);

  /// Changes the preferences of the team [teamId].
  ///
  /// [change] gets the preferences as they are on the server and returns
  /// them as they should be, for example with `copyWith`. Only what it
  /// changes is written: the preferences this build does not know stay.
  TaskEither<UpdateProjectTeamException, TeamPrefs> updateTeamPrefs(
    TeamId teamId,
    TeamPrefs Function(TeamPrefs current) change,
  ) => _teams.updatePrefs(teamId, change);
'''
        : '';
    return '''
${imports({'package:appwrite/appwrite.dart', _core, _fpdart, 'package:$package/src/models/models.dart'})}

/// Client for the teams of the project, managed with an API key: what a
/// function or a backend does with the teams of the application.
///
/// The key acts for nobody. A team it creates has no member, a member it
/// adds is confirmed at once without an invitation, and it changes any
/// team, the last owner of one included. It sees every member whole: user,
/// name, email and phone.
///
/// The key needs the `teams.read` scope to read teams and `teams.write` to
/// change them.
class ProjectTeamsClient {
  /// Creates a [ProjectTeamsClient].
  ProjectTeamsClient({required Teams teams})
    : _teams = ProjectTeams(
        teams: teams,
        toId: AuthUserId.new,
        idOf: (id) => id.value,
        roles: TeamRole.values,
        toPrefs: ${prefs.isNotEmpty ? 'TeamPrefs.fromMap' : '(_) => unit'},
        fromPrefs: ${prefs.isNotEmpty ? '(prefs) => prefs.toMap()' : '(_) => const {}'},
      );

  final ProjectTeams<AuthUserId, TeamRole, ${prefs.type}> _teams;

  /// Creates a team named [name], with no member. Without [teamId] the
  /// server makes the id.
  TaskEither<CreateProjectTeamException, Team> createTeam({
    required String name,
    Option<TeamId> teamId = const Option.none(),
  }) => _teams.create(name: name, id: teamId);

  /// Reads a page of the teams of the project, [limit] at a time, after the
  /// team [after] when given. With [search] only those whose name or id
  /// matches it.
  TaskEither<ListProjectTeamsException, PartialList<Team>> getTeams({
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<TeamId> after = const Option.none(),
    bool total = true,
  }) => _teams.list(search: search, limit: limit, after: after, total: total);

  /// Reads the team [teamId].
  TaskEither<GetProjectTeamException, Team> getTeam(TeamId teamId) =>
      _teams.get(teamId);

  /// Renames the team [teamId].
  TaskEither<UpdateProjectTeamException, Team> renameTeam({
    required TeamId teamId,
    required String name,
  }) => _teams.rename(teamId, name: name);

  /// Deletes the team [teamId] with all its memberships. The users stay.
  TaskEither<DeleteProjectTeamException, Unit> deleteTeam(TeamId teamId) =>
      _teams.delete(teamId);

$prefsMethods
  /// Adds [who] to the team [teamId] with [roles], at once: confirmed, with
  /// no invitation sent.
  ///
  /// An email or a phone number no user of the project has makes a new
  /// user. [unknownRoles] are roles the spec does not list.
  TaskEither<AddTeamMemberException, TeamMember> addMember({
    required TeamId teamId,
    required NewTeamMember<AuthUserId> who,
    Set<TeamRole> roles = const {},
    Set<String> unknownRoles = const {},
    Option<MembershipId> membershipId = const Option.none(),
  }) => _teams.addMember(
    teamId,
    who: who,
    roles: roles,
    unknownRoles: unknownRoles,
    id: membershipId,
  );

  /// Reads a page of the members of the team [teamId], invitations not
  /// accepted yet included.
  TaskEither<ListProjectTeamsException, PartialList<TeamMember>> getMembers({
    required TeamId teamId,
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<MembershipId> after = const Option.none(),
    bool total = true,
  }) => _teams.members(
    teamId,
    search: search,
    limit: limit,
    after: after,
    total: total,
  );

  /// Reads the membership [membershipId] of the team [teamId].
  TaskEither<GetProjectTeamException, TeamMember> getMember({
    required TeamId teamId,
    required MembershipId membershipId,
  }) => _teams.member(teamId, membershipId: membershipId);

  /// Gives the member [membershipId] of the team [teamId] the [roles] and
  /// [unknownRoles], in place of the ones they have. Nothing keeps the
  /// team from losing its last owner.
  TaskEither<UpdateProjectTeamException, TeamMember> updateMemberRoles({
    required TeamId teamId,
    required MembershipId membershipId,
    required Set<TeamRole> roles,
    Set<String> unknownRoles = const {},
  }) => _teams.updateRoles(
    teamId,
    membershipId: membershipId,
    roles: roles,
    unknownRoles: unknownRoles,
  );

  /// Removes the member [membershipId] from the team [teamId], or cancels
  /// the invitation. The user stays.
  TaskEither<DeleteProjectTeamException, Unit> removeMember({
    required TeamId teamId,
    required MembershipId membershipId,
  }) => _teams.removeMember(teamId, membershipId: membershipId);

  /// Accepts the invitation [membershipId] to the team [teamId] for the
  /// user [userId], with the [secret] of the link of the invitation email:
  /// for a link that leads to a backend rather than to the application.
  TaskEither<ConfirmTeamMembershipException, TeamMember> confirmMembership({
    required TeamId teamId,
    required MembershipId membershipId,
    required AuthUserId userId,
    required String secret,
  }) => _teams.confirmMembership(
    teamId,
    membershipId: membershipId,
    userId: userId,
    secret: secret,
  );
}
''';
  }
}
