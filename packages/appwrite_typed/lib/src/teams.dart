import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/src/mapping_failure.dart';
import 'package:appwrite_typed/src/partial_list.dart';
import 'package:appwrite_typed/src/team_exceptions.dart';
import 'package:appwrite_typed/src/unknown_values.dart';
import 'package:fpdart/fpdart.dart';

/// The id of a team.
extension type const TeamId(String value) implements Object {}

/// The id of a membership: the place of one account in one team, or the
/// invitation to it.
extension type const MembershipId(String value) implements Object {}

/// A role in the teams of the project. The generated `TeamRole` implements
/// it; its first value is `owner`.
abstract interface class TeamRoleValue implements Enum {
  /// The role as the server keeps it.
  String get value;
}

/// The role that lets a member manage the team: rename and delete it,
/// invite, change roles, remove members. The creator of a team has it.
const _ownerRole = 'owner';

/// A team the signed-in account is a member of.
final class AuthTeam<P> implements ReportsUnknownValues {
  /// Creates an [AuthTeam].
  const AuthTeam({
    required this.id,
    required this.name,
    required this.memberCount,
    required this.prefs,
    required this.createdAt,
    required this.updatedAt,
  });

  /// The id of the team.
  final TeamId id;

  /// The name of the team.
  final String name;

  /// How many members the team has, as the server counts them.
  final int memberCount;

  /// The preferences of the team, shared by its members.
  final P prefs;

  /// When the team was created.
  final DateTime createdAt;

  /// When the team was changed last.
  final DateTime updatedAt;

  /// The values in [prefs] that this build does not know.
  @override
  Iterable<UnknownEnumValue> get unknownValues => switch (prefs) {
    final ReportsUnknownValues prefs => prefs.unknownValues,
    _ => const [],
  };

  @override
  String toString() => 'AuthTeam(id: $id, name: $name)';
}

/// A member of a team, or somebody invited to it, as another member sees
/// them.
///
/// The server does not show the account behind a membership to anybody but
/// its holder, owners of the team included: [userId], [name] and [email] of
/// another member are `None`. Tell members apart by [id].
final class AuthTeamMember<I, R> {
  /// Creates an [AuthTeamMember].
  const AuthTeamMember({
    required this.id,
    required this.teamId,
    required this.userId,
    required this.name,
    required this.email,
    required this.phone,
    required this.roles,
    required this.unknownRoles,
    required this.isOwner,
    required this.isConfirmed,
    required this.invitedAt,
    required this.joinedAt,
  });

  /// The id of the membership.
  final MembershipId id;

  /// The team.
  final TeamId teamId;

  /// The account, when the server shows it: only for the account's own
  /// membership.
  final Option<I> userId;

  /// The name of the account, when the server shows it.
  final Option<String> name;

  /// The email of the account, when the server shows it.
  final Option<String> email;

  /// The phone number of the account, when the server shows it.
  final Option<String> phone;

  /// The roles of the member that the spec lists.
  final Set<R> roles;

  /// The roles of the member that the spec does not list, as the server
  /// keeps them: set by a newer build or by a server.
  final Set<String> unknownRoles;

  /// Whether the member has the role `owner`.
  final bool isOwner;

  /// Whether the invitation was accepted. Until then the membership gives
  /// no rights.
  final bool isConfirmed;

  /// When the member was invited.
  final DateTime invitedAt;

  /// When the invitation was accepted, when it was.
  final Option<DateTime> joinedAt;

  @override
  String toString() =>
      'AuthTeamMember(id: $id, teamId: $teamId, roles: $roles, '
      'isConfirmed: $isConfirmed)';
}

/// The place of the signed-in account in a team, or an invitation to it.
final class AuthMembership<I, R> {
  /// Creates an [AuthMembership].
  const AuthMembership({
    required this.id,
    required this.userId,
    required this.teamId,
    required this.teamName,
    required this.roles,
    required this.unknownRoles,
    required this.isOwner,
    required this.isConfirmed,
    required this.invitedAt,
    required this.joinedAt,
  });

  /// The id of the membership.
  final MembershipId id;

  /// The account that is a member.
  final I userId;

  /// The team.
  final TeamId teamId;

  /// The name of the team.
  final String teamName;

  /// The roles of the account in the team that the spec lists.
  final Set<R> roles;

