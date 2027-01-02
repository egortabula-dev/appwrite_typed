# Server

The server core: `appwrite_typed_server` on `dart_appwrite`, for Appwrite
functions and other Dart backends, and the clients the generator writes for a
package with `target: server`. Read this when code runs with an API key or a
function's execution key: connecting with `AppwriteServer`, table clients with
bulk operations and row permissions, managing users (`ProjectUsersClient`),
acting as the caller (`CallerAccountClient`), and the server versions of
buckets, messaging, teams, locale, avatars, presences, vectors and embeddings.

## Contents

- Three packages: which to depend on
- Connect: `AppwriteServer`
- Table clients with `target: server`
- Many rows in one request
- Row permissions: `permissions`
- Users of the project: `ProjectUsersClient`
- Import users with hashed passwords
- The account of the caller: `CallerAccountClient`
- Files and buckets on the server
- Messaging, teams, functions on the server
- Locale, Avatars, Presences
- VectorsDB and embeddings
- Tables outside the spec: `DatabaseSchemaClient`
- Not supported / limits
- See also

## Three packages: which to depend on

| Package | SDK | Dart | What |
|---|---|---|---|
| `appwrite_typed_core` | none | `^3.8` | filters, sorts, column operators, `PartialList`, `MappingFailure`, the `Option` mapper, enum values, shared failure interfaces, `ClientObserver`, `LineObserver`, `RetryPolicy`, `defaultCallTimeout`, `onlyRow`, `readOrCreate`, `RowPermissions`, `TeamId`, `MembershipId`, `TransactionId`, `RowOperation`, account models (`AuthAccount`, `AuthTarget`, `AccountSession`, ...), user failure families, execution models |
| `appwrite_typed` | `appwrite 29.0.0` | `^3.12` | Flutter: core re-exported, auth, Realtime, files, transactions, teams, presence, locale, avatars |
| `appwrite_typed_server` | `dart_appwrite 32.0.0` | `^3.8` | server: core re-exported, `AppwriteServer`, `ServerSetupFailure`, `TransactionsClient`, `defaultBulkBatchSize`, `isNoConnection`, `serverErrorCode`, `RowX`, `rowOrNone`, and services: users, caller account, buckets and files, file tokens, messaging, teams, function executions, presences, locale, avatars, VectorsDB, embeddings |

- A function or backend depends on `appwrite_typed_server` and `dart_appwrite`
  (exactly `32.0.0`), plus `fpdart` and `dart_mappable` for generated packages.
  Never `appwrite_typed` or `package:appwrite`: they are Flutter, Dart 3.12.
- Generated server packages import only
  `package:appwrite_typed_server/appwrite_typed_server.dart` from the core, and
  `package:dart_appwrite/dart_appwrite.dart` for services (`TablesDB`,
  `Storage`, `Users`, `Functions`, ...) and `Query`.
- Dart `^3.8`: Appwrite's older runtimes load these packages. Code in a
  function or server package must not use newer language features (for
  example private named parameters, which the Flutter clients use). Generated
  server constructors therefore take `observer`, `timeout`, `retry` as ordinary
  named parameters.
- `package:appwrite_typed_core/internal.dart` (`WireQuery`, `WireOperator`,
  `WireCondition`) is for the core packages only; its names may change any
  release.
- Nothing is on pub.dev yet. A new `pubspec.yaml` of a server package takes
  `appwrite_typed_server` from where awgen comes from, by `path:` or `git:`.
  The generator checks the pubspec has `appwrite_typed_server`,
  `dart_appwrite 32.0.0`, `dart_mappable` and `fpdart`.

