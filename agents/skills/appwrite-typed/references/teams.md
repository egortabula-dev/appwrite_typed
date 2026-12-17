# Teams

Appwrite teams are groups of accounts with roles inside the group; rows and
files are shared with them through permissions (`team:<id>`,
`team:<id>/<role>`). Read this file when the app creates teams, invites
people, changes roles or team preferences, watches teams in Realtime, or when
a function or backend manages teams with an API key. The Flutter side is
`TeamsClient` (package `appwrite_typed`, SDK `appwrite`); the server side is
`ProjectTeamsClient` (package `appwrite_typed_server`, SDK `dart_appwrite`).

## Contents

- Spec
- What is generated
- Create the clients (Flutter)
- Create, read, rename, delete a team
- Team preferences
- Members and memberships
- Invite people and accept an invitation
- Roles and the last owner
- Watch teams and members (Flutter only)
- Teams in row and file permissions
- Failures (Flutter)
- Retries and sign-out
- Teams on the server: `ProjectTeamsClient`
- Failures (server)
- Not supported / limits
- See also

## Spec

`teams:` sits in a package next to `auth:`. In a Flutter package it needs
`auth` in the same package, because accepting an invitation signs the user in
and members are accounts.

```yaml
packages:
  auth_client:
    auth: { ... }
    teams:
      roles: [agent, viewer]          # owner always exists and comes first
      prefs:                          # optional; same grammar as auth.prefs
        plan: { type: enum, values: [free, pro], default: free }
        color: string

  accounts_server:
    target: server                    # gives ProjectTeamsClient; auth not needed
    teams:
      roles: [agent, viewer]
      prefs:
        plan: { type: enum, values: [free, pro], default: free }
        color: string
```

- `teams: {}` is valid: the only role is then `owner` and there are no prefs.
- Role names match `^[A-Za-z0-9._-]{1,32}$`. Every role written in the
  `permissions` of a table or bucket (`team:support/agent`) must be listed in
  `roles`, so that the generator can check it.
- A pref without `default` becomes an `Option`. An enum pref gets an enum named
  `Team` + the pref name (`plan` -> `TeamPlan`); `role`, `id` and `member` are
  taken as pref names for that reason.
- Teams have no schema on the server, so nothing about them is pulled into the
  snapshot.

## What is generated

Same names in a Flutter and a server package (examples:
`examples/blog/auth_client/lib/src/teams_client.dart`,
`examples/blog/accounts_server/lib/src/project_teams_client.dart`).

| Name | What it is |
|---|---|
| `TeamsClient` (Flutter) / `ProjectTeamsClient` (server) | the client |
| `enum TeamRole implements TeamRoleValue` | the spec roles, `owner` first; `.value` is the server string |
| `TeamPrefs` | dart_mappable class of the prefs, `copyWith`, `toMap`, `fromMap` |
| `TeamPlan` (one per enum pref) | enum of the pref values |
| `typedef Team = AuthTeam<TeamPrefs>` | a team: `id` (`TeamId`), `name`, `memberCount`, `prefs`, `createdAt`, `updatedAt` |
| `typedef TeamMember = AuthTeamMember<AuthUserId, TeamRole>` | a member or invitee: `id` (`MembershipId`), `teamId`, `userId`, `name`, `email`, `phone` (all `Option`), `roles` (`Set<TeamRole>`), `unknownRoles` (`Set<String>`), `isOwner`, `isConfirmed`, `invitedAt`, `joinedAt` (`Option`) |
| `typedef TeamMembership = AuthMembership<AuthUserId, TeamRole>` | the signed-in account's own place in a team: `id`, `userId`, `teamId`, `teamName`, `roles`, `unknownRoles`, `isOwner`, `isConfirmed`, `invitedAt`, `joinedAt` |
| `acceptTeamInvitation` on `AuthClient` (Flutter) | accept an invitation link |

`TeamId` and `MembershipId` are extension types over `String` from
`appwrite_typed_core` (re-exported by both runtime packages). Build one from a
string with `TeamId('...')`; read the string with `.value`.