  /// The roles of the account that the spec does not list, as the server
  /// keeps them.
  final Set<String> unknownRoles;

  /// Whether the account has the role `owner` in the team.
  final bool isOwner;

  /// Whether the invitation was accepted. Until then the membership gives
  /// no rights, and the team cannot be read.
  final bool isConfirmed;

  /// When the account was invited.
  final DateTime invitedAt;

  /// When the invitation was accepted, when it was.
  final Option<DateTime> joinedAt;

  @override
  String toString() =>
      'AuthMembership(teamId: $teamId, roles: $roles, '
      'isConfirmed: $isConfirmed)';
}

/// An invitation to a team, as the link of the invitation email brings it
/// back to the application.
final class TeamInvitation {
  /// Creates a [TeamInvitation].
  const TeamInvitation({
    required this.teamId,
    required this.membershipId,
    required this.userId,
    required this.secret,
  });

  /// The invitation in [uri], the address the user came back by, or `None`
  /// when [uri] is not one: it lacks one of `teamId`, `membershipId`,
  /// `userId` and `secret`.
  static Option<TeamInvitation> parse(Uri uri) {
    final parameters = uri.queryParameters;
    String? read(String key) => switch (parameters[key]) {
      final value? when value.isNotEmpty => value,
      _ => null,
    };
    return switch ((
      read('teamId'),
      read('membershipId'),
      read('userId'),
      read('secret'),
    )) {
      (final teamId?, final membershipId?, final userId?, final secret?) =>
        Option.of(
          TeamInvitation(
            teamId: TeamId(teamId),
            membershipId: MembershipId(membershipId),
            userId: userId,
            secret: secret,
          ),
        ),
      _ => const Option.none(),
    };
  }

  /// The team the user is invited to.
  final TeamId teamId;

  /// The membership the invitation created.
  final MembershipId membershipId;

  /// The account invited.
  final String userId;

  /// The secret that proves the invitation. It is not shown by [toString].
  final String secret;

  @override
  String toString() =>
      'TeamInvitation(teamId: $teamId, membershipId: $membershipId, '
      'userId: $userId)';
}

/// Everything a client does with the teams of the signed-in account.
///
/// The generated client is a thin wrapper around this class: it fixes the
/// types of the id of an account, of the roles and of the preferences.
final class AccountTeams<I extends Object, R extends TeamRoleValue, P> {
  /// Creates an [AccountTeams].
  AccountTeams({
    required this._teams,
    required this._account,
    required this._toId,
    required this._roles,
    required this._toPrefs,
    required this._fromPrefs,
  });

  final Teams _teams;
  final Account _account;
  final I Function(String id) _toId;
  final List<R> _roles;
  final P Function(Map<String, dynamic> prefs) _toPrefs;
  final Map<String, dynamic> Function(P prefs) _fromPrefs;

  /// The last change of the preferences of each team that is not done yet:
  /// each waits for the one before.
  final _prefsChanges = <TeamId, Future<void>>{};

  /// The longest name of a team the server accepts.
  static const maximumNameLength = 128;

  /// How many memberships one request of the last-owner check reads.
  static const _ownerScanPage = 100;

  /// Creates a team with the signed-in account as its owner.
  ///
  /// Without [teamId] the server makes one. The name is checked before
  /// anything is sent.
  TaskEither<CreateTeamException, AuthTeam<P>> createTeam({
    required String name,
    Option<TeamId> teamId = const Option.none(),
  }) => _isNameValid(name)
      ? TaskEither<CreateTeamException, models.Team>.tryCatch(
          () => _teams.create(
            teamId: teamId.match(ID.unique, (id) => id.value),
            name: name,
          ),
          CreateTeamException.fromError,
        ).chainEither(
          (team) => _toTeam(team).mapLeft(CreateTeamMalformed.new),
        )
      : TaskEither.left(const CreateTeamInvalidName());

  /// Reads the teams the signed-in account is a confirmed member of, [limit]
  /// at a time, after the team [after] when given. With [search] only those
  /// whose name matches it.
  TaskEither<GetTeamsException, PartialList<AuthTeam<P>>> getTeams({
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<TeamId> after = const Option.none(),
  }) =>
      TaskEither<GetTeamsException, models.TeamList>.tryCatch(
        () => _teams.list(
          queries: [
            Query.limit(limit),
            if (after case Some(value: final after))
              Query.cursorAfter(after.value),
          ],
          search: search.toNullable(),
        ),
        GetTeamsException.fromError,
      ).map(
        (list) => list.teams
            .map(_toTeam)
            .toPartialList(
              total: Option.of(list.total),
              ids: [for (final team in list.teams) team.$id],
              limit: limit,
            ),
      );