A package with `target: server` may describe `tables`, `buckets`, `users`,
`messaging`, `teams`, `functions` and `vectors`. `auth` (the signed-in
user's own account, Flutter) is refused; `watch` and `streams` are refused
everywhere on the server (no Realtime in `dart_appwrite`).

## Connect: `AppwriteServer`

Appwrite runs a function with `APPWRITE_FUNCTION_API_ENDPOINT` and
`APPWRITE_FUNCTION_PROJECT_ID` in its environment and gives each execution a
key with the function's scopes in `x-appwrite-key`. When a signed-in user
called it, `x-appwrite-user-jwt` holds their token.

```dart
import 'package:appwrite_functions_context/appwrite_functions_context.dart';
import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';

Future<dynamic> main(dynamic context) =>
    AppwriteContext.handle(context, (ctx) async {
      final connected = AppwriteServer.fromHeaders(
        ctx.req.headers.all,
        endpoint: ctx.env.apiEndpoint,
        project: ctx.env.projectId,
      );
      switch (connected) {
        // MissingEndpoint, MissingProject: not running in a function;
        // MissingKey: the execution came without a key.
        case Left(value: final failure):
          return ctx.res.text('$failure', statusCode: 500);
        case Right(value: final server):
          final asFunction = TablesDB(server.client);          // function's scopes
          final asCaller = server.asUser.map(TablesDB.new);    // Option: caller's rights
          // ...
          return ctx.res.empty();
      }
    });
```

| Constructor | Returns | Use |
|---|---|---|
| `AppwriteServer.fromHeaders(headers, endpoint:, project:, selfSigned:)` | `Either<ServerSetupFailure, AppwriteServer>` | inside a function: reads `x-appwrite-key` and `x-appwrite-user-jwt` from a header map, names in any case |
| `AppwriteServer.forExecution(endpoint:, project:, apiKey:, userJwt: Option<String>, selfSigned:)` | `Either<ServerSetupFailure, AppwriteServer>` | inside a function when key and token are already in hand (the generated `<Name>Clients.forExecution` uses it) |
| `AppwriteServer.connect(endpoint:, project:, apiKey:, userJwt:, selfSigned:)` | `AppwriteServer` | a backend that is not an Appwrite function: values taken as they are |

- `client`: acts with the key, with the function's scopes, past row and file
  permissions.
- `asUser`: `Option<Client>` acting as the caller within their permissions;
  `None` when a key, a schedule or an event called the function, or for a guest.
- `ServerSetupFailure`: `MissingEndpoint`, `MissingProject`, `MissingKey`.
  An empty value counts as missing; so does an empty JWT.
- The execution key lives one execution: make the connection per execution,
  never keep it in a global.
- The package reads no environment itself and does not depend on
  `appwrite_functions_context`: pass endpoint, project and headers. In a
  function on the context package they are `ctx.env.apiEndpoint`,
  `ctx.env.projectId`, `ctx.req.headers.all` (or `apiKey`, `userJwt`).
- `selfSigned: true` accepts a self-signed certificate (self-hosted dev).
- A function generated with `uses` does all of this for you: see [functions.md](functions.md).

Verified live: the execution key reads and writes rows; `asUser` sees only rows
the user may read.

## Table clients with `target: server`

The same table clients as for Flutter (models, failures, filters, named
queries, aggregates, operators, transactions), on `dart_appwrite`.

```yaml
packages:
  products_client:              # Flutter app
    tables:
      products:
        operations: [get, list]
  products_server:              # function or backend
    target: server
    tables:
      products:
        operations: [get, list, create, update, upsert, delete]
        queries:
          getProductBySku: {by: sku}
```

```dart
final products = ProductsClient(
  tablesDB: TablesDB(server.client),          // whose rights: the TablesDB decides
  databaseId: 'production',
  observer: Some(LineObserver(ctx.log, writeFailure: ctx.error)), // optional
);
final product = await products.getProductBySku(sku: 'T-1').run();
// Either<GetProductsException, Option<ProductDocument>>
```

Differences from the Flutter client:

- Constructor: `tablesDB`, `databaseId`, `bulkBatchSize` (with bulk
  operations), `observer`, `timeout`, `retry` (when the client reads). The
  rights are those of the `TablesDB` passed in: `TablesDB(server.client)` is
  the key, `server.asUser.map(TablesDB.new)` the caller.
- No `watch` / `streams` methods.
- Transactions as on Flutter: `staged(transactionId)` and `operations` of the
  clients, with `TransactionsClient(tablesDB: TablesDB(server.client))` from
  `appwrite_typed_server` (`commit` / `run`). See [tables.md](tables.md).
- Server only, opt-in: bulk operations and `permissions` (below).

## Many rows in one request

`createRows`, `upsertRows`, `updateRows`, `deleteRows` in `operations` (server
packages only; never by default, the server requires an API key):

```yaml
products_server:
  target: server
  tables:
    products:
      operations: [get, list, createRows, upsertRows, updateRows, deleteRows]
```

```dart
final created = await products.createProducts(
  rows: [
    for (final item in batch)
      ProductDraft(
        payload: ProductCreatePayload(title: item.title, sku: item.sku, price: item.price),
        id: Some(ProductId(item.sku)),
      ),
  ],
).run(); // Either<CreateProductsException, PartialList<ProductDocument>>

final changed = await products.updateProducts(
  payload: const ProductUpdatePayload(isActive: Some(false)),
  where: [ProductFields.kind.equal(ProductKind.digital)],
).run(); // Either<UpdateProductsException, int>

final deleted = await products.deleteProducts(
  where: [ProductFields.stock.equal(0)],
).run(); // Either<DeleteProductsException, int>
```

- `ProductDraft`: `payload`, `id` (`Option`, unique id otherwise),
  `permissions` (`Option<List<String>>`). With a permission policy on the table,
  the draft takes the policy's parameters (for example `ownerId`) per row.
- At most `bulkBatchSize` rows per `createProducts` / `upsertProducts`
  (default `defaultBulkBatchSize` = 100, the server's
  `_APP_LIMIT_DATABASE_BATCH`). More: `...TooManyRows(count, limit)` at once,
  nothing sent; the client does not split. Split yourself, or pass
  `bulkBatchSize` if your server's limit differs. An empty list sends nothing.
- All or nothing: a taken id, a repeated id in one call or a unique value taken
  -> `...AlreadyExists` / `...UniqueViolation`, and no row of the call is
  written (verified live).
- create and upsert answer with the written rows. Appwrite 2.8 leaves out a
  row that upsert did not change (same values), also from `total`; 2.7 sent
  it too. Rows that do not read land in `failures`.
- `updateProducts(payload:, operators:, permissions:, where:)` and
  `deleteProducts(where:)` return the number of rows changed. **No `where`
  means the whole table.** The table's spec `where` is not added. An empty
  change is `UpdateProductsNothingToUpdate` without a request. `permissions`
  only when the table has no permission policy.
- Tables with relationship columns: bulk operations are refused by the server,
  so the generator refuses the spec.
- Not retried, even with `retry` (writes). Large updates and deletes may need a
  larger `timeout`; `...TimedOut` does not mean nothing changed.
- No `staged` / `operations` variants: each call is already one request.
- Realtime events, webhooks and function triggers fire only for the first 100
  rows of an update or delete (from Appwrite sources, not verified live).

## Row permissions: `permissions`

`permissions` in `operations` (server only) gives two methods: read a row's
permissions and replace them whole. For access granted after creation (a
courier after assignment, a member after invitation).

```dart
final kept = await products.setProductPermissions(
  productId: product.id,
  permissions: [
    ...RowPermissions.private(ownerId: product.ownerId),
    Permission.read(Role.user(courierId)),
  ],
).run(); // Either<SetProductPermissionsException, List<String>>

final current = await products.getProductPermissions(productId: product.id).run();
```

- `set...Permissions` replaces the list and returns what the server stored;
  columns stay, `$updatedAt` changes. An empty list removes all permissions.
- The server normalises: `write` becomes `update` and `delete`, duplicates
  drop, order is kept; what you read may differ from what you sent.
- The spec's permission policy is not added: pass every permission (as above).
- Build the list from what you know about the row, not read-add-write: there is
  no atomic "grant one"; two concurrent read-modify-writes lose a change. That
  is why there are no grant/revoke methods.
- Failures: missing row -> `...NotFound`; no key or scope -> `...Forbidden`; a
  malformed permission or `create` (rows have none) ->
  `Set...PermissionsRejected` with the server text; concurrent change ->
  `Set...PermissionsConflict`.
- `get...Permissions` is a read: retried, honours the table's `where` (row
  outside it -> `...NotFound`). `set...` is a write: not limited by `where`,
  not retried. Works on tables with relationships.

