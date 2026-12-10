import 'package:appwrite_typed_core/src/account_links.dart';
import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:appwrite_typed_core/src/partial_list.dart';
import 'package:appwrite_typed_core/src/team_ids.dart';
import 'package:appwrite_typed_core/src/unknown_values.dart';
import 'package:fpdart/fpdart.dart';

/// A role in the teams of the project. The generated `TeamRole` implements
/// it; its first value is `owner`.
abstract interface class TeamRoleValue implements Enum {
  /// The role as the server keeps it.
  String get value;
}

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

/// Reads teams and their members from the maps of the SDK, with the types
/// of a spec: [I] of an account id, [R] of a role, [P] of the preferences.
///
/// The device and the server read teams the same way through it.
final class TeamReader<I, R extends TeamRoleValue, P> {
  /// Creates a [TeamReader].
  const TeamReader({
    required this.toId,
    required this.roles,
    required this.toPrefs,
    required this.fromPrefs,
  });

  /// The typed id of the account with the id [id].
  final I Function(String id) toId;

  /// The roles the spec lists.
  final List<R> roles;

  /// The typed preferences of a team from their map.
  final P Function(Map<String, dynamic> prefs) toPrefs;

  /// The map of typed preferences.
  final Map<String, dynamic> Function(P prefs) fromPrefs;

  /// [team], the `toMap()` of a `Team`, whose `prefs` is the `toMap()` of
  /// the `Preferences`: their keys under `data`.
  Either<MappingFailure, AuthTeam<P>> team(Map<String, dynamic> team) =>
      Either.tryCatch(
        () => AuthTeam(
          id: TeamId(team[r'$id'] as String),
          name: team['name'] as String,
          memberCount: (team['total'] as num).toInt(),
          prefs: toPrefs(_map(_map(team['prefs'])['data'])),
          createdAt: DateTime.parse(team[r'$createdAt'] as String),
          updatedAt: DateTime.parse(team[r'$updatedAt'] as String),
        ),
        (error, stackTrace) => MappingFailure(
          itemId: '${team[r'$id']}',
          error: error,
          stackTrace: stackTrace,
        ),
      );

  /// The preferences of the team [teamId] in [prefs], the `data` of the
  /// `Preferences` the SDK reads.
  Either<MappingFailure, P> prefs(String teamId, Map<String, dynamic> prefs) =>
      Either.tryCatch(
        () => toPrefs(prefs),
        (error, stackTrace) => MappingFailure(
          itemId: teamId,
          error: error,
          stackTrace: stackTrace,
        ),
      );

  /// [membership], the `toMap()` of a `Membership`.
  Either<MappingFailure, AuthTeamMember<I, R>> member(
    Map<String, dynamic> membership,
  ) => Either.tryCatch(
    () {
      final raw = [for (final role in membership['roles'] as List) '$role'];
      final (known, unknown) = rolesOf(raw);
      return AuthTeamMember(
        id: MembershipId(membership[r'$id'] as String),
        teamId: TeamId(membership['teamId'] as String),
        userId: _text(membership['userId']).map(toId),
        name: _text(membership['userName']),
        email: _text(membership['userEmail']),
        phone: _text(membership['userPhone']),
        roles: known,
        unknownRoles: unknown,
        isOwner: raw.contains('owner'),
        isConfirmed: membership['confirm'] as bool,
        invitedAt: DateTime.parse(membership['invited'] as String),
        joinedAt: Option.fromNullable(
          DateTime.tryParse('${membership['joined'] ?? ''}'),
        ),
      );
    },
    (error, stackTrace) => MappingFailure(
      itemId: '${membership[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// The roles the spec lists among [raw], and the ones it does not.
  (Set<R>, Set<String>) rolesOf(List<String> raw) {
    final known = {for (final role in roles) role.value: role};
    return (
      {for (final role in raw) ?known[role]},
      {
        for (final role in raw)
          if (!known.containsKey(role)) role,
      },
    );
  }

  /// What to write for the preferences [raw] read from the server, when
  /// [change] turns their typed value [current] into a new one: the keys
  /// [change] changed over [raw], so a key this build does not know stays.
  /// None when nothing changed.
  Option<Map<String, dynamic>> changedPrefs(
    Map<String, dynamic> raw,
    P current,
    P Function(P current) change,
  ) {
    final before = fromPrefs(current);
    final after = fromPrefs(change(current));
    final changes = {
      for (final key in {...before.keys, ...after.keys})
        if (after[key] != before[key]) key: after[key],
    };
    if (changes.isEmpty) return const Option.none();
    final prefs = {...raw, ...changes}
      ..removeWhere((key, value) => value == null && changes.containsKey(key));
    // The server refuses an object without a single key, so the last one
    // cannot be taken out: it is left without a value.
    return Option.of(prefs.isEmpty ? changes : prefs);
  }
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

/// The server sends an empty string for what is not set, or not shown.
Option<String> _text(Object? value) => switch (value) {
  final String text when text.isNotEmpty => Option.of(text),
  _ => const Option.none(),
};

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