  /// Reads the team [teamId].
  TaskEither<GetTeamException, AuthTeam<P>> getTeam(TeamId teamId) =>
      TaskEither<GetTeamException, models.Team>.tryCatch(
        () => _teams.get(teamId: teamId.value),
        GetTeamException.fromError,
      ).chainEither((team) => _toTeam(team).mapLeft(GetTeamMalformed.new));

  /// Renames the team [teamId]. Only an owner can.
  TaskEither<UpdateTeamException, AuthTeam<P>> renameTeam({
    required TeamId teamId,
    required String name,
  }) => _isNameValid(name)
      ? TaskEither<UpdateTeamException, models.Team>.tryCatch(
          () => _teams.updateName(teamId: teamId.value, name: name),
          UpdateTeamException.fromError,
        ).chainEither(
          (team) => _toTeam(team).mapLeft(UpdateTeamMalformed.new),
        )
      : TaskEither.left(const UpdateTeamInvalidName());

  /// Deletes the team [teamId] with all its memberships. Only an owner can.
  TaskEither<DeleteTeamException, Unit> deleteTeam(TeamId teamId) =>
      TaskEither.tryCatch(() async {
        await _teams.delete(teamId: teamId.value);
        return unit;
      }, DeleteTeamException.fromError);

  /// Reads the preferences of the team [teamId].
  TaskEither<GetTeamException, P> getTeamPrefs(TeamId teamId) =>
      TaskEither<GetTeamException, models.Preferences>.tryCatch(
        () => _teams.getPrefs(teamId: teamId.value),
        GetTeamException.fromError,
      ).chainEither(
        (prefs) =>
            _toPrefsOf(teamId.value, prefs).mapLeft(GetTeamMalformed.new),
      );

  /// Changes the preferences of the team [teamId]. Only an owner can.
  ///
  /// [change] gets the preferences as they are on the server now and returns
  /// them as they should be, for example with `copyWith`. Only what it
  /// changes is written: the server replaces the preferences whole, so they
  /// are read first, and the ones this build does not know and the ones
  /// another member has changed since stay as they are. Calls made at once
  /// for one team are carried out one after another.
  TaskEither<UpdateTeamException, P> updateTeamPrefs(
    TeamId teamId,
    P Function(P current) change,
  ) => TaskEither(() {
    final changed = (_prefsChanges[teamId] ?? Future.value()).then(
      (_) => _changePrefs(teamId, change).run(),
    );
    // One that throws, because [change] does, must not stop the next.
    late final Future<void> done;
    done = changed.then<void>((_) {}, onError: (_) {}).whenComplete(() {
      // The last one takes its place off, so the map does not grow.
      if (identical(_prefsChanges[teamId], done)) {
        unawaited(_prefsChanges.remove(teamId));
      }
    });
    _prefsChanges[teamId] = done;
    return changed;
  });

  TaskEither<UpdateTeamException, P> _changePrefs(
    TeamId teamId,
    P Function(P current) change,
  ) =>
      TaskEither<UpdateTeamException, models.Preferences>.tryCatch(
            () => _teams.getPrefs(teamId: teamId.value),
            UpdateTeamException.fromError,
          )
          .flatMap(
            (read) => TaskEither.fromEither(
              _toPrefsOf(teamId.value, read)
                  .mapLeft<UpdateTeamException>(UpdateTeamMalformed.new)
                  .map((prefs) => (read, prefs)),
            ),
          )
          .flatMap((read) {
            final (raw, current) = read;
            final before = _fromPrefs(current);
            final after = _fromPrefs(change(current));
            final changes = {
              for (final key in {...before.keys, ...after.keys})
                if (after[key] != before[key]) key: after[key],
            };
            if (changes.isEmpty) return TaskEither.of(current);
            final prefs = {...raw.data, ...changes}
              ..removeWhere(
                (key, value) => value == null && changes.containsKey(key),
              );
            return TaskEither<UpdateTeamException, models.Preferences>.tryCatch(
              () => _teams.updatePrefs(
                teamId: teamId.value,
                // The server refuses an object without a single key, so the
                // last one cannot be taken out: it is left without a value.
                prefs: prefs.isEmpty ? changes : prefs,
              ),
              UpdateTeamException.fromError,
            ).chainEither(
              (written) => _toPrefsOf(
                teamId.value,
                written,
              ).mapLeft(UpdateTeamMalformed.new),
            );
          });