## Users of the project: `ProjectUsersClient`

`users` in a `target: server` package gives `ProjectUsersClient`: every user of
the project, managed with an API key (find, create, rename, block, delete,
verify, labels, prefs, sessions, tokens, MFA, identities, targets, passkeys).
The signed-in user's own account on Flutter is `auth` (auth.md).

```yaml
packages:
  accounts_server:
    target: server
    users:                       # may be empty: users: {}
      labels: [admin, premium]   # same as auth.labels
      prefs:                     # same as auth.prefs
        theme: { type: enum, values: [light, dark], default: light }
        locale: string
        onboarded: { type: bool, default: false }
```

No tables are needed. A user is `AuthUser` =
`AuthAccount<AuthUserId, AuthPrefs, AuthLabel>`, the same account model as the
Flutter auth client: `id`, `name`, `email`, `phone` (`Option<String>`),
`isEmailVerified`, `isPhoneVerified`, `hasMfa`, `isActive`, `canImpersonate`,
`labels` (`Set<AuthLabel>`), `unknownLabels` (`Set<String>`), `prefs`,
`targets`, `registeredAt`. Without `labels`, labels are `Never`; without
`prefs`, prefs are `Unit`.

```dart
final users = ProjectUsersClient(
  users: Users(server.client),
  // observer, timeout, retry: optional
);

final created = await users
    .createUser(
      email: const Some('ann@example.com'),
      password: Some(password),
      name: const Some('Ann'),
    )
    .run(); // Either<CreateProjectUserException, AuthUser>

// Labels and prefs change by a function of the current value. Labels and
// prefs the spec does not know stay on the server as they were.
await users.updateLabels(id, (labels) => {...labels, AuthLabel.premium}).run();
await users.updatePrefs(id, (prefs) => prefs.copyWith(onboarded: true)).run();

await users.blockUser(id).run();
final page = await users.getUsers(search: const Some('ann')).run();

// One exact email. The server keeps emails in lower case: lower the value.
final found = await users
    .getUsers(where: [ProjectUserFields.email.equal(email.toLowerCase())])
    .run();
```

Methods (ids are typed: `AuthUserId`, `SessionId`, `TargetId`, `IdentityId`,
`PasskeyId`):

