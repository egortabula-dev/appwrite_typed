import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/team_exceptions.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';

/// Who [ProjectTeams.addMember] adds to a team.
sealed class NewTeamMember<I> {
  const NewTeamMember();

  /// The user [userId], who must exist.
  const factory NewTeamMember.user(I userId) = TeamMemberByUser<I>;

  /// The user with [email]. The server creates one, named [name], when the
  /// project has none with it.
  const factory NewTeamMember.email(String email, {Option<String> name}) =
      TeamMemberByEmail<I>;

  /// The user with the phone number [phone], in E.164. The server creates
  /// one, named [name], when the project has none with it.
  const factory NewTeamMember.phone(String phone, {Option<String> name}) =
      TeamMemberByPhone<I>;
}

/// [NewTeamMember.user].
final class TeamMemberByUser<I> extends NewTeamMember<I> {
  /// Creates a [TeamMemberByUser].
  const TeamMemberByUser(this.userId);

  /// The user.
  final I userId;
}

/// [NewTeamMember.email].
final class TeamMemberByEmail<I> extends NewTeamMember<I> {
  /// Creates a [TeamMemberByEmail].
  const TeamMemberByEmail(this.email, {this.name = const Option.none()});

  /// The email of the user.
  final String email;

  /// The name of a user the server creates.
  final Option<String> name;
}

/// [NewTeamMember.phone].
final class TeamMemberByPhone<I> extends NewTeamMember<I> {
  /// Creates a [TeamMemberByPhone].
  const TeamMemberByPhone(this.phone, {this.name = const Option.none()});

  /// The phone number of the user.
  final String phone;

  /// The name of a user the server creates.
  final Option<String> name;
}

/// The teams of the project and their members, managed with an API key.
///
/// The key acts for nobody: it creates a team with no member, adds a member
/// at once without an invitation, and changes any team. [I] is the type of
/// the id of a user, [R] of a role and [P] of the preferences of a team;
/// the generated `ProjectTeamsClient` fixes them from the spec.
final class ProjectTeams<I extends Object, R extends TeamRoleValue, P> {
  /// Creates a [ProjectTeams] over [teams].
  // Private named parameters are Dart 3.12, newer than a server package.
  ProjectTeams({
    required Teams teams,
    required I Function(String id) toId,
    required String Function(I id) idOf,
    required List<R> roles,
    required P Function(Map<String, dynamic> prefs) toPrefs,
    required Map<String, dynamic> Function(P prefs) fromPrefs,
  }) : _teams = teams,
       _idOf = idOf,
       _reader = TeamReader(
         toId: toId,
         roles: roles,
         toPrefs: toPrefs,
         fromPrefs: fromPrefs,
       );

  final Teams _teams;
  final String Function(I id) _idOf;
  final TeamReader<I, R, P> _reader;

  /// Creates a team named [name], with no member. Without [id] the server
  /// picks one.
  TaskEither<CreateProjectTeamException, AuthTeam<P>> create({
    required String name,
    Option<TeamId> id = const Option.none(),
  }) => TaskEither.tryCatch(
    () => _teams.create(
      teamId: id.map((id) => id.value).getOrElse(ID.unique),
      name: name,
    ),
    createProjectTeamExceptionOf,
  ).chainEither((team) => _team(team).mapLeft(CreateProjectTeamMalformed.new));

  /// Reads the team [id].
  TaskEither<GetProjectTeamException, AuthTeam<P>> get(TeamId id) =>
      TaskEither.tryCatch(
        () => _teams.get(teamId: id.value),
        getProjectTeamExceptionOf,
      ).chainEither((team) => _team(team).mapLeft(GetProjectTeamMalformed.new));

  /// Reads a page of the teams of the project.
  ///
  /// [search] looks for the text in the names and the ids. [limit] is the
  /// size of the page, 25 unless set; the next page starts after the
  /// `nextCursor` of this one, given as [after].
  TaskEither<ListProjectTeamsException, PartialList<AuthTeam<P>>> list({
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<TeamId> after = const Option.none(),
    bool total = true,
  }) =>
      TaskEither.tryCatch(
        () => _teams.list(
          queries: [
            Query.limit(limit),
            if (after case Some(:final value)) Query.cursorAfter(value.value),
          ],
          search: search.toNullable(),
          total: total,
        ),
        listProjectTeamsExceptionOf,
      ).map(
        (page) => page.teams
            .map(_team)
            .toPartialList(
              total: total ? Option.of(page.total) : const Option.none(),
              ids: [for (final team in page.teams) team.$id],
              limit: limit,
            ),
      );

