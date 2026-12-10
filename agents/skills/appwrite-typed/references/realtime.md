# Realtime

Live updates through Appwrite Realtime in a Flutter app: row events of a
table (`watch`, named `streams`), the disconnect and missed-events signals and
how to resync, events of teams, memberships, function executions and files,
watching the signed-in account, and Presence (who is online). Also
`ProjectPresences`, the server-side presence API. Read it before writing any
`watch...` listener or presence code.

Realtime exists only in `appwrite_typed` (Flutter, `package:appwrite`).
`dart_appwrite` has no Realtime: a `target: server` package has no `watch` or
`streams`, and a function cannot subscribe to anything. On the server only
`ProjectPresences` (plain REST) is available.

## Contents

- The shared stream contract
- Watch the rows of a table
- Connection lost and events missed: resync
- A live list filtered by a relation
- Filters a stream accepts
- Named streams: `streams`
- The table's own `where` in streams
- Files, teams, members, executions
- Watch the signed-in account
- Presence: show yourself
- Presence: who is online (`watch`, `list`, `getOf`)
- Presence failures and pitfalls
- Server: `ProjectPresences`
- Observing streams and testing
- Not supported / limits
- See also

## The shared stream contract

Every stream below follows the same rules, so one listener shape fits all:

- The type is `Stream<Either<WatchException, Event>>` (aliases:
  `RowEventResult<I, D>`, `FileEventResult<I>`, `TeamEventResult<P>`,
  `TeamMemberEventResult<I, R>`, `ExecutionEventResult`,
  `PresenceRosterResult`). The stream never emits an error and goes on after
  a `Left`.
- The subscription opens when the stream gets a listener and closes when the
  listener cancels. Every listener has its own subscription. Cancel the
  `StreamSubscription` in `dispose`/`close`, or the socket stays open.
- When the connection drops the stream gives `Left(WatchNoConnection())`; when
  it is back and the subscription is confirmed again, it gives a "missed"
  event (`RowEventsMissed`, `FileEventsMissed`, `TeamEventsMissed`,
  `TeamMemberEventsMissed`, `ExecutionEventsMissed`). Then read again.
- Events reach a subscriber only for what that user (or guest) may read.
  Realtime acts as the user's session; an API key cannot be used.

`WatchException` variants (core `row_events.dart`, exported by
`appwrite_typed`):

| Variant | When | What to do |
|---|---|---|
| `WatchNoConnection` | connection lost or never made; the stream waits | show offline state; wait for the missed event |
| `WatchMalformed(failure)` | an event came but its row does not decode | report; the model is out of sync with the schema |
| `WatchUnknownEvent(events)` | an event of an unknown kind | ignore or report |
| `WatchRejected(message)` | the server refused or closed with a reason; after close code 1008 neither SDK nor client reconnects | report; re-listen only after fixing the cause |
| `WatchReadFailed(cause)` | only from account watching and the presence roster: the read behind the stream failed | see those sections; elsewhere fold into `_` |
| `WatchUnexpected(error, stackTrace)` | anything else | report |

`WatchNoConnection` implements `NoConnectionFailure`, `WatchMalformed`
`MalformedFailure`, `WatchUnexpected` `UnexpectedFailure` (errors.md).

## Watch the rows of a table

Spec: add `watch` to the table's operations (Flutter package only).

```yaml
posts:
  operations: [get, list, create, update, delete, watch]
```

The client then requires a `Realtime` in its constructor:

```dart
final realtime = Realtime(client);          // share one per app (see pitfalls)
final posts = PostsClient(
  tablesDB: TablesDB(client),
  databaseId: 'production',
  realtime: realtime,
);
```

Two methods:

```dart
Stream<RowEventResult<PostId, PostEventDocument>> watchPosts({
  List<EventFilter<PostDocument>> where = const [],
});
Stream<RowEventResult<PostId, PostEventDocument>> watchPost({
  required PostId postId,
});
```

```dart
final subscription = posts
    .watchPosts(where: [PostFields.views.greaterThan(100)])
    .listen(
      (result) => result.match(
        (failure) => switch (failure) {
          WatchNoConnection() => showOffline(),
          _ => report(failure),
        },
        (event) => switch (event) {
          RowCreated(:final row) => add(row),
          RowUpdated(:final row) => replace(row),
          RowUpserted(:final row) => put(row),      // created or replaced: unknown
          RowDeleted(:final id) => remove(id),      // PostId only
          RowEventsMissed() => reload(),            // connection back: read again
        },
      ),
    );
// later
await subscription.cancel();
```