| Group | Method(s) and parameters | Returns | Failure |
|---|---|---|---|
| Read | `getUser(userId)` | `AuthUser` | `GetProjectUserException` |
| List | `getUsers({where, orderBy, search, limit, after, total = true})`; `limit` 25 if `None`; `after` is the last user id of the page; `search` looks for a part of name, email, phone, id; `where`/`orderBy` take `ProjectUserFields` (`email`, `phone`, `name`, `id`, `isActive`, `isEmailVerified`, `isPhoneVerified`, `labels`, `registeredAt`, `passwordUpdatedAt`, `accessedAt`) | `PartialList<AuthUser>` | `ListProjectUsersException` |
| Create | `createUser({userId, email, phone, password, name})`, all `Option`; no `userId` -> server picks | `AuthUser` | `CreateProjectUserException` |
| Import | `importUser({required email, required HashedPassword password, userId, name})`: signs in with the old password, password policy not applied | `AuthUser` | `CreateProjectUserException` |
| Account fields | `updateName(userId, name)`, `updateEmail(userId, email)`, `updatePhone(userId, phone)`, `updatePassword(userId, password)` | `AuthUser` | `UpdateProjectUserException` |
| Status | `blockUser(userId)`, `unblockUser(userId)` (blocked users cannot sign in) | `AuthUser` | `UpdateProjectUserException` |
| Verification | `setEmailVerified(userId, {verified = true})`, `setPhoneVerified(userId, {verified = true})`; `false` clears | `AuthUser` | `UpdateProjectUserException` |
| Labels | `updateLabels(userId, Set<AuthLabel> Function(Set<AuthLabel>) change)`: read, apply, write; unknown labels kept | `AuthUser` | `UpdateProjectUserException` |
| Prefs | `updatePrefs(userId, AuthPrefs Function(AuthPrefs) change)`: writes only changed keys over the rest; no change -> no request | `AuthPrefs` | `UpdateProjectUserException` |
| Sessions | `getUserSessions(userId)` | `List<AuthUserSession>` | `GetProjectUserException` |
| | `createUserSession(userId)`: a working session with its `secret`, for a backend that holds the client's session (cookie) | `AuthUserSession` | `UpdateProjectUserException` |
| | `deleteUserSession(userId, sessionId)`, `deleteUserSessions(userId)`: sign out one device / everywhere | `Unit` | `UpdateProjectUserException` |
| Tokens | `createUserToken(userId, {length, expire})`: one-time sign-in; client passes `tokenId` (`AuthUserToken.tokenId`) and `secret` to `signInWithCustomToken`; `length` 6, `expire` 15 min by default | `AuthUserToken` | `UpdateProjectUserException` |
| JWT | `createUserJwt(userId, {sessionId, duration})`: JWT of that session or the latest; `duration` at most 1 h, 15 min by default | `AuthUserJwt` | `UpdateProjectUserException` |
| Impersonation | `setImpersonator(userId, {allowed = true})`; shows as `canImpersonate` | `AuthUser` | `UpdateProjectUserException` |
| MFA | `getUserMfaFactors(userId)` | `Set<MfaFactor>` | `GetProjectUserException` |
| | `setUserMfa(userId, {enabled = true})` | `AuthUser` | `UpdateProjectUserException` |
| | `deleteUserMfaAuthenticator(userId)`: remove the TOTP app | `Unit` | `UpdateProjectUserException` |
| | `getUserMfaRecoveryCodes(userId)` | `List<String>` | `GetProjectUserException` |
| | `createUserMfaRecoveryCodes(userId)` (first codes; existing -> `AlreadyExists`), `regenerateUserMfaRecoveryCodes(userId)` | `List<String>` | `UpdateProjectUserException` |
| | `getUserMfaChallengeCode(userId, challengeId)`: the code of an MFA challenge for an app that delivers it itself; no or expired challenge -> `NotFound` | `AuthUserMfaCode` | `GetProjectUserException` |
| By OAuth account | `getUserByIdentity({required provider, required providerUid})`: `provider` is `'google'`, `'apple'`...; nobody linked -> `NotFound` | `AuthUser` | `GetProjectUserException` |
| Identities | `getUserIdentities(userId)` | `List<AuthUserIdentity>` | `GetProjectUserException` |
| | `deleteUserIdentity(identityId)` (no user id) | `Unit` | `UpdateProjectUserException` |
| Memberships | `getUserMemberships(userId)`: every role lands in `unknownRoles`; `isOwner` for owners | `List<AuthUserMembership>` | `GetProjectUserException` |
| Targets | `getUserTargets(userId)`, `getUserTarget(userId, targetId)` | `List<AuthUserTarget>`, `AuthUserTarget` | `GetProjectUserException` |
| | `createUserTarget(userId, {required MessagingProviderType type, required String address, targetId, providerId, name})`; `MessagingProviderType` from `package:dart_appwrite/enums.dart`; the server does not check that `providerId` exists | `AuthUserTarget` | `UpdateProjectUserException` |
| | `updateUserTarget(userId, targetId, {address, providerId, name})`, `deleteUserTarget(userId, targetId)` | `AuthUserTarget`, `Unit` | `UpdateProjectUserException` |
| Passkeys | `getUserPasskeys(userId)`, `getUserPasskey(userId, passkeyId)` | `List<AuthPasskey>`, `AuthPasskey` | `GetProjectUserException` |
| | `renameUserPasskey(userId, passkeyId, name)`, `deleteUserPasskey(userId, passkeyId)` | `AuthPasskey`, `Unit` | `UpdateProjectUserException` |
| Delete | `deleteUser(userId)` | `Unit` | `DeleteProjectUserException` |

Failure families (all in the core, all sealed):

