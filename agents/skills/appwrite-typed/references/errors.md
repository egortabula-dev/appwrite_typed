# Errors

How generated clients fail and what application code does about it: the
sealed failure family of every operation, the interfaces those families
share, timeouts, automatic read retries, the observer for logs, analytics and
crash reports, and enum values the build does not know. Read this before
writing a repository over a generated client, a retry, or any logging or
crash reporting around Appwrite calls. The same model holds in
`appwrite_typed` (Flutter, `package:appwrite`) and `appwrite_typed_server`
(`dart_appwrite`); differences are marked.

## Contents

- [The model in one paragraph](#the-model-in-one-paragraph)
- [Read a failure family](#read-a-failure-family)
- [Shared interfaces](#shared-interfaces)
- [Map failures to domain failures in a repository](#map-failures-to-domain-failures-in-a-repository)
- [Handle code shared by all operations](#handle-code-shared-by-all-operations)
- [What is safe to retry](#what-is-safe-to-retry)
- [Set the time limit](#set-the-time-limit)
- [Retry reads automatically](#retry-reads-automatically)
- [Log, count and report calls: the observer](#log-count-and-report-calls-the-observer)
- [Rows that do not decode: MappingFailure](#rows-that-do-not-decode-mappingfailure)
- [Enum values the build does not know](#enum-values-the-build-does-not-know)
- [Which server answer becomes which variant](#which-server-answer-becomes-which-variant)
- [Not supported / limits](#not-supported--limits)
- [See also](#see-also)

## The model in one paragraph

Every method of a generated client returns `TaskEither<XException, T>` (or a
`Stream` of `Either` for watches and `getAll…`). Nothing throws: SDK errors
are classified by the static `XException.fromError` into a sealed family that
belongs to that one operation. `GetPostForbidden` and `CreatePostForbidden`
are unrelated classes. Every one of them is a `ClientFailure` with a `kind`
(the closed enum `FailureKind`) and `mayHaveBeenApplied`, so code that does
not care which operation failed (messages, "try again" banners) is written
once as an exhaustive switch. Variants that mean the same thing in every
operation also implement an open interface from `appwrite_typed_core`
(`NoConnectionFailure`, `UnexpectedFailure`, ...) that carries their data.

## Read a failure family

The family is generated next to the client, one file per operation:
`examples/blog/posts_client/lib/src/exceptions/get_post_exception.dart`,
`create_post_exception.dart`, and so on. Families of the runtime cores
(account, files, teams, presence, transactions) live in the core packages,
e.g. `packages/appwrite_typed/lib/src/auth_exceptions.dart`.

```dart
// Generated: examples/blog/posts_client/lib/src/exceptions/get_post_exception.dart
sealed class GetPostException with GetPostExceptionMappable implements ClientFailure {
  static GetPostException fromError(Object error, StackTrace stackTrace) => ...;
  FailureKind get kind => ...;
  bool get mayHaveBeenApplied => false; // a read
}
class GetPostNoConnection extends GetPostException implements NoConnectionFailure {}
class GetPostTimedOut     extends GetPostException implements TimedOutFailure {}
class GetPostNotFound     extends GetPostException implements NotFoundFailure {}
class GetPostForbidden    extends GetPostException implements ForbiddenFailure {}
class GetPostMalformedRow extends GetPostException implements MalformedFailure {
  final MappingFailure failure;
}
class GetPostRateLimited  extends GetPostException implements RateLimitedFailure {}
class GetPostServerError  extends GetPostException implements ServerErrorFailure {
  final int statusCode;
}
class GetPostUnexpected   extends GetPostException implements UnexpectedFailure {
  final Object error;
  final StackTrace stackTrace;
}
```

Variants of the table families in `posts_client` (grep the files for the
rest):

| Family | Variants besides the common ones |
|---|---|
| `GetPostException` | `NotFound`, `MalformedRow` |
| `GetPostsException` (lists, named queries, `getAll…`) | `CursorNotFound`, `Rejected(Option<String> message)` |
| `CreatePostException` | `AlreadyExists`, `UniqueViolation`, `Rejected`, `MalformedRow` |
| `UpdatePostException` | `NothingToUpdate`, `InvalidOperator(OperatorProblem problem)`, `NotFound`, `UniqueViolation`, `Conflict`, `Rejected`, `MalformedRow` |
| `UpsertPostException` | `InvalidOperator`, `UniqueViolation`, `Rejected`, `MalformedRow` |
| `IncrementPostException` / `DecrementPostException` | `NotFound`, `LimitReached`, `Rejected`, `MalformedRow` |
| `DeletePostException` | `NotFound`, `Restricted` |

"Common ones" are `NoConnection`, `TimedOut`, `Forbidden`, `RateLimited`,
`ServerError` and `Unexpected`: every operation that sends a request has
`NoConnection`, `TimedOut`, `RateLimited`, `ServerError` and `Unexpected`;
the rest appear where that outcome is possible.

Some variants are decided before any request: `UpdatePostNothingToUpdate`
(empty payload, no permissions, no operators), `UpdatePostInvalidOperator`
(an operator argument the server would refuse), `...InvalidValue(column,
problem)` of create, update and upsert (only with `checkValues: true` in the
spec: a value breaks a limit of its column), `TooManyRows` of the bulk
operations on the server (more rows than `bulkBatchSize`). Nothing was sent.

Account operations have their own families in `appwrite_typed`
(`GetAuthUserException`, `SignInException`, `SignOutException`,
`UpdateAuthUserException`, ...) with variants such as
`SignInInvalidCredentials`, `SignInMfaRequired`, `SignInBlocked`,
`SignOutNotSignedIn`, `UpdateAuthUserWrongPassword`. Row events have
`WatchException` (see realtime.md); transactions have `TransactionException`
(see tables.md).

## Shared interfaces

All in `appwrite_typed_core` (`failures.dart`), re-exported by
`appwrite_typed`, `appwrite_typed_server` and every generated package.

`ClientFailure` is what every failure of every client is:

- `FailureKind get kind`, a closed enum: `noConnection`, `timedOut`,
  `rateLimited`, `serverError`, `unavailable` (a part of the server is off or
  not set up), `notSignedIn`, `mfaRequired`, `blocked`, `forbidden`,
  `notFound`, `alreadyExists` (an id or a unique value is taken), `conflict`
  (sound request, wrong state: a newer row, a bound reached, the last owner),
  `rejected` (the content of the request), `cancelled`, `malformed`,
  `unexpected`. A new value comes only with a major version, so switch over
  it without `_`.
- `bool get mayHaveBeenApplied`: false when what the call asks for was
  certainly not done (a read, a refusal), true when nothing says so. True
  also for a sign-in that waits for the second factor (the session is there)
  and for every failure of `deleteRowsWhere`. For an operation staged in a
  transaction the failure of `commit` or `run` decides.
- A refusal of a function takes its kind from the status in the spec: 401,
  403, 404/410 `notFound`, 409/412/423 `conflict`, 408/504 `timedOut`, 429,
  501/503 `unavailable`, other 5xx `serverError`, the rest `rejected`. A
  declared 4xx counts as "not done", so a function must refuse before it
  changes anything.

The interfaces carry the data of a variant:

| Interface | Implemented by | Carries | Meaning |
|---|---|---|---|
| `NoConnectionFailure` | `…NoConnection`, `WatchNoConnection` | — | No answer at all: no network, DNS failure, refused or broken connection. Does not say whether the request arrived |
| `TimedOutFailure` | `…TimedOut` | — | Connected, but no answer within the client's limit. The request most likely arrived: a write may have been applied |
| `RateLimitedFailure` | `…RateLimited` | — | 429 |
| `ServerErrorFailure` | `…ServerError` | `int statusCode` | Server answered 500 or above, except 501 |
| `ForbiddenFailure` | `…Forbidden` | — | Not allowed. For tables and files this is 401 and 403 together |
| `NotSignedInFailure` | `…NotSignedIn` (account, teams, presence, messaging, ...) | — | No session, or it ended or was revoked |
| `BlockedFailure` | `…Blocked` | — | The user's account is blocked |
| `NotFoundFailure` | every variant of kind `notFound` | — | Missing, or not visible to the caller |
| `AlreadyExistsFailure` | every variant of kind `alreadyExists` | — | An id or a unique value is taken |
| `MalformedFailure` | `…MalformedRow`, `…MalformedUser`, `…MalformedFile`, `…MalformedSession`, `…MalformedIdentity`, `…Malformed`, `WatchMalformed` | `MappingFailure failure` | The answer arrived but did not decode: server data and this build's model disagree |
| `UnexpectedFailure` | `…Unexpected`, `WatchUnexpected` | `Object error`, `StackTrace stackTrace` | The catch-all. This is what a crash reporter wants |

Rules that follow from the design:

- **Operation-specific variants implement no interface.**
  `SignInInvalidCredentials` and `…Rejected` have a `kind` and nothing more,
  because only the caller knows what they mean.
- **The interfaces are open, not sealed** (families are generated in other
  packages), so a `switch` over an interface needs a `_` branch. Exhaustive
  switches are written over the operation's family or over `kind`.
- **A package generated before 3.3** builds on the new core, but its failures
  become `ClientFailure` only after `generate`.
- **`CreateJwtMalformed` is an exception to the table above:** a JWT has no id,
  so it carries `error` and `stackTrace` and does not implement
  `MalformedFailure`.
- **A table write with an expired session fails with `Forbidden`, not
  `NotSignedIn`:** the server answers a guest and an unauthorised user alike
  (`user_unauthorized`). Session end is reported by account operations, which
  also switch `AuthClient.state` to `SignedOut` on their own (see auth.md).
- **`ServerError` is not `Unexpected`** so a down or overloaded server does
  not look like an app bug in crash reports. 501 ("the server does not do
  this at all", e.g. a disabled sign-in method) stays `Unexpected`, because
  waiting does not help. A 5xx that has its own variant in an operation
  (`general_smtp_disabled` → `…MailUnavailable`,
  `user_auth_method_unsupported` → `…MethodDisabled`) gets that variant.
- **A 5xx the SDK made up stays `Unexpected`.** The core reads the code
  through the extension getter `AppwriteException.serverErrorCode`, which is
  non-null only when the error carries a server response body. A browser
  sign-in that came back without a session (SDK-made 500) and a proxy answer
  in JSON without `code` are `Unexpected`.
- **`NoConnection` is detected from the SDK's message text**, because the SDK
  drops the original `SocketException`; `error is SocketException` never
  matches. Use `isNoConnection(error)` (exported by `appwrite_typed` and, with
  its own `dart_appwrite` version, by `appwrite_typed_server`) if you call the
  SDK yourself. It cannot tell "no internet" from "server down".

## Map failures to domain failures in a repository

The repository translates each client family into the domain's own failure
with an exhaustive `switch` and **no default branch**: when a regenerated
family gains a variant, the repository stops compiling exactly where a
decision is needed.

```dart
sealed class PostFailure {
  const PostFailure();
}
final class PostMissing extends PostFailure { const PostMissing(); }
final class PostHidden extends PostFailure { const PostHidden(); }
final class PostUnavailable extends PostFailure { const PostUnavailable(); }
final class PostBroken extends PostFailure { const PostBroken(); }

class PostRepository {
  const PostRepository(this._posts);

  final PostsClient _posts;

  TaskEither<PostFailure, Post> post(PostId id) =>
      _posts.getPost(postId: id).mapLeft(_fromGet).map(Post.fromDocument);

  static PostFailure _fromGet(GetPostException failure) => switch (failure) {
    GetPostNotFound() => const PostMissing(),
    GetPostForbidden() => const PostHidden(),
    GetPostNoConnection() ||
    GetPostTimedOut() ||
    GetPostRateLimited() ||
    GetPostServerError() => const PostUnavailable(),
    GetPostMalformedRow() || GetPostUnexpected() => const PostBroken(),
  };
}
```

Pitfalls:

- Do not map with `switch (failure) { ... _ => ... }` in a repository; the
  shared interfaces are for cross-cutting code, not for this.
- Report `Unexpected` and `Malformed…` to crash reporting once, in the
  observer (below), not again in each repository.
- `…Rejected.message` is `Option<String>` with the server's text: good for a
  log, not for showing to users.
- Lists do not fail on rows that do not decode: they come in
  `PartialList.failures` (see tables.md). Only single-row reads and writes
  return `…MalformedRow`.

## Handle code shared by all operations

```dart
/// Whether to show "Try again".
bool isPassing(ClientFailure failure) => switch (failure.kind) {
  FailureKind.noConnection || FailureKind.timedOut => true,
  FailureKind.rateLimited || FailureKind.serverError => true,
  _ => false,
};

void report(Object failure) {
  switch (failure) {
    case UnexpectedFailure(:final error, :final stackTrace):
      crashReporter.record(error, stackTrace);
    case MalformedFailure(failure: MappingFailure(:final error, :final stackTrace)):
      crashReporter.record(error, stackTrace);
  }
}
```

`RetryPolicy.isPassing(failure)` is the core's own test of "may be gone on
the next try": `NoConnectionFailure`, or `ServerErrorFailure` with 502, 503
or 504.

## What is safe to retry

A lost answer does not mean the request was lost. After `…NoConnection` on a
write the request may or may not have arrived; after `…TimedOut` it most
likely arrived; after `…ServerError` it is unknown whether anything was
applied. `failure.mayHaveBeenApplied` says this for any failure. The client
never repeats writes for you; only the app knows when a repeat is harmless.

| Operation | Safe to repeat after `NoConnection` / `TimedOut` / `ServerError`? |
|---|---|
| Any read | Yes; let the client do it with `retry` (below) |
| `createX` with your own id (`postId: Some(id)`) | Yes: a repeat that finds the row fails with `CreatePostAlreadyExists` (the `AlreadyExists` of its family), which then means "done" |
| `createX` without an id | No: a repeat creates a second row |
| `updateX` with plain values | Yes, the end state is the same (it may overwrite a change made meanwhile) |
| `updateX` / `upsertX` with `operators` (increment, append, ...), `incrementX`, `decrementX` | No: applied twice |
| `upsertX` with plain values | Yes |
| `deleteX` | Yes: `DeleteXNotFound` on the repeat means it was deleted |
| Sign-in, sign-out, sending codes, emails, invitations | No: repeats send again and hit rate limits |
| Function calls | Only if the function itself is idempotent |
| Transactions | `TransactionsClient` handles a lost commit answer itself; see [tables.md](tables.md) |

A create that is safe to retry: the **caller** picks the id once, when the
thing to create comes into being (the draft is made, the form is opened),
keeps it with it, and passes the same id to every attempt: the retry inside
`publish`, a second tap, a "Try again" after an error, the next launch.
An id made inside `publish` is new on each call, so a second call after a
lost answer creates a second post.

```dart
import 'package:appwrite/appwrite.dart' show ID;

// When the draft is created, once; stored with the draft.
final draft = Draft(id: PostId(ID.unique()), payload: payload);

// Every publish of that draft sends the same id.
TaskEither<PostFailure, PostDocument> publish(PostId draftId, PostCreatePayload payload) {
  TaskEither<CreatePostException, PostDocument> attempt() =>
      _posts.createPost(payload: payload, postId: Some(draftId));

  return attempt()
      .orElse<CreatePostException>(
        (failure) => switch (failure) {
          CreatePostNoConnection() || CreatePostTimedOut() => attempt(),
          _ => TaskEither.left(failure),
        },
      )
      .orElse<PostFailure>(
        (failure) => switch (failure) {
          // An earlier try (this call's or a previous call's) went through:
          // read what it wrote.
          CreatePostAlreadyExists() =>
            _posts.getPost(postId: draftId).mapLeft(_fromGet),
          _ => TaskEither.left(_fromCreate(failure)),
        },
      );
}
```

<!-- app-names: Draft draftId -->
On the server, `ID` comes from `package:dart_appwrite/dart_appwrite.dart`.

## Set the time limit

The Appwrite SDKs have no timeout at all: a server that accepts the
connection and stays silent keeps a request waiting for ever, and an
unreachable address is given up only by the OS (about 75 s on macOS). Every
generated client therefore takes a limit, applied by the generator to every
method, so none can be forgotten.

```dart
final posts = PostsClient(
  tablesDB: tablesDB,
  databaseId: databaseId,
  realtime: realtime,
  timeout: const Some(Duration(seconds: 15)), // default: Some(defaultCallTimeout)
);
```

- `defaultCallTimeout` is 30 s. `timeout: const None()` removes the limit.
- The limit covers the whole method, not one request: a sign-in that makes
  two requests fits in one limit.
- On expiry the method returns its `…TimedOut`. The waiting stops; the
  request does not (the SDK cannot cancel). A late answer is dropped.
- Extension `TimedTask.timedOut(limit, onTimeout)` from the core is what the
  generated code uses; you need it only for your own `TaskEither`s.

| What | Limit |
|---|---|
| All table and account methods | `timeout`, default 30 s |
| Bucket upload, download, view and preview | `transferTimeout` of the bucket client, default `None` (large files on slow networks legitimately take minutes) |
| Other bucket methods | `timeout` |
| Function clients | `timeout`, default `defaultExecutionTimeout` = 40 s (the server gives a synchronous run 30 s) |
| `signInWithOAuth`, `createOAuthToken` | none: the user is in the provider's browser |
| `updatePhoto` | none |
| `AvatarsClient`, `LocaleClient`, `PresenceClient` | `timeout`, 30 s |
| Streams (watch) | none: a subscription |
| The reads of a live list (`live`, `liveQueries`) | yes, and failures that may pass are tried again by the list itself |
| `getAll…` and queries with `allRows: true` | `timeout` per page; no limit on the whole walk |

## Retry reads automatically

```dart
final posts = PostsClient(
  tablesDB: tablesDB,
  databaseId: databaseId,
  realtime: realtime,
  retry: const Some(RetryPolicy(attempts: 3)),
);
```

- Off by default (`retry: const None()`); no spec key is involved.
- `RetryPolicy({int attempts = 3, Duration firstPause = 500 ms})`: `attempts`
  counts the first try. Pauses double from `firstPause` up to
  `RetryPolicy.longestPause` (10 s), each randomly ±50 % so many apps do not
  return to a recovering server at once.
- All tries and pauses fit in the client's `timeout`: if the next pause would
  pass it, the last failure is returned at once.
- When all tries fail, the method returns the same variant it would without
  retries (e.g. `GetPostsNoConnection`), so handling code does not change.

| Failure | Repeated |
|---|---|
| `…NoConnection` | yes |
| `…ServerError` with 502, 503, 504 | yes |
| `…ServerError` with another code | no: a server bug, not an absence |
| `…TimedOut` | no: the call's time is used up |
| `…RateLimited` | no: a repeat only extends the limit |
| `…Forbidden`, `…NotFound` and other real answers | no: the answer would be the same |

| Methods | Repeated |
|---|---|
| Read a row, list, named queries, aggregates | yes |
| `getAll…`, `allRows: true` | yes, each page on its own; the walk does not restart |
| File reads: data, list, download, view, preview | yes; a download restarts |
| Account reads: `restore`, sessions, identities, factors, photo | yes |
| Avatars and Locale | yes |
| Presence `list`, `getOf`, roster reads | yes; `set`, `update`, `clear`, `goOnline` never |
| Team reads | yes |
| Create, update, upsert, delete, increment, `orCreate`, file upload | never |
| Sign-in, sign-out, codes, emails, invitations | never |
| Transactions | steps that apply nothing; commit only while the server says the transaction is open; `delete` no |
| Function and messaging clients | never; they have no `retry` parameter |

## Log, count and report calls: the observer

Every generated client takes `observer: Option<ClientObserver>` and reports
every call: start, outcome, duration. The core has no logging or analytics
dependency; the app decides where it goes.

```dart
final class AppObserver extends ClientObserver {
  @override
  void onCall(ClientCall call) => analytics.track(call.name);

  @override
  void onFailure(ClientCall call, Object failure, Duration took) {
    logger.w('$call failed in ${took.inMilliseconds} ms: $failure');
    if (failure case UnexpectedFailure(:final error, :final stackTrace)) {
      crashReporter.record(error, stackTrace);
    }
  }

  @override
  void onPartial(ClientCall call, List<MappingFailure> failures) =>
      logger.e('$call: ${failures.length} rows did not decode');
}

final posts = PostsClient(
  tablesDB: tablesDB,
  databaseId: databaseId,
  realtime: realtime,
  observer: Some(AppObserver()),
);
```

Events (override only what you need; the rest do nothing):

| Method | When |
|---|---|
| `onCall(call)` | the task was `run()` |
| `onSuccess(call, took)` | it returned `Right` |
| `onFailure(call, failure, took)` | it returned `Left`; `failure` is the typed variant of the operation |
| `onRetry(call, attempt, failure)` | a read is tried again (`attempt` starts at 2); only with `retry` |
| `onPartial(call, failures)` | a page arrived with rows that did not decode; after `onSuccess` |
| `onUnknownValue(call, unknown)` | the result holds an enum value this build does not know; after `onSuccess` and `onPartial` |
| `onListen(call)` | a stream got a listener |
| `onStreamFailure(call, failure)` | a stream gave a `Left` value (a `WatchException` for row events) or an error |
| `onClose(call, lasted)` | the subscription was cancelled or the stream ended |

`ClientCall` has `client` (`'PostsClient'`), `method` (`'getPost'`),
`targetKind` (`CallTargetKind`), `target` (table id, bucket id, `account`,
...), `itemId` (`Option<String>`: row, file, user id when the method was
given one), and `name` (`'PostsClient.getPost'`). `toString()` gives
`PostsClient.getPost(table posts, 6afd…)`.

`CallTargetKind`: `table`, `bucket`, `account`, `messaging`, `function`,
`transaction`, `team`, `avatars`, `locale`, `presence`, `users`, `vectors`,
`embeddings`.

Ready-made `LineObserver(write, {writeFailure, isExpected})` turns events into lines:

```dart
PostsClient(..., observer: Some(LineObserver(logger.d, writeFailure: logger.e)));
// → PostsClient.getPost(table posts, 6afd…)
// ✓ PostsClient.getPost(table posts, 6afd…) 84 ms
// ↻ PostsClient.getPosts(table posts) try 2: GetPostsServerError(statusCode: 503)
// ? PostsClient.getPosts(table posts) unknown value: posts.type = audio
```

`isExpected: (call, failure) => failure is NotFoundFailure` sends the lines of
the failures it returns `true` for (calls and streams) to `write` instead of
`writeFailure`. If it throws, the failure counts as unexpected.

In a function package the generated `…Clients` already log every call with
`LineObserver(context.log, writeFailure: context.error)`; pass your own with
`…Clients.forExecution(request, observer: Some(...))` or turn it off with
`logCalls: false` (see functions.md).

Behaviour to rely on:

- **Full coverage by construction.** The generator wraps every public method
  that returns `TaskEither` or `Stream`; a named query is reported once, under
  its own name.
- **No argument values** except the item id: arguments hold passwords, codes,
  tokens and personal data.
- **An observer cannot break a call:** whatever it throws is swallowed.
- **Without an observer** the task and the stream are returned untouched.
- **Streams report only** listen, close, failures and unknown enum values,
  never ordinary events (too many, and they carry row data). Every
  `WatchNoConnection` is a stream failure; after server updates or on a bad
  network there can be many, so send only `UnexpectedFailure` to crash
  reports.
- **`AuthClient.state` is not observed:** it is a property, not a call.
- **Pass the observer to each client.** There is no global one: clients share
  no mutable state.

## Rows that do not decode: MappingFailure

`MappingFailure` (core) is what `MalformedFailure.failure`,
`PartialList.failures` and `onPartial` carry: `itemId` (row id), `error`
(the decoder's error), `stackTrace`.

- It never holds the raw row, because it goes to error reporting as is and
  rows hold personal data.
- `toString()` shows only the id and the error's type:
  `MappingFailure(itemId: 6afd…, error: MapperException)`. The decoder's
  message quotes the value it could not read (an email, a document number),
  so do not log `failure.error` as text.
- Equality: same `itemId`, same error type and message; stack traces ignored.
- A non-decoding row means the server's schema and the build disagree:
  regenerate (`awgen check`, `awgen sync`; see cli.md).

## Enum values the build does not know

Enum columns are read as `EnumValue<E>`, not `E`, so a value added on the
server after release does not break reads.

```dart
final label = switch (post.type) {
  KnownValue(value: PostType.text) => 'Text',
  KnownValue(value: PostType.image) => 'Image',
  KnownValue(value: PostType.video) => 'Video',
  UnknownValue(:final raw) => 'Update the app ($raw)',
};

final type = post.type.known.getOrElse(() => PostType.text); // Option<PostType>
final text = post.type.raw; // stored text, known or not
final visible = page.items.where((post) => post.unknownValues.isEmpty);
```

- Name every constant and `UnknownValue` in the `switch`, without `_`: after
  regeneration with a new value the code stops compiling where it must be
  handled, while released builds take the `UnknownValue` branch.
- `post.type == PostType.text` compiles and is always false (`EnumValue` vs
  enum; the analyzer flags `unrelated_type_equality_checks`). Compare with
  `const KnownValue(PostType.text)` or use a `switch`. In tests,
  `expect(post.type, PostType.text)` silently fails for the same reason.
- Writes take the enum itself (payloads, filters such as
  `PostFields.type.equal(PostType.text)`), so an unknown value cannot be sent
  by mistake. Exceptions are values written whole: enum arrays
  (`List<EnumValue<…>>` in payloads, to keep values the build does not know),
  JSON columns and account preferences.
- A non-text value in an enum column is still a broken row
  (`MalformedRow` / `PartialList.failures`).
- An app class with `@MappableClass` that stores a generated enum or an
  `EnumValue` lists `ServerEnumMapper<PostType>(PostType.values)` and
  `EnumValueMapper()` in `includeCustomMappers`.

Models with an enum implement `ReportsUnknownValues`
(`Iterable<UnknownEnumValue> unknownValues`). The observer gets
`onUnknownValue(call, UnknownEnumValue unknown)` with `source`, `raw`,
`origin` (`EnumOrigin.column`, `.struct`, `.preference`) and
`isSchemaValue`:

```dart
@override
void onUnknownValue(ClientCall call, UnknownEnumValue unknown) {
  analytics.track('app_outdated', {
    'source': unknown.source,
    if (unknown.isSchemaValue) 'value': unknown.raw,
  });
}
```

| Where | `source` | `origin` | `toString()` |
|---|---|---|---|
| Column of a row, slice, Realtime event, aggregate group or min/max | `posts.type` | `column` | `posts.type = audio` |
| Column of a related row | by its own table: `users.gender` | `column` | `users.gender = nonbinary` |
| Field of a JSON struct | `LeadContact.type` | `struct` | `LeadContact.type (value not shown)` |
| Account preference | `account.prefs.theme` | `preference` | `account.prefs.theme (value not shown)` |

- Only column values were checked by the server; struct fields and
  preferences were written by a client and may hold anything, including
  personal data. `raw` is there, but `toString()` and `LineObserver` hide it;
  sending it anywhere is the app's decision.
- Once per value per call (a page of 100 posts with `audio` gives one event);
  once per subscription for a stream. At most 100 different struct and
  preference values per call; column values are all reported.
- Not reported: account labels missing from the spec (`unknownLabels`), the
  account delivered through `state` or the stored session, function error
  bodies.
- A column, preference, struct field or aggregate result named
  `unknownValues` is a generation error (the name is taken).

## Which server answer becomes which variant

For table operations (checked against all 353 error types of Appwrite 2.8.0;
both `row_*` and legacy `document_*` names are accepted):

| Server answer | Variant | In |
|---|---|---|
| 404 `row_not_found`; 400 `general_argument_invalid` about `rowId`, an id no row can have (over 36 characters, a character an id may not hold) | `NotFound` | read, update, delete, row permissions |
| 401, 403 | `Forbidden` | all |
| 403 `row_delete_restricted` | `Restricted` | delete, bulk delete |
| 409 `row_already_exists` and other 409 | `AlreadyExists` | create, bulk create and upsert |
| 409 `row_unique_constraint_violation` | `UniqueViolation` | create, update, bulk except delete |
| 409 `row_update_conflict` | `Conflict` | update, bulk update, permissions |
| 400 `general_cursor_not_found` | `CursorNotFound` | list |
| other 400 | `Rejected(message)` | list, create, update, aggregates, bulk, permissions (e.g. `database_query_out_of_range`) |
| 429 | `RateLimited` | all |
| ≥500 except 501 | `ServerError(statusCode)` | all |
| row did not decode | `MalformedRow` | read, create, update |

Left to `Unexpected` on purpose (configuration errors or not curable by a
retry): 404 `table_not_found`, `database_not_found`, `project_not_found`,
`storage_bucket_not_found`, `general_route_not_found`; 404
`transaction_not_found` in staged steps; 408 `database_timeout` (needs an
index, not a retry); 409 `general_resource_locked`; 409
`user_authenticator_already_verified`; 403 `user_impersonation_read_only`,
`user_jwt_creation_denied`; 404 `user_recovery_codes_not_found`; 412
`user_password_reset_required` outside sign-in (at sign-in it is
`SignInPasswordResetRequired`); 410 and 501.

## Not supported / limits

- No global observer, timeout or retry setting: pass them to each client
  (build clients in one place, e.g. your DI setup).
- No retry of writes by the client, and no `retry` on function and messaging
  clients. Write your own repeat only where the table above says it is safe.
- No way to cancel a sent request: a timeout only stops waiting.
- `NoConnection` cannot tell "no internet" from "server down"; use a
  connectivity package if the UI must say which.
- Live-server confirmation is missing for `Conflict`, `Restricted`,
  `RateLimited` and `Forbidden` on tables (mapped from server sources; see
  limits.md).
- Do not catch exceptions around generated methods: they do not throw.
  `try`/`catch` is needed only around direct SDK calls, with
  `isNoConnection` and `AppwriteException.serverErrorCode` to classify.

## See also

- [tables.md](tables.md): `PartialList`, `getAll…`, transactions and `TransactionException`.
- [realtime.md](realtime.md): `WatchException` and reconnects.
- [auth.md](auth.md): account failure families, `NotSignedIn`, `state` after session end.
- [storage.md](storage.md): `transferTimeout`, file failures.
- [functions.md](functions.md): function clients, `…DidNotFinish`, logging inside a function.
- [testing.md](testing.md): asserting on failures in tests.
- [limits.md](limits.md): what was not confirmed on a live server.
- README: «Ошибки», «Логи, аналитика и отчёты о сбоях», «Незнакомые значения
  enum», «Новое значение enum на сервере».

<!-- app-names: AppObserver DeleteXNotFound PostBroken PostFailure PostHidden PostMissing PostRepository PostUnavailable record track -->
