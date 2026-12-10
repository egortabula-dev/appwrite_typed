import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/src/row_events.dart';
import 'package:appwrite_typed/src/team_events.dart';
import 'package:appwrite_typed/src/team_exceptions.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// The role that lets a member manage the team: rename and delete it,
/// invite, change roles, remove members. The creator of a team has it.
const _ownerRole = 'owner';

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
    required I Function(String id) toId,
    required List<R> roles,
    required P Function(Map<String, dynamic> prefs) toPrefs,
    required Map<String, dynamic> Function(P prefs) fromPrefs,
  }) : _toId = toId,
       _reader = TeamReader(
         toId: toId,
         roles: roles,
         toPrefs: toPrefs,
         fromPrefs: fromPrefs,
       );

  final Teams _teams;
  final Account _account;
  final I Function(String id) _toId;
  final TeamReader<I, R, P> _reader;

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
            return _reader
                .changedPrefs(
                  Map<String, dynamic>.from(raw.data),
                  current,
                  change,
                )
                .match(
                  () => TaskEither.of(current),
                  (prefs) =>
                      TaskEither<
                            UpdateTeamException,
                            models.Preferences
                          >.tryCatch(
                            () => _teams.updatePrefs(
                              teamId: teamId.value,
                              prefs: prefs,
                            ),
                            UpdateTeamException.fromError,
                          )
                          .chainEither(
                            (written) => _toPrefsOf(
                              teamId.value,
                              written,
                            ).mapLeft(UpdateTeamMalformed.new),
                          ),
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

  /// Watches the teams of the signed-in account, or only the team
  /// [teamId]: emits an event every time one is created, renamed, has its
  /// preferences changed or is deleted.
  ///
  /// The server sends the events of a team to its members, the ones still
  /// invited too, and the creation of a team to the account that created
  /// it. The subscription opens when the stream is listened to and closes
  /// when the listener cancels. Failures arrive as values: the stream itself
  /// never emits an error. When the connection is lost the stream gives
  /// `WatchNoConnection`, and when it is back [TeamEventsMissed]; it goes on
  /// in between.
  Stream<TeamEventResult<P>> watchTeams({
    required Realtime realtime,
    Option<TeamId> teamId = const Option.none(),
  }) => watchEvents(
    realtime: realtime,
    channels: [
      teamId.match(Channel.teams, (id) => Channel.team(id.value).toString()),
    ],
    missed: TeamEventsMissed.new,
    byName: (events, payload) =>
        Option.fromNullable(
          events.map(_prefsChangeOf).nonNulls.firstOrNull,
        ).map(
          (id) =>
              TeamPrefsUpdated(TeamId(id), _thrown(_reader.prefs(id, payload))),
        ),
    toEvent: (kind, payload) => switch (kind) {
      EventKind.delete => TeamDeleted(TeamId(payload[r'$id'] as String)),
      EventKind.create => TeamCreated(_teamOf(payload)),
      EventKind.update || EventKind.upsert => TeamUpdated(_teamOf(payload)),
    },
  );

  /// Watches the members of the team [teamId], the invited ones too: emits
  /// an event every time one is invited or added, changed or removed.
  ///
  /// The server sends them to the members of the team: a member who is
  /// removed gets the removal, then nothing more. The server keeps no
  /// channel for one team, so the stream hears the memberships of every
  /// team of the account and gives the ones of [teamId].
  ///
  /// The server shows the account behind a membership to nobody here:
  /// [AuthTeamMember.userId], `name` and `email` are `None`, for one's own
  /// membership too. Tell members apart by their membership id, and read
  /// them again for the rest.
  ///
  /// The subscription opens when the stream is listened to and closes when
  /// the listener cancels. Failures arrive as values: the stream itself
  /// never emits an error. When the connection is lost the stream gives
  /// `WatchNoConnection`, and when it is back [TeamMemberEventsMissed]; it
  /// goes on in between.
  Stream<TeamMemberEventResult<I, R>> watchMembers({
    required Realtime realtime,
    required TeamId teamId,
  }) => watchEvents(
    realtime: realtime,
    channels: [Channel.memberships()],
    missed: TeamMemberEventsMissed.new,
    isSkipped: (_, payload) => payload['teamId'] != teamId.value,
    toEvent: (kind, payload) => switch (kind) {
      EventKind.delete => TeamMemberRemoved(
        MembershipId(payload[r'$id'] as String),
      ),
      EventKind.create => TeamMemberAdded(_memberOf(payload)),
      EventKind.update || EventKind.upsert => TeamMemberUpdated(
        _memberOf(payload),
      ),
    },
  );

  /// The id of the team whose preferences [event] says were changed, as
  /// `teams.<id>.update.prefs`; null for any other event. An id may hold
  /// dots, so it is what lies between the two ends.
  static String? _prefsChangeOf(String event) =>
      event.startsWith('teams.') &&
          event.endsWith('.update.prefs') &&
          !event.contains('*') &&
          event.length > 'teams.'.length + '.update.prefs'.length
      ? event.substring(
          'teams.'.length,
          event.length - '.update.prefs'.length,
        )
      : null;

  /// Throws when [payload] cannot be read.
  AuthTeam<P> _teamOf(Map<String, dynamic> payload) =>
      _thrown(_toTeam(models.Team.fromMap(payload)));

  /// Throws when [payload] cannot be read.
  AuthTeamMember<I, R> _memberOf(Map<String, dynamic> payload) =>
      _thrown(_toMember(models.Membership.fromMap(payload)));

  static T _thrown<T>(Either<MappingFailure, T> read) => read.getOrElse(
    (failure) => Error.throwWithStackTrace(failure.error, failure.stackTrace),
  );

  static bool _isConfirmedOwner(models.Membership membership) =>
      membership.confirm && membership.roles.contains(_ownerRole);

  static bool _isNameValid(String name) =>
      name.trim().isNotEmpty && name.runes.length <= maximumNameLength;

  Either<MappingFailure, AuthTeam<P>> _toTeam(models.Team team) =>
      _reader.team(team.toMap());

  Either<MappingFailure, P> _toPrefsOf(
    String teamId,
    models.Preferences prefs,
  ) => _reader.prefs(teamId, Map<String, dynamic>.from(prefs.data));

  Either<MappingFailure, AuthTeamMember<I, R>> _toMember(
    models.Membership membership,
  ) => _reader.member(membership.toMap());

  Either<MappingFailure, AuthMembership<I, R>> _toMembership(
    models.Membership membership,
  ) => Either.tryCatch(() {
    final (roles, unknownRoles) = _reader.rolesOf(membership.roles);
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