| Family | Variants |
|---|---|
| `GetProjectUserException` | `GetProjectUserNoConnection`, `TimedOut`, `NotFound`, `Forbidden`, `RateLimited`, `ServerError`, `Malformed`, `Unexpected` |
| `ListProjectUsersException` | `ListProjectUsersNoConnection`, `TimedOut`, `Rejected(message)`, `Forbidden`, `RateLimited`, `ServerError`, `Unexpected` |
| `CreateProjectUserException` | `CreateProjectUserNoConnection`, `TimedOut`, `AlreadyExists`, `PasswordRejected(reason)`, `Rejected(message)`, `Forbidden`, `RateLimited`, `ServerError`, `Malformed`, `Unexpected` |
| `UpdateProjectUserException` | `UpdateProjectUserNoConnection`, `TimedOut`, `NotFound`, `AlreadyExists`, `PasswordRejected(reason)`, `Rejected(message)`, `Forbidden`, `RateLimited`, `ServerError`, `Malformed`, `Unexpected` |
| `DeleteProjectUserException` | `DeleteProjectUserNoConnection`, `TimedOut`, `NotFound`, `Forbidden`, `RateLimited`, `ServerError`, `Unexpected` |

(Each variant name is the family prefix plus the suffix, e.g.
`UpdateProjectUserNotFound`.)

- `NotFound`: no user, or no such part of it: session, target, identity,
  passkey, authenticator, recovery codes, MFA challenge (the server answers the
  last with `401 user_invalid_token`; the client maps it to `NotFound`).
- `AlreadyExists`: id, email, phone or target id taken, or recovery codes
  already exist.
- `PasswordRejected(reason)`: `PasswordRejection.recentlyUsed` (password
  history) or `.personalData` (contains name, email or phone).
- `Rejected(message)`: the server refused a value: short password, invalid
  email or phone, label with non-alphanumeric characters, JWT longer than an
  hour. `message` is `Option<String>`, for logs.
- `Forbidden`: the key lacks `users.read` / `users.write`.
- Shared: `NoConnection`, `TimedOut`, `RateLimited`, `ServerError`,
  `Malformed`, `Unexpected`.

```dart
final result = await users.updatePassword(id, newPassword).run();
result.match(
  (failure) => switch (failure) {
    UpdateProjectUserNotFound() => respondNotFound(),
    UpdateProjectUserPasswordRejected(reason: PasswordRejection.recentlyUsed) =>
      respond('Choose a password you have not used'),
    UpdateProjectUserRejected(:final message) => respond(message.getOrElse(() => 'Invalid')),
    _ => respondError(),
  },
  (user) => respondOk(),
);
```

Pitfalls:

- `updateLabels` and `updatePrefs` read then write: a change someone makes in
  between is lost (for prefs, only to the same key).
- `AuthUserSession` is `AuthSession` with the browser enum of `dart_appwrite`.
  `secret` exists only on a session just created on the server; in a list
  the server returns a different 64-character value, not the secret.
  `AuthUserJwt` and `AuthUserToken` keep secrets out of `toString`.
- Names carry `Project` because a table called `users` generates its own
  `UsersClient` and `GetUserException`; they do not clash.
- Calls are observed with `CallTargetKind.users`; reads retry with `retry`.
- Key scopes: `users.read` and `users.write`; the targets of a user need no
  other (`targets.*` are the scopes of Messaging).
- `users: {readOnly: true}` generates only the reading methods.
- `AuthUser.passwordUpdatedAt` is `None` for an account that never had a
  password (an invited user who has not signed in); `accessedAt` is the last
  activity the server recorded.
- A function gets this client through `uses.users` (functions.md).

Verified live on 2.8.0 for every method group above, including unknown labels
and prefs kept, sessions, tokens, JWT limits, MFA, targets, memberships, all
password hash classes, and `deleteUser`.

## Import users with hashed passwords

`importUser` takes a `HashedPassword` from `appwrite_typed_server`; each
algorithm is its own class:

| Class | Algorithm | Parameters |
|---|---|---|
| `Argon2Hash(hash)` | Argon2, `$argon2i$...` | inside the string |
| `BcryptHash(hash)` | bcrypt, `$2a$`, `$2b$`, `$2y$` | inside the string |
| `Md5Hash(hash)` | MD5 hex, no salt | none |
| `PhpassHash(hash)` | PHPass, `$P$`, `$H$` (WordPress, phpBB) | inside the string |
| `ScryptHash(hash, salt:, cpuCost:, memoryCost:, parallelism:, length:)` | scrypt hex | as named |
| `ScryptModifiedHash(hash, salt:, saltSeparator:, signerKey:)` | Firebase Authentication's modified scrypt | Base64 values |
| `ShaHash(hash, version:)` | SHA hex, no salt | `version: Option<PasswordHash>` from `package:dart_appwrite/enums.dart`; `None` is SHA-256 |

```dart
await users
    .importUser(email: 'ann@example.com', password: const BcryptHash(r'$2a$10$...'))
    .run();
```

The hash never appears in `toString`. Email is required.

## The account of the caller: `CallerAccountClient`

`ProjectUsersClient` acts with the key on any user. When a signed-in user
called the function, `CallerAccountClient` acts **as that user**, with their
rights, through their JWT (`x-appwrite-user-jwt`). A package with `users` gets
it too, with the same `AuthUser`, `AuthPrefs`, `AuthLabel`.