## Create the clients (Flutter)

```dart
import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart';

final auth = AuthClient(
  account: Account(client),
  realtime: Realtime(client),
  teams: Teams(client),            // this parameter exists only with `teams:`
);
final teams = TeamsClient(teams: Teams(client), account: Account(client));
```

Both constructors also take `observer`, `timeout` (default
`defaultCallTimeout`) and `retry` (default none). `TeamsClient` does not take
`Realtime`: the watch methods take it per call.

## Create, read, rename, delete a team

```dart
// The creator becomes owner. Without teamId the server picks one.
final created = await teams.createTeam(name: 'Support').run();

// Own id: a retry after a lost answer fails with CreateTeamAlreadyExists
// instead of creating a second team.
await teams
    .createTeam(name: 'Support', teamId: const Some(TeamId('support')))
    .run();

final team = await teams.getTeam(teamId).run();
await teams.renameTeam(teamId: teamId, name: 'Support EU').run();
await teams.deleteTeam(teamId).run();               // owners only

// Teams the account is a confirmed member of, 25 a page by default.
final page = await teams.getTeams(search: const Some('Supp')).run();
page.match(
  (failure) => showError(failure),
  (page) {
    show(page.items);
    // page.failures: teams that did not parse; they do not fail the call.
    // Next page: after: page.nextCursor (an Option<TeamId>; None on the last page).
  },
);
```

- `TeamsClient.maximumNameLength` is 128. An empty or longer name fails with
  `CreateTeamInvalidName` / `UpdateTeamInvalidName` before any request.
- `getTeams` lists only confirmed memberships; a pending invitee does not see
  the team (`getTeam` gives `GetTeamNotFound`). Use `getMemberships` to see
  invitations.
- Pagination of `getTeams`, `getMembers`, `getMemberships`: `limit` (default
  25) and `after`. `page.nextCursor` is typed: `TeamId` for teams,
  `MembershipId` for members and memberships.

## Team preferences

Prefs are shared by all members. Only owners write them.

```dart
final prefs = await teams.getTeamPrefs(teamId).run();   // Either<GetTeamException, TeamPrefs>

await teams
    .updateTeamPrefs(
      teamId,
      (current) => current.copyWith(plan: const KnownValue(TeamPlan.pro)),
    )
    .run();
```

- `updateTeamPrefs` reads the current prefs, applies your function and writes
  only the keys it changed. Keys this build does not know, and keys another
  member changed meanwhile, stay. Calls made at once for one team run one
  after another on the client.
- An enum pref is an `EnumValue<TeamPlan>`: `KnownValue(TeamPlan.pro)` or
  `UnknownValue` when the server holds a value a newer build wrote (it is
  written back as read). Read it with a `switch`:
  `switch (prefs.plan) { KnownValue(:final value) => ..., UnknownValue(:final raw) => ... }`.
- `Team.unknownValues` / `TeamPrefs.unknownValues` list such unknown values.

## Members and memberships

```dart
// Members of one team, invitees included (isConfirmed == false).
final members = await teams.getMembers(teamId: teamId).run();
final one = await teams.getMember(teamId: teamId, membershipId: m).run();

// The signed-in account's own teams and invitations, with its roles.
final mine = await teams.getMemberships().run();

await teams.removeMember(teamId: teamId, membershipId: m).run(); // or cancel an invitation
await teams.leaveTeam(teamId).run();
```

**Who is visible.** On the client the server shows the account behind a
membership only to its holder. For other members `userId`, `name`, `email` and
`phone` are `None`, even for an owner. Tell members apart by `TeamMember.id`
(the membership id), not by user id. A backend with a key sees them all (see
the server section).

## Invite people and accept an invitation

Three methods, so that "invite nobody" cannot be written. All need an owner
and a `returnTo` that is a platform of the project.

