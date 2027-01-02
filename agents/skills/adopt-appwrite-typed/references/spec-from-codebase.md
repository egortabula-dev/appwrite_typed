# From the app's code to `appwrite_typed.yaml`

How to find out what an application uses from Appwrite and turn it into a
correct spec. `<AWT>` is the appwrite_typed checkout, as in
[../SKILL.md](../SKILL.md). Running the server commands is in
[server-commands.md](server-commands.md); using the generated packages is in
[wiring.md](wiring.md).

## Contents

1. [Sources of truth](#1-sources-of-truth)
2. [Order of work](#2-order-of-work)
3. [Take the inventory](#3-take-the-inventory)
4. [Shape of the spec](#4-shape-of-the-spec)
5. [Mapping: observed code to spec](#5-mapping-observed-code-to-spec)
6. [Worked example](#6-worked-example)
7. [Splitting into packages](#7-splitting-into-packages)
8. [What the spec cannot express](#8-what-the-spec-cannot-express)
9. [Decisions that belong to the user](#9-decisions-that-belong-to-the-user)
10. [Validate the spec](#10-validate-the-spec)
11. [Check the generated API against the repositories](#11-check-the-generated-api-against-the-repositories)

## 1. Sources of truth

- `<AWT>/packages/appwrite_typed/README.md` is the only authority on what is supported. **It is in
  Russian.** Before writing a part of the spec, read its section for that
  part; this file names the section by its heading so you can grep it
  (`grep -n "Именованные запросы" <AWT>/packages/appwrite_typed/README.md`). The lists of operations,
  operators, sign-in methods and features live there and change; do not write
  them from memory.
- `<AWT>/examples/blog/appwrite_typed.yaml` is the fullest spec; `orders` and
  `catalog` next to it are single-package specs. The generated packages
  beside them show what each key turns into.
- The generator is the final judge of a spec. The JSON schema is a helper
  with known gaps ([section 10](#10-validate-the-spec)).

## 2. Order of work

1. Take the inventory (section 3) and show it to the user.
2. Get a skeleton spec with the **ids** of every table and bucket of the
   inventory. With the key and the user's go-ahead, `awgen init --tables …
   --buckets …` writes it together with the snapshot
   ([server-commands.md](server-commands.md), "init"). Otherwise write it by
   hand: `pull` reads exactly the tables and buckets the spec lists, so they
   must be there first.
3. Without `init`, get `schema.snapshot.json` with `pull`
   ([server-commands.md](server-commands.md)).
   Column keys, types, required flags and relationships come from it; do not
   guess them from the app's Dart models.
4. Compare inventory and snapshot. Every disagreement goes to the user
   (section 9); do not "fix" it in the spec.
5. Fill in the spec table by table (sections 5–7), running `generate
   --no-build` after each one, so an error points at what you just wrote.

The whole body can be drafted before the snapshot exists, but not validated.
`generate` reads the spec first, so every structural mistake is reported in
one run, each with its file, line and column (a value of the wrong shape, an
unknown key with the key that was probably meant, `auth.methods`); then it
stops at `No
schema snapshot at …` before any column, filter or relation is checked
*(seen)*. Reaching that message proves nothing about those: call the draft
unvalidated. Do not hand-make a throwaway snapshot to "validate" it either:
its columns would be your guess, and so would the result.

## 3. Take the inventory

Run `awgen audit <app directory> --draft <new file>` first (README «Что ещё не
переведено: `awgen audit`»): it finds the calls, follows the ids through
constants and arguments and drafts the tables with their `operations`. It needs
`pub get` in the packages. The patterns below are for what it leaves: the
queries, the calls whose id it could not tell, and the configuration.

Search the whole application repository (`lib/` and every package), without
generated files. Start from the SDK services and follow each instance to the
calls made on it.

| What to find | Pattern for plain `grep -rn --include='*.dart'` (basic regex: `\|` is "or"; do not add `-E`) |
|---|---|
| Which services are used, and where | `TablesDB\|Databases\|Storage\|Account\|Realtime\|Teams\|Functions\|Messaging\|Avatars\|Locale\|Presences` |
| Server configuration | `setEndpoint\|setProject\|setSelfSigned\|databaseId\|APPWRITE_` in Dart code, flavors and `--dart-define`. Do not grep `.env*` files or scripts for it: a matching line may be a key. Read those with the masking command of ../SKILL.md, "Ground rules" |
| Table and bucket ids | `tableId\|collectionId\|bucketId` and the constants they resolve to |
| Row calls | `getRow\|listRows\|createRow\|updateRow\|upsertRow\|deleteRow\|incrementRowColumn\|decrementRowColumn` (legacy API: `getDocument\|listDocuments\|createDocument\|updateDocument\|deleteDocument`) |
| Filters, sorting, paging, selection | `Query[.][a-zA-Z]*` — list each method with its column and where the value comes from |
| Permissions | `Permission[.]\|Role[.]` — who gets what, and whether it is the same at every call site |
| Realtime | `[.]subscribe(` — the channel strings and what the handler does with the payload |
| Transactions | `createTransaction\|updateTransaction\|createOperations\|transactionId` |
| Files | `createFile\|getFile\|listFiles\|updateFile\|deleteFile\|getFileDownload\|getFileView\|getFilePreview`, and columns that store a file id |
| Account | every method called on `Account`, plus `prefs`, `labels`, OAuth provider names, deep-link handling |
| Versions | `appwrite:` and `dart_appwrite:` in every `pubspec.yaml`; the server version if the repository states it |

Also read the repositories that call the clients: which fields of a row they
use decides `columns`, `relations` and slices.

Record the inventory before writing YAML, one block per table, bucket and
account, with file and line for every entry (section 11 needs them):

```text
table orders (database main)             client: packages/orders_api
  read one     getRow                    orders_api.dart:31   -> OrderRepository.order
  list         isPaid == false, customer == <arg>, order deliverAt asc,
               select number,total,deliverAt,customer.name
                                         orders_api.dart:40   -> OrderRepository.unpaid
  create       permissions read users / update,delete user(<current>)
                                         orders_api.dart:58
  update       data {isPaid: true}       orders_api.dart:70
  relation     customer -> customers (name is shown in the list)
  not used     delete, realtime, transactions
```

## 4. Shape of the spec

The top-level keys and their defaults are in [../SKILL.md](../SKILL.md)
(phase 2) and README «Формат спеки». Two shapes exist, README «Один проект —
одна спека»:

| Shape | Keys | Use when |
|---|---|---|
| One package | `package: {name, description, directory, workspace, testing}` and `tables` / `buckets` / `auth` / `messaging` / `functions` at the top level | one small data package |
| Several packages | `packages.<name>: {description, directory, workspace, testing, checkValues, tables, buckets, auth, messaging, functions}`; shared `workspace`, `testing` and `checkValues` at the top level | anything else; the usual choice for a layered app |

Behaviour confirmed by running the generator:

- Both shapes in one file are rejected. A package needs at least one of
  `tables`, `buckets`, `auth`, `messaging`, `functions`; a package of one kind is fine.
- With `packages`, a top-level `tables`, `buckets`, `auth`, `messaging` or `functions` is
  an error:
  put them inside a package.
- An unknown key is an error at every level (`databse:`, `descriptio:`); the
  message lists the known keys. A package name is lower case letters, digits
  and underscores.
- A table entry may be empty (`users:` or `users: {}`): all defaults.
- Write `appwrite` quoted and always give `directory`.
- `endpoint`, `project` and `database` are read only by the server commands:
  `generate` works without them *(seen)*. When the code holds only
  placeholders (`String.fromEnvironment` / `--dart-define` defaults such as
  `appwrite.example.com`), do not copy them as if real: leave the keys out
  and ask the user for the real values before `pull`.
- An auth-only spec is `appwrite` and a package with `auth`; no
  `database` and no snapshot.
- One spec describes one project and one `database`.

## 5. Mapping: observed code to spec

Each row names the README section to read before writing that key.

### Tables

| Observed in the app | Spec | README section, notes |
|---|---|---|
| `getRow` / `listRows` / `createRow` / `updateRow` / `deleteRow` on a table | `operations` with only the ones in the inventory | «Выбор операций». Without the key all five are generated. Leaving out writes removes payloads and their errors |
| `upsertRow`, `incrementRowColumn`, `decrementRowColumn` | add `upsert`, `increment`, `decrement` to `operations` | «Upsert», «Счётчики». Never on by default |
| `listRows` with a fixed set of filters, values from arguments | a named query under `queries`; each varying value is a `$parameter` | «Именованные запросы». Parameter types come from the column; a relation id becomes the typed id |
| `Query.equal(col, [a, b])` | `col in $values` or `col in ['a', 'b']` | String literals in the list are quoted; unquoted ones are rejected |
| `Query.or([...])` / `Query.and([...])` | a group `- or:` / `- and:` with two or more filters | A filter on a related row's column cannot sit inside a group; put it next to the group |
| `Query.equal('customer', id)` (filter by a relationship) | `customer.$id == $customerId` | Comparing the relationship itself is rejected; `customer isNull` is allowed |
| `Query.createdAfter(...)` and the like | `$createdAt > $since` | `$id`, `$createdAt`, `$updatedAt` are filterable |
| A date written in the filter | a `$parameter` | A date literal is rejected |
| `Query.orderAsc/orderDesc/orderRandom` | `orderBy: [col]` (ascending), `[{col: desc}]`, `[random]`; on lines of their own `- col` and `- col: desc` | The old form `col asc` is rejected |
| `Query.limit`, `offset`, `cursorAfter`, `cursorBefore`, total count | nothing in the spec | Parameters of every list method and list query at call time. «Списки: общее число и кеш». The cursor of the next page comes from the page itself, `nextCursor`: «Списки: следующая страница». A fixed page size of one query (`Query.limit(10)` always) is `limit: 10` on the named query: the default of its parameter |
| A whole small table read at once: `Query.limit(100)` or more with no paging, or a hand-written loop over cursors that collects a list (categories, countries, plans) | a named query with `allRows: true` | «Списки: все страницы». Returns `List`, fails on the first row that does not decode. Say in the report that the old code cut the list at its limit and the new one reads all of it |
| A loop over pages that processes each page (sync, export) | nothing in the spec: `getAll<Plural>` of the client with `list` | Same section. A stream of pages; rows that do not decode stay in `failures` |
| A filter applied only when an argument is given (`if (category != null) Query.equal(...)`) | a named query with `$?parameter` | «Необязательные параметры». The method takes `Option`; a filter left out leaves its `or`/`and` group too. A filter cannot mix `$x` and `$?x` |
| `Query.notEqual` for each id of a list (exclude seen, exclude the current row) | `col notIn $values` | «Исключить список: `notIn`». About 60 ids of 20 characters at most |
| `Query.greaterThan` / `between` on a text column | the same operators, `name between $from $to` | «Сравнение текста» |
| `Query.distanceLessThan(col, [lng, lat], meters)` and the other geo queries on a `point`/`linestring`/`polygon` column | `col distanceLessThan $point $meters` (or a number of meters), `area covers $point`, and so on | «Геометрия». The geometry is always a parameter of type `Geometry`; the app passes `GeoPoint(longitude:, latitude:)`. A query in degrees (`meters: false`) has no spec form: keep it hand-written. No sort by a geometry, no geo filter in `streams` |
| Filters whose shape itself changes at run time (the user builds the filter) | keep `list` in `operations`; no named query | The repository builds typed filters from the generated `<Model>Fields` |
| `Query.select([...])`, the same columns everywhere for this table | `columns` on the table | «Выбор колонок». Also narrows the write payloads; every required column must stay if `create` is on |
| `Query.select([...])` in one read only (list vs detail screen) | a slice: the query gets `model`, `columns`, optionally `relations` | «Срезы: своя модель у именованного запроса». `model` and `columns`/`relations` come together |
| `listRows` that looks for one row by a column (`Query.equal('userId', id)` with `Query.limit(1)`, then the first element or null) | a named query with `by: <column>`, or `by: [a, b]` | «Одна строка по уникальной колонке». Returns `Option`. Needs a unique index on exactly these columns in the snapshot. `awgen indexes` creates it, which is the user's call: every later write that repeats a value is refused. Without it keep a list query with `limit: 1` and say so in the report |
| The same read followed by `createRow` when nothing was found, or a `createRow` whose 409 is caught and followed by a read | `by` with `orCreate: true`; `by: $id` when the row is looked for with `getRow`, such as a profile whose id is the id of the account | «Прочитать или создать». `create` must be in `operations`, and the columns of `by` need a value in every row |
| `getRow` with its own `Query.select` | a query with `by: $id` and `model` | Same section. No `where`/`orderBy` with it |
| A relationship column, only the id is used | nothing (to-one default is `id`) | «Что читать у связанной строки» |
| `select` of `customer.name`, or the related row's fields are read | `relations: {customer: [name]}` | The related table must be in the same package |
| The whole related row is read (`customer.*`) | `relations: {customer: all}` | |
| A to-many relationship that the app reads | set it explicitly (`id`, a column list or `all`) | To-many default is `none`: the field does not exist |
| A relationship the app never reads | `relations: {x: none}` or leave it out of `columns` | The related table must still be listed |
| A table that is only the target of a relationship | list it with `client: false` | «Один проект — одна спека». Not combinable with `operations`, `queries`, `aggregates`, `permissions` |
| Counting or summing by fetching rows, `Query.count/sum/avg/min/max/groupBy` | `aggregates` | «Агрегации». Needs `model` and `select` |
| The same `permissions:` list on every create of a table | `permissions:` a preset name, or `read`/`update`/`delete`/`write` role lists | «Политика прав в спеке», «Своё описание прав». **Ask first**, section 9, unless its exception holds |
| Permissions that differ per call, or are changed by `updateRow` | no `permissions` key; the caller passes them | «Права». With a policy, update never changes permissions |
| `realtime.subscribe` on the rows of a table | `watch` in `operations`; `live` or `liveQueries` when the handler keeps a list up to date | «Realtime: события строк». Check the app's filters against the table of working filters there |
| `createTransaction` + staged writes | nothing | «Транзакции». Every writing client has `staged(...)`; the repository runs it |
| A text column whose value the app runs through `jsonDecode`/`jsonEncode`, or reads with a hand-written hook, into a model or a list | `structs:` at the top of the spec describing the JSON, and `json: {<column>: <Struct>}` or `{list: <Struct>}` on the table | «Свои типы колонок». Describe every key the app reads; mark with `!` (`string!`) only what the app cannot work without. An enum inside the JSON lists the values the app knows. Read real rows first: an empty string or another format in old rows makes them malformed. The generated class replaces the hand-written model: map it to the domain type in the repository |
| A text column the app wraps in `Uri.parse`, an integer column it turns into a `Duration` | `convert: {<column>: uri}`, `convert: {<column>: {type: duration, unit: seconds}}` | «Другой Dart-тип: `convert`». Take the unit from the app's code, never guess it |
| An enum column the app maps to an enum of its own, used beyond the repository (domain package, screens) | `enums: {<column>: {type: <Enum>, import: package:<domain>/<domain>.dart, constants: {<value>: <constant>}}}` | «Свой enum: `enums`». The enum must live in a package the generated one can depend on: one declared inside the app itself cannot be imported. `constants` only where the names differ. Reads still give `EnumValue<Enum>` |
| A text column that stores a file id | `files: {<column>: <bucket id>}` | «Storage: бакеты и файлы». The bucket must be under `buckets` of the same package |
| Table id with no singular of its own (`news`, `series`, `data`, an auto-generated id) | set `model` and `plural` | The singular is derived by simple rules (`orders` → `Order`, `companies` → `Company`, `addresses` → `Address`, `people` → `Person`). When singular and plural coincide the generator stops with "two methods of the client would be named …"; `model` + `plural` fixes it. Check the derived name of an unusual id before building on it |

### Buckets

| Observed | Spec | Notes |
|---|---|---|
| `Storage` calls on a bucket | `buckets.<bucket id>` with `operations` from the inventory | «Storage: бакеты и файлы»: the table there says which operations are on by default. Direct URLs are always generated |
| `getFilePreview` | `preview` in `operations` | Rejected when transformations are off on the bucket (the snapshot knows) |
| The same permissions on every upload | `permissions` on the bucket | Requires `upload`. Ask first, as for tables |
| `realtime.subscribe` on files | `watch` | |
| Bucket name that reads badly as a model (`images`) | `model`, `plural` | Two packages may list the same bucket; give each its own names if both are imported together |

### Account

| Observed | Spec | Notes |
|---|---|---|
| Any use of `Account` | one package with `auth:` | «Авторизация». Put `auth` in **one** package: the client holds the sign-in state and must be single. The generator does not stop you from declaring it twice |
| Session-creating calls (email + password, email OTP, phone, magic URL, anonymous, OAuth, custom token) | `auth.methods` | The table "Способы входа" in that section maps each method to the generated calls. Only listed methods exist in the client |
| `createOAuth2Session` with provider X | `- oauthBrowser: [x, …]` | |
| `createOAuth2Token` with provider X, the `userId` and `secret` handed to the app's own server | `- oauthBrowser: [x, …]`; the call becomes `createOAuthToken(provider:)` | README «Токен вместо сессии». Returns `OAuthToken(userId, tokenId, secret)` without a session. The SDK method never returned the token on mobile and desktop, so old code that worked around it with its own browser step maps onto this too. The secret lives 60 seconds |
| Native Google / Apple sign-in by ID token | `- oauthNative: [google, apple]` | |
| Native Yandex sign-in, no server part of the app's own yet | `- oauthNative: [{yandex: {clientId: …}}]` | Needs `deploy`, which writes to the server: [server-commands.md](server-commands.md). Ask for the `clientId`. Without it the spec does not parse, and that stops every command, `pull` of the tables included: leave the provider out until the user gives the id |
| Sign-in through the app's own server function, then `Account.createSession(tokenId, secret)` (`userId` before SDK 29) | `- customToken` (`signInWithCustomToken`); the `Functions` call that gets the token stays a small hand-written client | In «Авторизация», search «Яндекс и другие провайдеры без ID-токена»; `Functions` is not covered. No server change. The tool's `oauthNative: yandex` is another function, with its own contract and account matching, plus `deploy` and a `clientId`: an alternative the user may choose, never a silent swap |
| Verification, recovery, MFA, identities, JWT, push targets, team memberships, following the account through Realtime (`watch`) | `auth.features` | Same section; one feature per group of calls |
| `Messaging.createSubscriber/deleteSubscriber` | `messaging.topics`: the ids of the topics the code subscribes to | README «Messaging: подписка на темы». Generates `MessagingClient` and the enum `MessagingTopic`. A target is a `TargetId`: the `PushTargetId` of `registerPushTarget`, or the id of an email or SMS target of the account (`user.emailTargets`, `user.smsTargets`; `user.pushTargets` lists the devices); code that read `user.targets` of the SDK model for this maps onto it. `subscribe` and `unsubscribe` take the topic and the target: the subscriber id is derived from the two, so code that stores the id returned by `createSubscriber` can drop that storage. Subscribers the old code made keep their old ids: remove those with `removeSubscriber(topic:, subscriberId:)`, and say so in the report. The topic ids are literals or constants in the code, or come from `appwrite.config.json` (`topics`); they are not checked against the server. Goes into the package that has `auth` when the code keeps targets and subscriptions together |
| `Avatars` (flags, browser and card icons, initials, QR, favicon, `getImage`, screenshots) and `Locale` | nothing in the spec | README «Avatars» and «Locale». The clients are in the runtime: `AvatarsClient(avatars: Avatars(client))` with `url(image)` for `Image.network` and `get(image)` for bytes; `LocaleClient(locale: Locale(client))`, whose lists are read once per language. A flag takes a `CountryCode` and is an `Option`: the server has none for HK, PS, TW. `Avatars.getPhoto` is `getPhoto`/`photoUrl` of the auth client, `updatePhoto`/`deletePhoto` too. Flutter's `Locale` clashes with the SDK's: import one with a prefix |
| `Presences` and `Realtime.upsertPresence`, a `presences` channel | nothing in the spec | README «Presence: кто онлайн». `PresenceClient(presences: Presences(client), account: Account(client), realtime: realtime)` in the runtime: `goOnline`/`goOffline` replace `realtime.upsertPresence` (on a connection of its own), `set` replaces `Presences.upsert` and always takes `visibleTo`, `update` and `clear` replace `update`/`delete`, `watch()` replaces a subscription to `presences` plus a hand-kept list. Code that passes a `presenceId` drops it: the server keeps one presence per user. Code that upserts without `permissions` hides the user from everybody: say so to the user |
| `Functions.createExecution` | `functions.<id>.routes`: one route per distinct call — its `method` and `path` (the `path` argument, `/` when absent; an id put into the path becomes `$name`), `input` from what the code encodes into `body`, `output` from what it decodes out of `responseBody` on success, and `errors` from the `responseStatusCode` values the code tells apart (each a variant, with `body` when the code reads the answer of the refusal). Bodies become `structs`. `xasync: true` is `async: true` (no `output`; statuses the code reads from the finished execution are `errors` with names only, told by `get<Route>Outcome`; `scheduledAt` becomes the `at` argument) | README «Функции: вызов с клиента». Generates `<Name>FunctionClient` and a failure family per route. Code that checked `execution.status` for `failed` maps onto `…DidNotFinish`; statuses it did not tell apart arrive as `…UnknownStatus`. Headers the code sends go under `headers` of the route, each a parameter written `$name` (`$?name` for one sent only sometimes); `x-appwrite-*` and `content-type` cannot be listed. `listExecutions`/`getExecution` calls map onto `getExecutions`/`getExecution` of the same client; a `realtime.subscribe` on `executions.<id>` or `functions.<id>`, or a loop that polls `getExecution` until the end, maps onto `watchExecution`/`watchExecutions` (they take the `Realtime` per call). A query string in the path goes under `query` of the route, each parameter with its type (`page: {type: int, default: 1}`, `after: string`); only a parameter with several values is not supported |
| `user.labels.contains('admin')` | `auth.labels: [admin, …]` | Labels are set on the server; the code may not show all of them. Ask |
| `account.getPrefs/updatePrefs` with known keys | `auth.prefs` | Key in lowerCamelCase; type `string`, `int`, `double`, `bool` or `enum` with `values`; optional `default`. An `enum` preference is read as an `EnumValue`: a stored value outside `values` is kept as `UnknownValue` and sent back as it was, so it does not break the account. The other types decode strictly: a stored value of another type (a non-bool where `bool` is declared) makes the whole account undecodable |

## 6. Worked example

Hand-written client (inventory block of section 3):

```dart
Future<RowList> unpaid(String customerId) => _tables.listRows(
  databaseId: 'main', tableId: 'orders',
  queries: [
    Query.equal('isPaid', false),
    Query.equal('customer', customerId),
    Query.orderAsc('deliverAt'),
    Query.select(['number', 'total', 'deliverAt', 'customer.name']),
  ],
);

Future<Row> place(Map<String, dynamic> data, String userId) => _tables.createRow(
  databaseId: 'main', tableId: 'orders', rowId: ID.unique(), data: data,
  permissions: [
    Permission.read(Role.users()),
    Permission.update(Role.user(userId)),
    Permission.delete(Role.user(userId)),
  ],
);
// plus getRow by id, and updateRow that sets isPaid
```

The spec it becomes (generated without errors against
`<AWT>/examples/orders/schema.snapshot.json`):

```yaml
tables:
  orders:
    operations: [get, create, update]      # no delete, no open list
    permissions: usersRead                 # confirmed by the user
    queries:
      getUnpaidOrderRows:
        doc: Reads the unpaid orders of the customer with [customerId].
        model: OrderRow                    # the select becomes a slice
        columns: [number, total, deliverAt, customer]
        relations:
          customer: [name]
        where:
          - isPaid == false
          - customer.$id == $customerId
        orderBy:
          - deliverAt
  customers:
    client: false                          # only the target of orders.customer
```

Result: `getOrder`, `createOrder(payload:, ownerId:)`, `updateOrder` and
`getUnpaidOrderRows({required CustomerId customerId, limit, offset, …})`
returning `PartialList<OrderRowDocument>`; no public `getOrders`.

## 7. Splitting into packages

Read README «Один проект — одна спека» and «Одна таблица в нескольких
пакетах». Then:

- Start from the hand-written client packages the app already has: one
  generated package per existing one keeps the repositories' boundaries.
- Tables that reference each other and are read together go in one package:
  each package has its own copy of the types (`UserId` of two packages are
  different types) and the repository converts between them.
- A relationship to a table owned by another package: list that table here
  too, with `client: false`.
- A table and the bucket its `files` point at must share a package.
- The same table may appear in several packages with different `columns`,
  `operations` and queries; give it `model`/`plural` there.
- `auth` usually gets its own package. One package may hold `tables` and
  `auth` together *(generates both clients, seen)*, but when one hand-written
  package held the tables and the session, still prefer two: the session and
  the data then regenerate, and are depended on, separately. Say so in the
  report; it is not worth a question.
- Package names are `snake_case`; their `directory` values must differ.

`generate` deletes and rewrites the whole `lib/` of the package `directory`
and rewrites `pubspec.yaml`, keeping only its `version` line; `test/` is left
alone. Never point `directory` at a hand-written package whose code is still
needed: generate next to it and remove the old one when the repositories
have moved ([wiring.md](wiring.md)).

When the app has no clear boundaries, or one hand-written client covers
unrelated areas, the split is a judgment call: propose one and ask.

## 8. What the spec cannot express

The lists to read: README «Покрытие API Appwrite», «Типы колонок», «Не
поддержано» (under «Query»), «Что генератор отклоняет», and the "Не сделано"
line closing each feature section. The frequent cases:

| The app does this | What to do |
|---|---|
| Uses `Teams` (beyond reading memberships), `Messaging` beyond subscribing a target of the account (a device, its email, its phone) to a topic and removing the subscription, the time zone or the headers of an `Avatars.getScreenshot`, or the server SDK `dart_appwrite` | Not generated. Keep that client hand-written, in its own package; say so in the report |
| Calls an `Account` method that has no counterpart in «Авторизация» (for example deleting the account) | Keep it hand-written, or it is a server-side job; tell the user which |
| Subscribes to `teams`/`teams.<id>` or `memberships` | `watchTeams`, `watchTeam`, `watchMembers` of the teams client (README «События команд и участников»); they take the `Realtime` per call. A member event carries no account (`userId` is `None`): code that read `userId` from the payload re-reads the member with `getMember` |
| Uses realtime filters that README lists as not working, or relies on related rows inside events | Tell the user: the generated stream cannot do it; filter in the repository or keep the hand-written subscription |
| Chooses columns per call (`select` from an argument) | One slice per distinct column set; if the sets are unbounded, ask |
| Uses joins or vector queries, `exists`/`elemMatch`, `Query.relationship`, the rare aggregates | Keep that one read hand-written next to the generated package's users, and tell the user |
| Loads relationships two levels deep | One level only. Second read in the repository |
| Reads inside a transaction, `createOperations`, `getTransaction`, `listTransactions`, `deleteTransaction`, bulk operations | Not covered. Restructure in the repository or keep hand-written; ask |
| Reads a row's `$permissions` | The generated row model has no such field. Ask what it is used for |
| Changes row permissions after creation while a policy would otherwise fit | Either no policy (permissions passed per call) or a server-side function; ask |
| Has a relationship of an unsupported kind, or tables in more than one database | Stop and ask |
| Wants extra hand-written methods inside a generated package | Impossible: `lib/` is regenerated. Extras live in the repository or in a separate package |

Never drop behaviour silently to make the spec fit. Whatever stays
hand-written is listed for the user with file and reason.

## 9. Decisions that belong to the user

The code and the snapshot cannot answer these. Ask, with your recommendation
and the evidence from the inventory.

| Question | Why it cannot be derived |
|---|---|
| Permission policy for each table and bucket that creates rows or files: none, a preset, or a custom description | A policy changes the signatures (`ownerId` becomes required, `update` stops taking permissions) and is only honoured when row security (file security for buckets) is on. Row security of a table is not in the snapshot; the server commands warn about it. Different permissions at different call sites mean there is no single policy: ask which one is meant; when you cannot ask, write no `permissions` key, let the callers keep passing what they pass today, and report it. `Permission.write(...)` in app code is its own permission string; that the spec's `write` shorthand (update + delete) reproduces it exactly is not established, which is one more reason to leave such a call site caller-passed. **Exception, not a judgment call:** exactly one create call site whose list equals a ready-made preset exactly (compare with `<AWT>/packages/appwrite_typed/lib/src/row_permissions.dart`): take the preset and report it |
| The package split, when section 7 does not settle it | Architecture preference |
| Narrowing `columns`, adding slices, loading relations as `all` | Narrower models mean more classes and more mapping; README advises slices only when the difference in size is real. Default: narrow only where the app already selects |
| Operations the code does not use yet but the user may want | Generate what is used; offer the rest |
| Any disagreement between code and snapshot: a column or table the code uses that the snapshot lacks, a different type, enum values the code knows and the server does not, a required column the code never sets, a table id that is not on the server | One of the two is wrong, or the code targets another environment. Report both sides with file and line |
| The app uses the legacy `Databases` service (collections, documents) | The generated clients call `TablesDB` only, and the README says nothing about migrating from `Databases`. Do not assume it is equivalent; stop and ask three things: is the server on the line the generator targets; do the collections show up as tables with the same ids in the console; is moving the app's calls from `Databases` to `TablesDB` accepted as part of this work. Meanwhile the inventory and a skeleton spec can still be written |
| The server is not on the release line of the generator, or the app pins another `appwrite` SDK version | The generator refuses another line, and generated packages pin the SDK exactly: README «Версии и совместимость» |
| `labels`, the Yandex `clientId`, which OAuth providers are really enabled | Configured on the server, not visible in code |
| A warning that a required column is empty in some rows | Fixed on the server: README «Обязательная колонка, добавленная в непустую таблицу» |
| A planned app without code | The schema must already exist on the server; the tool does not create tables or buckets. Ask what the first screens read and write |

## 10. Validate the spec

1. **Generate without building** — offline, a few seconds. Nothing is
   written unless every package generates; the first problem is printed as
   one line, exit code 2.

   ```bash
   dart run <AWT>/packages/appwrite_typed_gen/bin/appwrite_typed_gen.dart \
     generate --no-build --spec appwrite_typed.yaml
   ```

2. **Read the error.** It names the place (``Table `orders`:``,
   ``Query `orders.getX`:``, ``Bucket `…`:``, `` `auth.methods`: ``) and
   usually the fix. A few, as printed:

   | Message | Meaning |
   |---|---|
   | ``Query `orders.getX`: unknown key `offset`. Known keys: allRows, by, columns, doc, limit, model, orCreate, orderBy, relations, where.`` | Not a query key; paging is passed at call time |
   | ``Table `orders`: `client` must be `true` or `false`, but is text.`` | A value of the wrong shape; here `client: no`, which YAML reads as text |
   | ``Query `orders.getX`: `==` does not work on `tags`, which is an array. Use one of contains, notContains, containsAny, containsAll, isNull, isNotNull.`` | The operator does not fit the type of the column; take one from the list |
   | ``Query `customers.q`: table `customers` has no column `nam`.`` | Typo, or the snapshot is stale |
   | ``Table `orders`: a row cannot be created without the required columns itemsCount, status. Add them to `columns`, or leave `create` out of `operations`.`` | `columns` is too narrow for `create` |
   | ``Column `orders.customer` points at table `customers`, which is not in the spec. Add it under `tables`, with `client: false` if it needs no client of its own.`` | Add the target table to this package |
   | ``Table `invoices` is in the spec but not in the schema snapshot. Pull the schema again.`` | Pull again, or the id is wrong |
   | ``Column `customers.location`: type `point` is not supported.`` | Leave the column out with `columns`, section 8 |
   | ``Table `people`: two methods of the client would be named `getPeople`. Rename the query or the aggregate in the spec.`` | A query repeats a standard method name, **or** singular and plural of the table id coincide: set `model` and `plural` |

   Otherwise look the situation up in README «Что генератор отклоняет». A
   message that the generator "produced invalid Dart" is a bug in the tool:
   stop and report it.

3. **What the generator does not check.** Whether an operator fits the
   column type (`startsWith` on a number): this surfaces only when the
   package is analysed after a full build.

4. **JSON schema**, `<AWT>/packages/appwrite_typed_gen/spec.schema.json`
   (`awgen schema` writes it next to the spec with the names of the project in
   it, for the editor). Use a validator only if one is already installed. It
   describes both shapes of the spec and every example passes it. If it
   and the generator disagree, the generator is right: report the
   difference.

## 11. Check the generated API against the repositories

Do this before touching the repositories, while changing the spec is cheap.

1. List the generated methods (the name is on the matched line or the next
   one; the second half of a table client is its `staged(...)` variant for
   transactions). Models are in `<directory>/lib/src/models/`.

   ```bash
   grep -n -A1 '^  TaskEither<\|^  Stream<' <directory>/lib/src/*_client.dart
   ```

2. Next to every inventory entry write its generated counterpart: method,
   parameters, result model. Each entry must end as a generated method, a
   generic list call with typed filters, a call-time parameter (`limit`,
   cursors, `permissions`), or "stays hand-written" with the reason from
   section 8.

3. Compare shapes, not only names:
   - every field a repository reads exists in the result model (`columns`, a
     slice or a relation mode may have removed it);
   - every value a repository writes is in the create/update payload;
   - related ids and file ids are typed ids, enums are generated enums (read
     as `EnumValue`, see `wiring.md`),
     optional columns are `Option`;
   - with a `permissions` policy, create and upsert require `ownerId` (and
     whatever the roles name): check the caller has it.

4. A gap means the spec is wrong or the feature is unsupported. Change the
   spec and regenerate; never patch generated files.

5. The complete check — a full `generate` (with `pub get` and
   `build_runner`), analysis of the generated packages and of the
   repositories — is in [wiring.md](wiring.md) and [../SKILL.md](../SKILL.md).