```dart
final server = AppwriteServer.fromHeaders(
  headers,
  endpoint: endpoint,
  project: project,
).getOrElse((failure) => throw failure);

final Option<CallerAccountClient> caller = server.asUser.map(
  (client) => CallerAccountClient(account: Account(client)),
);
// In a function with uses.users: clients(request).caller.
```

Constructor: `CallerAccountClient({required Account account, observer,
timeout, retry})`. `Account` is `dart_appwrite`'s.

| Method | Returns | Failure |
|---|---|---|
| `get()` | `AuthUser` | `GetCallerException` |
| `sessions()` | `List<AuthSession<AuthUserId>>`: every device signed in; one that does not read fails the list | `GetCallerException` |
| `session({Option<SessionId> id})` | one session; `None` = the one behind the JWT | `GetCallerException` |
| `identities()` | `List<AuthIdentity<AuthUserId>>`: OAuth accounts | `GetCallerException` |
| `mfaFactors()` | `Set<MfaFactor>` the caller can pass | `GetCallerException` |
| `updateName(name)` | `AuthUser` | `UpdateCallerException` |
| `updatePrefs(prefs)` | `AuthUser`; replaces prefs **whole** (no change function, unlike `ProjectUsersClient`) | `UpdateCallerException` |
| `updateEmail({required email, required password})` | `AuthUser`; current password; new email unverified | `UpdateCallerException` |
| `updatePhone({required phone, required password})` | `AuthUser`; current password; new phone unverified | `UpdateCallerException` |
| `updatePassword({required password, required Option<String> oldPassword})` | `AuthUser`; `None()` for an account without a password (OAuth) | `UpdateCallerException` |
| `enableMfa()`, `disableMfa()` | `AuthUser`; whether sign-in asks for a second factor | `UpdateCallerException` |
| `deactivate()` | `Unit`; the user blocks their own account, sessions stop; only a key unblocks | `UpdateCallerException` |
| `endSession({Option<SessionId> id})` | `Unit`; one device, `None` = the JWT's session | `UpdateCallerException` |
| `endOtherSessions()` | `Unit`; everywhere except the JWT's session | `UpdateCallerException` |
| `endAllSessions()` | `Unit`; everywhere, the current too | `UpdateCallerException` |
| `removeIdentity(IdentityId id)` | `Unit`; unlink an OAuth provider | `UpdateCallerException` |

Failure families:

| Family | Variants |
|---|---|
| `GetCallerException` | `GetCallerNoConnection`, `TimedOut`, `NotSignedIn`, `Blocked`, `MfaRequired`, `NotFound`, `Forbidden`, `RateLimited`, `ServerError`, `Malformed`, `Unexpected` |
| `UpdateCallerException` | `UpdateCallerNoConnection`, `TimedOut`, `NotSignedIn`, `Blocked`, `MfaRequired`, `NotFound`, `WrongPassword`, `AlreadyExists`, `PasswordRejected(reason)`, `Forbidden`, `RateLimited`, `Rejected(message)`, `ServerError`, `Malformed`, `Unexpected` |

- `NotSignedIn`: no JWT, an invalid or expired one, or its session ended
  (`user_unauthorized`, `user_jwt_invalid`, `general_unauthorized_scope`,
  `user_session_not_found_current`). Answer 401.
- `Blocked`: the account is blocked (`user_blocked`).
- `MfaRequired`: the session has not passed the second factor yet.
- `NotFound`: no such session or identity.
- `WrongPassword`: the current password is wrong.
- `AlreadyExists`: email or phone belongs to another account (the server may
  answer `user_target_already_exists`).
- `PasswordRejected(reason)`: the project's password policy.
- `Rejected(message)`: the server refused a value (e.g. a 5-character password).
- `Malformed`: the prefs did not read into the spec's model.
- Reads retry with `retry`; writes never do. Observed with
  `CallTargetKind.account`.

Not on `CallerAccountClient`, and where to go instead:

- Sign-in and sign-out by password, code, link, OAuth: on the server a key
  creates sessions, `ProjectUsersClient.createUserSession`.
- A JWT from a JWT: the server answers 403; use `ProjectUsersClient.createUserJwt`.
- Push targets: the device registers them itself (Flutter).
- Passkeys, authenticator app, recovery codes: configured by the user in the
  app; the key side is `ProjectUsersClient`.
- Email/phone verification and password recovery: the mail or code goes to the
  user from the app.
- Memberships: `ProjectUsersClient.getUserMemberships` with the id from `get()`.
- OAuth2 consents and devices, LDAP sign-in: not on a self-hosted server.

Verified live on 2.8.0: reads and writes as the JWT's user, wrong password,
taken email, short password, foreign ids, `endOtherSessions` / `endSession`
leading to `GetCallerNotSignedIn`, `deactivate` leading to `GetCallerBlocked`.

## Files and buckets on the server

`buckets` in a `target: server` package: the same bucket client as on Flutter
(`PostImagesClient` with upload, get, list, update, delete, download, view,
preview, URLs, pre-request checks, `folder`, failures), on `Storage` of
`dart_appwrite` with the key, so file permissions do not limit it. No `watch`.

```dart
final images = PostImagesClient(
  storage: Storage(server.client),
  tokens: Tokens(server.client), // only when operations include `tokens`
);
```