```dart
final returnTo = Uri.parse('myapp://join');   // registered platform in the console

await teams
    .inviteByEmail(
      teamId: teamId,
      email: 'bo@example.com',
      roles: {TeamRole.agent},
      returnTo: returnTo,
      name: const Some('Bo'),                 // name of an account the server creates
    )
    .run();
await teams
    .inviteUser(teamId: teamId, userId: userId, roles: {TeamRole.viewer}, returnTo: returnTo)
    .run();
await teams
    .inviteByPhone(teamId: teamId, phone: '+15551234567', roles: {TeamRole.viewer}, returnTo: returnTo)
    .run();
```

When the app is opened by the invitation link:

```dart
switch (TeamInvitation.parse(uri)) {
  case Some(value: final invitation):
    final result = await auth.acceptTeamInvitation(invitation).run();
    result.match(
      (failure) => switch (failure) {
        AcceptTeamInvitationOtherAccount() => askToSignOutFirst(),
        AcceptTeamInvitationInvalidSecret() ||
        AcceptTeamInvitationNotFound() => showLinkExpired(),
        AcceptTeamInvitationAlreadyAccepted() => openTeam(invitation.teamId),
        _ => showError(failure),
      },
      (user) => openTeam(invitation.teamId),     // signed in; auth.state is SignedIn
    );
  case None():
    // not an invitation: try AuthCallback.parse(uri) and the other links
}
```

- `TeamInvitation.parse` reads `teamId`, `membershipId`, `userId` and `secret`
  from the query; any missing gives `None`. Its `toString` hides the secret.
- `acceptTeamInvitation` creates a session, re-reads the account and announces
  `SignedIn` on `auth.state`. If another account is signed in on the device it
  fails with `AcceptTeamInvitationOtherAccount` and sends nothing.
- A relative `returnTo` is refused before the request; a URL that is not a
  project platform gives `InviteToTeamUrlNotAllowed`.
- Inviting an email with no account creates the account on the server.
- Inviting someone whose invitation is still open sends the email again and
  returns the same membership with the old roles. Change roles with
  `updateMemberRoles`, which works before acceptance too.
- The invitee cannot decline: the server hides the team from them, so only an
  owner cancels with `removeMember`.
- Rate limit: 10 invitations an hour from one address, all users together, then
  `InviteToTeamRateLimited`.
- `inviteByPhone` needs an SMS provider in the project, otherwise
  `InviteToTeamSmsUnavailable`; email needs SMTP, otherwise
  `InviteToTeamEmailUnavailable`.

## Roles and the last owner

`roles` is a `Set<TeamRole>`. A role the spec does not list (from a newer build
or a server) is kept in `unknownRoles` and does not break parsing. `isOwner`
is computed from the server roles.

```dart
await teams
    .updateMemberRoles(teamId: teamId, membershipId: m, roles: {TeamRole.owner, TeamRole.agent})
    .run();
```

- `updateMemberRoles` replaces roles entirely; on the client, roles in
  `unknownRoles` are lost. (The server client has an `unknownRoles` argument.)
- **Last owner.** The Appwrite server lets an owner drop `owner` or leave even
  when no other owner exists, which leaves the team unmanageable forever. The
  Flutter client checks it first and refuses:

| Call | Refused with | When |
|---|---|---|
| `updateMemberRoles` without `owner` | `UpdateTeamMemberRolesLastOwner` | the membership is the last confirmed owner and it is you |
| `removeMember` | `RemoveTeamMemberLastOwner` | same |
| `leaveTeam` | `LeaveTeamLastOwner` | you are the last confirmed owner |

  Make another member owner first, or delete the team. The check costs extra
  reads (the membership, your memberships, members 100 a page until a second
  owner) and is not atomic: two owners removing the role from each other at
  the same moment can still leave the team ownerless. An owner who has not
  accepted the invitation does not count.

## Watch teams and members (Flutter only)

`Realtime` is passed to each call. Failures arrive as values; the stream never
emits an error.