  /// Renames the team [id].
  TaskEither<UpdateProjectTeamException, AuthTeam<P>> rename(
    TeamId id, {
    required String name,
  }) => TaskEither.tryCatch(
    () => _teams.updateName(teamId: id.value, name: name),
    updateProjectTeamExceptionOf,
  ).chainEither((team) => _team(team).mapLeft(UpdateProjectTeamMalformed.new));

  /// Deletes the team [id] and its memberships. The users stay.
  TaskEither<DeleteProjectTeamException, Unit> delete(TeamId id) =>
      TaskEither.tryCatch(() async {
        await _teams.delete(teamId: id.value);
        return unit;
      }, deleteProjectTeamExceptionOf);

  /// Reads the preferences of the team [id].
  TaskEither<GetProjectTeamException, P> getPrefs(TeamId id) =>
      TaskEither.tryCatch(
        () => _teams.getPrefs(teamId: id.value),
        getProjectTeamExceptionOf,
      ).chainEither(
        (prefs) => _prefs(id, prefs).mapLeft(GetProjectTeamMalformed.new),
      );

  /// Changes the preferences of the team [id].
  ///
  /// [change] gets the preferences as they are on the server and returns
  /// them as they should be. The server replaces them whole, so they are
  /// read first and only what [change] changed is written: the preferences
  /// the spec does not list stay. A change made by someone else between
  /// the read and the write to the same key is lost.
  TaskEither<UpdateProjectTeamException, P> updatePrefs(
    TeamId id,
    P Function(P current) change,
  ) =>
      TaskEither.tryCatch(
            () => _teams.getPrefs(teamId: id.value),
            updateProjectTeamExceptionOf,
          )
          .flatMap(
            (raw) => TaskEither.fromEither(
              _prefs(
                id,
                raw,
              ).mapLeft(UpdateProjectTeamMalformed.new).map((p) => (raw, p)),
            ),
          )
          .flatMap((read) {
            final (raw, current) = read;
            return _reader
                .changedPrefs(_data(raw), current, change)
                .match(
                  () => TaskEither.of(current),
                  (prefs) =>
                      TaskEither.tryCatch(
                        () =>
                            _teams.updatePrefs(teamId: id.value, prefs: prefs),
                        updateProjectTeamExceptionOf,
                      ).chainEither(
                        (written) => _prefs(
                          id,
                          written,
                        ).mapLeft(UpdateProjectTeamMalformed.new),
                      ),
                );
          });

  /// Adds [who] to the team [teamId] with [roles], at once: the
  /// membership is confirmed and no invitation is sent.
  ///
  /// An email or a phone number nobody in the project has makes a new user.
  /// [unknownRoles] are roles the spec does not list, written as they are.
  /// Without [id] the server picks the id of the membership.
  TaskEither<AddTeamMemberException, AuthTeamMember<I, R>> addMember(
    TeamId teamId, {
    required NewTeamMember<I> who,
    Set<R> roles = const {},
    Set<String> unknownRoles = const {},
    Option<MembershipId> id = const Option.none(),
  }) =>
      TaskEither.tryCatch(
        () => _teams.createMembership(
          teamId: teamId.value,
          roles: _roles(roles, unknownRoles),
          userId: switch (who) {
            TeamMemberByUser(:final userId) => _idOf(userId),
            _ => null,
          },
          email: switch (who) {
            TeamMemberByEmail(:final email) => email,
            _ => null,
          },
          phone: switch (who) {
            TeamMemberByPhone(:final phone) => phone,
            _ => null,
          },
          name: switch (who) {
            TeamMemberByEmail(:final name) ||
            TeamMemberByPhone(:final name) => name.toNullable(),
            TeamMemberByUser() => null,
          },
          membershipId: id.map((id) => id.value).toNullable(),
        ),
        addTeamMemberExceptionOf,
      ).chainEither(
        (member) => _member(member).mapLeft(AddTeamMemberMalformed.new),
      );

