import 'package:appwrite_typed/src/row_events.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// What happened to a team of the signed-in account, as reported by
/// Appwrite Realtime.
///
/// [P] is the type of the preferences of a team.
sealed class TeamEvent<P> {
  const TeamEvent();
}

/// A team was created by the signed-in account.
final class TeamCreated<P> extends TeamEvent<P> {
  /// Creates a [TeamCreated].
  const TeamCreated(this.team);

  /// The new team.
  final AuthTeam<P> team;

  @override
  String toString() => 'TeamCreated(${team.id.value})';
}

/// A team was renamed.
final class TeamUpdated<P> extends TeamEvent<P> {
  /// Creates a [TeamUpdated].
  const TeamUpdated(this.team);

  /// The team after the change.
  final AuthTeam<P> team;

  @override
  String toString() => 'TeamUpdated(${team.id.value})';
}

/// The preferences of a team were changed. The server sends only them, not
/// the team.
final class TeamPrefsUpdated<P> extends TeamEvent<P> {
  /// Creates a [TeamPrefsUpdated].
  const TeamPrefsUpdated(this.teamId, this.prefs);

  /// The team.
  final TeamId teamId;

  /// The preferences after the change.
  final P prefs;

  @override
  String toString() => 'TeamPrefsUpdated(${teamId.value}, $prefs)';
}

/// A team was deleted.
final class TeamDeleted<P> extends TeamEvent<P> {
  /// Creates a [TeamDeleted].
  const TeamDeleted(this.id);

  /// The id of the deleted team.
  final TeamId id;

  @override
  String toString() => 'TeamDeleted(${id.value})';
}

/// The connection was lost for a while and is back. What happened to the
/// teams meanwhile was not sent and will not be: read them again.
///
/// Comes after `WatchNoConnection`, once the subscription is in place again.
final class TeamEventsMissed<P> extends TeamEvent<P> {
  /// Creates a [TeamEventsMissed].
  const TeamEventsMissed();

  @override
  String toString() => 'TeamEventsMissed()';
}

/// One value of a stream of team events: an event or the reason there is
/// none.
typedef TeamEventResult<P> = Either<WatchException, TeamEvent<P>>;

/// What happened to a member of a team, as reported by Appwrite Realtime.
///
/// [I] is the type of a user id, [R] the type of the roles of the spec.
sealed class TeamMemberEvent<I, R> {
  const TeamMemberEvent();
}

/// Somebody was invited to the team, or added to it at once by the server.
final class TeamMemberAdded<I, R> extends TeamMemberEvent<I, R> {
  /// Creates a [TeamMemberAdded].
  const TeamMemberAdded(this.member);

  /// The new member; [AuthTeamMember.isConfirmed] says whether an
  /// invitation is still waiting.
  final AuthTeamMember<I, R> member;

  @override
  String toString() => 'TeamMemberAdded(${member.id.value})';
}

/// A member was changed: their roles, or an invitation was accepted.
final class TeamMemberUpdated<I, R> extends TeamMemberEvent<I, R> {
  /// Creates a [TeamMemberUpdated].
  const TeamMemberUpdated(this.member);

  /// The member after the change.
  final AuthTeamMember<I, R> member;

  @override
  String toString() => 'TeamMemberUpdated(${member.id.value})';
}

/// A member left or was removed, or an invitation was withdrawn or
/// declined.
final class TeamMemberRemoved<I, R> extends TeamMemberEvent<I, R> {
  /// Creates a [TeamMemberRemoved].
  const TeamMemberRemoved(this.id);

  /// The membership that is gone.
  final MembershipId id;

  @override
  String toString() => 'TeamMemberRemoved(${id.value})';
}

/// The connection was lost for a while and is back. What happened to the
/// members meanwhile was not sent and will not be: read them again.
///
/// Comes after `WatchNoConnection`, once the subscription is in place again.
final class TeamMemberEventsMissed<I, R> extends TeamMemberEvent<I, R> {
  /// Creates a [TeamMemberEventsMissed].
  const TeamMemberEventsMissed();

  @override
  String toString() => 'TeamMemberEventsMissed()';
}

/// One value of a stream of member events: an event or the reason there is
/// none.
typedef TeamMemberEventResult<I, R> =
    Either<WatchException, TeamMemberEvent<I, R>>;