  /// Reads the members of the team [teamId], [limit] at a time, after the
  /// membership [after] when given. Invitations that are not accepted yet
  /// are members too, with `isConfirmed` false.
  TaskEither<GetTeamMembersException, PartialList<AuthTeamMember<I, R>>>
  getMembers({
    required TeamId teamId,
    int limit = 25,
    Option<MembershipId> after = const Option.none(),
  }) =>
      TaskEither<GetTeamMembersException, models.MembershipList>.tryCatch(
        () => _teams.listMemberships(
          teamId: teamId.value,
          queries: [
            Query.limit(limit),
            if (after case Some(value: final after))
              Query.cursorAfter(after.value),
          ],
        ),
        GetTeamMembersException.fromError,
      ).map(
        (list) => list.memberships
            .map(_toMember)
            .toPartialList(
              total: Option.of(list.total),
              ids: [for (final member in list.memberships) member.$id],
              limit: limit,
            ),
      );

  /// Reads the membership [membershipId] of the team [teamId].
  TaskEither<GetTeamMembersException, AuthTeamMember<I, R>> getMember({
    required TeamId teamId,
    required MembershipId membershipId,
  }) =>
      TaskEither<GetTeamMembersException, models.Membership>.tryCatch(
        () => _teams.getMembership(
          teamId: teamId.value,
          membershipId: membershipId.value,
        ),
        GetTeamMembersException.fromError,
      ).chainEither(
        (member) => _toMember(member).mapLeft(GetTeamMembersMalformed.new),
      );

  /// Gives the member [membershipId] of the team [teamId] the [roles], in
  /// place of the ones they have. Only an owner can. Roles of the member
  /// that the spec does not list are lost.
  ///
  /// It works on an invitation that is not accepted yet too.
  ///
  /// Taking `owner` from the last confirmed owner fails with
  /// [UpdateTeamMemberRolesLastOwner]: a team without an owner cannot be
  /// managed by anybody. The check reads the members first, so two owners
  /// who take the role from each other at once can still leave the team
  /// without one.
  TaskEither<UpdateTeamMemberRolesException, AuthTeamMember<I, R>>
  updateMemberRoles({
    required TeamId teamId,
    required MembershipId membershipId,
    required Set<R> roles,
  }) {
    if (roles.isEmpty) {
      return TaskEither.left(const UpdateTeamMemberRolesNoRoles());
    }
    final values = [for (final role in roles) role.value];
    return (values.contains(_ownerRole)
            ? TaskEither<UpdateTeamMemberRolesException, Unit>.of(unit)
            : _keepsOwner(
                teamId,
                membershipId,
                UpdateTeamMemberRolesException.fromError,
                const UpdateTeamMemberRolesLastOwner(),
              ))
        .flatMap(
          (_) => TaskEither.tryCatch(
            () => _teams.updateMembership(
              teamId: teamId.value,
              membershipId: membershipId.value,
              roles: values,
            ),
            UpdateTeamMemberRolesException.fromError,
          ),
        )
        .chainEither(
          (member) =>
              _toMember(member).mapLeft(UpdateTeamMemberRolesMalformed.new),
        );
  }

  /// Removes the member [membershipId] from the team [teamId], or cancels
  /// the invitation when it is not accepted yet. Only an owner can.
  ///
  /// Removing the last confirmed owner fails with
  /// [RemoveTeamMemberLastOwner], as [updateMemberRoles] explains.
  TaskEither<RemoveTeamMemberException, Unit> removeMember({
    required TeamId teamId,
    required MembershipId membershipId,
  }) =>
      _keepsOwner(
        teamId,
        membershipId,
        RemoveTeamMemberException.fromError,
        const RemoveTeamMemberLastOwner(),
      ).flatMap(
        (_) => TaskEither.tryCatch(() async {
          await _teams.deleteMembership(
            teamId: teamId.value,
            membershipId: membershipId.value,
          );
          return unit;
        }, RemoveTeamMemberException.fromError),
      );