| Event | Carries | Comes on |
|---|---|---|
| `RowCreated(row)` | the row | create, also after a transaction commit |
| `RowUpdated(row)` | the row | update, `increment`, `decrement`, operators (with results) |
| `RowUpserted(row)` | the row | upsert; the server does not say whether it created |
| `RowDeleted(id)` | the id only | delete; also a row that stopped matching the table's `where` |
| `RowEventsMissed()` | nothing | connection restored, events of the gap lost |

**Event model.** The server sends only the row's own columns, never related
rows. If the table's model has relation fields, events carry a separate model
without them: `PostEventDocument` (fields `id`, `createdAt`, `updatedAt` and the
own columns). Otherwise events carry `PostDocument` itself (e.g.
`StoreDocument` in `products_client`). Need the author? Read the row with
`getPost` after the event. In tests use `fakePostEvent(...)` from
`testing.dart`.

Enum columns in events are `EnumValue<E>` as in reads (tables.md, «Enum values
the build does not know»).

## Connection lost and events missed: resync

The SDK reconnects by itself but tells nobody, and the server does not resend
events from the gap. The client adds two signals, strictly alternating per
listener and starting with the first:

1. `Left(WatchNoConnection())`: connection lost. No events for now; the stream
   stays open and waits. A listener that subscribes during an outage gets it
   at once; if the server is unreachable at the first connect, the stream
   starts with it.
2. `Right(RowEventsMissed())`: connection back **and** the subscription
   confirmed by the server. A read started now misses nothing. Reload what the
   screen shows (the current page, the open row).

Repository pattern. Three rules make a live list correct:

- **Listen first, then read.** Events that come while the read runs wait in
  a buffer and are applied on top of its result; reading first and listening
  after loses every change in between.
- **On `RowEventsMissed`, read again the same way**, buffering again. A
  second `RowEventsMissed` during a read means "read once more" after it.
- **A failed read keeps what is shown**: report it, keep applying events, and
  let the next `RowEventsMissed` (or the user) read again.

Rows from a read are `PostDocument`, rows from an event `PostEventDocument`
(no relations): two types. Either keep in the list a model of your own that
both build (below), or re-read the changed row with `getPost` when the list
needs related rows (next section).

<!-- app-names: PostSummary fromDocument fromEvent livePosts addEntries -->
```dart
/// What the list shows of a post: only the post's own columns.
final class PostSummary {
  PostSummary.fromDocument(PostDocument post) : id = post.id, title = post.title;
  PostSummary.fromEvent(PostEventDocument post) : id = post.id, title = post.title;

  final PostId id;
  final String title;
}

Stream<Either<GetPostsException, List<PostSummary>>> livePosts() {
  final rows = <PostId, PostSummary>{};
  final waiting = <RowEvent<PostId, PostEventDocument>>[];
  var reading = false;
  var readAgain = false;
  StreamSubscription<RowEventResult<PostId, PostEventDocument>>? events;
  late final StreamController<Either<GetPostsException, List<PostSummary>>> out;

  void apply(RowEvent<PostId, PostEventDocument> event) {
    switch (event) {
      case RowCreated(:final row) || RowUpdated(:final row) || RowUpserted(:final row):
        rows[row.id] = PostSummary.fromEvent(row);
      case RowDeleted(:final id):
        rows.remove(id);
      case RowEventsMissed():
        break;
    }
  }

  Future<void> read() async {
    if (reading) {
      readAgain = true; // reconnected during the read: read once more
      return;
    }
    reading = true;
    do {
      readAgain = false;
      switch (await _posts.getPosts(limit: 50).run()) {
        case Right(value: final page):
          rows
            ..clear()
            ..addEntries([
              for (final post in page.items) MapEntry(post.id, PostSummary.fromDocument(post)),
            ]);
        case Left(value: final failure):
          out.add(Left(failure)); // the rows shown before stay
      }
    } while (readAgain);
    reading = false;
    waiting
      ..forEach(apply) // events of the read time, at least as new as it
      ..clear();
    out.add(Right([...rows.values]));
  }

  out = StreamController(
    onListen: () {
      events = _posts.watchPosts().listen((result) {
        switch (result) {
          case Right(value: RowEventsMissed()):
            unawaited(read());
          case Right(value: final event) when reading:
            waiting.add(event);
          case Right(value: final event):
            apply(event);
            out.add(Right([...rows.values]));
          case Left():
            break; // WatchNoConnection: RowEventsMissed follows it
        }
      });
      unawaited(read()); // after listening
    },
    onCancel: () => events?.cancel(),
  );
  return out.stream;
}
```