```dart
final sub = teams.watchMembers(realtime: realtime, teamId: teamId).listen(
  (result) => result.match(
    (problem) => log('$problem'),                 // WatchException
    (event) => switch (event) {
      TeamMemberAdded(:final member) => add(member),
      TeamMemberUpdated(:final member) => replace(member),
      TeamMemberRemoved(:final id) => remove(id),
      TeamMemberEventsMissed() => reloadMembers(),
    },
  ),
);

teams.watchTeams(realtime: realtime).listen(
  (result) => result.match(log, (event) => switch (event) {
    TeamCreated(:final team) => add(team),
    TeamUpdated(:final team) => replace(team),
    TeamPrefsUpdated(:final teamId, :final prefs) => setPrefs(teamId, prefs),
    TeamDeleted(:final id) => remove(id),
    TeamEventsMissed() => reloadTeams(),
  }),
);
// teams.watchTeam(realtime: realtime, teamId: teamId): one team.
```

| Event | When |
|---|---|
| `TeamCreated` | the account created a team |
| `TeamUpdated` | renamed |
| `TeamPrefsUpdated` | prefs changed; the server sends only prefs, so it carries `teamId` and `prefs`, not the team |
| `TeamDeleted` | deleted; only the id |
| `TeamMemberAdded` | invited, or added by a key; `member.isConfirmed` says whether the invitation is pending |
| `TeamMemberUpdated` | roles changed, or invitation accepted |
| `TeamMemberRemoved` | left, removed, invitation withdrawn; only the membership id |
| `TeamEventsMissed`, `TeamMemberEventsMissed` | connection came back after `WatchNoConnection`: re-read |

- Stream types: `Stream<TeamEventResult<TeamPrefs>>` and
  `Stream<TeamMemberEventResult<AuthUserId, TeamRole>>`, i.e.
  `Either<WatchException, ...>`. `WatchException` variants: `WatchNoConnection`,
  `WatchMalformed`, `WatchReadFailed`, `WatchRejected`, `WatchUnknownEvent`,
  `WatchUnexpected`.
- Team events go to members (invitees too); creation goes to the creator. A
  removed member gets their removal, then nothing.
- Member events never carry the account: `userId`, `name`, `email` are `None`
  even for your own membership. Re-read with `getMember` if you need them.
- The server has no per-team channel for memberships; the stream listens to
  `memberships` and keeps only those of `teamId`.

## Teams in row and file permissions

A team id in permissions is a `TeamId`, not a string.

- Ready-made sets: `RowPermissions.team(teamId: id)` (members read, update,
  delete) and `RowPermissions.teamRead(teamId: id, ownerId: me)` (members read,
  the author writes). Pass them as `permissions: Some(...)` to create/update/
  upsert of a table client or to `upload…` of a bucket client.
- When a table or bucket declares `permissions: teamRead` (or `team`) in the
  spec, the generated create/upsert/upload gains required parameters instead:
  `ownerId: String` and `teamId: TeamId`.
- A custom list in the spec may use `team:$teamId` or `team:$teamId/agent`;
  `$teamId` becomes a `TeamId` parameter, and `agent` must be in `teams.roles`.

## Failures (Flutter)

Every operation has its own sealed type. Shared variants on all of them:
`…NoConnection`, `…TimedOut`, `…NotSignedIn`, `…Blocked`, `…MfaRequired`,
`…RateLimited`, `…ServerError(statusCode)`, `…Unexpected(error, stackTrace)`.
`…Rejected` carries `Option<String> message`; `…Malformed` carries a
`MappingFailure`.