  /// Takes the signed-in account out of the team [teamId].
  ///
  /// The last confirmed owner cannot leave: it fails with
  /// [LeaveTeamLastOwner], as [updateMemberRoles] explains. Make another
  /// member an owner first, or delete the team.
  /// An invitation that is not accepted yet is not a place in the team:
  /// leaving it fails with [LeaveTeamNotMember].
  TaskEither<LeaveTeamException, Unit> leaveTeam(TeamId teamId) =>
      TaskEither<LeaveTeamException, models.MembershipList>.tryCatch(
            () => _account.listMemberships(
              queries: [Query.equal('teamId', teamId.value)],
            ),
            LeaveTeamException.fromError,
          )
          .flatMap(
            (list) => switch (list.memberships.where(
              (membership) => membership.teamId == teamId.value,
            )) {
              final own when own.isEmpty =>
                TaskEither<LeaveTeamException, models.Membership>.left(
                  const LeaveTeamNotMember(),
                ),
              final own => _keepsOwnerBesides(
                own.first,
                LeaveTeamException.fromError,
                const LeaveTeamLastOwner(),
                isOwn: () => TaskEither<LeaveTeamException, bool>.of(true),
              ).map((_) => own.first),
            },
          )
          .flatMap(
            (own) => TaskEither.tryCatch(() async {
              await _teams.deleteMembership(
                teamId: teamId.value,
                membershipId: own.$id,
              );
              return unit;
            }, LeaveTeamException.fromError),
          );

  /// Reads the teams the signed-in account is a member of or is invited
  /// to, with its roles in each, [limit] at a time, after the membership
  /// [after] when given.
  TaskEither<GetMembershipsException, PartialList<AuthMembership<I, R>>>
  getMemberships({
    int limit = 25,
    Option<MembershipId> after = const Option.none(),
  }) =>
      TaskEither<GetMembershipsException, models.MembershipList>.tryCatch(
        () => _account.listMemberships(
          queries: [
            Query.limit(limit),
            if (after case Some(value: final after))
              Query.cursorAfter(after.value),
          ],
        ),
        GetMembershipsException.fromError,
      ).map(
        (list) => list.memberships
            .map(_toMembership)
            .toPartialList(
              total: Option.of(list.total),
              ids: [for (final membership in list.memberships) membership.$id],
              limit: limit,
            ),
      );

  /// Invites [email] to the team [teamId] with [roles]. Only an owner can.
  ///
  /// The server sends an email with a link to [returnTo], which must be a
  /// platform of the project; the link brings back what
  /// [TeamInvitation.parse] reads. An email that has no account gets one,
  /// named [name]. Inviting somebody whose invitation is still open sends
  /// it again and returns the same membership, with the roles it had.
  TaskEither<InviteToTeamException, AuthTeamMember<I, R>> inviteByEmail({
    required TeamId teamId,
    required String email,
    required Set<R> roles,
    required Uri returnTo,
    Option<String> name = const Option.none(),
  }) => _invite(
    teamId: teamId,
    roles: roles,
    returnTo: returnTo,
    send: (roles, url) => _teams.createMembership(
      teamId: teamId.value,
      roles: roles,
      email: email,
      url: url,
      name: name.toNullable(),
    ),
  );

  /// Invites the account [userId] to the team [teamId] with [roles], as
  /// [inviteByEmail] does.
  TaskEither<InviteToTeamException, AuthTeamMember<I, R>> inviteUser({
    required TeamId teamId,
    required I userId,
    required Set<R> roles,
    required Uri returnTo,
  }) => _invite(
    teamId: teamId,
    roles: roles,
    returnTo: returnTo,
    send: (roles, url) => _teams.createMembership(
      teamId: teamId.value,
      roles: roles,
      userId: '$userId',
      url: url,
    ),
  );

  /// Invites the phone number [phone] to the team [teamId] with [roles], by
  /// SMS, as [inviteByEmail] does by email.
  TaskEither<InviteToTeamException, AuthTeamMember<I, R>> inviteByPhone({
    required TeamId teamId,
    required String phone,
    required Set<R> roles,
    required Uri returnTo,
    Option<String> name = const Option.none(),
  }) => _invite(
    teamId: teamId,
    roles: roles,
    returnTo: returnTo,
    send: (roles, url) => _teams.createMembership(
      teamId: teamId.value,
      roles: roles,
      phone: phone,
      url: url,
      name: name.toNullable(),
    ),
  );