  /// Reads the member [membershipId] of the team [teamId].
  TaskEither<GetProjectTeamException, AuthTeamMember<I, R>> member(
    TeamId teamId, {
    required MembershipId membershipId,
  }) =>
      TaskEither.tryCatch(
        () => _teams.getMembership(
          teamId: teamId.value,
          membershipId: membershipId.value,
        ),
        getProjectTeamExceptionOf,
      ).chainEither(
        (member) => _member(member).mapLeft(GetProjectTeamMalformed.new),
      );

  /// Reads a page of the members of the team [teamId], invitations not
  /// accepted yet included.
  ///
  /// [search] looks for the text in the names, the emails and the ids.
  TaskEither<ListProjectTeamsException, PartialList<AuthTeamMember<I, R>>>
  members(
    TeamId teamId, {
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<MembershipId> after = const Option.none(),
    bool total = true,
  }) =>
      TaskEither.tryCatch(
        () => _teams.listMemberships(
          teamId: teamId.value,
          queries: [
            Query.limit(limit),
            if (after case Some(:final value)) Query.cursorAfter(value.value),
          ],
          search: search.toNullable(),
          total: total,
        ),
        listProjectTeamsExceptionOf,
      ).map(
        (page) => page.memberships
            .map(_member)
            .toPartialList(
              total: total ? Option.of(page.total) : const Option.none(),
              ids: [for (final member in page.memberships) member.$id],
              limit: limit,
            ),
      );

  /// Gives the member [membershipId] of the team [teamId] the [roles] and
  /// [unknownRoles], in place of the ones they have.
  ///
  /// Unlike the client of the device, nothing keeps a team from losing its
  /// last owner: the key manages any team.
  TaskEither<UpdateProjectTeamException, AuthTeamMember<I, R>> updateRoles(
    TeamId teamId, {
    required MembershipId membershipId,
    required Set<R> roles,
    Set<String> unknownRoles = const {},
  }) =>
      TaskEither.tryCatch(
        () => _teams.updateMembership(
          teamId: teamId.value,
          membershipId: membershipId.value,
          roles: _roles(roles, unknownRoles),
        ),
        updateProjectTeamExceptionOf,
      ).chainEither(
        (member) => _member(member).mapLeft(UpdateProjectTeamMalformed.new),
      );

  /// Removes the member [membershipId] from the team [teamId], or cancels
  /// the invitation. The user stays.
  TaskEither<DeleteProjectTeamException, Unit> removeMember(
    TeamId teamId, {
    required MembershipId membershipId,
  }) => TaskEither.tryCatch(() async {
    await _teams.deleteMembership(
      teamId: teamId.value,
      membershipId: membershipId.value,
    );
    return unit;
  }, deleteProjectTeamExceptionOf);

  /// Accepts the invitation [membershipId] to the team [teamId] for the
  /// user [userId], with the [secret] of the link the invitation email
  /// brought: what a backend does when the link leads to it rather than to
  /// the application.
  ///
  /// The server also opens a session for the user; the key does not need
  /// it, and it is not returned.
  TaskEither<ConfirmTeamMembershipException, AuthTeamMember<I, R>>
  confirmMembership(
    TeamId teamId, {
    required MembershipId membershipId,
    required I userId,
    required String secret,
  }) =>
      TaskEither.tryCatch(
        () => _teams.updateMembershipStatus(
          teamId: teamId.value,
          membershipId: membershipId.value,
          userId: _idOf(userId),
          secret: secret,
        ),
        confirmTeamMembershipExceptionOf,
      ).chainEither(
        (member) => _member(member).mapLeft(ConfirmTeamMembershipMalformed.new),
      );

  static List<String> _roles(Set<TeamRoleValue> roles, Set<String> unknown) => [
    for (final role in roles) role.value,
    ...unknown,
  ];

  static Map<String, dynamic> _data(models.Preferences prefs) =>
      Map<String, dynamic>.from(prefs.data);

  Either<MappingFailure, AuthTeam<P>> _team(models.Team team) =>
      _reader.team(team.toMap());

  Either<MappingFailure, P> _prefs(TeamId id, models.Preferences prefs) =>
      _reader.prefs(id.value, _data(prefs));

  Either<MappingFailure, AuthTeamMember<I, R>> _member(
    models.Membership membership,
  ) => _reader.member(membership.toMap());
}