Applying an event again on top of a read that already had it is harmless:
an upsert by id, or a removal of a missing row. The server confirms a new
subscription a moment after `listen`, and there is no signal for the first
confirmation (only `RowEventsMissed` after an outage), so a change in that
first instant can still be missed; a list that must never miss one reads
again on a timer or a pull-to-refresh as well. Order and window (here the
latest 50) are the app's: a `RowCreated` outside them may be dropped.

What the client does under the hood (no action needed): it installs its own
socket factory in front of the SDK's (`getWebSocket` of `Realtime`) to see
closes and resubscriptions; gives a socket closed without a code the code 1006
so the SDK reconnects; closes a socket that has not answered a ping within 15
s; nudges the SDK when it fails to reconnect within 3 s (a bug of `appwrite
28.4.0` after the last subscription was closed). If the server does not
confirm subscriptions within 5 s after `connected`, the missed event comes
anyway. Verified live on 2.7.3: `WatchNoConnection`, then `RowEventsMissed`
1-2 s after the network returns; a dead connection is replaced in about 35 s.

Pitfalls:

- **Set your own socket factory before the first listener**, if you have one;
  the client puts itself in front of it.
- **Subscriptions opened before the first `watch` are invisible to the
  client.** If the app called `realtime.subscribe(...)` or
  `realtime.upsertPresence(...)` on the same `Realtime` first, that socket was
  opened without the client and its drops are not reported. Open such
  subscriptions after the first `watch`, or give them their own `Realtime`.
- **With a fake `Realtime`** (a mock in tests) there are no
  `WatchNoConnection`/`RowEventsMissed` signals.
- Web (`RealtimeBrowser` underneath) compiles but was not verified on a live
  server; everything above was verified on `dart:io`.

## A live list filtered by a relation

"The posts of one author" cannot be a filtered stream: a filter through a
relation is not an `EventFilter` (`PostFields.user.where(...)` gives a
`Filter`, which `watchPosts` does not take), named `streams` refuse
`user.$id`, and Realtime would never match such a filter anyway; events
carry no related rows either (`PostEventDocument` has no `user`). Two ways:

1. **Watch every post and re-read the changed one by id.** `getPost` reads the
   relation; keep the row if its author matches, drop it otherwise. One read
   per event, and every post's events reach the device: fine for a modest
   table.
2. **Add a plain column on the server** (e.g. `authorId`, a string the app
   writes with the relation) and filter the stream by it:
   `watchPosts(where: [PostFields.authorId.equal(id)])` or a named stream
   `authorId == $authorId`. The server filters; no extra reads. The column is
   the user's to create in the console, then `pull` and `generate`. A post
   whose `authorId` changes away sends no event (see the last point of the
   next section).

<!-- app-names: livePostsOf recheck -->
```dart
Stream<List<PostDocument>> livePostsOf(AuthorId authorId) {
  final rows = <PostId, PostDocument>{};
  StreamSubscription<RowEventResult<PostId, PostEventDocument>>? events;
  late final StreamController<List<PostDocument>> out;

  Future<void> reload() async {
    if (await _posts.getPostsByUser(userId: authorId).run() case Right(value: final page)) {
      rows
        ..clear()
        ..addEntries([for (final post in page.items) MapEntry(post.id, post)]);
      out.add([...rows.values]);
    }
  }

  Future<void> recheck(PostId id) async {
    switch (await _posts.getPost(postId: id).run()) {
      case Right(value: final post) when post.user.map((user) => user.id) == Some(authorId):
        rows[id] = post;
      case Right() || Left(value: GetPostNotFound() || GetPostForbidden()):
        rows.remove(id); // another author's post, or gone
      case Left():
        return; // offline or a server fault: leave the row as it was
    }
    out.add([...rows.values]);
  }

  out = StreamController(
    onListen: () {
      events = _posts.watchPosts().listen((result) {
        switch (result) {
          case Right(value: RowEventsMissed()):
            unawaited(reload());
          case Right(value: RowCreated(:final row) || RowUpdated(:final row) || RowUpserted(:final row)):
            unawaited(recheck(row.id));
          case Right(value: RowDeleted(:final id)):
            if (rows.remove(id) != null) out.add([...rows.values]);
          case Left():
            break;
        }
      });
      unawaited(reload());
    },
    onCancel: () => events?.cancel(),
  );
  return out.stream;
}
```