  TaskEither<InviteToTeamException, AuthTeamMember<I, R>> _invite({
    required TeamId teamId,
    required Set<R> roles,
    required Uri returnTo,
    required Future<models.Membership> Function(List<String> roles, String url)
    send,
  }) => switch ((roles.isEmpty, returnTo.hasScheme)) {
    (true, _) => TaskEither.left(const InviteToTeamNoRoles()),
    (_, false) => TaskEither.left(const InviteToTeamUrlNotAllowed()),
    _ =>
      TaskEither<InviteToTeamException, models.Membership>.tryCatch(
        () => send([for (final role in roles) role.value], '$returnTo'),
        InviteToTeamException.fromError,
      ).chainEither(
        (member) => _toMember(member).mapLeft(InviteToTeamMalformed.new),
      ),
  };

  /// Succeeds unless the membership [membershipId] is the last confirmed
  /// owner of the team [teamId] and holds the signed-in account; then fails
  /// with [lastOwner].
  ///
  /// When the last owner is somebody else, the one asking is no owner: the
  /// server refuses the change itself, and says why.
  TaskEither<E, Unit> _keepsOwner<E>(
    TeamId teamId,
    MembershipId membershipId,
    E Function(Object error, StackTrace stackTrace) toFailure,
    E lastOwner,
  ) =>
      TaskEither<E, models.Membership>.tryCatch(
        () => _teams.getMembership(
          teamId: teamId.value,
          membershipId: membershipId.value,
        ),
        toFailure,
      ).flatMap(
        (membership) => _keepsOwnerBesides(
          membership,
          toFailure,
          lastOwner,
          isOwn: () =>
              TaskEither<E, models.MembershipList>.tryCatch(
                () => _account.listMemberships(
                  queries: [Query.equal('teamId', teamId.value)],
                ),
                toFailure,
              ).map(
                (own) => own.memberships.any(
                  (mine) => mine.$id == membershipId.value,
                ),
              ),
        ),
      );

  /// Succeeds unless [membership] is a confirmed owner, no other member of
  /// its team is one, and [isOwn] says it holds the signed-in account; then
  /// fails with [lastOwner].
  TaskEither<E, Unit> _keepsOwnerBesides<E>(
    models.Membership membership,
    E Function(Object error, StackTrace stackTrace) toFailure,
    E lastOwner, {
    required TaskEither<E, bool> Function() isOwn,
  }) => _isConfirmedOwner(membership)
      ? _hasOtherOwner(
          membership.teamId,
          membership.$id,
          const Option.none(),
          toFailure,
        ).flatMap(
          (has) => has
              ? TaskEither.of(unit)
              : isOwn().flatMap(
                  (own) =>
                      own ? TaskEither.left(lastOwner) : TaskEither.of(unit),
                ),
        )
      : TaskEither.of(unit);

  /// Whether the team [teamId] has a confirmed owner other than [besides],
  /// read page after page from [after].
  TaskEither<E, bool> _hasOtherOwner<E>(
    String teamId,
    String besides,
    Option<String> after,
    E Function(Object error, StackTrace stackTrace) toFailure,
  ) =>
      TaskEither<E, models.MembershipList>.tryCatch(
        () => _teams.listMemberships(
          teamId: teamId,
          queries: [
            Query.limit(_ownerScanPage),
            if (after case Some(value: final after)) Query.cursorAfter(after),
          ],
        ),
        toFailure,
      ).flatMap(
        (page) =>
            page.memberships.any(
              (member) => member.$id != besides && _isConfirmedOwner(member),
            )
            ? TaskEither.of(true)
            : page.memberships.length < _ownerScanPage
            ? TaskEither.of(false)
            : _hasOtherOwner(
                teamId,
                besides,
                Option.of(page.memberships.last.$id),
                toFailure,
              ),
      );

  static bool _isConfirmedOwner(models.Membership membership) =>
      membership.confirm && membership.roles.contains(_ownerRole);

  static bool _isNameValid(String name) =>
      name.trim().isNotEmpty && name.runes.length <= maximumNameLength;

