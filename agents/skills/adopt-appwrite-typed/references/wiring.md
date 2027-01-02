# Wiring the generated packages into the app

What to do once `generate` has written the packages. The spec is covered in
[spec-from-codebase.md](spec-from-codebase.md); `pull`, `check`, `deploy`, the
API key and CI in [server-commands.md](server-commands.md).

`<AWT>` is the checkout of the tool. Its `README.md` is in Russian and is the
source of truth: before acting on a topic, read the section named here
(headings are quoted exactly, in «», for `grep`). For the variants of a
failure, read the generated `lib/src/exceptions/*.dart` of **your** packages
(for auth and files: `<AWT>/packages/appwrite_typed/lib/src/*_exceptions.dart`),
never a list in a document: several README tables predate `NoConnection` and
`TimedOut`. Every snippet here compiled against packages generated from
`<AWT>/examples`; `OrdersClient` and its types come from `examples/orders`.

## Contents

1. [Dependencies](#1-dependencies)
2. [Migration order](#2-migration-order)
3. [Build the clients](#3-build-the-clients)
4. [Observer](#4-observer)
5. [Time limits and retries](#5-time-limits-and-retries)
6. [Auth: start-up and kept state](#6-auth-start-up-and-kept-state)
7. [Adapt a repository: worked example](#7-adapt-a-repository-worked-example)
8. [Boundary rules](#8-boundary-rules)
9. [Tests](#9-tests)
10. [Verify](#10-verify)
11. [Differences to look for and report](#11-differences-to-look-for-and-report)

## 1. Dependencies

Read a generated `pubspec.yaml` first: it is the truth for versions.

- **Who depends on what.** A repository package depends, by `path`, on the
  generated package it wraps; the app on every generated package whose client
  it constructs. Nothing in the presentation layer imports one.
- **The core comes along.** The generated barrel re-exports all of
  `appwrite_typed`: import the generated package, do not add the core. It does
  **not** re-export `fpdart` or the Appwrite SDK: add `fpdart` wherever
  `TaskEither`/`Option` are named, and `appwrite` wherever SDK types are
  (`Client`, `InputFile`, `Permission`). `dart_mappable`: only if the package
  uses it itself.
- **`appwrite` is pinned to one exact version.** An app constraint that
  excludes it fails `pub get` ("…depends on appwrite 29.0.0 and <app> depends
  on appwrite …, version solving failed"). Set the app's constraint to the
  pinned version. No `dependency_overrides`: the pin ties the SDK to the
  server line (README «Версии и совместимость»). If the app needs another SDK
  because its server is on another line, stop and ask.
- **`appwrite` 29 brings push plugins**, used or not: it depends on
  `flutter_background_service` and `flutter_local_notifications ^22.3.1`.
  The Android build then needs `minSdk` 24 and core library desugaring
  (`isCoreLibraryDesugaringEnabled = true` and
  `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")` in
  `android/app/build.gradle.kts`): check both before the first build. An app
  with an older `flutter_local_notifications` raises it; no
  `dependency_overrides`. An app without Appwrite pushes configures nothing
  else: delivery starts only from a subscription
  (`PushClient`, `Push.subscribe`).
  The permissions the plugins add to the merged manifest can be removed with
  `tools:node="remove"` when a store objects and no other plugin needs them
  (not tried by this library): tell the user, do not do it silently.
- **Dart SDK.** The generated pubspec has its own lower bound (`environment`).
  If the app's Flutter is older, stop and ask.
- **They are Flutter packages**, because the core imports Flutter. Whatever
  imports one is tested with `flutter test`; `dart test` crashes while
  compiling, even in an otherwise pure-Dart repository package.
- **`generate` owns the package directory**: `lib/`, `pubspec.yaml` and
  `analysis_options.yaml` are rewritten on each run. Never hand-edit them.
- **Read the `README.md` of a generated package before its code**: every
  client with its methods and signatures, the models, the failures. `generate`
  rewrites only what is between its lines `<!-- awgen:begin ... -->` and
  `<!-- awgen:end -->`; notes of the project go above or below them. A README
  without those lines is never touched.
- **Pub workspace (also under melos).** With `workspace: true` in the spec
  the generated pubspec says `resolution: workspace`; list the package under
  `workspace:` of the root `pubspec.yaml` yourself and run the root
  `pub get`. Without the key the package resolves on its own and must stay
  out of that list (a workspace member may still depend on it by `path`).
  When you delete a hand-written client package, remove its `workspace:`
  entry too. Melos without a workspace was not tried.
- **Root-level `dart format .` / `flutter analyze`** also walk generated
  packages. Never let a formatter rewrite them: if the app's formatter
  settings differ from theirs, exclude those directories.
- **`generate --no-build`** keeps the `*.mapper.dart` of the models that came
  out the same and removes the others: a package whose models changed does
  not compile until the next `generate` builds it. `dart analyze`
  of a *dependent* package stays green; only tests or a build show it.
- **Generated files carry `// dart format off`**, so the app's format check
  passes on them whatever its Dart version.

## 2. Migration order

Two packages cannot share a name, and `generate` wipes `lib/`. So while
migrating, a generated package has a different name and directory from the
hand-written one it replaces (the spec sets both). Then go **one repository at
a time**, with the app compiling after every step:

1. Add the generated package to the repository's pubspec, beside the old one.
2. Rewrite the repository's internals over the generated client. Keep its
   public API (domain models, signatures) so that BLoCs do not change yet.
   Sections 7 and 8. **The new failures of section 7 win over this rule.**
   When the failure type is sealed (or an enum) and a BLoC or cubit switches
   over it exhaustively, the two new variants break that switch: add the
   cases and their user-facing messages. That is expected and in scope; list
   it in the report.
3. Rewrite the repository's tests to mock the generated client. Section 9.
4. In bootstrap, construct the generated client and pass it in. Section 3.
5. `flutter analyze` and `flutter test` for the repository and the app.
6. When `grep` finds no import of the old client package, delete it: package,
   dependency lines, workspace entry, wiring. What it did that is not
   generated (README «Покрытие API Appwrite») stays as a small hand-written
   client beside the generated ones; say so.

Generated packages come without tests (what you add under their `test/`
survives regeneration); the old client's tests go with the old package.

## 3. Build the clients

Build them where the app builds its SDK `Client` today: in a VGV app,
`bootstrap` / `main_<flavor>.dart`, which passes them to the repositories it
gives to `RepositoryProvider`. All share one `Client`; endpoint, project id and
database id come from the app's existing environment configuration, or from the
generated `package:<client>/project.dart` (`AppwriteProject`, or the enum
`AppwriteServer` for a spec with `environments`): then drop the app's own
constants.

| Kind | Arguments besides `observer`, `timeout` and `retry` |
|---|---|
| table | `tablesDB`, `databaseId` (optional when the spec names one database) |
| table with `watch` in the spec | the same and `realtime` (required) |
| bucket | `storage`, `transferTimeout`; `realtime` with `watch` |
| auth | `account`, optional `store` |
| messaging (`messaging` in the spec) | `messaging`: `Messaging(client)` |
| `TransactionsClient` (from the core) | `tablesDB` |

Check each generated constructor; the analyzer reports a missing `realtime`.

```dart
final client = Client().setEndpoint(endpoint).setProject(projectId);
final tablesDB = TablesDB(client);
final realtime = Realtime(client);
final Option<ClientObserver> observer = Some(appObserver);
const timeout = Some(Duration(seconds: 15)); // the default is 30 seconds

return (
  auth: AuthClient(
    account: Account(client),
    store: const Some(SecureAuthStore(FlutterSecureStorage())),
    observer: observer,
    timeout: timeout,
  ),
  orders: OrdersClient(
    tablesDB: tablesDB,
    databaseId: databaseId,
    observer: observer,
    timeout: timeout,
  ),
  postImages: PostImagesClient(
    storage: Storage(client), // a bucket client takes no database id
    realtime: realtime, // required only when the spec lists `watch`
    observer: observer,
    timeout: timeout,
    transferTimeout: const Some(Duration(minutes: 5)), // default: no limit
  ),
  transactions: TransactionsClient(tablesDB: tablesDB, observer: observer),
);
```

**One `AuthClient` per app.** It holds the sign-in state. A second instance
has its own and does not learn of a sign-in made through the first; with a
store, both write to it. Table and bucket clients hold no state.

## 4. Observer

README «Логи, аналитика и отчёты о сбоях». `ClientObserver` is the base class
to extend; `LineObserver(write)` is the ready-made one that turns events into
text lines: `observer: Some(LineObserver(logger.d))` does for plain logging.
`writeFailure:` takes the lines of failures, and `isExpected:` keeps the
failures that are a normal outcome out of it.

- Pass the same observer to **every** client: there is no global setting.
- It receives a `ClientCall` (client, method, target, row or file id) and, on
  failure, the typed failure. It does not receive argument values, the
  ordinary events of a stream (only listen, close and the failures a stream
  gives, in `onStreamFailure`), or changes of `AuthClient.state`. A named
  query is one call under its own name.
- **Rows that did not decode.** A page that came with `failures` is a
  success for `onSuccess`; `onPartial(call, failures)` is where it is
  reported. When the old code logged or reported undecodable rows, override
  `onPartial` in the observer instead of repeating the report in every
  repository. Report the failure itself or its `itemId`, not
  `failure.error`: the message of a decoding error quotes the value it
  could not read, which may be personal data. Written as text, a
  `MappingFailure` holds the row id and the kind of the error only.
- **Stream failures.** `onStreamFailure` gets every `WatchException`,
  including `WatchUnknownEvent` (an event kind this build does not know) and
  `WatchNoConnection` on every dropped connection.
  Before forwarding it to a crash reporter, leave that one out or count it
  apart: after a server upgrade there can be one per event.
- Calls staged in a transaction are reported like any other call of their
  client; `TransactionsClient` reports `open`, `commit` and `rollback` with
  the target kind `transaction`.
- What an observer throws is swallowed: it cannot break a call.
- **Keeping "no connection" out of crash reports.** Failures are values:
  nothing reaches a crash reporter unless you send it. Send only `…Unexpected`
  (it carries `error` and `stackTrace`); log the rest. Every `…Unexpected` of
  an operation implements `UnexpectedFailure` of the core, so one check covers
  every client, `WatchUnexpected` of a stream included: a dropped realtime
  connection is `WatchNoConnection`, a `NoConnectionFailure`. README «Общее у ошибок разных операций» lists the other shared
  interfaces (`NoConnectionFailure`, `TimedOutFailure`, `RateLimitedFailure`,
  `ServerErrorFailure`, `ForbiddenFailure`, `NotSignedInFailure`, `BlockedFailure`,
  `MalformedFailure`, `NotFoundFailure`, `AlreadyExistsFailure`).
- **One message per failure, whatever the operation.** Every failure is a
  `ClientFailure`: switch over `failure.kind` once instead of over every
  family, and ask `failure.mayHaveBeenApplied` before offering to repeat a
  write.

```dart
final class AppObserver extends ClientObserver {
  const AppObserver({required this.log, required this.recordError});

  final void Function(String line) log;
  final void Function(Object error, StackTrace stackTrace) recordError;

  @override
  void onFailure(ClientCall call, Object failure, Duration took) {
    log('$call failed in ${took.inMilliseconds} ms: $failure');
    // NoConnection, TimedOut and a failing server are not this, so they
    // never get there.
    if (failure case UnexpectedFailure(:final error, :final stackTrace)) {
      recordError(error, stackTrace);
    }
  }
}
```

## 5. Time limits and retries

README «Ответ не пришёл вовремя»; its table says what each limit covers.

- `timeout` defaults to 30 seconds (`defaultCallTimeout`) and covers a whole
  method, even one that makes two requests. `timeout: const None()` removes it.
- Bucket clients have a second one, `transferTimeout`, for the calls that move
  file content. Its default is no limit; set one when the app's files are small.
- Exempt: `signInWithOAuth` (the user is in a browser) and streams.
- A transaction has no limit as a whole. Each request of it has one: a
  staged call takes the `timeout` of its client and fails with the
  `TimedOut` variant of its own failure; opening, committing and rolling
  back take the `timeout` of `TransactionsClient` and fail with
  `TransactionTimedOut`.
- The limit ends the waiting, not the request: after `TimedOut` a write may
  still have been applied.

README «Повторы чтения». Clients that read (tables, buckets, auth) also take
`retry`, off by default: `retry: const Some(RetryPolicy(attempts: 3))` repeats
a read after no connection or an answer of 502, 503 or 504, inside `timeout`.

- Pass it when the hand-written client or repository retried its reads, and
  delete that code. Two layers of retries multiply.
- Writes, sign-in, functions and transactions are never repeated. Where the
  app repeated a write, keep that in the app and make it safe with an id
  chosen beforehand.

## 6. Auth: start-up and kept state

README «Авторизация»; in it, search for «Состояние входа» and
«Сохранённый аккаунт». The state type is `AuthUserState` (a generated typedef
of the core's `AuthState<AuthUser>`) and has **four** cases; the three-case
`switch` at the top of that README section does not compile.

**Use an `AuthStore`** when the app should open straight into the signed-in UI
and know who is signed in while offline. Implement it over storage the app
already has, in the app's wiring next to bootstrap: like bootstrap, that file
may import the generated package. It keeps one string of personal data (no
session, no token), so storage the system encrypts is the better place; the
README's own example is over `shared_preferences`. Either works, and a
storage the user named wins.

```dart
final class SecureAuthStore implements AuthStore {
  const SecureAuthStore(this._storage);

  static const _key = 'auth.account';
  final FlutterSecureStorage _storage;

  @override
  Future<Option<String>> read() async =>
      Option.fromNullable(await _storage.read(key: _key));

  @override
  Future<void> write(String account) =>
      _storage.write(key: _key, value: account);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
```

**Start sequence.** The authentication repository maps `state` to the app's own
status; the app-level BLoC subscribes, routing follows the BLoC. `state`
replays its current value to a new listener. Call `restore()` once at start.

```dart
enum AuthStatus { unknown, signedOut, secondFactor, signedIn, signedInStale }

Stream<AuthStatus> authStatus(AuthClient auth) => auth.state.map(
  (state) => switch (state) {
    AuthUnknown() => AuthStatus.unknown,
    SignedOut() => AuthStatus.signedOut,
    MfaRequired() => AuthStatus.secondFactor,
    SignedIn(isConfirmed: true) => AuthStatus.signedIn,
    // Kept from the last launch; the server has not confirmed it.
    SignedIn(isConfirmed: false) => AuthStatus.signedInStale,
  },
);

Future<void> restoreSession(
  AuthClient auth, {
  required void Function(GetAuthUserException failure) onUndecided,
}) async {
  final result = await auth.restore().run();
  // Right: `state` already says SignedIn or SignedOut. Left: `state` may not
  // have moved, and still `AuthUnknown` would keep the splash for ever.
  result.match((failure) {
    if (auth.state.value is AuthUnknown) onUndecided(failure);
  }, (_) {});
}
```

- `Right(None)` from `restore` means nobody is signed in; it is not a failure.
- On `Left` the state stays as it was: with no kept account, `AuthUnknown`
  (no connection, timeout). A blocked account is `SignedOut`. Offer a retry or the signed-out screen, never an
  endless splash. `state` emits nothing then, so a status stream derived from
  it stays silent: keep a "restore failed" flag in the repository, let the
  mapping read it (`AuthUnknown() => failed ? signedOut : unknown`), and
  re-emit the mapped `auth.state.value` through a small broadcast controller
  merged into the status stream.
- **A session ended elsewhere moves `state` to `SignedOut` by itself**, when
  any call about the account (`getSessions`, `updateName`, …) is answered so;
  do not write a handler for `NotSignedInFailure` that signs out. Tables and
  files do not tell: to them the server answers as to a guest, with an empty
  list, `NotFound` or `Forbidden`.
- **An app that subscribes to the `account` channel itself** to sign out at
  once: list `watch` under `auth.features`, pass `realtime:` to `AuthClient` and
  listen to `auth.watchAccount()` where the old subscription was. `state` does
  the rest. Do not add it to an app that has no such behaviour: it holds a
  connection.
- **Do not mirror `state` into a field of your own.** Listeners hear a change
  later, `auth.state.value` is current as soon as the call returns: a copy fed
  by a subscription is stale right after `await signIn…`. Derive the status
  stream from `auth.state` and read `.value`.
- **`MfaRequired` is a case of the state even without `mfa` in `features`.**
  An app with no second-factor screen treats it as not signed in and calls
  `signOut()`, which works in that state; other calls answer `…NotSignedIn`.
- **The app already caches the user in its own format.** What the store keeps
  is internal to the client: do not convert the old cache. Give the store a
  new key, delete the old key at start-up, and report that the first launch
  after the update has no kept account (it asks the server as usual).
- `isConfirmed: false` is an account kept from an earlier launch. What it may
  open before the server confirms it is a product decision: ask the user. Call
  `restore()` again when the connection is back.

## 7. Adapt a repository: worked example

```dart
import 'package:fpdart/fpdart.dart' hide Order; // fpdart has an `Order` too
import 'package:orders_client/orders_client.dart';

/// Domain model: plain types only, nothing of the client leaks past here.
final class Order {
  const Order({required this.id, required this.number, this.comment});
  final String id;
  final String number;
  final String? comment;
}

sealed class OrdersFailure implements Exception {
  const OrdersFailure();
}

/// No answer at all. Reads: retry freely. Writes: may or may not have landed.
final class OrdersNoConnection extends OrdersFailure {
  const OrdersNoConnection();
}

/// The request most likely arrived. Never repeat a write blindly.
final class OrdersTimedOut extends OrdersFailure {
  const OrdersTimedOut();
}

final class OrderNotFound extends OrdersFailure {
  const OrderNotFound();
}

final class OrdersForbidden extends OrdersFailure {
  const OrdersForbidden();
}

/// The server answered that it failed (500 and above): try again later.
final class OrdersServerDown extends OrdersFailure {
  const OrdersServerDown();
}

/// Nothing the UI can act on: this is what goes to the crash reporter.
final class OrdersUnexpected extends OrdersFailure {
  const OrdersUnexpected(this.error, this.stackTrace);
  final Object error;
  final StackTrace stackTrace;
}

class OrdersRepository {
  const OrdersRepository({required OrdersClient ordersClient})
    : _client = ordersClient;

  final OrdersClient _client;

  TaskEither<OrdersFailure, Order> getOrder(String id) =>
      _client.getOrder(orderId: OrderId(id)).bimap(_fromGet, _toOrder);

  /// The caller makes [id] once per user action. A retry after no connection
  /// or a timeout then cannot create a second order: `AlreadyExists` on the
  /// retry means the first attempt went through.
  TaskEither<OrdersFailure, Unit> placeOrder({
    required String id,
    required String ownerId,
    required String number,
    required double total,
    String? comment,
  }) => _client
      .createOrder(
        orderId: Option.of(OrderId(id)),
        ownerId: ownerId,
        payload: OrderCreatePayload(
          number: number,
          total: total,
          itemsCount: 1,
          status: OrderStatus.placed,
          comment: Option.fromNullable(comment),
        ),
      )
      .map((_) => unit)
      .orElse(
        (exception) => switch (exception) {
          CreateOrderAlreadyExists() => TaskEither.right(unit),
          _ => TaskEither.left(_fromCreate(exception)),
        },
      );
}

Order _toOrder(OrderDocument document) => Order(
  id: document.id.value,
  number: document.number,
  comment: document.comment.toNullable(),
);

// No `_` case: a variant added by a regeneration must break the build here.
OrdersFailure _fromGet(GetOrderException exception) => switch (exception) {
  GetOrderNoConnection() => const OrdersNoConnection(),
  GetOrderTimedOut() => const OrdersTimedOut(),
  GetOrderNotFound() => const OrderNotFound(),
  GetOrderForbidden() => const OrdersForbidden(),
  GetOrderMalformedRow(:final failure) =>
    OrdersUnexpected(failure.error, failure.stackTrace),
  GetOrderRateLimited() => OrdersUnexpected(exception, StackTrace.current),
  GetOrderServerError() => const OrdersServerDown(),
  GetOrderUnexpected(:final error, :final stackTrace) =>
    OrdersUnexpected(error, stackTrace),
};

// `_fromCreate`: the same shape over `CreateOrderException`.
```

Carry this over to the app's repositories:

- **One mapping function per client exception family, with no default case.**
  The analyzer then lists what you missed, now and after each regeneration.
  Map into the repository's existing failure type; add the variants it lacks.
- **`NoConnection` and `TimedOut` each get their own repository failure**:
  they differ for writes. `NoConnection`: no answer, and whether the request
  arrived is unknown. `TimedOut`: it almost certainly arrived. Retry reads
  after either. Retry a write only when repeating it is safe: a `create` or
  upload with your own id (as `placeOrder`), an update that sets absolute
  values; never an `increment`/`decrement`. README «Нет соединения».
- **`…ServerError` (an answer of 500 and above, except 501) is not a bug of
  the app**:
  give it a repository failure of its own or fold it into the one for
  "try again later", not into `Unexpected`. README «Сервер ответил сбоем».
- **`Unexpected` keeps its `error` and `stackTrace`** up to whoever reports
  crashes. For variants you fold into it, pass the exception itself.
- **Do not inspect `…Unexpected.error` to detect the network**, as hand-written
  clients did: `NoConnection` and `TimedOut` are variants of their own.
- **The shared interfaces are for code that does not care which operation
  failed** (an observer, a retry policy). The mapping of a repository stays an
  exhaustive `switch` over the family, with no default case.

## 8. Boundary rules

No generated type appears in a repository's public API.

- **Typed ids** (`OrderId`) are extension types over `String`: wrap with
  `OrderId(id)`, unwrap with `.value`. Each package has its own id types, even
  for the same table; the repository joins them as plain strings.
- **`Option`** marks every optional column: `toNullable()` going out,
  `Option.fromNullable` coming in.
- **Payloads.** In a create payload `None` omits an optional column. In an
  update payload `None` leaves the column alone, `Some(value)` sets it, and for
  an optional column `Some(None)` clears it:

  ```dart
  const markPaidAndClearComment = OrderUpdatePayload(
    isPaid: Option.of(true),
    comment: Option.of(Option.none()),
  );
  ```

  When the code being replaced sends the whole model on save, send the
  difference instead: read the row, `copyWith` the edited fields, pass
  `row.changesTo(edited)`. A repository that gets separate nullable fields
  uses `ColumnChanges.optional(value, clear: ...)`.

  With a permissions policy in the spec, `create` requires `ownerId`: the
  account id of the signed-in user, a plain string from the auth state.
- **`PartialList`**, the result of list methods: `items`, `failures` (rows
  that arrived but did not decode), `total` (`Option<int>`; `None` after
  `countTotal: false`). Map `items`; log or report non-empty `failures`, do
  not drop them (section 11 when there is nowhere to log). A `MappingFailure`
  holds `itemId`, `error`, `stackTrace`, never the row. In a test:
  `PartialList.of([document])`; pages with equal content are equal. Usual cause of failures: README
  «Обязательная колонка, добавленная в непустую таблицу».
- **Next page.** A `PartialList` carries `nextCursor` and `previousCursor`,
  already of the id type of the table: pass them as `cursorAfter` and
  `cursorBefore` of the next call. `None` means the page came shorter than
  `limit`, so nothing follows. Replace hand-written `items.last.id` cursors
  with them: they come from the rows the server sent, so a last row that
  landed in `failures` is not asked for again. A page of exactly `limit` rows
  still has a cursor and the page after it may be empty; keep the "has more"
  flag of the old code on `nextCursor.isSome()`, or on `total` when the old
  code counted. README «Списки: следующая страница».
- **Enum values.** A column of an enum is read as `EnumValue<E>`, not as
  `E`: the server may hold a value added after the package was generated.
  Map it with a `switch` that names every constant and `UnknownValue`:

  ```dart
  author: switch (row.authorRole) {
    KnownValue(value: MessageAuthorRole.client) => MessageAuthor.client,
    KnownValue(value: MessageAuthorRole.manager) => MessageAuthor.lawyer,
    KnownValue(value: MessageAuthorRole.system) ||
    UnknownValue() => MessageAuthor.system,
  },
  ```

  Payloads and filters take `E` itself. An array of an enum is the exception:
  its payload takes `List<EnumValue<E>>`, so write back the list that was read
  with the change made to it. Code written against a bare enum
  still compiles and changes meaning; fix every analyzer warning of these
  kinds after switching a client: `unrelated_type_equality_checks`
  (`row.type == E.x` is always false; compare with `const KnownValue(E.x)`),
  `collection_methods_unrelated_type` (`set.contains(row.type)`,
  `map[row.type]`), `constant_pattern_never_matches_value_type`
  (`case E.x:` next to a `default`). Two changes get no warning:
  `'${row.type}'` in a log is now `KnownValue(E.x)` (use `row.type.raw`),
  and `expect(row.type, E.x)` in a test fails at run time. An application
  class of its own with `@MappableClass` that holds `E` or `EnumValue<E>`
  must list `EnumValueMapper()` and `ServerEnumMapper<E>(E.values)` in
  `includeCustomMappers`: the enum has no mapper of its own any more. README
  «Новое значение enum на сервере».
- **Relations** arrive as the spec says: an id, a narrow generated model, the
  whole row, or no field (README «Что читать у связанной строки»). When the
  domain model needs more of the related row, change the spec, not the mapper.
  Writes take an id. Realtime events carry no relations.
- **Name clashes.** The barrel exports the core's `Column`, which collides
  with the Flutter widget where both are imported (bootstrap, widget tests):
  `import 'package:orders_client/orders_client.dart' hide Column;`. `fpdart`
  exports `Order`, `State`, `Task`, `Unit` and more: hide what collides. A
  generated model or enum named like a domain type (`OrderStatus`): import
  the generated package with a prefix (`as api`) in that repository.
- **`TaskEither` or a throwing API.** If the repository already returns
  `TaskEither`/`Either`, return the mapped task. If its methods return
  `Future<T>` and throw, keep that for now and move the BLoCs over later, one
  at a time. A task does nothing until `.run()`.

  ```dart
  extension RunOrThrow<L extends Exception, R> on TaskEither<L, R> {
    Future<R> runOrThrow() async =>
        (await run()).getOrElse((failure) => throw failure);
  }

  Future<Order> getOrderOrThrow(OrdersRepository repository, String id) =>
      repository.getOrder(id).runOrThrow();
  ```

- **`watch` streams** are `Stream<Either<WatchException, RowEvent<Id, Model>>>`
  and never emit errors: `stream.map((result) => result.bimap(toFailure,
  toDomain))`, with a `switch` over the five sealed `RowEvent` cases (four
  for files). No `try`, no `onError`. Each listener opens its own
  subscription. A lost connection gives `WatchNoConnection`; when it is back
  the stream gives `RowEventsMissed` (`FileEventsMissed`): map it to a domain
  "reload" signal so the repository or bloc reads the data again. README
  «Realtime: события строк».
- **Transactions** live in the repository that spans the clients:
  `transactions.run(onException: …, body: (tx) => client.staged(tx)…)`, with
  `mapLeft` on every staged step and one more exhaustive mapping, over
  `TransactionException`, for `onException`. Read README «Транзакции» first:
  staged calls return only an id or `Unit`, values are checked at commit, and
  nothing limits the time (section 5).

## 9. Tests

Repository tests mock the generated client with `mocktail` (the clients are
plain classes) and run under `flutter test`.

```dart
class _MockOrdersClient extends Mock implements OrdersClient {}

void main() {
  late _MockOrdersClient client;
  late OrdersRepository repository;

  // From package:orders_client/testing.dart (`testing: true` in the spec).
  setUpAll(() => registerOrdersClientFallbackValues(registerFallbackValue));

  setUp(() {
    client = _MockOrdersClient();
    repository = OrdersRepository(ordersClient: client);
  });

  test('getOrder maps every kind of failure to its own', () async {
    final error = StateError('boom');
    final cases = <GetOrderException, Matcher>{
      const GetOrderNoConnection(): isA<OrdersNoConnection>(),
      const GetOrderTimedOut(): isA<OrdersTimedOut>(),
      const GetOrderNotFound(): isA<OrderNotFound>(),
      const GetOrderServerError(503): isA<OrdersServerDown>(),
      GetOrderUnexpected(error, StackTrace.empty): isA<OrdersUnexpected>()
          .having((failure) => failure.error, 'error', same(error))
          .having((failure) => failure.stackTrace, 'trace', StackTrace.empty),
    };
    for (final MapEntry(key: exception, value: matcher) in cases.entries) {
      // A task is a value: `thenReturn`, not `thenAnswer`.
      when(
        () => client.getOrder(orderId: any(named: 'orderId')),
      ).thenReturn(TaskEither.left(exception));

      final result = await repository.getOrder('o1').run();

      expect(result.getLeft().toNullable(), matcher);
    }
  });
}
```

- **Success:** set `testing: true` in the spec and build the document with
  its function from `package:orders_client/testing.dart`, naming only the
  fields the test is about: `fakeOrder(total: 5)`. There is one for rows,
  slices, related rows, realtime events, JSON structs, files and the account
  (`fakeAuthUser`); README, «Тесты приложения». Return
  `TaskEither.right(document)`, assert the domain model field by field. Import
  `testing.dart` in tests only.
- **Failures, at least:** `NoConnection` and `TimedOut` become *different*
  repository failures; `Unexpected` keeps the very same `error` and
  `stackTrace`; a retried write is not duplicated (stub `createOrder` with
  `TaskEither.left(const CreateOrderAlreadyExists())`, expect success).
- **`any` on a parameter** needs a registered value of its type.
  `register<Package>FallbackValues(registerFallbackValue)` from the package's
  `testing.dart` has them all: `Option`, payloads, enums, structs, the column
  of `increment`. Ids, lists, filters and dates need none.
- **Auth:** use the real `AuthClient` over a mocked SDK `Account`, plus the
  core's `InMemoryAuthStore` when a store matters; build the repository over
  that client. `appwrite` (the pinned version) becomes a `dev_dependency` of
  the repository package. `when(account.get).thenThrow(AppwriteException('',
  401))` is a guest: `isA<SignedOut<AuthUser>>()`. Further (also import
  `dart:async`, `dart:convert`, `package:appwrite/models.dart as models`):

  ```dart
  class _MockAccount extends Mock implements Account {}

  // The account as the server sends it. Without the dates the kept string is
  // unreadable and silently ignored.
  const _date = '2026-01-10T10:00:00.000+00:00';
  const _user = <String, dynamic>{
    r'$id': 'user-1', r'$createdAt': _date, r'$updatedAt': _date,
    'registration': _date, 'name': 'Ada', 'email': 'ada@example.com',
    'status': true, 'emailVerification': true, 'phoneVerification': false,
    'mfa': false, 'labels': <String>[], 'prefs': <String, dynamic>{},
  };

  // In main(); setUp makes `account` and `store` (an `InMemoryAuthStore`).
  AuthClient build({Duration timeout = const Duration(seconds: 30)}) =>
      AuthClient(account: account, store: Some(store), timeout: Some(timeout));

  test('without a connection the kept account stays', () async {
    store.kept = Some(jsonEncode(_user)); // seeds the store
    // No status code, and a text `isNoConnection` knows (connection.dart).
    when(account.get).thenThrow(AppwriteException('SocketException: …'));
    final auth = build();
    final result = await auth.restore().run();
    expect(result.getLeft().toNullable(), isA<GetAuthUserNoConnection>());
    expect(auth.state.value, isA<SignedIn<AuthUser>>());
  });

  test('no answer in time is TimedOut', () async {
    when(account.get).thenAnswer((_) => Completer<models.User>().future);
    final auth = build(timeout: const Duration(milliseconds: 20));
    final result = await auth.restore().run();
    expect(result.getLeft().toNullable(), isA<GetAuthUserTimedOut>());
  });
  ```

  A signed-in answer is `thenAnswer((_) async => models.User.fromMap(_user))`.
  The store is written after the state changes: `await pumpEventQueue()`
  before asserting on `store.kept`.
- **Mocking the SDK** (`TablesDB`) is how the tool tests its own clients:
  `<AWT>/examples/orders/orders_client/test/src/orders_client_test.dart`. A
  repository test does not need that depth.
- **Offline for real:** `<AWT>/examples/blog/posts_client/test/offline_test.dart`
  and `<AWT>/examples/blog/auth_client/test/offline_test.dart` point real
  clients at a host that does not exist and at a socket that never answers.
  Copy their set-up lines for such a test; README «Живые тесты и Flutter SDK»
  explains them.

## 10. Verify

1. After each `generate`: the generated package itself analyzes clean.
2. `flutter analyze` over the app and every touched package: no issues. A "not
   exhaustively matched" error after a regeneration is the mapping doing its
   job: handle the new variant, do not add `_`.
3. `flutter test` (not `dart test`) for every touched repository and the app.
   Analysis alone does not prove a generated package compiles.
4. `grep`: no import of a generated or old client package outside
   repositories, bootstrap and the `AuthStore` implementation; no `…Document`, `…Payload`, typed id or client exception in
   a repository's public API; no `dependency_overrides`; if the app has an
   observer, every client built with it; exactly one `AuthClient(`.
5. A real run needs what you usually cannot supply: the app's endpoint, project
   id and database id, the app registered as a platform of the Appwrite project
   (otherwise requests fail with `general_unknown_origin`; search the README),
   a user allowed to read the rows, a device or simulator. Without one, say
   that the wiring is verified by analysis and tests only, and list what to
   try by hand: start signed out, sign in, restart (the kept account shows
   first), airplane mode (offline UI, no crash report), one read and one
   write per migrated repository.

## 11. Differences to look for and report

Check each row against the old code; whatever applies goes into the final
report as a behaviour change, even when you kept the old behaviour.

| The hand-written code usually | The generated client | What to do |
|---|---|---|
| re-reads the row after create/update to get the related row | the answer to a write already carries it, shaped by `relations` (README «Что читать у связанной строки») | drop the second read |
| treats every 404 as "not found" | only a missing row is `NotFound`; a missing table, database, project or route is `Unexpected` (README «Уходит в `Unexpected`») | map as generated; report |
| fails the whole list when one row does not decode | returns the row in `PartialList.failures` and the rest in `items` | log or report the failures. No logger and the old code was all-or-nothing: fail the call when `failures` is not empty, and say that you kept it |
| has no time limit | 30 seconds by default, then `TimedOut` (section 5) | keep the default and report the limit |
| reads prefs tolerantly (an unknown theme becomes a default) | an `enum` preference is an `EnumValue`: a value outside `values` arrives as `UnknownValue(raw)` and goes back to the server unchanged. A value of another type (a non-bool where `bool` is declared) still makes the whole account fail to decode, as `…MalformedUser` on `restore` and sign-in | map `UnknownValue` to the old default in the repository: `prefs.theme.known.getOrElse(() => AuthTheme.light)`. Report the choice |
| has a hand-added `unknown` member in an enum, or `@MappableEnum(defaultValue: ...)` | the generated enum holds the server values only; a read gives `EnumValue<E>`: `KnownValue(constant)` or `UnknownValue(raw)` | delete the extra member and the default; handle `UnknownValue` where the repository maps to the domain, with the same meaning the old code gave it (the same domain value, or the same fallback via `.known.getOrElse`). The domain type must not gain a member that can be written back |
| sends on create only the keys the caller set | a column with a server default and an array column are plain payload fields with that default (`false`, `[]`) and are sent on every create: read the `…CreatePayload` constructor | report if the app relied on the server filling them |
| signs in right after sign-up, in one method | `signUp` only creates the account | the repository calls the sign-in method after it |
| leaves the password length to the server | checks it before the request: `…InvalidPassword` (`AuthClient.minimumPasswordLength`, `maximumPasswordLength`) | map the variant |
| reads prefs, merges a key, writes the map back | `updatePrefs((prefs) => prefs.copyWith(…))` does the same: it reads the prefs of the server, applies the change and writes only what changed. A key that is not in `auth.prefs` of the spec stays as it was | put the keys the application uses into the spec; drop the merge by hand |
| confirms recovery or verification with a raw `userId` and `secret` | takes a `RecoveryCallback` or `EmailVerificationCallback`: from `AuthCallback.parse(uri)`, which needs the `authAction` parameter the client adds when it sends the link, or made from the two values | the repository takes the link as a `Uri` when the app gets the address; where a site hands over the two values, `RecoveryCallback(userId: userId, secret: secret)` and keep the signature |
| caches the user in its own format | `AuthStore`, section 6 | new key, old key deleted; report the first launch |