- `tokens` operation (server only): `createPostImageToken`,
  `getPostImageTokens`, `getPostImageToken`, `updatePostImageToken`,
  `deletePostImageToken`; a link for someone without read rights
  (`images.viewUrl(postImageId: id, token: Some(secret))`). Deleting a file
  does not delete its tokens. Scopes `tokens.read`, `tokens.write`.
- `BucketFiles<I>` / `FileTokens<I>`: a bucket by id, not in the spec (one
  bucket per customer, for example).
- `ProjectBuckets(storage: ...)`: buckets themselves (`get`, `list`, `create`,
  `update`, `delete`); `update` reads first and resends all settings because
  the server resets omitted ones.

Details, failures and scopes: [storage.md](storage.md).

## Messaging, teams, functions on the server

- `messaging` in a server package -> `ProjectMessagingClient(messaging:
  Messaging(server.client))`: `sendEmail`, `sendSms`, `sendPush` (to topics,
  users and targets; `delivery: MessageDelivery.now() / .at(time) / .draft()`),
  `update...`, `getMessage(s)`, `getMessageTargets`, `deleteMessage`, topics
  and subscribers. Without the generator: `ProjectMessages`, `ProjectTopics`.
  See [messaging.md](messaging.md).
- `teams` in a server package -> `ProjectTeamsClient(teams:
  Teams(server.client))`: `createTeam`, `getTeam(s)`, `renameTeam`,
  `deleteTeam`, `getTeamPrefs`, `updateTeamPrefs`, `addMember` (confirmed at
  once, no invitation), `getMember(s)`, `updateMemberRoles`, `removeMember`,
  `confirmMembership`. A key acts as nobody: a team it creates has no owner.
  Without the generator: `ProjectTeams<I, R, P>`. See [teams.md](teams.md).
- `functions` in a server package -> the same function client as Flutter plus
  `deleteExecution`, no watch; a key runs functions with empty `execute`. See
  [functions.md](functions.md).

## Locale, Avatars, Presences

Not described in the spec; ready classes in `appwrite_typed_server`. Models,
checks and failure families of Locale and Avatars are shared with Flutter.

```dart
final client = AppwriteServer.connect(endpoint: e, project: p, apiKey: key).client;

final locale = LocaleClient(locale: Locale(client..setLocale('ru')));
final countries = await locale.getCountries().run();

final avatars = AvatarsClient(avatars: Avatars(client));
final photo = await avatars.getUserPhoto(userId: userId).run();

final presences = ProjectPresences(presences: Presences(client));
await presences
    .set(
      userId: userId,
      status: 'on a call',
      lifetime: const Some(Duration(minutes: 5)),
      permissions: const Some(['read("users")']),
    )
    .run();
```

- `LocaleClient`: same methods and per-language list cache as Flutter
  (`getCountries`, `getEuCountries`, `getPhoneCodes`, `getContinents`,
  `getCurrencies`, `getLanguages`, `getLocaleCodes`, `detect`). `detect()`
  describes the machine running the function, not the user.
- `AvatarsClient`: same images and URLs as Flutter, plus any user's photo:
  `getUserPhoto` and `userPhotoUrl`; missing user -> `GetUserPhotoNotFound`.
- `ProjectPresences`: one record per user; `set` rewrites it (keeps the id),
  `update` changes what is passed, `get`, `getOf(userId)` (`Option`), `list`,
  `delete`. Without `permissions` only the user sees it. Lifetime 15 min by
  default, at most 30 days; status, metadata and lifetime are checked before the
  request. Failures: `NotFound`, `Rejected`, `Malformed`, plus shared. See
  [realtime.md](realtime.md) for presence on Flutter.
- Scopes: `locale.read`, `avatars.read`, `presences.read`, `presences.write`.

## VectorsDB and embeddings

- `vectors` in a server package gives the same collection client as Flutter
  (`ProductHintsClient(vectorsDB: VectorsDB(server.client))`); with a key it
  writes to any collection. `VectorTransactionsClient` and `VectorCollection`
  (a collection by id) are in `appwrite_typed_server` too. Scopes
  `vectorsdb.documents.read`, `vectorsdb.documents.write`.
- `TextEmbeddingsClient(embeddings: Embeddings(server.client))`: `embed(text)`
  -> `List<double>` (or `EmbedTextFailed`); `embedAll(texts, model:)` ->
  `List<TextEmbedding>` (`Embedded(:vector)` / `NotEmbedded(:message)` per text,
  same order). Models `TextEmbeddingModel.nomicEmbedText` (default, 768) and
  `.allMiniLm` (384); `.dimension` sizes the collection. Needs the
  `appwrite-embedding` container running and scope `embeddings.write`.

Details: [vectors.md](vectors.md).

## Tables outside the spec: `DatabaseSchemaClient`

Hand-written, untyped: for work over tables the spec does not list, such as
deleting a tenant's rows in every table that has a `tenantId` column. For
spec tables use their generated clients (`deleteOrders(where:)`).