`getPostsByUser` is the blog's named query `user.$id == $userId`. The
buffering of the previous section applies here too when events must not be
lost during `reload`.

## Filters a stream accepts

`watch` methods take `EventFilter<R>`, not `Filter<R>`: Realtime understands
fewer filters than reads, and the SDK hides a refused subscription (it silently
reconnects and the stream stays mute), so the limit is enforced by types.

| Works | Does not compile / not allowed |
|---|---|
| `equal`, `notEqual`, `isIn`, `isNotIn` | `startsWith`, `endsWith`, `contains`, `search` (server refuses) |
| `greaterThan`, `greaterThanEqual`, `lessThan`, `lessThanEqual` | `between` (server refuses) |
| `isNull`, `isNotNull` | filters through a relationship (accepted, but never matches) |
| `EventFilter.or([...])`, `EventFilter.and([...])` | array filters (not verified, not allowed); geometry filters other than null checks |

```dart
posts.watchPosts(where: [
  EventFilter.or([
    PostFields.isPinned.equal(true),
    PostFields.rating.greaterThanEqual(4.5),
  ]),
]);
```

Differences from database reads, which matter when a stream and a list should
show the same rows:

- **Empty cells.** Realtime treats a column without a value as matching
  `notEqual`, `isNotIn`, `lessThan`, `lessThanEqual`; the database drops such
  rows. Hand-written `PostFields.rating.lessThan(2)` lets posts without a
  rating through; add `PostFields.rating.isNotNull()` in an `EventFilter.and`.
  Named streams do this automatically.
- **Text ordering is bytewise** (`'B' < 'b'`), not the database collation. Use
  only equality on text.
- Dates are sent as UTC with milliseconds and `+00:00`, the server's format;
  the client does it for you.