  Either<MappingFailure, AuthTeam<P>> _toTeam(models.Team team) =>
      Either.tryCatch(
        () => AuthTeam(
          id: TeamId(team.$id),
          name: team.name,
          memberCount: team.total,
          prefs: _toPrefs(Map<String, dynamic>.from(team.prefs.data)),
          createdAt: DateTime.parse(team.$createdAt),
          updatedAt: DateTime.parse(team.$updatedAt),
        ),
        (error, stackTrace) => MappingFailure(
          itemId: team.$id,
          error: error,
          stackTrace: stackTrace,
        ),
      );

  Either<MappingFailure, P> _toPrefsOf(
    String teamId,
    models.Preferences prefs,
  ) => Either.tryCatch(
    () => _toPrefs(Map<String, dynamic>.from(prefs.data)),
    (error, stackTrace) => MappingFailure(
      itemId: teamId,
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// The roles the spec lists among [raw], and the ones it does not.
  (Set<R>, Set<String>) _rolesOf(List<String> raw) {
    final known = {for (final role in _roles) role.value: role};
    return (
      {
        for (final role in raw) ?known[role],
      },
      {
        for (final role in raw)
          if (!known.containsKey(role)) role,
      },
    );
  }

  Either<MappingFailure, AuthTeamMember<I, R>> _toMember(
    models.Membership membership,
  ) => Either.tryCatch(() {
    final (roles, unknownRoles) = _rolesOf(membership.roles);
    return AuthTeamMember(
      id: MembershipId(membership.$id),
      teamId: TeamId(membership.teamId),
      userId: _present(membership.userId).map(_toId),
      name: _present(membership.userName),
      email: _present(membership.userEmail),
      phone: _present(membership.userPhone),
      roles: roles,
      unknownRoles: unknownRoles,
      isOwner: membership.roles.contains(_ownerRole),
      isConfirmed: membership.confirm,
      invitedAt: DateTime.parse(membership.invited),
      joinedAt: Option.fromNullable(DateTime.tryParse(membership.joined)),
    );
  }, (error, stackTrace) => _failure(membership, error, stackTrace));

  Either<MappingFailure, AuthMembership<I, R>> _toMembership(
    models.Membership membership,
  ) => Either.tryCatch(() {
    final (roles, unknownRoles) = _rolesOf(membership.roles);
    return AuthMembership(
      id: MembershipId(membership.$id),
      userId: _toId(membership.userId),
      teamId: TeamId(membership.teamId),
      teamName: membership.teamName,
      roles: roles,
      unknownRoles: unknownRoles,
      isOwner: membership.roles.contains(_ownerRole),
      isConfirmed: membership.confirm,
      invitedAt: DateTime.parse(membership.invited),
      joinedAt: Option.fromNullable(DateTime.tryParse(membership.joined)),
    );
  }, (error, stackTrace) => _failure(membership, error, stackTrace));

  static MappingFailure _failure(
    models.Membership membership,
    Object error,
    StackTrace stackTrace,
  ) => MappingFailure(
    itemId: membership.$id,
    error: error,
    stackTrace: stackTrace,
  );
}

/// The server sends an empty string for what is not set, or not shown.
Option<String> _present(String value) =>
    value.isEmpty ? const Option.none() : Option.of(value);

/// The cursor of a page of teams.
extension TeamPageCursors<P> on PartialList<AuthTeam<P>> {
  /// What to pass as `after` for the page after this one, or `None` when
  /// this page came shorter than the limit.
  Option<TeamId> get nextCursor => nextRowId.map(TeamId.new);
}

/// The cursor of a page of the members of a team.
extension TeamMemberPageCursors<I extends Object, R extends TeamRoleValue>
    on PartialList<AuthTeamMember<I, R>> {
  /// What to pass as `after` for the page after this one, or `None` when
  /// this page came shorter than the limit.
  Option<MembershipId> get nextCursor => nextRowId.map(MembershipId.new);
}

/// The cursor of a page of the memberships of the signed-in account.
extension MembershipPageCursors<I extends Object, R extends TeamRoleValue>
    on PartialList<AuthMembership<I, R>> {
  /// What to pass as `after` for the page after this one, or `None` when
  /// this page came shorter than the limit.
  Option<MembershipId> get nextCursor => nextRowId.map(MembershipId.new);
}