```dart
final schema = DatabaseSchemaClient(
  tablesDB: TablesDB(server.client),
  databaseId: 'production',
);
final tables = await schema.listTables().run(); // pages by 100 itself
for (final table in tables.getOrElse((_) => const [])) {
  if (table.column('tenantId').isNone()) continue;
  await schema
      .deleteRowsWhere(
        tableId: table.id,
        queries: [Query.equal('tenantId', tenantId)],
      )
      .run(); // Right(number of rows deleted)
}
// Rows as maps, e.g. to delete the file a row names before the row.
final rows = await schema
    .listRowsWhere(
      tableId: 'promo_materials',
      queries: [
        Query.equal('tenantId', tenantId),
        Query.select([r'$id', 'fileId']),
        Query.limit(100),
      ],
    )
    .run(); // Right(List<Map<String, dynamic>>)
```

In a function, `uses.schema: {}` gives it as `clients(request).schema` with
the key scopes it needs.

- `SchemaTable`: `id`, `name`, `enabled`, `rowSecurity`, `columns`,
  `indexes`, `column(key)` -> `Option<SchemaColumn>`.
- `SchemaColumn`: `key`, `type` (server name: `varchar`, `integer`,
  `relationship`...), `format` (`Option`, `None` when empty), `required`,
  `array`, `status` (`available` once usable), `relationship`
  (`Option<SchemaRelationship>`: `relatedTable`, `relationType`, `twoWay`,
  `twoWayKey`, `onDelete`, `side` `parent`/`child`; `None` unless the type is
  `relationship`). `SchemaIndex`: `key`, `type`, `columns`.
- `listRowsWhere` is one `listRows` request: the rows as maps with `$id`
  and the columns `Query.select` picks. Without `Query.limit` the server
  sends 25 rows; page with `Query.cursorAfter(id)`.
- `deleteRowsWhere` is one `deleteRows` request on one table; no queries
  deletes every row. A table with relationship columns (either side)
  refuses a bulk delete (400, checked on 2.7.3 and 2.8.0): the client then
  checks the table for relationships and deletes its rows one by one, ids
  read 100 at a time, so each relationship's `onDelete` runs. A row already
  gone (e.g. by cascade) is not counted. With `Query.limit(n)` one page of
  `n` is deleted, as the server would. Without relationships the refusal
  stays `DeleteRowsWhereRejected`. The timeout applies per request; a
  timeout does not mean nothing was deleted.
- Scopes: `tables.read` (list), `rows.read` (read rows), `rows.write`
  (delete; one by one also needs `tables.read` and `rows.read`). In a
  function `uses.schema` adds all three.
- Errors: `ListSchemaTablesException` (`NotFound` = no database, `Malformed`,
  `NoConnection`, `TimedOut`, `Forbidden`, `RateLimited`, `ServerError`,
  `Unexpected`); `ListRowsWhereException` and `DeleteRowsWhereException`
  (`NotFound` = no table or database, `Rejected` (400, server message), and
  the same rest).

## Not supported / limits

- `auth`, `watch`, `streams` in a `target: server` package: refused. On the
  server there is no Realtime; the signed-in account is `CallerAccountClient`.
- Bulk operations (`create/upsert/update/deleteRows`) and `permissions`:
  server packages only; never on Flutter.
- Bulk operations of generated clients on tables with relationship columns:
  refused (server limit). Use single-row operations or a transaction;
  `DatabaseSchemaClient.deleteRowsWhere` falls back to one by one itself.
- More than `bulkBatchSize` rows per create/upsert call: split the list.
- Atomic "grant one permission": not possible; replace the whole list.
- User activity logs (`listLogs`): not in `dart_appwrite` 32.0.0.
- `CallerAccountClient`: no sign-in, JWT creation, push targets, passkeys,
  recovery codes, verification or recovery flows (see the list above).
- Table and bucket clients acting as the caller are not generated inside a
  function; build them over `server.asUser` by hand.
- Messaging providers (SMTP, FCM, APNs, Twilio) are project settings, not
  configured by the clients: `settings` of the spec, `awgen apply`.
- VectorsDB databases, collections and indexes are not created by the clients:
  `schema.vectors` of the spec and `awgen apply`, or the console.
- Do not keep `AppwriteServer` or clients built on an execution key between
  executions; do not import `package:appwrite` in server code.

## See also

- [functions.md](functions.md): function packages, `uses`, `<Name>Clients`, deploy.
- [tables.md](tables.md): table operations, filters, queries, transactions (shared with server).
- [auth.md](auth.md): the account models and the Flutter auth client.
- [storage.md](storage.md), [messaging.md](messaging.md), [teams.md](teams.md), [vectors.md](vectors.md), [realtime.md](realtime.md): the services
  in depth.
- [errors.md](errors.md): shared failure interfaces.
- [testing.md](testing.md): fakes of SDK services for server code.
- [spec.md](spec.md): `target: server`, `users`, `messaging`, `teams` sections.
- README sections «Серверное ядро», «Клиенты таблиц на сервере: `target: server`»,
  «Пользователи проекта на сервере: `users`», «Аккаунт того, кто вызвал функцию:
  `CallerAccountClient`», «Файлы и бакеты на сервере», «Messaging на сервере»,
  «Команды на сервере», «Locale, Avatars и Presences на сервере», «VectorsDB и
  Embeddings на сервере», and the live checks in «Проверка на сервере».