| Type (methods) | Specific variants |
|---|---|
| `CreateTeamException` (`createTeam`) | `AlreadyExists`, `InvalidName` (before the request), `Rejected`, `Malformed` |
| `GetTeamsException` (`getTeams`) | `Rejected` (e.g. bad `limit`) |
| `GetTeamException` (`getTeam`, `getTeamPrefs`) | `NotFound` (no team, not a member, or invitation not accepted), `Malformed` |
| `UpdateTeamException` (`renameTeam`, `updateTeamPrefs`) | `NotFound`, `Forbidden` (not owner), `InvalidName`, `Rejected`, `Malformed` |
| `DeleteTeamException` (`deleteTeam`) | `NotFound`, `Forbidden` |
| `GetTeamMembersException` (`getMembers`, `getMember`) | `TeamNotFound`, `MemberNotFound`, `Rejected`, `Malformed` |
| `InviteToTeamException` (`inviteByEmail`, `inviteUser`, `inviteByPhone`) | `Forbidden`, `AlreadyMember`, `UserNotFound`, `TeamNotFound`, `UrlNotAllowed`, `NoRoles`, `EmailUnavailable`, `SmsUnavailable`, `UserLimitReached`, `Rejected`, `Malformed` |
| `UpdateTeamMemberRolesException` | `Forbidden`, `TeamNotFound`, `MemberNotFound`, `NoRoles`, `LastOwner`, `Rejected`, `Malformed` |
| `RemoveTeamMemberException` | `Forbidden`, `TeamNotFound`, `MemberNotFound`, `LastOwner` |
| `LeaveTeamException` | `NotMember` (also a pending invitee), `LastOwner` |
| `GetMembershipsException` | `Rejected` |
| `AcceptTeamInvitationException` (on `AuthClient`) | `InvalidSecret`, `OtherAccount`, `NotFound`, `AlreadyAccepted`, `MalformedUser`; its `MfaRequired` carries `factors` |

Full class names are the type prefix plus the variant:
`InviteToTeamUrlNotAllowed`, `GetTeamMembersMemberNotFound`, and so on.
`InviteToTeamNoRoles` is returned before the request when `roles` is empty;
`InviteToTeamUserLimitReached` means the invitation would create an account
and the project is at its user limit.

## Retries and sign-out

- Only reads are retried by a `retry` policy: `getTeams`, `getTeam`,
  `getTeamPrefs`, `getMembers`, `getMember`, `getMemberships`. Writes never.
- Safe to repeat by hand: `renameTeam`, `updateMemberRoles`. A second delete
  gives `NotFound`; `createTeam` with your own `teamId` gives `AlreadyExists`;
  a repeated invitation returns the same membership but sends another email
  and spends the rate limit.
- `TeamsClient` does not tell `AuthClient` that the session ended. On a
  `…NotSignedIn` variant call `auth.restore()` or go to sign-in yourself;
  `auth.state` changes only on `AuthClient`'s own calls.

## Teams on the server: `ProjectTeamsClient`

A package with `target: server` and `teams:` gets `ProjectTeamsClient`, with
the same `TeamRole`, `TeamPrefs`, `Team`, `TeamMember` classes. It uses an API
key and needs no `auth` section. The key needs `teams.read` and `teams.write`.

```dart
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:accounts_server/accounts_server.dart';

final teams = ProjectTeamsClient(teams: Teams(server.client));

final team = await teams.createTeam(name: 'Support').run();   // empty, no owner

await teams
    .addMember(
      teamId: teamId,
      who: NewTeamMember.user(userId),          // or .email('a@b.c', name: Some('A')), .phone('+1...')
      roles: {TeamRole.owner},
    )
    .run();                                     // Right(TeamMember), already confirmed
```