- A row that stops matching after a change sends **no** event (unlike the
  table's own `where`, below). If you must notice it, watch without that filter
  and filter in the app.

## Named streams: `streams`

A stream the app opens often can live in the spec: filters are checked at
generation time and the client gets a method with typed parameters.

```yaml
posts:
  operations: [get, list, watch]      # watch is required
  streams:
    watchPopularPosts:
      doc: Watches the posts viewed at least [minViews] times.
      where:
        - views >= $minViews
        - type == $?type               # optional: not sent without a value
    watchPinnedOrRatedPosts:
      where:
        - or:
            - isPinned == true
            - rating >= $minRating
    watchLowRatedPosts:
      where:
        - rating < $maxRating          # generator adds `rating isNotNull`
```

```dart
posts.watchPopularPosts(minViews: 1000);
posts.watchPopularPosts(minViews: 1000, type: const Some(PostType.video));
posts.watchPinnedOrRatedPosts(minRating: 4.5);
posts.watchLowRatedPosts(maxRating: 2);
// all: Stream<RowEventResult<PostId, PostEventDocument>>
```

Same events, signals and table `where` as `watchPosts`; the observer sees the
stream under its own name. Rules (the generator refuses otherwise):

- `where` must be non-empty (otherwise it is `watchPosts`).
- Operators: `==`, `!=`, `in`, `notIn`, `>`, `>=`, `<`, `<=`, `isNull`,
  `isNotNull`, groups `or`/`and`. Text only with `==`, `!=`, `in`, `notIn`.
- Only the row's own single-value columns: no relations, arrays, or
  `user.name`-style filters.
- `$name` and `$?name` as in queries; the method name must not clash.
- No `orderBy` or `limit`.
- A stream whose filters are all optional, called without arguments, watches
  every row.

## The table's own `where` in streams

With a `where` on the table (e.g. `products` in `products_client`:
`is_active == true`, `released_at isNotNull`), the client checks each event
itself, because the server cannot turn "stopped matching" into an event:

| What happened to the row | What the stream gives |
|---|---|
| created and does not match | nothing |
| changed and no longer matches | `RowDeleted` |
| changed and now matches | `RowUpdated` (it was not shown before: insert it, do not only replace) |
| did not match, changed, still does not | `RowDeleted` (the client does not remember; removing a missing row is harmless) |
| deleted | `RowDeleted` |

Hidden rows still reach the device; the client just does not hand them out.
Protect data with permissions, not with `where`.

## Files, teams, members, executions

**Files of a bucket.** `watch` in the bucket's operations (storage.md). The
client constructor then takes `realtime`.

```dart
images.watchPostImages(where: [PostImageFields.mimeType.equal('image/png')]).listen(
  (result) => result.match(report, (event) => switch (event) {
    FileCreated(:final file) => add(file),
    FileUpdated(:final file) => replace(file),
    FileDeleted(:final id) => remove(id),
    FileEventsMissed() => reloadImages(),
  }),
);
images.watchPostImage(postImageId: id);
```

**Teams and members.** Methods of the generated `TeamsClient` (spec `teams:`,
see teams.md); `Realtime` is passed to the call, not the constructor.

```dart
teams.watchTeams(realtime: realtime);                 // teams of the account
teams.watchTeam(realtime: realtime, teamId: teamId);  // one team
teams.watchMembers(realtime: realtime, teamId: teamId).listen(
  (result) => result.match(
    (problem) => log('$problem'),
    (event) => switch (event) {
      TeamMemberAdded(:final member) => add(member),       // TeamMember
      TeamMemberUpdated(:final member) => replace(member),
      TeamMemberRemoved(:final id) => remove(id),          // MembershipId
      TeamMemberEventsMissed() => reloadMembers(),
    },
  ),
);
```

| Event | When |
|---|---|
| `TeamCreated(team)` | the account created a team (sent to the creator) |
| `TeamUpdated(team)` | renamed |
| `TeamPrefsUpdated(teamId, prefs)` | team preferences changed; the server sends only them, no team |
| `TeamDeleted(id)` | deleted; id only |
| `TeamMemberAdded(member)` | invited or added by a key; `member.isConfirmed` says whether the invitation is pending |
| `TeamMemberUpdated(member)` | roles changed or invitation accepted |
| `TeamMemberRemoved(id)` | left, removed, invitation revoked; membership id only |
| `TeamEventsMissed`, `TeamMemberEventsMissed` | connection back: read again |

- Team events go to its members, unconfirmed invitees included. A removed
  member gets their own removal and nothing more.
- Member events never carry the account: `userId`, `name`, `email` are `None`,
  even for one's own membership. Tell members apart by membership `id`; call
  `getMember` for the rest.
- The server has one `memberships` channel for all teams; `watchMembers`
  listens to it and keeps only `teamId`'s.

**Function executions.** Methods of a generated function client (e.g.
`ReportsFunctionClient`, see functions.md):

```dart
reports.watchExecutions(realtime: realtime);               // executions this user started
reports.watchExecution(realtime: realtime, executionId: id).listen(
  (result) => result.match(report, (event) => switch (event) {
    ExecutionCreated(:final execution) => showQueued(execution),
    ExecutionUpdated(:final execution) => switch (execution.state) {
      ExecutionState.completed || ExecutionState.failed => showDone(execution.statusCode),
      _ => showRunning(),
    },
    ExecutionDeleted(:final id) => forget(id),
    ExecutionEventsMissed() => reloadExecution(),          // it may have ended meanwhile
  }),
);
```

Use it to follow an `async` call without polling `getExecution`. The server
sends an execution only to the user who started it. Events carry no response
body (neither does `getExecution`). `ExecutionState`: `waiting`, `processing`,
`completed`, `failed`, `scheduled`.

## Watch the signed-in account

Spec: `watch` in `auth.features`. The generated `AuthClient` then requires
`realtime` and has `watchAccount()` (auth.md).

```dart
final watching = auth.watchAccount().listen(report);   // Stream<WatchException>
await watching.cancel();                               // stop
```

The stream carries only problems; news arrive in `auth.state`
(`ValueStream<AuthUserState>`):

| Elsewhere | `auth.state` |
|---|---|
| this session or all sessions ended | `SignedOut` |
| account blocked | `SignedOut` |
| name, email, prefs, labels changed | `SignedIn` with the new account |
| another session ended | unchanged |

- An event is only a reason to ask: the client calls `account.get()` (at most
  two requests for a burst). It also asks once when switched on, and after
  every reconnect (events of the gap are lost), so a session ended while
  offline becomes `SignedOut` right after reconnecting.
- No subscription while nobody is signed in; sign-in and sign-out are
  followed automatically.
- `WatchNoConnection`: the Realtime connection dropped. `WatchReadFailed(cause)`:
  the `account.get()` failed (no network, timeout, 5xx, rate limit); the
  client does not retry it until the next event or reconnect.
  `WatchUnexpected`: anything else.
- **Give `AuthClient` its own `Realtime(client)`** if the app opens other
  streams while signed out: the server binds a connection to the session it
  was opened with, so a connection opened as a guest never gets account
  events after sign-in.
- Most apps do not need this: the next account request reveals a dead
  session. Use it for "signed out on another device → show sign-in now", or
  only while a "My devices" screen is open.

## Presence: show yourself

`PresenceClient` is in `appwrite_typed`, no spec needed. The server keeps
**one presence per user**, shared by all their devices; the last write wins.

```dart
final presence = PresenceClient(
  presences: Presences(client),
  account: Account(client),
  realtime: realtime,          // used by watch(); may be the app's shared one
  retry: const Some(RetryPolicy()), // optional; repeats reads only
);

// Online while the app runs (its own connection holds the presence).
await presence
    .goOnline(status: 'online', visibleTo: PresenceAudience.signedInUsers)
    .run();                     // TaskEither<SetPresenceException, Unit>

await presence.goOffline();     // Future<void>: closes that connection; the server deletes the presence
```

| | `goOnline` | `set` |
|---|---|---|
| Lives | while its own connection is open | `lifetime` (default 15 min, max 30 days) |
| App closed / long outage | removed at once | stays until it expires |
| Short drop | reconnects and writes again; watchers see "left and came back" | nothing |
| Your job | nothing | write again before it expires |
| For | "online while the app is open" | "seen recently", no open connection |

```dart
// set: renew at half the lifetime yourself.
Timer.periodic(const Duration(minutes: 5), (_) => presence
    .set(
      status: 'online',
      visibleTo: PresenceAudience.signedInUsers,
      lifetime: const Some(Duration(minutes: 10)),
    )
    .run());              // TaskEither<SetPresenceException, UserPresence>
```

| Method | Does |
|---|---|
| `goOnline({required status, required visibleTo, metadata = {}})` | shows the presence while its own connection is open; calling again changes it |
| `goOffline()` | closes that connection; the server deletes the presence |
| `set({required status, required visibleTo, metadata = {}, lifetime})` | writes a presence with a lifetime; ends `goOnline` first |
| `update({status, metadata, lifetime})` (all `Option`) | changes only what is given; audience unchanged. `UpdatePresenceNotSet` when there is none |
| `clear()` | deletes the presence now, from every device; ends `goOnline` |
| `list({where, orderBy, limit = 25, after})` | a page of visible presences (`PartialList<UserPresence>`, `after: Option<PresenceId>` from `nextCursor`) |
| `getOf(userId: ...)` | `Option<UserPresence>`: `None` if none, expired or not visible |
| `watch({where, refreshEvery, maxEntries})` | live `PresenceRoster` |

Write calls (`goOnline`, `goOffline`, `set`, `update`, `clear`) run one at a
time in call order; `goOffline` right after `goOnline` also closes the
connection still being opened.

`PresenceAudience`: `onlyMe` or `signedInUsers`. The server refuses (401) a
presence visible to a team or to chosen users; to show it only to a team, put
the team in `status` or `metadata` and filter in the app.

`UserPresence`: `id` (`PresenceId`), `userId`, `status`, `metadata`
(`Map<String, Object?>`), `expiresAt`, `source` (`PresenceSource.rest`,
`realtime`, `other`), `permissions`, `createdAt`, `updatedAt`. Filters and
sorting: `PresenceFields.userId`, `status`, `source`, `expiresAt`, `createdAt`,
`updatedAt`, `id` (metadata cannot be filtered by the server).

## Presence: who is online (`watch`, `list`, `getOf`)

```dart
presence.watch().listen((result) => result.match(
  (problem) => log('$problem'),
  (roster) => setState(() => online = roster),     // PresenceRoster
));
final isHere = online.isOnline(friendId);          // bool
final status = online.of(friendId).map((p) => p.status);

// Who is typing in this chat: status filtered by the server, metadata by the app.
presence.watch(where: [PresenceFields.status.equal('typing')]).map(
  (result) => result.map((roster) => [
    for (final p in roster.entries)
      if (p.metadata['chat'] == chatId) p.userId,
  ]),
);
```

`watch({List<EventFilter<UserPresence>> where = const [], Option<Duration>
refreshEvery = const Some(Duration(minutes: 1)), int maxEntries = 1000})`
returns `Stream<PresenceRosterResult>`. `PresenceRoster`: `entries` (one per
user, sorted by user), `isTruncated`, `of(userId)`, `isOnline(userId)`.

- **First value** after a read made once the server confirmed this
  subscription, so nothing written in between is lost (if no confirmation in
  5 s, it reads anyway). A failed read gives `WatchReadFailed(cause)` and is
  retried every `refreshEvery`, at least every 30 s, until it succeeds. A
  guest gets `WatchReadFailed` with `GetPresencesNotSignedIn`.
- **Then every change** gives a new roster: someone came, left, changed
  status or metadata. A presence that was only renewed gives nothing (no
  rebuild storms from heartbeats).
- **Expired presences leave by themselves.** The 2.7.3 server sends no event
  on expiry; the client tracks server time from fresh records, so a wrong
  phone clock does not mark everyone offline.
- **Re-read** every `refreshEvery` and after each reconnect: that is the only
  way a presence the user may no longer see disappears.
- **Connection lost** → `WatchNoConnection`; the stream goes on with the old
  roster, whose entries still expire. There is no separate "missed" event: the
  roster is re-read after reconnecting.
- The filter is applied by the server on reads and by the client on events.
- At most `maxEntries` presences are held (`maxEntries < 1` throws
  `ArgumentError`); `isTruncated` says more matched.

## Presence failures and pitfalls

Failure families: `GetPresencesException` (`list`, `getOf`),
`SetPresenceException` (`set`, `goOnline`), `UpdatePresenceException`,
`ClearPresenceException`. Variants: `NoConnection`, `TimedOut`, `NotSignedIn`,
`Blocked`, `MfaRequired`, `RateLimited`, `Rejected`, `ServerError`,
`Unexpected`; reads and `set` also `Malformed`; `update` also `NotSet`. Reads
are retried by `retry`; writes never.

- **A presence is written whole.** The server's upsert resets what is not
  sent (permissions would become "only me" and the user would silently vanish
  for everyone), so `set` and `goOnline` require `visibleTo`; `update` sends a
  PATCH of only what is given.
- **Changing `visibleTo`** deletes the presence first, so those who saw it
  learn it is gone; `set`/`goOnline` do it when they wrote it earlier. A
  client that has written nothing yet does not know the old audience and
  writes over it.
- **The connection presence is deleted ~0.25 s after the connection
  closes**, even if rewritten over REST meanwhile, so `set` and `clear` after
  `goOnline` wait (up to 3 s) for it to go before writing.
- **`goOnline` opens its own connection** (not the shared `Realtime`): closing
  the last subscription of a shared connection would drop the presence, and
  the SDK has no other way to leave. It checks the account, status and
  metadata first. A refusal is `SetPresenceNotSignedIn` (401) or
  `SetPresenceRejected` (other codes), the connection is closed and the
  observer gets `WatchRejected`. `SetPresenceTimedOut` means no answer yet and
  the presence is still being sent until `goOffline`.
- **Before signing out call `clear()` or `goOffline()`**: the `goOnline`
  connection was opened with the session and holds the presence until it
  closes.
- **Limits checked before sending** (`...Rejected`): status 1-255 chars
  (`PresenceClient.maximumStatusLength`), metadata a JSON object, lifetime
  above zero and at most 30 days (`PresenceClient.maximumLifetime`).
- A guest can neither see nor show presences (401).

Verified live on 2.7.3 (`presence_live_test.dart` in `auth_client`):
visibility, `update` keeping permissions, roster reacting to a switch to
`onlyMe`, a 5-second presence leaving without a server event, the connection
presence leaving 1-2 s after `goOffline`, `set` right after `goOnline` keeping
its record, `goOffline` right after `goOnline` leaving nothing.

## Server: `ProjectPresences`

In `appwrite_typed_server`, no spec, with an API key (`presences.read`,
`presences.write`). No streams: read with `list`/`getOf` when needed.

```dart
final presences = ProjectPresences(presences: Presences(server.client));

await presences
    .set(
      userId: userId,
      status: 'on a call',
      lifetime: const Some(Duration(minutes: 5)),
      permissions: const Some(['read("users")']),   // without it only the user sees it
    )
    .run();   // TaskEither<SetProjectPresenceException, UserPresence>

final found = await presences.getOf(userId).run();  // Option<UserPresence>, positional
```

| Method | Returns |
|---|---|
| `get(PresenceId id)` | `TaskEither<GetProjectPresenceException, UserPresence>` |
| `getOf(String userId)` | `TaskEither<GetProjectPresenceException, Option<UserPresence>>` |
| `list({where, orderBy, limit = 25, after, total = true})` | `TaskEither<ListProjectPresencesException, PartialList<UserPresence>>` (takes `Filter`, not only `EventFilter`) |
| `set({required userId, required status, metadata = {}, lifetime, permissions})` | writes everything anew; same user keeps one record and its id; lifetime default 15 min, max 30 days |
| `update(PresenceId id, {required userId, status, metadata, lifetime, permissions})` | changes only what is given |
| `delete(PresenceId id)` | `Unit` |

Failure variants: `NotFound` (no presence, expired, or no such user),
`Rejected` (server or pre-check refused), `Malformed`, and the common
`NoConnection`, `TimedOut`, `Forbidden`, `RateLimited`, `ServerError`,
`Unexpected`. Exact sets differ: `get` has no `Rejected`, `list` has no `NotFound`,
`delete` has neither `Rejected` nor `Malformed`.
Deleting a user deletes their presence.

## Observing streams and testing

- A `ClientObserver` sees each stream as one call: `onListen`,
  `onStreamFailure(call, failure)` for every `Left`, `onClose(call, lasted)`,
  plus `onUnknownValue` once per subscription. `goOnline`'s connection appears
  as a stream call named `online` (start, each drop or refusal, end); status
  and metadata are never passed to the observer.
- Tests: build events with `fakePostEvent(...)` and wrap them:
  `Right(RowUpdated(fakePostEvent(title: 'x')))`. Mock the client's `watch...`
  method rather than `Realtime` (a fake `Realtime` gives no connection
  signals). See [testing.md](testing.md).

## Not supported / limits

- Realtime on the server (`dart_appwrite`): none. A function reacts to events
  through Appwrite function triggers instead (functions.md).
- Related rows in events: never sent. Re-read the row.
- Filters through relationships, text ordering, `between`, `startsWith`,
  `contains`, `search`, geo filters in streams: not accepted. Filter in the
  app.
- `orderBy`/`limit` on streams: none; events come as changes happen.
- Events of VectorsDB documents: not implemented.
- Events from bulk server writes (`updateRows`/`deleteRows`) are, per Appwrite
  sources, sent for the first 100 rows only (not verified live).
- Presence visible to a team or chosen users: refused by the server. Presence
  `ttl` of lists and `purge`: not exposed.
- Realtime of the SDK used directly (`realtime.subscribe`) bypasses all of the
  above; prefer the typed streams.

## See also

[tables.md](tables.md) (models, filters, the table's `where`), [auth.md](auth.md) (`AuthClient`,
`auth.state`), [teams.md](teams.md) (`TeamsClient`), [functions.md](functions.md) (function clients and
executions), [storage.md](storage.md) (bucket `watch`), [errors.md](errors.md) (`WatchException` and
shared failure interfaces), [testing.md](testing.md), [spec.md](spec.md) (`streams`, `watch`,
`features`). README sections «Realtime: события строк», «Именованные потоки:
`streams`», «Presence: кто онлайн», «События команд и участников»,
«Слежение за аккаунтом» (in «Авторизация»), «Locale, Avatars и Presences на
сервере».
