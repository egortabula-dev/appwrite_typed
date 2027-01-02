# Limits

A quick lookup for "can I do X with appwrite_typed?": versions and
compatibility, which Appwrite APIs are covered and where, which Query
methods are supported, what is not built yet, and what was never confirmed on
a live server. Read it before promising a feature, before reaching for the
raw SDK, or when a spec key you expected is rejected. Each answer points to
the reference file with the details.

## Contents

- [Versions and compatibility](#versions-and-compatibility)
- [Escape hatch: the raw SDK](#escape-hatch-the-raw-sdk)
- [Tables (TablesDB)](#tables-tablesdb)
- [Query methods](#query-methods)
- [Column types](#column-types)
- [Transactions](#transactions)
- [Realtime](#realtime)
- [Account and auth](#account-and-auth)
- [Teams, messaging, presence](#teams-messaging-presence)
- [Storage](#storage)
- [Functions](#functions)
- [VectorsDB and embeddings](#vectorsdb-and-embeddings)
- [Avatars and Locale](#avatars-and-locale)
- [Server-only APIs (dart_appwrite)](#server-only-apis-dart_appwrite)
- [Generator and tooling](#generator-and-tooling)
- [Testing](#testing)
- [Deliberately not covered](#deliberately-not-covered)
- [Not on self-hosted Appwrite 2.8 (Appwrite Cloud only)](#not-on-self-hosted-appwrite-28-appwrite-cloud-only)
- [Not confirmed on a live server](#not-confirmed-on-a-live-server)
- [See also](#see-also)

## Versions and compatibility

| Packages | Appwrite server | `appwrite` (Flutter SDK) | `dart_appwrite` (server SDK) |
|---|---|---|---|
| `3.x` | `2.8.x` | `29.0.0` | `32.0.0` |
| `2.7.x` | `2.7.x` | `28.4.0` | `31.3.0` |

- **Version rule:** semver. `appwrite_typed_core`, `appwrite_typed`,
  `appwrite_typed_server` and `appwrite_typed_gen` share one version; a
  breaking change bumps the major. Up to `2.7.x` the number repeated the
  Appwrite line; from Appwrite 2.8 it does not, the table above says which
  versions fit which server. The generator writes the core as
  `^<generator version>` (`^3.0.0`). After updating the generator,
  regenerate the packages with `generate`.
- **SDKs are pinned exactly** by the cores; do not add a different `appwrite`
  or `dart_appwrite` version to the app, pub will refuse to resolve.
- **Match your own server**, not the latest SDK: self-hosted can lag behind
  Appwrite Cloud. The generator asks `/health/version` on `pull`, `check`,
  `sync` and refuses another line; it also rejects a spec or snapshot of
  another line (`appwrite: "2.8"` in the spec). The core constant is
  `appwriteServerVersion`.
- **Dart SDK floors:** `appwrite_typed` (Flutter) and the generator need Dart
  `^3.12`; `appwrite_typed_core`, `appwrite_typed_server` and the function
  packages (`appwrite_functions_context`, `appwrite_functions_router`) need
  `^3.8`, so functions run on Appwrite's `dart-3.8` runtime or newer.
- **Not on pub.dev yet:** every package has `publish_to: none`. Generated
  packages take the cores through `path:` or git dependencies in their
  `pubspec.yaml` (written once, then kept by hand).
- **Moving from 2.7.x to 3.0.0**: the skill
  [upgrade-appwrite-typed](../../upgrade-appwrite-typed/SKILL.md).

## Escape hatch: the raw SDK

Generated clients take SDK services in their constructors (`TablesDB`,
`Storage`, `Account`, `Realtime`, `Functions`, ...). For anything marked "no"
below, call the same SDK service directly and wrap it in your repository:
`TaskEither.tryCatch(() => tablesDB.someCall(...), classify)`, classifying
with `isNoConnection(error)` and `AppwriteException.serverErrorCode` (see
errors.md). Do not edit generated files: the next `generate` overwrites them.

## Tables (TablesDB)

| Can I ... | Answer |
|---|---|
| Read, create, update, upsert, delete a row | Yes: `getPost`, `createPost`, `updatePost`, `upsertPost`, `deletePost` (tables.md) |
| Choose which CRUD methods exist | Yes: `operations` in the spec (spec.md) |
| Increment / decrement a number | Yes: `incrementPost`, `decrementPost`, or `operators` in `updatePost` (tables.md) |
| List with filters, sort, cursor, offset | Yes: `getPosts(where:, orderBy:, limit:, cursorAfter:, offset:)` (tables.md) |
| Read every page | Yes: `getAll…` stream, `allRows: true` queries (tables.md) |
| Named queries with parameters | Yes: `queries` in the spec (tables.md) |
| A fixed condition for every read of a client | Yes: `where` of the table (spec.md) |
| One row by a unique column; read-or-create | Yes: `by`, `orCreate` (tables.md). Needs a unique index on the columns |
| Pick columns per call (`select` argument) | **No**: the result type would depend on an argument. Declare `columns`, slices (`model` of a named query) or `relations` in the spec |
| Load related rows | Yes, up to **two levels**; to-many with `where`/`orderBy`/`limit` only inside a named query (tables.md) |
| Third level of relations, a relation back to the row being read | **No**: rejected by the generator. Read in a second call |
| Full-text `search` on a column of a related row | **No**: the server refuses it (400). Search in the related table's client |
| Aggregates (count, sum, avg, min, max, stddev, variance and their Pop/Samp forms, bitwise, groupBy, having) | Yes: `aggregates` in the spec (tables.md) |
| Joins (`join`, `leftJoin`; Appwrite 2.8) | Yes: `joins` in named queries and aggregates (tables.md) |
| Row permissions | Flutter: through `permissions:` of create/update/upsert. Server: also the `permissions` operation (get/replace) |
| Bulk `createRows`, `upsertRows`, `updateRows`, `deleteRows` | Server packages only (`target: server`), and **not** on tables with relationship columns (server refuses). Flutter: loop or a transaction |
| JSON in a text column, `Uri`, `Duration` columns | Yes: `json`, `structs`, `convert` (spec.md) |
| Geometry columns and spatial filters | Yes: `GeoPoint`, `GeoLine`, `GeoPolygon` (tables.md); not in `orderBy`, `by`, table `where`, aggregates, `groupBy`, or as spec literals: pass as parameters |
| Create databases, tables, columns, indexes from the app | **No**: `awgen apply` from the `schema` of the spec ([cli.md](cli.md#apply-and-the-schema-in-the-spec)), the console or the Appwrite CLI |
| Old Databases/documents API | **No** (planned, FRL-662). Use TablesDB |
| DocumentsDB | **No** (planned after 3.0.0, FRL-659). Raw SDK |
| Add hand-written methods next to generated code | **No**: write extensions or a repository in your own package |

## Query methods

Supported (filters built by `appwrite_typed_core`, same strings on client and
server):

| Group | Methods |
|---|---|
| Comparison | `equal` (with a list: `isIn`), `notEqual` (`isNotIn`), `lessThan`, `lessThanEqual`, `greaterThan`, `greaterThanEqual`, `between`, `notBetween` on numbers, dates, text |
| Null | `isNull`, `isNotNull`, arrays included |
| Text | `startsWith`, `notStartsWith`, `endsWith`, `notEndsWith`, `contains`, `notContains`, `regex`, `search`, `notSearch` (search needs a `fulltext` index) |
| Arrays | `containsAny`, `containsAll`, `notContains` |
| Geometry | `distanceEqual`, `distanceNotEqual`, `distanceGreaterThan`, `distanceLessThan` (meters), `intersects`, `crosses`, `overlaps`, `touches`, `covers`, `spatialEquals` and their `not…` |
| Logic | `or`, `and` |
| Sort | `orderAsc`, `orderDesc`, `orderRandom` |
| Pages | `limit`, `offset`, `cursorAfter`, `cursorBefore` |
| Relations | `relation.where(...)`; `relation.rows(...)` with `where`/`orderBy`/`limit` in named queries |
| Aggregates | `count`, `countDistinct`, `sum`, `avg`, `min`, `max`, `stddev`, `stddevPop`, `stddevSamp`, `variance`, `varPop`, `varSamp`, `bitAnd`, `bitOr`, `bitXor`, `groupBy`, `having` via spec `aggregates` |
| Joins | `join`, `leftJoin`, `on` via spec `joins` |
| Vectors | `vectorCosine`, `vectorDot`, `vectorEuclidean` via `nearest` and `VectorMeasure` |

`createdBefore/After/Between`, `updatedBefore/After/Between`: no own methods;
write `PostFields.createdAt.lessThan(...)`.

Not supported:

| Methods | Why / instead |
|---|---|
| `select` as a call argument | Declare columns in the spec |
| `distinct` | Not needed so far. Raw SDK `createQuery` if you must |
| `rightJoin`, `fullOuterJoin`, `crossJoin` | Rows without a row of the table itself do not fit its model. Use `join`/`leftJoin` from the other table |
| `exists`, `notExists`, `elemMatch` | For schemaless tables and arrays of objects; not applicable |
| Filtering or sorting by JSON column content | Only `isNull`/`isNotNull` on JSON columns |
| Filter through two relations | Rejected; restructure the query |

## Column types

| Appwrite type | Dart | Notes |
|---|---|---|
| `varchar`, `string`, `text`, `mediumtext`, `longtext`, `email`, `url`, `ip` | `String` | |
| `string` enum | generated enum, or the app's own under `enums` (spec.md); read as `EnumValue<E>` | see [errors.md](errors.md), unknown values |
| `integer`, `bigint` | `int` | |
| `double` | `double` | |
| `boolean` | `bool` | |
| `datetime` | `DateTime` | |
| any `array: true` | `List<T>`; enums as `List<EnumValue<T>>` | |
| to-one relationship | `Option<Model>`, written as `Option<Id>` | |
| to-many relationship | `List<Model>`, written as `List<Id>` | |
| `point`, `linestring`, `polygon` | `GeoPoint`, `GeoLine`, `GeoPolygon` | the server has no geometry arrays |

JSON columns (`json`/`structs`): **not supported** are array columns of JSON,
maps with free keys, discriminated variants, `datetime` and `uri` inside JSON,
filtering by JSON content, and defaults on `json` or `as: uri` columns
(`duration` defaults work).

## Transactions

| Can I ... | Answer |
|---|---|
| Stage writes and commit atomically | Yes: `staged(id)`, `operations`, `TransactionsClient.run` / `commit` (tables.md) |
| List / delete transactions | Yes: `TransactionsClient.list`, `delete` |
| Read rows inside a transaction | **No**: a row created inside comes back without dates and does not decode. Read after commit |
| Bulk operations inside a transaction | **No**: use `staged` per row (within the transaction's operation limit) |
| Get the written row from a staged call | **No**: staged calls return the id or `unit`; read after commit |
| VectorsDB transactions | Yes: `VectorTransactionsClient` (vectors.md) |

## Realtime

| Can I ... | Answer |
|---|---|
| Watch rows of a table / one row | Yes: `watch` operation → `watchPosts`, `watchPost` (realtime.md) |
| Named filtered streams | Yes: `streams` in the spec; only operators Realtime understands, no relation/array columns, no filter through relations |
| Know about a dropped connection and missed events | Yes: `WatchNoConnection`, then `RowEventsMissed` / `FileEventsMissed` |
| Watch files of a bucket | Yes: bucket `watch` (storage.md) |
| Watch the account | Yes: `watch` in auth `features` (auth.md) |
| Watch teams, members, function executions | Yes: `watchTeams`, `watchTeam`, `watchMembers`, `watchExecutions`, `watchExecution` |
| Presence live list | Yes: `PresenceClient.watch` |
| Realtime on the server (`dart_appwrite`) | **No**: `watch`/`streams` in a `target: server` package are rejected |

## Account and auth

Flutter `AuthClient` covers 60 of the 62 Account methods of self-hosted 2.8
(auth.md).

| Can I ... | Answer |
|---|---|
| Email + password, email code, magic link, anonymous, phone code | Yes |
| OAuth in the browser; OAuth token for your own backend | Yes: `signInWithOAuth`, `createOAuthToken` |
| Native Google / Apple ID-token sign-in, Yandex, custom token, passkey | Yes |
| Auth state stream, persisted session | Yes: `state`, `restore`, `AuthStore` |
| Sessions, update account, verification, recovery, MFA, identities, JWT, push targets, memberships, passkeys | Yes |
| `getPrefs` | Not a separate method: prefs come with the account |
| `getPasskey` by id | **No**: list passkeys |
| Several accounts on one device, switching between them | Yes (Appwrite 2.8+): `accountSwitching` in `features` (auth.md) |
| LDAP sign-in, OAuth2 consents and OAuth2 devices | **No**: not on self-hosted 2.8 |
| Act as the caller inside a function | Yes: `CallerAccountClient` / `caller` (functions.md, server.md); sign-in, push targets, passkeys, authenticator, recovery codes, verification stay on the device |

## Teams, messaging, presence

| Can I ... | Answer |
|---|---|
| Teams: create, prefs, members, roles, invitations, accept | Yes, all client methods (teams.md) |
| Team app installations | **No**: Appwrite Cloud only |
| Subscribe / unsubscribe a target to a topic | Yes, both client methods (messaging.md) |
| Send email, SMS, push; manage topics and subscribers | Server only: `ProjectMessagingClient`, `ProjectMessages`, `ProjectTopics` (messaging.md) |
| Manage messaging providers | From app code **no**; `awgen apply` from the `settings` of the spec ([cli.md](cli.md#settings-of-the-project)) |
| Receive Appwrite's own pushes over MQTT, no FCM/APNs (server 2.8) | Yes: `PushClient` (messaging.md); background setup stays with the SDK's `Push` |
| Presence: list, set, update, clear, online, live list | Yes: `PresenceClient`; server `ProjectPresences` |
| Presence by record id on the client, list `ttl`, `purge` | **No**: one record per user, read with `getOf(userId:)` |

## Storage

| Can I ... | Answer |
|---|---|
| Upload, list, read, download, view, preview, update, delete files | Yes: all 8 client methods via the bucket client (storage.md) |
| Virtual folders | Yes: `folder` parameter of `upload`, filters `PostImageFields.folder.equal` and `.within`, typed names with `folders` in the spec (storage.md) |
| List the folders of a bucket, move a file to another folder | **No**: the server has no such calls |
| Typed file ids in table columns | Yes: `files` in the spec |
| Direct file URLs | Yes (storage.md) |
| Create or configure buckets | Server only: `ProjectBuckets`. Not from Flutter |
| File tokens | Server only: bucket `tokens` operation or `FileTokens` |
| Time limit for large transfers | `transferTimeout`, unlimited by default (errors.md) |

## Videos (Appwrite 2.8)

| Can I ... | Answer |
|---|---|
| Make a video from a bucket file; read, list, rename, delete it | Yes: `VideosClient` (videos.md) |
| Read and delete renditions; add, read, update, delete captions | Yes: all 20 client methods |
| Player URLs and bytes of manifests, captions, timeline, thumbnails | Yes: `url` and `read` with `VideoLink` |
| Create renditions | Server only, with a key: `VideosClient.createRendition` of `appwrite_typed_server`; `uses.videos` in a function |
| Create video profiles | From app code **no**; `awgen apply` from the `settings` of the spec ([cli.md](cli.md#settings-of-the-project)) |
| Realtime events of videos | **No** |

## Functions

| Can I ... | Answer |
|---|---|
| Call a function by routes from the spec, sync, async, scheduled, with headers and a typed query string | Yes: generated function client (functions.md) |
| Read a function's answer in parts (streaming) | Yes: `output: {stream: T}`, through the function's domain, 60 seconds at most (functions.md, "Answer in parts") |
| Read executions | Yes: `getExecution`, `listExecutions`; server also `deleteExecution` |
| Write the function itself with typed routes | Yes: `package` of a function, `appwrite_functions_router` |
| Use tables, buckets, users, messaging, teams, videos, other functions inside the function | Yes: `uses` |
| Deploy functions | Yes: `awgen deploy` (cli.md). Runtime must be Dart `dart-3.8` or newer |
| Manage functions, deployments, variables from app code | **No**: `awgen deploy` or console |
| Sites | **No** |
| Automatic retries of function calls | **No**: no `retry` parameter; retry yourself only if the function is idempotent |

## VectorsDB and embeddings

| Can I ... | Answer |
|---|---|
| get, list, nearest search, create, update, upsert, delete documents | Yes: client from `vectors` (vectors.md) |
| Typed metadata, metadata filters, distance in results | Yes |
| Transactions | Yes |
| `createQuery` (list via POST) | Yes: `list` and `nearest` always send their queries by POST, so long vectors fit |
| Bulk document operations on the server | Yes: `bulk` of a server client, `VectorBulk` (vectors.md) |
| Databases, collections, indexes on the server | From app code **no**: `awgen apply` from `vectors` of the `schema` ([cli.md](cli.md#apply-and-the-schema-in-the-spec)), or the console |
| Text to vector | Server only: `TextEmbeddingsClient` (`createTextEmbeddings`) |

## Avatars and Locale

| Can I ... | Answer |
|---|---|
| Flags, browser/card icons, initials, QR, favicons, screenshots, images | Yes: `AvatarsClient` (all 11 client methods) |
| Screenshot time zone and headers | **No** |
| User photo: own photo / any user's photo | Own: `AuthClient` (`getPhoto`, `updatePhoto`, `deletePhoto`). Any user: server `AvatarsClient` |
| `updatePhoto` on the server | **No**: an API key is nobody |
| Countries, phone codes, languages, currencies, location by IP | Yes: `LocaleClient` (client and server) |

## Server-only APIs (dart_appwrite)

All need a package with `target: server` or the `appwrite_typed_server` core
(server.md).

| API | Answer |
|---|---|
| Tables with a key, bulk ops, permissions, transactions | Yes (no Realtime) |
| Users: create, block, labels, prefs, sessions, tokens, JWT, MFA, targets, identities, memberships, passkeys, import with hashes | Yes: `users` → `ProjectUsersClient`. User logs: **no** (not in the SDK) |
| Storage (13 methods), tokens (5) | Yes |
| Messaging (19 methods) | Yes; providers: `settings` of the spec |
| Teams (the 13 methods of self-hosted 2.8) | Yes: `ProjectTeamsClient`, `ProjectTeams` |
| Locale (8), Avatars (10 of 11), Presences (5) | Yes |
| Videos (21 methods) | Yes: `VideosClient` of `appwrite_typed_server` (videos.md) |
| Function executions (4) | Yes: function client or `FunctionExecutions` |
| Schema (databases, tables, columns, indexes) | From app code **no**; `awgen apply` from the `schema` of the spec, console or CLI; `awgen pull` snapshots it |
| Project settings, webhooks, domains, messaging providers, video profiles | From app code **no**; `awgen apply` from the `settings` of the spec ([cli.md](cli.md#settings-of-the-project)). API keys are changed, not created |
| Migrations, alerts, escalations, Sites management | **No**; usage monitors are in `settings.monitors` of the spec |

## Generator and tooling

| Can I ... | Answer |
|---|---|
| Generate from a spec and a schema snapshot | Yes: `awgen generate`, `sync` (cli.md) |
| First spec from an existing server | Yes: `awgen init` |
| Detect server drift in CI | Yes: `awgen check` (exit 1 on drift, `--breaking`, `--format json` or `github`; names the queries, models and methods a change reaches) |
| Check generated packages match the spec | Yes: `generate --check`, `--dry-run` |
| Several servers (dev/prod) | Yes: `environments` (spec.md) |
| One table in several packages | Yes (spec.md) |
| Pin awgen for a project | Yes: a package `tool/awgen` (`awgen init --tool`), the spec key `awgen` (cli.md) |
| Find out what is wrong with a setup | Yes: `awgen doctor` (cli.md) |
| Find raw SDK calls that are not moved yet | Yes: `awgen audit` (cli.md) |
| Create tables, columns, indexes, buckets, vector databases | Yes: `schema` in the spec, `awgen apply` (cli.md) |
| Set up the project (platforms, sign-in, policies, webhooks, ...) | Yes: `settings` in the spec, `awgen apply` (spec.md) |
| Commands that write to the server | Only `apply`, `indexes`, `deploy` and `rollback` |

## Testing

| Can I ... | Answer |
|---|---|
| Model builders `fakePost()` and comparable pages | Yes: `testing: true` (testing.md) |
| In-memory client that stores and filters rows | **No**: mock the generated client |
| Generated tests for a client | **No** |
| Run a function client against a fake | Flutter: `FakeFunctions`; the function itself: `FunctionTester` |

## Deliberately not covered

- **GraphQL** (`query`, `mutation`): duplicates REST; everything is in the
  typed clients.
- **Advisor**: console hints, apps do not need them.
- **Health**: not in `dart_appwrite 32.0.0`. (`awgen` reads
  `/health/version` itself.)
- **`Client.ping()`**: client failures already say the server is unreachable
  (`…NoConnection`).

## Not on self-hosted Appwrite 2.8 (Appwrite Cloud only)

Present in the SDKs but not served by self-hosted 2.8.0; to be covered after
3.0.0 against an Appwrite Cloud project: Analytics, Apps and app
installations, OAuth2 (Appwrite as a provider) and consents, LDAP sign-in,
the organization itself and its members, HTTP/DNS/TCP/SMTP monitors; on the
server Backups, Domains, Waf, Activities, dedicated Mongo/MySQL/PostgreSQL
databases, Project environments, and failover, replicas, status and
operations of TablesDB, VectorsDB and DocumentsDB databases.

Usage monitors are project setup: `awgen apply` sets them from
`settings.monitors`. Alerts are looked at in the console. Organization
projects, keys and escalations need a key of the organization, which a
self-hosted 2.8 server has no way to create.

## Not confirmed on a live server

Implemented and unit-tested, but never exercised against the test server
(Appwrite 2.8.0). Treat as "should work"; verify live before relying on it.

1. One-to-one and many-to-many relationships (only one-to-many and
   many-to-one, and the two-way `comments.post`, were on the server).
2. Limiting related rows with a `$?name` parameter.
3. `orderRandom` and `offset`.
4. The failure variants `Conflict`, `Restricted`, `RateLimited`, `Forbidden`
   of table operations (mapped from server sources).
5. `notIn` (a series of `notEqual` in one `and`), text comparison, `isNull`
   on arrays (checked against `utopia-php/database` sources); how `isNull` on
   an array differs from an empty array is unknown.
6. Walking all pages (`getAll…`, `allRows: true`): tested on a fake. That
   `limit` has no upper bound and `total` counts at most 5000 comes from
   server sources.
7. `getRow` served from cache while lists are not: from sources, not
   measured.

Also: messaging topic subscription on the client was checked only for the
"topic not found" error; message delivery on the server was checked without
a provider (delivery itself not verified).

## See also

- [errors.md](errors.md): failure variants, timeouts, retries.
- [testing.md](testing.md): test builders, mocks, live tests.
- [spec.md](spec.md), [cli.md](cli.md): spec keys and commands, including what the generator
  rejects.
- [tables.md](tables.md), [realtime.md](realtime.md), [auth.md](auth.md), [teams.md](teams.md), [messaging.md](messaging.md), [storage.md](storage.md),
  [vectors.md](vectors.md), [functions.md](functions.md), [server.md](server.md): details of each "yes" above.
- README: «Состояние», «Версии и совместимость», «Покрытие API Appwrite»,
  «Query», «Что генератор отклоняет», «Не подтверждено».

<!-- app-names: someCall -->