| Method | Does | Failure |
|---|---|---|
| `createTeam({name, teamId})` | team with no members | `CreateProjectTeamException` |
| `getTeam(teamId)`, `getTeamPrefs(teamId)` | read | `GetProjectTeamException` |
| `getTeams({search, limit, after, total})` | page of all teams; search by name or id | `ListProjectTeamsException` |
| `renameTeam({teamId, name})`, `updateTeamPrefs(teamId, change)` | write | `UpdateProjectTeamException` |
| `deleteTeam(teamId)` | delete with memberships; users stay | `DeleteProjectTeamException` |
| `addMember({teamId, who, roles, unknownRoles, membershipId})` | member at once, confirmed, no email | `AddTeamMemberException` |
| `getMember({teamId, membershipId})` | read | `GetProjectTeamException` |
| `getMembers({teamId, search, limit, after, total})` | page of members, invitees included | `ListProjectTeamsException` |
| `updateMemberRoles({teamId, membershipId, roles, unknownRoles})` | replace roles | `UpdateProjectTeamException` |
| `removeMember({teamId, membershipId})` | remove or cancel invitation; user stays | `DeleteProjectTeamException` |
| `confirmMembership({teamId, membershipId, userId, secret})` | accept an invitation for a user, when the email link leads to a backend. Works with the key: no session as the user is needed (the server then also creates a session for the user). A membership the key added is confirmed already | `ConfirmTeamMembershipException` |

Differences from the Flutter client:

- The key acts for nobody: a team it creates has `memberCount` 0 and no owner
  until you add one.
- Adding by email or phone creates the user when the project has none.
- The server sees members whole: `userId`, `name`, `email`, `phone` are `Some`.
- Nothing protects the last owner; the key can remove it.
- Roles outside the spec are passed and read through `unknownRoles`.
- No invitations by email (`addMember` replaces them), no `leaveTeam`, no
  `getMemberships`, no watch.
- `updateTeamPrefs` works like the client: reads, writes only changed keys,
  keeps unknown keys.
- Without the generator: `ProjectTeams<I, R, P>` in `appwrite_typed_server`
  (constructor: `teams`, `toId`, `idOf`, `roles`, `toPrefs`, `fromPrefs`);
  `AuthTeam`, `AuthTeamMember` and `TeamReader` live in the core.

## Failures (server)

Shared variants: `…NoConnection`, `…TimedOut`, `…Forbidden` (key lacks a
scope), `…RateLimited`, `…ServerError`, `…Unexpected`.

| Type | Specific variants |
|---|---|
| `GetProjectTeamException` | `NotFound` (team or member), `Malformed` |
| `ListProjectTeamsException` | `NotFound` (team of `getMembers`), `Rejected` |
| `CreateProjectTeamException` | `AlreadyExists` (id taken), `Rejected`, `Malformed` |
| `UpdateProjectTeamException` | `NotFound`, `Rejected` (e.g. empty name), `Malformed` |
| `DeleteProjectTeamException` | `NotFound` (also a second `removeMember`) |
| `AddTeamMemberException` | `NotFound` (team or user), `AlreadyMember`, `Rejected`, `Malformed` |
| `ConfirmTeamMembershipException` | `NotFound`, `InvalidSecret`, `AlreadyConfirmed`, `WrongUser`, `Rejected`, `Malformed` |

## Not supported / limits

- Declining an invitation as the invitee: the server does not allow it; the
  owner cancels with `removeMember`.
- Reading another member's account on the client: always `None`; do it in a
  function with `ProjectTeamsClient` if the app really needs it.
- Accepting an invitation was not checked live (the secret only travels by
  email); behaviour comes from the SDK docs.
- Team events in Realtime exist only on Flutter; a server package has no
  Realtime.
- Roles in `unknownRoles` are dropped by the Flutter `updateMemberRoles`;
  change such members on the server, where `unknownRoles` can be passed.

## See also

- [auth.md](auth.md): `AuthClient`, `auth.state`, `restore`, link parsing
  (`AuthCallback.parse`), push targets.
- [tables.md](tables.md): permissions of rows, `RowPermissions`, spec `permissions`.
- [storage.md](storage.md): permissions of files.
- [realtime.md](realtime.md): `WatchException`, reconnection, `…EventsMissed`.
- [server.md](server.md): `AppwriteServer.connect`, API keys and scopes.
- [functions.md](functions.md): `teams` inside `uses` of a function.
- [errors.md](errors.md), [testing.md](testing.md) (fakes of these clients), [limits.md](limits.md).
- README sections «Команды», «События команд и участников», «Команды на
  сервере: `ProjectTeamsClient`».

<!-- app-names: Supp -->
