# The spec: `appwrite_typed.yaml`

How to write and change the spec that `awgen generate` turns into packages:
its keys, the choice of operations and columns, filters, named queries,
relations, custom column types, indexes, environments, and what the generator
refuses. Read it before you touch `appwrite_typed.yaml`, and when a spec error
stops `generate`. Running the commands is in [cli.md](cli.md); what the
generated methods do at run time is in [tables.md](tables.md).

The spec says only what the server schema does not: models, column types,
enums and the five standard methods come from `schema.snapshot.json`. Every
key below exists in `packages/appwrite_typed_gen/spec.schema.json` and in the
reader `packages/appwrite_typed_gen/lib/src/spec.dart`. The
first line `# $schema: ./appwrite_typed.schema.json` gives the user's editor
completion of tables, columns and relationships, as in every example. awgen
writes that file next to the spec; never edit it, and commit it.

The spec may be `appwrite_typed.json` instead, with the same keys; the
extension decides. It is strict JSON (no comments, no trailing commas), and
the editor's line is the key `"$schema": "./appwrite_typed.schema.json"`. Do
not keep both files, and do not convert a user's spec from one to the other
unasked. Next to a JSON spec `pull --schema` and `pull --settings` write
`schema.json` and `settings.json`.

## Contents

- [Two shapes, one spec per project](#two-shapes-one-spec-per-project)
- [Key reference](#key-reference)
- [Choose operations](#choose-operations)
- [Choose columns](#choose-columns)
- [Rows the client sees: `where` of a table](#rows-the-client-sees-where-of-a-table)
- [What to read from related rows: `relations`](#what-to-read-from-related-rows-relations)
- [Named queries](#named-queries)
- [Slices: a query with its own model](#slices-a-query-with-its-own-model)
- [One row by a unique column: `by`, `orCreate`](#one-row-by-a-unique-column-by-orcreate)
- [Aggregates, streams, permissions, files](#aggregates-streams-permissions-files)
- [Custom column types: `structs`, `json`, `convert`](#custom-column-types-structs-json-convert)
- [Indexes for queries](#indexes-for-queries)
- [A required column added to a table with rows](#a-required-column-added-to-a-table-with-rows)
- [A new enum value on the server](#a-new-enum-value-on-the-server)
- [One table in several packages](#one-table-in-several-packages)
- [Several servers: `environments`](#several-servers-environments)
- [The server in the spec: `schema`](#the-server-in-the-spec-schema)
- [The project in the spec: `settings`](#the-project-in-the-spec-settings)
- [Other sections, in brief](#other-sections-in-brief)
- [How spec errors look](#how-spec-errors-look)
- [What the generator rejects](#what-the-generator-rejects)
- [Not supported / limits](#not-supported--limits)
- [See also](#see-also)

## Two shapes, one spec per project

One package: `package` plus its sections at the top (`examples/orders`,
`examples/leads`, `examples/reports`).

```yaml
appwrite: "2.8"                  # server line; must equal the generator's
snapshot: schema.snapshot.json   # path from the spec; this is the default

package:
  name: orders_client
  description: Client for the orders table.   # only for a new pubspec.yaml
  directory: orders_client                    # path from the spec

tables:
  orders:
    permissions: usersRead
    relations:
      customer: all
  customers:
    client: false                # models only: `orders.customer` points here
```

Several packages: `packages`, keyed by package name (`examples/blog`,
`examples/catalog`). They share the server settings, the snapshot and
`structs`; `pull`, `sync` and `check` work on all of them at once.

```yaml
appwrite: "2.8"
endpoint: https://example.com/v1
project: my-project
database: main
testing: true

packages:
  users_client:
    tables:
      users: {}
  posts_client:
    directory: packages/posts_client   # default: the package name
    tables:
      posts:
        relations:
          user: [name, gender]
      comments: {}
      users:
        client: false
```

- **One project, one spec.** Splitting into packages happens inside it.
  Put tables that are read together and point at each other into one package,
  so they share types; put separate areas into separate packages. One package
  for everything suits an app of three or four tables.
- **`package` and `packages` never go together**, and with `packages` the
  sections `tables`, `buckets`, `vectors`, `auth`, `teams`, `users` and
  `messaging` go under a package, not at the top.
- **With `packages`, describe functions once, at the top**, and name them in
  the packages that call them: `functions: [social_auth]` under the package.
  Only a package that names a function gets its client; a function nobody
  names (started by a schedule or an event) has none, and its own package,
  `check` and `deploy` work all the same. Never add a package only to hold
  functions. A mapping under a package (the function described there) still
  reads, but a function described under two packages is not compared between
  them: move it to the top. See [functions.md](functions.md).
- **A related table must be listed** in the package that reads the relation.
  If it belongs to another package, list it with `client: false`: the
  generator needs its schema for types and gives only its id type, filter
  fields, and a full model if some relation reads it as `all`.
- **Types are per package.** `UserId` of `posts_client` and `UserId` of
  `users_client` are different Dart types; the repository maps between them.
- **Quote numbers YAML would change**: `appwrite: "2.8"` is safe, `2.10`
  would read as `2.1`, `007` as `7`. Ids that read as numbers go in quotes in
  `messaging.topics`. `client: no` is text, not `false`.

## Key reference

### Top level

| Key | Value | Notes |
|---|---|---|
| `appwrite` | `"2.8"` | required; the generator refuses another line |
| `awgen` | a version constraint, such as `^3.1.0` | optional; awgen of another version stops before it reads the rest |
| `endpoint`, `project`, `database` | text | for `pull`, `check`, `sync`; else read from `APPWRITE_ENDPOINT`, `APPWRITE_PROJECT`, `APPWRITE_DATABASE`. Not with `environments` |
| `environments` | `{<name>: {endpoint, project, database}}` | several servers; see [environments](#several-servers-environments) |
| `pullFrom` | environment name | required with `environments`, only with them |
| `snapshot` | path | default `schema.snapshot.json`, relative to the spec |
| `schema` | mapping or path | optional: what the server has to have, for `awgen apply`; see [below](#the-server-in-the-spec-schema) |
| `settings` | mapping or path | optional: how the project is set up (platforms, sign-in, mail, webhooks, providers), for `awgen apply`; see [below](#the-project-in-the-spec-settings) |
| `workspace` | bool | packages are pub workspace members (`resolution: workspace`); see [cli.md](cli.md) |
| `testing` | bool | adds `lib/testing.dart` with `fakePost()`-style builders; see [testing.md](testing.md) |
| `checkValues` | bool, default `false` | writes are checked against `size`, `min`, `max` and the `email`/`url`/`ip` format of their columns before the request: adds `...InvalidValue` to the write families and `invalidValues` to the payloads; see [tables.md](tables.md#values-checked-before-the-request-checkvalues). Not for tables in `uses` of a function |
| `structs` | `{<ClassName>: {<key>: <field>}}` | JSON shapes for `json` columns, function bodies, vector metadata |
| `package` | mapping | the one package of the short form |
| `packages` | `{<package_name>: <package>}` | the long form |
| `tables`, `buckets`, `vectors`, `auth`, `users`, `teams`, `messaging` | sections | the short form only; with `packages` they go under each package |
| `functions` | `{<function_id>: <function>}` | short form: the functions of the one package, each with a client. Long form: every function of the project, described once; a package calls one by naming it, `functions: [<function_id>]` |

Every package needs at least one section. Flutter: `tables`, `buckets`,
`vectors`, `auth`, `messaging` or `functions` (`teams` alone is not enough:
it needs `auth`). `target: server`: `tables`, `buckets`, `vectors`, `users`,
`messaging`, `teams` or `functions`.

### A package

| Key | Short form (`package:`) | Long form (`packages.<name>:`) | Notes |
|---|---|---|---|
| `name` | yes | no (the map key is the name) | lower case, digits, underscores |
| `description` | yes | yes | written into `pubspec.yaml` only when the generator creates it |
| `directory` | yes | yes | relative to the spec; long form default is the package name. Two packages in one directory are rejected |
| `target` | yes | yes | `flutter` (default): package on `appwrite`, Dart `^3.12`. `server`: on `dart_appwrite`, Dart `^3.8`, for functions and backends |
| `workspace`, `testing`, `checkValues` | yes | yes | override the top-level value for this package |
| sections | at the top | `tables`, `buckets`, `vectors`, `auth`, `users`, `teams`, `messaging`, `functions` | |

What `target` changes:

| | `flutter` | `server` |
|---|---|---|
| tables | all single-row operations, `watch`, `live`, `streams`, `liveQueries` | none of `watch`, `live`, `streams`, `liveQueries`; adds `createRows`, `upsertRows`, `updateRows`, `deleteRows`, `permissions` |
| buckets | `watch` allowed | no `watch`; adds `tokens` |
| `auth` | yes | rejected (use `users`) |
| `users` | rejected | `ProjectUsersClient` |
| `teams`, `messaging`, `functions` | account-side clients | API-key clients (`ProjectTeamsClient`, `ProjectMessagingClient`, function client that also deletes executions) |
| `vectors` | collection client | the same client on `dart_appwrite`; text embeddings are server only |

Server code: [server.md](server.md).

### A table (`tables.<table id>`)

| Key | Value | Default | Section |
|---|---|---|---|
| `model` | `Order` | singular of the table id | class names: `OrderDocument`, `OrderId`, `OrderFields` |
| `plural` | `Orders` | the table id | `OrdersClient`, `getOrders` |
| `client` | `false` | `true` | models only, no client |
| `row` | `global` | none | a table of one row: every id parameter defaults to `AppSettingsId('global')` (`getAppSettings()`), the model keeps the table name (`AppSettings`), no `list` and no whole-table watch, operations default to `[get, update]` |
| `operations` | list | get, list, create, update, delete | [operations](#choose-operations) |
| `columns` | list of column keys | all | [columns](#choose-columns) |
| `where` | filters | none | [table where](#rows-the-client-sees-where-of-a-table) |
| `relations` | `{<relation key>: <load>}` | `id` to one, `none` to many | [relations](#what-to-read-from-related-rows-relations) |
| `queries` | `{<methodName>: <query>}` | none | [named queries](#named-queries) |
| `aggregates` | `{<methodName>: <aggregate>}` | none | [aggregates](#aggregates-streams-permissions-files) |
| `streams` | `{<methodName>: {doc, where}}` | none | named Realtime streams, needs `watch` |
| `liveQueries` | `{<methodName>: {doc, where, orderBy, limit}}` | none | named lists that follow the table by themselves, needs `list` and `watch` |
| `permissions` | set name or `{read, update, delete, write}` | caller passes permissions | row permission policy |
| `files` | `{<column>: <bucket id>}` | none | the column gets the bucket's id type |
| `json` | `{<column>: <Struct> or {list: ...}}` | none | [custom types](#custom-column-types-structs-json-convert) |
| `convert` | `{<column>: uri or {type: duration, unit: ...}}` | none | [custom types](#custom-column-types-structs-json-convert) |
| `enums` | `{<column>: {type, import, constants}}` | generated enums | [the app's own enum](#the-apps-own-enum-enums) |

A named query (`queries.<name>`): `doc`, `where`, `orderBy`, `limit`,
`allRows`, `by`, `orCreate`, `model`, `columns`, `relations`.
An aggregate: `doc`, `model`, `select`, `where`, `groupBy`, `having`,
`orderBy`. A stream: `doc`, `where`. A live query: `doc`, `where`,
`orderBy`, `limit`. A relation map: `columns`, `relations`,
`where`, `orderBy`, `limit`.

Keys the reader suggests a replacement for: `filter` → `where`, `as` →
`convert`, `all` (in a query) → `allRows`, `output` (in a package) →
`directory`, `shapes` → `structs`.

## Choose operations

`operations` lists the methods the client needs. Example names for table
`orders`:

| Operation | Generates | Default |
|---|---|---|
| `get` | `getOrder` | yes |
| `list` | `getOrders`, `getAllOrders` (stream of pages) | yes |
| `create` | `createOrder` | yes |
| `update` | `updateOrder` | yes |
| `delete` | `deleteOrder` | yes |
| `upsert` | `upsertOrder` | no |
| `increment`, `decrement` | `incrementOrder`, `decrementOrder` (numeric column, `LimitReached` at a bound) | no |
| `watch` | `watchOrders`, `watchOrder`; Flutter only | no |
| `live` | `liveOrders`, a list that follows the table; needs `list` and `watch`; Flutter only | no |
| `operators` | `OrderOperators` and an `operators` list on `update`, `upsert`, `updateRows` | no |
| `createRows`, `upsertRows`, `updateRows`, `deleteRows` | bulk methods `createOrders`, `upsertOrders`, `updateOrders`, `deleteOrders`; `target: server` only, not on a table with a relationship column | no |
| `permissions` | `getOrderPermissions`, `setOrderPermissions`; `target: server` only | no |

| Spec | Result |
|---|---|
| no `operations` key | the five standard methods |
| `operations: [get, list]` | read-only client: no write methods, payloads or their failures |
| `operations: [get]` plus `queries` | `getOrder` and the named queries; `getOrders` becomes private and is used by the queries |
| `client: false` | models only |

Removing an operation removes its method, payload classes and failure
family, so code that used them stops compiling; that is the intended
signal. Named queries are always generated. What each method does:
[tables.md](tables.md).

## Choose columns

There is no `select` key on a table or query: the column choice is
`columns`. (`select` exists only inside `aggregates`.)

```yaml
users:
  model: Author
  plural: Authors
  columns: [name, bio, social]
  operations: [get, list]
```

| Affects | How |
|---|---|
| row model | only the listed columns and the system fields |
| reads | the server is asked for the listed columns only |
| update payload | only listed columns |
| create payload | only listed columns; every required column must be listed, or drop `create` |
| filters and sorting | not limited: `AuthorFields` and `where` may use any column of the table |
| relations | a relation is read only if its key is in `columns` |

A narrow model also survives columns it does not hold: rows with an empty
required column outside the list still decode. For a different column set on
one query use a [slice](#slices-a-query-with-its-own-model); a column set
cannot be a method parameter, because the result type is fixed at generation.

## Rows the client sees: `where` of a table

A filter every read of this package keeps to, written once
(`examples/catalog`, `products_client`):

```yaml
products:
  operations: [get, list, watch]
  where:
    - is_active == true
    - released_at isNotNull
```

| Call | How the filter applies |
|---|---|
| `getProducts`, `getAllProducts`, named queries, slices, aggregates | sent to the server with the call's filters; `total` counts matching rows only |
| `getProduct`, `by: $id` queries | read with `getRow` (server-cached), checked on the client; a row that does not match is `...NotFound` |
| `watchProducts`, `watchProduct` | checked on the client per event: a row that stops matching arrives as `RowDeleted`, one that starts matching as `RowUpdated` (add it, do not only replace) |
| create, update, delete | not limited; `updateProduct` may return a row the next `getProduct` reports as not found |
| rows reached through a relation | not limited |

- **Convenience, not protection.** The rows still reach anyone the
  permissions let in. Hide data with permissions.
- **Allowed:** constant values only, no `$parameters`; columns of the row
  itself that hold one value. Text, enum, bool, `$id`, file id: `==`, `!=`,
  `in`, `notIn`, `isNull`, `isNotNull`. Number, date: those and `>`, `>=`,
  `<`, `<=`. JSON, `uri`, `duration`: `isNull`, `isNotNull` only. Groups
  `or`/`and` work. Not allowed: arrays, relations, related columns, search,
  `between`, geometry, and `where` on a client with no read operation.
- **`!=` and `notIn` skip empty values.** On an optional column the generator
  adds `isNotNull`, because PostgreSQL and MongoDB disagree about empty
  values. To include them: `or: [mood != sad, mood isNull]`.
- **Text is compared case-sensitively on the client.** MariaDB's default is
  case-insensitive, so a list might find `news` for `kind == News` while a
  read by id says not found. Write the stored value, or use an enum.
- The filter is per package: an admin package for the same table leaves it
  out and sees everything.

## What to read from related rows: `relations`

| Value | Field in the model | Asked from the server |
|---|---|---|
| `id` | `Option<UserId>` / `List<UserId>` | nothing extra for one row; ids for many |
| `none` | no field | nothing |
| `[name, gender]` | `Option<PostUserDocument>` / `List<PostUserDocument>` (id + listed columns) | those columns |
| `all` | `Option<UserDocument>` / `List<UserDocument>` | the whole row |
| a map | see below | |

Default: `id` for a relation to one row, `none` for a relation to many, so a
new relation on the server does not make reads heavier until you opt in. The
setting applies to every read method of the client; writes always take the
related id in the payload, and filters on related columns work in every mode.
`getPost` and `getPosts` share one selection; a different one needs a slice.

**Second level** (a map). Each level gets its own model named by its path:
`posts.user` → `PostUserDocument`, `posts.user.company` →
`PostUserCompanyDocument`; inside a slice it starts from the slice name
(`PostFeedUserDocument`). Under a map, only listed relations are read.

```yaml
relations:
  user:
    columns: [name]          # without it: only the id, and a warning
    relations:
      company: [title]       # none, id, all, list, or a map
```

A column list also takes `$createdAt` and `$updatedAt` of the related row;
its id is always read, and `columns: [$id]` says that nothing else is wanted.

Limits: two levels at most from the row read (the server silently drops the
third, so the generator refuses it); `all` on the second level only for a
table whose own model reads no relations; no relation back to the row being
read (`posts.comments.post`; set `post: none` in `comments.relations` or list
the comment's columns); no `relations` next to `columns: all` or `id`.

**Creating related rows with the row**: `createWith: [comments]` on a table
lists the relationship columns whose new rows its create payload takes
(`newComments: [CommentDraft(...)]`). The table needs `create` or `upsert`;
the related one may have `client: false`, and its required columns must be in
its `columns`. What it does at run time: tables.md, "A row with its new
related rows".

**Narrowing a relation to many rows** (only in a named query that has a
`model`, only at the first level): `where`, `orderBy`, `limit` pick which
related rows come with each row. From `examples/blog`:

```yaml
getPostFeed:
  model: PostFeed
  columns: [title, user, comments]
  relations:
    user: [name]
    comments:
      columns: [text, rating]
      relations: {user: [name]}
      where: [rating >= $minRating]   # becomes a method parameter
      orderBy: [$createdAt: desc]
      limit: 3
  orderBy:
    - views: desc
```

```dart
final feed = await postsClient.getPostFeed(minRating: 4).run();
```

Rules: relation to many rows only; `where` on columns of the related table
and of rows it links to (`user.name`), any operator but `search`, groups
allowed but not around a filter through a relation; `orderBy` on the related
table's own columns, not `random`; `limit` above zero. A `by: $id` slice with
such settings is read through a list filtered by id, because `getRow` takes
none of them. The narrowing also creates index needs on the related table.

## Named queries

The key under `queries` is the method name: `searchPosts` gives
`postsClient.searchPosts(...)`. A filter is `<column> <operator> <value>`;
all filters in `where` must hold.

| Part | Allowed |
|---|---|
| column | a column key, `$id`, `$createdAt`, `$updatedAt`, a related row's column: `customer.name`, `customer.$id` |
| value | `$name`: required parameter, type from the column; `$?name`: optional parameter, `Option<T>`; or a literal: `true`, `42`, `'text'`, `'2026-01-31'` or `'2026-01-31T10:00:00Z'` (UTC when no offset), an enum value unquoted, `[a, b]` for `in`/`notIn` |
| two values | `between`, `notBetween`: `views between $from $to`; distance operators: `location distanceLessThan $point $meters` |
| `orderBy` | `- column` ascending, `- column: desc` (or `asc`), `- random`. Inline: `orderBy: [{views: desc}, name]` |
| `limit` | the default of the method's `limit` parameter (else 25); the caller can still pass one |
| `allRows` | `true` or `{pageSize: 500}`: the method reads every page and returns `List<T>`; one undecodable row fails the whole call. For small tables. Not with `limit` or `by` |
| `by` | read one row: see [below](#one-row-by-a-unique-column-by-orcreate) |
| `doc` | the doc comment; refer to parameters as `[name]` |

Operators by column type (`isNull`, `isNotNull` work on every column):

| Column | Operators | Sort |
|---|---|---|
| text | `==`, `!=`, `in`, `notIn`, `>`, `>=`, `<`, `<=`, `between`, `notBetween`, `startsWith`, `endsWith`, `contains`, `search` and their `not...` forms, `regex` | yes |
| integer, float, date, `duration` | `==`, `!=`, `in`, `notIn`, `>`, `>=`, `<`, `<=`, `between`, `notBetween` | yes |
| `uri` | `==`, `!=`, `in`, `notIn`, the text operators (with `String` values) | yes |
| bool, enum, `$id`, file id | `==`, `!=`, `in`, `notIn` | yes |
| array (also of enums) | `contains`, `notContains`, `containsAny`, `containsAll` | no |
| JSON | `isNull`, `isNotNull` only | no |
| relation | `isNull`, `isNotNull`; compare its columns: `customer.name` | no |
| geometry | `distanceLessThan`, `distanceGreaterThan`, `distanceEqual`, `distanceNotEqual`, `intersects`, `crosses`, `overlaps`, `touches`, `covers`, `spatialEquals` and their `not...` forms; values only as parameters (`Geometry`, distance `double` in metres) | no |

**Groups.** `or` / `and` with at least two filters, nestable:

```yaml
getLikedOrViewedPosts:
  where:
    - or:
        - likes >= $minLikes
        - and:
            - views >= $minViews
            - type == $type
  orderBy:
    - views: desc
```

A filter through a relation (`user.name == $name`) cannot go inside a group:
the server refuses it. Put it next to the group. `user isNull` inside a group
is fine. In Dart the same rule is in the types: `Filter` (any) ⊃
`ColumnFilter` (allowed in `Filter.or`/`Filter.and`) ⊃ `EventFilter` (also in
`watch` methods).

**Optional parameters** (`$?name`) let one query back a screen with optional
filters (`examples/blog`, `searchPosts`):

```yaml
searchPosts:
  where:
    - type == $?type
    - or:
        - title contains $?query
        - body contains $?query
    - $id notIn $?excludeIds
    - user.name == $?authorName
  orderBy:
    - views: desc
```

```dart
// Generated: searchPosts({Option<PostType> type, Option<String> query,
//   Option<List<PostId>> excludeIds, Option<String> authorName, int limit = 25,
//   Option<int> offset, Option<PostId> cursorAfter, Option<PostId> cursorBefore,
//   bool countTotal = true, Option<Duration> cacheFor})
final page = await postsClient
    .searchPosts(type: const Some(PostType.video), excludeIds: Some(seenIds))
    .run();
```

A filter whose parameter is `None` is not sent; a group left with one filter
becomes that filter, an empty group disappears. `between $?from $?to` is sent
only when both are given; mixing `$from` and `$?to` is rejected. One
parameter has one type everywhere and cannot be `$x` in one place and `$?x`
in another. A parameter must not clash with a parameter the method already
has (`$limit`, `$postId` in a `by: $id` query).

**`notIn`** is sent as `and` of `notEqual`s in one condition; an empty list
sends nothing. One condition is at most 4096 characters (about 60 ids of 20
characters); a longer list is refused by the server as `...Rejected`.

**Pagination.** Every list query method takes `limit`, `offset`,
`cursorAfter`, `cursorBefore` (typed ids), `countTotal` and `cacheFor`, and
returns `PartialList<T>` with `nextCursor`, `previousCursor`,
`total: Option<int>`, `items` and `failures`. Paging in Dart:
[tables.md](tables.md).

**Generated shape** (`examples/orders`):

```yaml
getUnpaidOrdersByCustomer:
  doc: Reads the unpaid orders of the customer with [customerId].
  where:
    - isPaid == false
    - customer.$id == $customerId
  orderBy:
    - deliverAt
```

```dart
TaskEither<GetOrdersException, PartialList<OrderDocument>>
getUnpaidOrdersByCustomer({required CustomerId customerId, int limit = 25, ...})
```

Failures of list queries are the list family (`GetOrdersException`).

**Text comparison** (`name between $from $to`) uses the database's collation,
which may order case and alphabets differently from Dart.

## Slices: a query with its own model

A list and a card usually read the same table with different columns. A query
can declare its own model (`examples/blog`):

```yaml
posts:
  queries:
    getPostPreviews:
      model: PostPreview
      columns: [title, views, likes, user]
      relations:
        user: [name]
      orderBy:
        - views: desc
    getPostCard:
      by: $id                       # one row by id
      model: PostCard
      columns: [title, body, views, likes, type, user]
      relations:
        user: [name, gender, bio]
```

```dart
TaskEither<GetPostsException, PartialList<PostPreviewDocument>> getPostPreviews({...})
TaskEither<GetPostException, PostCardDocument> getPostCard({required PostId postId})
```

| Rule | |
|---|---|
| class name | `model` + `Document`; a related row inside: `PostPreviewUserDocument` |
| `columns`, `relations` | same meaning as on the table, for this query only |
| sharing | queries with the same `model` and the same `columns` and `relations` share one class, list or by-id alike |
| same `model`, different shape | rejected |
| `model` without `columns`/`relations` | rejected (it would be the table model) |
| `columns`/`relations` without `model` | rejected (a slice needs a name) |
| `by: $id` | needs `model` (without `orCreate`); no `where`, `orderBy`; failures are the get family (`GetPostException`) |
| filters | any column of the table, independent of the slice |

A slice costs a class and a mapping in the repository: use it when the size
difference matters (long text, nested lists).

## One row by a unique column: `by`, `orCreate`

```yaml
products:
  queries:
    getProductCardBySku:     # examples/catalog
      by: sku
      model: ProductCard
      columns: [title, price]
    getProductByTitle:
      by: [title, currency]  # unique index on the pair
```

```dart
// TaskEither<GetProductsException, Option<ProductCardDocument>>
final card = await productsClient.getProductCardBySku(sku: sku).run();
card.match(
  (failure) => ...,                          // no connection, forbidden, malformed row
  (found) => found.match(() => ..., (card) => ...),  // None: no such row
);
```

| Rule | |
|---|---|
| index | the server must have a unique index on exactly these columns (any order), or the generator stops; create it with `awgen indexes` |
| columns | text, number, date, bool, enum, file id, `uri`, `duration`; not relation, array, JSON, geometry |
| parameters | one required parameter per column, typed from the column |
| `None` | no row, not readable, or excluded by the table `where`: the server does not tell these apart |
| a row that does not decode | `Get...MalformedRow` of the list family, not `None` |
| not allowed with `by` | `where`, `orderBy`, `limit`, `allRows` |
| `model`, `columns`, `relations` | allowed (a slice) |

If the unique index is later dropped on the server, the method returns one of
the matching rows; `check` marks that with `!`.

**Read or create** (`examples/orders`):

```yaml
getOrPlaceOrder:
  by: number
  orCreate: true
getOrSendOrder:
  by: $id                  # the id is known in advance (made on the device)
  orCreate: true
```

```dart
// TaskEither<GetOrCreateOrderException, OrderDocument>
ordersClient.getOrPlaceOrder(payload: payload, ownerId: userId);
ordersClient.getOrSendOrder(orderId: orderId, payload: payload, ownerId: userId);
```

It reads by the `by` values taken from the payload (or by the id); found →
returned untouched, the rest of the payload is not written; not found →
created. Two devices racing get the same row, so the call is safe to repeat
after any failure, `TimedOut` included. Parameters are those of `createOrder`
(payload, permissions or policy ids, id; id required with `by: $id`).
Requirements: `create` in `operations`; no `model`; every `by` column
required or with a default (a unique index lets any number of empty values
through). Failures: `GetOrCreate<Model>Exception`; `UniqueViolation` or
`AlreadyExists` there means the row exists but is not visible to this user or
not inside the table `where`. Not available in `staged(tx)`.
Pass a real id with `by: $id`, never `ID.unique()`: that would create a new
row every time; use `create` for that.

## Aggregates, streams, permissions, files

These are table keys whose Dart side is described elsewhere; the spec shape:

```yaml
users:
  aggregates:
    getUserStats:                    # examples/blog
      model: UserStats
      select:
        count: count(*)
        averageAge: avg(age)
        firstCreatedAt: min($createdAt)
      where:
        - age >= $minAge
    countUsersByGender:
      model: UsersByGender
      groupBy: [gender]
      select: {count: count(*)}
      having:
        - count >= $minCount
      orderBy:
        - count: desc
```

- `select` functions: `count`, `countDistinct`, `sum`, `avg`, `min`, `max`,
  `stddev`, `stddevPop`, `stddevSamp`, `variance`, `varPop`, `varSamp`,
  `bitAnd`, `bitOr`, `bitXor`. `joins` as in named queries (tables.md). `having`: `<result> <operator> <number or $param>`.
  Failures: `Aggregate<Plural>Exception`. JSON columns are refused,
  `convert` columns too; geometry only in `count`. Dart: [tables.md](tables.md).
- `streams` (Flutter, needs `watch`): `{doc, where}` with `$params`; Realtime
  takes only `==`, `!=`, `in`, `notIn`, `isNull`, `isNotNull`, `>`, `>=`, `<`,
  `<=` on single-value columns of the row and `or`/`and` of those; no
  `orderBy`, `limit`, relations or arrays. A stream needs `where`.
  Dart: [realtime.md](realtime.md).
- `liveQueries` (Flutter, needs `list` and `watch`): `{doc, where, orderBy,
  limit}` with `$params`; `where` takes every operator of a named query on the
  row's own columns. No related columns, `random`, `model`, `columns` or
  `joins`; `limit` from 1 to 1000. Dart: [realtime.md](realtime.md).
- `permissions`: `private`, `publicRead`, `usersRead`, `teamRead`, `team`,
  `readOnly`, or `{read, update, delete, write}` with roles such as `owner`,
  `user:$peerId`, `team:$teamId/agent`, `label:moderator`. Write roles
  without a space after `:`. No `create` on a row. Constant team roles must be
  listed in `teams.roles` when the spec has `teams`. Dart:
  [tables.md](tables.md).
- `files: {imageId: images}`: the column holds a file id of a bucket of the
  same package and becomes `PostImageId`. See [storage.md](storage.md).

## Custom column types: `structs`, `json`, `convert`

The server does not know a text column holds JSON or an integer is seconds;
the spec says so, and the generator puts the type into models, payloads and
filters (`examples/leads`):

```yaml
structs:                          # top level, shared by all packages
  LeadContact:
    type: {type: enum, values: [telegram, whatsapp, max], required: true}
    value: string!
    note: string
    default: {type: bool, default: false, name: isDefault}   # key Dart cannot use
  LeadSettings:
    notify: {type: bool, default: true}
    channels: {list: string}
    address: LeadAddress
  LeadAddress:
    city: string!
    postal_code: string           # field postalCode

tables:
  leads:
    json:
      messengers: {list: LeadContact}
      settings: LeadSettings
      labels: {list: string}
    convert:
      website: uri
      callLength: {type: duration, unit: seconds}
```

```dart
lead.messengers;   // Option<List<LeadContact>>
lead.settings;     // Option<LeadSettings>
lead.website;      // Option<Uri>
lead.callLength;   // Duration (required column)

leadsClient.updateLead(
  leadId: lead.id,
  payload: LeadUpdatePayload(
    messengers: Some(Some([
      const LeadContact(type: KnownValue(LeadContactType.telegram), value: '@ann'),
    ])),
    callLength: const Some(Duration(minutes: 3)),
  ),
);
LeadFields.callLength.greaterThan(const Duration(minutes: 1));
LeadFields.website.startsWith('https://');
LeadFields.messengers.isNotNull();
```

Struct fields:

| Written | Dart type | Key absent in JSON |
|---|---|---|
| `string`, `int`, `double`, `bool` | `Option<T>` | `None` |
| `{type: ..., default: x}` | `T` | the default |
| `string!`, `Struct!` (= `required: true`) | `T` | the object does not decode |
| `{type: enum, values: [...]}` | `EnumValue<<Struct><Field>>` | as above per `required`/`default` |
| `{list: string}`, `{list: Struct}` | `List<T>` | empty list |
| `{list: ..., required: true}` | `List<T>` | the object does not decode |
| `Struct` | `Option<Struct>` | `None` |

- `!` only where every stored object has the key, or whole rows stop
  decoding.
- A list takes `required: true`, not `!`. Use it in a route input to tell "no
  list sent" (400 from the router, also for `null`) from an empty list, which
  still passes: refuse it in the route if it is not allowed. In a `json`
  column leave it out, unless every stored object has the key.
- `required` holds wherever the struct is used. If a column and a route input
  share a struct and only the route needs the list, give the input its own
  struct.
- The spec key is the JSON key; the Dart field is its lowerCamelCase. A key
  that cannot be a field (a Dart keyword, starts with a digit, `copyWith`,
  `toMap`) needs `name:`; without it the spec is rejected.
- A struct enum is written back as `EnumValue`, so a value this build does not
  know survives a write. Set one with `KnownValue(...)`.
- Unknown JSON keys are kept in `unknownKeys` and written back; `copyWith`
  carries them, a freshly built object has none.
- A struct must be used by a column, a function route or vector metadata;
  no self-nesting; the name must not clash with a generated or core class
  (`Option`, `Duration`, a model).

`json` columns: plain text columns only (not arrays, enums, `files` columns, or
columns with a server default). A write replaces the whole JSON; read, change
a copy with `copyWith`, write. Undecodable JSON (not JSON, empty string, list
for an object, missing required key) makes the row malformed
(`...MalformedRow`, a `PartialList.failures` entry, `WatchMalformed`).
`Some([])` writes `"[]"`, `None` writes `null`. Filters: `isNull`/`isNotNull`
only. The server does not validate the content and `check` cannot see it;
roll out readers of a new shape before writers.

`convert`:

| Written | Column | Dart | Filters |
|---|---|---|---|
| `uri` | text | `Uri` | equality by `Uri`; text operators by `String`; sort |
| `{type: duration, unit: ...}` | integer | `Duration` | all comparisons, `between`, sort |

`unit` is required: `milliseconds`, `seconds`, `minutes`, `hours`, `days`.
Sub-unit parts are truncated (119 s in a minutes column is 1). A `duration`
column has no `increment`/`decrement` or aggregates. A column with a server
default cannot take `json` or `uri` (`duration` can). Values of these types
cannot be written as literals in the spec: use a parameter
(`website == $site`). The `Uri` and `Duration` mappers are global in
`dart_mappable`; an app mapper for them changes how generated models read.

### The app's own enum: `enums`

An enum column (one value or an array) read as an enum the application
declares, in place of a generated one:

```yaml
tables:
  orders:
    enums:
      status:
        type: OrderStatus
        import: package:orders_domain/orders_domain.dart   # package: only
      services:
        type: OrderService
        import: package:orders_domain/orders_domain.dart
        constants: {gift-wrap: wrapping}   # server value: constant, only where the name differs
```

- Reads give `EnumValue<OrderStatus>`, with `UnknownValue` for a value the
  enum has no constant for. Payloads, filters and query parameters take
  `OrderStatus`. The enum is not a `ServerEnum`: it has no `.value`, and
  `EnumValue.raw` does not apply. Use `OrderStatusValues.valueOf(status)`.
- The package exports the enum and `OrderStatusValues`, whose exhaustive
  `switch` is the check: after `generate` the package does not compile when
  the enum and the column have parted. Fix the enum, the column or
  `constants`, never the generated file.
- The enum may have `@MappableEnum` or not. Its own mapper and
  `@MappableValue` are not used: server values come from `OrderStatusValues`.
- The package of the enum must be in `dependencies` of the generated
  `pubspec.yaml` (the first one gets `any`: replace it with `path:`, or keep
  it in a pub workspace). For a server or function package it needs Dart
  `^3.8` and no Flutter.
- The same enum may serve several columns only with equal values and
  `constants`. Only table columns: enums of `structs`, `prefs` and routes are
  generated as before.

## Indexes for queries

The generator knows every query of the spec and the indexes in the snapshot,
so it warns before the app is slow or refused:

| Query | No suitable index in the snapshot |
|---|---|
| `search`, `notSearch` | error: needs a `fulltext` index on exactly that column |
| `by` | error: needs a unique index on exactly those columns |
| other `where`, `orderBy`, aggregate `where` | warning; with `--strict`, error and nothing written |

Workflow: add the query to the spec, run `awgen indexes` (writes to the
server, asks first; see [cli.md](cli.md)), then `awgen sync` to take the new
indexes into the snapshot.

Which index a query needs: first the columns with one value (`==`, `in`,
`isNull`), then the sort; without a sort, the range column (`>`, `between`).
An existing index also fits with extra trailing columns, `==` columns in
another order, or the whole sort reversed; a unique index whose columns are
all `==` always fits. `$?` filters and `or` branches count only when nothing
else narrows the rows; each `or` branch needs its own index. `$id`,
`$createdAt`, `$updatedAt` and every relationship are indexed by the server.
No index is proposed for
`!=`, `notIn`, `isNotNull`, `contains`, `startsWith`, `endsWith`, `regex`,
`random`, arrays, columns over 767 characters, or geometry. The table `where`
and filters passed at run time to `getOrders(where: ...)` are not counted.
A table of twenty rows does not need an index; leaving the warning is fine.

A filter through a relation (`user.$id == $userId`, `user.name == $name`)
is checked as the same filter on the **related** table, and asks nothing of
the table queried:

| Filter on `posts` | Index the generator wants |
|---|---|
| `user.$id == $userId` (manyToOne, the key stored on `posts`) | none: `$id` of `users` is indexed by the server, and the relationship column of `posts` has the server's own index (no other index can include it) |
| `user.name == $name` | an index on `users.name`, as `name == $name` on `users` would |
| `user.$id == $userId` plus `orderBy: views` | none: once a query filters through a relation, no index of `posts` is proposed for its other filters or its sort |

So `getPostsByUser` (`user.$id == $userId`, `orderBy: views desc`) in
`examples/blog` gets no index warning. `awgen indexes` creates only what the
warnings list (cli.md).

## A required column added to a table with rows

Appwrite does not fill a required column in rows that existed before it was
added or made required. The model's field is non-optional, so those rows do
not decode: lists put them in `PartialList.failures`, a read by id returns
`...MalformedRow`. The generator does not hide this and the spec has no key
for it. `pull`, `check` and `sync` warn and go on:

```text
Warning: Column `users.inn_number` is required, but some rows have no value in
it. Those rows will not decode into the model and will be reported as failures.
Fill the column in, or make it optional on the server.
```

Normal runs check only columns that became required since the last snapshot;
the first `pull` checks none; `--data` checks all (one query per column,
needs `rows.read`). The fix is on the server: fill the rows, or make the
column optional and `sync` (the field becomes `Option`). A narrower `columns`
list that leaves the column out is a workaround for one package only.

## A new enum value on the server

A generated package knows the values in its snapshot. Reads return
`EnumValue<T>`: `KnownValue(value)` or `UnknownValue(raw)`, so a newer value
does not break decoding.

```dart
final label = switch (post.type) {
  KnownValue(value: PostType.text) => 'Text',
  KnownValue(value: PostType.image) => 'Image',
  KnownValue(value: PostType.video) => 'Video',
  UnknownValue(:final raw) => 'Update the app ($raw)',
};
final type = post.type.known.getOrElse(() => PostType.text);
final visible = page.items.where((post) => post.unknownValues.isEmpty);
```

- `EnumValue` wherever a value comes from the server (models, slices, related
  columns, events, aggregate groups); the plain enum wherever it goes to the
  server (payloads, `PostFields.type.equal(...)`, query parameters and
  literals). Arrays of enums, JSON and account prefs are written whole, so
  their payloads take `EnumValue` too:
  `services: Some([...order.services, const KnownValue(OrderService.express)])`.
- `post.type == PostType.text` compiles and is always false; compare with
  `const KnownValue(PostType.text)` or `switch`. `expect(post.type,
  PostType.text)` silently fails.
- The client observer reports each unknown value (`onUnknownValue`); see
  [errors.md](errors.md).
- Enum constants: `in-progress` → `inProgress`, `in_progress` → `inProgress2`,
  an unusable value → `empty`. An array column `services` gets enum
  `OrderService` (singular).
- An app class with `@MappableClass` that stores a generated enum lists
  `ServerEnumMapper<PostType>(PostType.values)` (and `EnumValueMapper()` for
  `EnumValue`) in `includeCustomMappers`.

Rolling out a new value: (1) make sure released builds handle `UnknownValue`
acceptably; (2) add the value on the server, `awgen sync`, handle the new
constant (the exhaustive `switch` stops compiling where needed), release;
(3) only then let admin tools, functions and other clients write it. Removing
a value goes the other way; a rename is an add plus a remove.

## One table in several packages

A table may appear in several packages, each with its own operations,
columns and queries; the snapshot holds its schema once (`examples/blog`):

```yaml
packages:
  users_client:
    tables:
      users: {}                # full UsersClient
  posts_client:
    tables:
      posts: {}
      users:
        model: Author          # AuthorsClient, AuthorDocument
        plural: Authors
        columns: [name, bio, social]
        operations: [get, list]
```

`model` and `plural` keep the names apart so both packages can be imported
together. Do this when another area needs a narrow view with its own meaning;
if it needs the same data, keep one client and combine in the repository.
The same works across targets: `examples/catalog` has `products` in both
`products_client` (Flutter) and `products_server` (`target: server`).

## Several servers: `environments`

A client is generated from one server's schema and runs against all of them.
Name the servers in the spec so `check` can say before a release that prod
lacks a column the client reads:

```yaml
appwrite: "2.8"
environments:
  dev:  {endpoint: https://dev.example.com/v1, project: shop-dev, database: main}
  prod: {endpoint: https://example.com/v1,     project: shop,     database: main}
pullFrom: dev
snapshot: schema.snapshot.json
```

- Replaces top-level `endpoint`, `project`, `database`; they never go
  together. `pullFrom` is required with `environments` and only with them.
- Environment names: lower-case letters, digits, underscores; `all` is
  reserved. Each needs `endpoint` and `project`, and `database` when the spec
  has tables.
- One snapshot, from `pullFrom`. `pull`/`sync` take no `--env`; `check`
  compares every environment (or `--env <name>`); `indexes` and `deploy`
  require `--env <name>`.
- The key of `prod` is read from `APPWRITE_API_KEY_PROD` only; plain
  `APPWRITE_API_KEY` and `APPWRITE_ENDPOINT`/`_PROJECT`/`_DATABASE` are not
  read for such a spec. Details: [cli.md](cli.md).
- The app chooses the environment at run time from the generated
  `package:<client>/project.dart` (not exported by the package's barrel):

```dart
import 'package:shop_client/project.dart';

final server = isProduction ? AppwriteServer.prod : AppwriteServer.dev;
final client = Client().setEndpoint(server.endpoint).setProject(server.projectId);
final orders = OrdersClient(tablesDB: TablesDB(client), databaseId: server.databaseId);
```

- With one server at the top of the spec the file has
  `AppwriteProject.endpoint`, `.projectId`, `.databaseId` instead: the ones
  the spec names.
- `databaseId:` of a table client is optional when the spec names one
  database, or the same in every environment; otherwise it is required. The
  package of a function has no such file and takes the database from its
  variables.

### A new table: the test server first, then production

`pullFrom` names the **test** environment when its tables are those of
production but for the new one. When they differ, `pullFrom` stays on
production and the new table is described in `schema`: `generate` takes it from
there until production has it (see [the server in the
spec](#the-server-in-the-spec-schema)). Without `schema` that does not
work: `generate` would not know the table until production has it.

```bash
# the table is in `schema` and under `tables` of the package
awgen apply --dry-run --env dev
awgen apply --env dev          # updates the snapshot too: dev is `pullFrom`
awgen generate
# write and test the app against dev
awgen check --env prod         # what production still lacks
awgen apply --dry-run --env prod
awgen apply --env prod         # before the app is released; the user's go-ahead
awgen check
```

Without `schema`: create the table in the console of dev, `awgen sync`, later
repeat it in the console of prod until `check --env prod` is clean. In the
release CI: `awgen check --env prod --breaking`.

### App and functions in two repositories

Still one spec: two specs of one server drift apart. Keep the spec, the
snapshot and the schema in the repository the server is changed from (usually
the one of the functions: a function's `package` is generated next to its
code). Generate **all** packages there and commit them. The other repository
depends on the client package, with no spec, generator or key of its own:

```yaml
dependencies:
  orders_client:
    git: {url: https://github.com/acme/backend.git, path: packages/orders_client, ref: 4f1c2ab}
```

`ref` is a commit or a tag, not a branch. While both sides change, use an
uncommitted `pubspec_overrides.yaml` with `path:`.

## The server in the spec: `schema`

Optional. Tables, columns, indexes, permissions, buckets and vector collections the server has to
have; `awgen apply` makes it so ([cli.md](cli.md#apply-and-the-schema-in-the-spec)).
Packages are still generated from the snapshot. Inline, or a path:
`schema: schema.yaml`.

```yaml
schema:
  tables:
    posts:
      permissions: {read: [any], create: [users]}
      rowSecurity: true
      columns:
        title: varchar(255)                  # required
        body: mediumtext?                    # may have no value
        tags: varchar(32)[]?                 # a list
        views: {type: integer?, min: 0, default: 0}
        kind: {type: enum, values: [text, image]}
        imageId: {type: varchar(36)?, file: images}
        website: {type: url?, convert: uri}
        author: {relation: users, kind: manyToOne, onDelete: setNull}
      indexes:
        - unique: [title]
    users:
      columns: {name: varchar(255)}
  buckets:
    images: {maximumFileSize: 10MB, allowedFileExtensions: [jpg, png]}
  vectors:
    search:                                  # id of the VectorsDB database
      collections:
        hints: {dimension: 768, permissions: {read: [any]}, indexes: [hnsw_cosine]}
```

- Types: `varchar(n)`, `string(n)`, `text`, `mediumtext`, `longtext`,
  `integer`, `bigint`, `double`, `boolean`, `datetime`, `email`, `url`, `ip`,
  `enum`, `point`, `linestring`, `polygon`; then `[]`, then `?`. Inside `{}`
  quote a type with `[]`: `{type: "varchar(32)[]"}`.
- Full form: `type`, `values`, `min`, `max`, `default` (only with `?`, not
  for a list), `encrypt`, `description`, `renamedFrom`.
- A relationship is written on one side: `relation`, `kind`, `onDelete`
  (default `restrict`), `twoWay: <key on the other side>`. A table pointing
  at itself: `oneToMany` or `manyToMany` only, the server cannot create the
  other two; write `children: {relation: t, kind: oneToMany, twoWay: parent}`.
- `file`, `json`, `convert` at a column go to every package with the table.
  Repeating the same in a package is a warning, something else an error.
- Indexes for the queries of the spec are not written here: `apply` derives
  them (`queryIndexes: false` keeps only those `by` and `search` need).
  Written ones: `a`, `[a, b desc]`, `{unique: [..]}`, `{fulltext: [..]}`,
  `{spatial: [..]}`, `{trigram: [..]}`, or
  `{columns: [..], type: key, lengths: [..], name: ..}`.
- Permissions: `read`, `create`, `update`, `delete`, no `write`. What is left
  out (`permissions`, `rowSecurity`, `enabled`, a bucket setting) stays as it
  is on the server; `permissions: {}` is none.
- List every column of a table: one that is missing is shown as to delete.
  The same for `indexes`, of a table and of a vector collection: the list is
  complete, also when the key is left out. An index of the server that is not
  written and serves no query is shown as to delete (`--allow-delete`).
- **A new table**: write it in `schema` and, if it gets a client, under
  `tables` of the package (or `uses` of a function), in one edit, then
  `generate`. What the snapshot does not have at all is generated from the
  `schema`, with the warning `not in the schema snapshot, so taken from the
  `schema` of the spec: ...`. The same for a new bucket and a new vector
  collection. The code does not work with a server until `apply` has run
  there; then `generate` again. Write `maximumFileSize` of a new bucket: the
  server sets one of its own otherwise, and the client changes after `apply`.
- A table the snapshot has is generated from the snapshot, whatever the schema
  says: a new **column** reaches the client only after `apply`.
- A table that a table of a package points at, or gets a `twoWay` key from,
  has to be under `tables` of that package too (`client: false` is enough),
  or `apply` stops with `Column ... points at table ..., which is not in the
  spec`.
- `renamedFrom` may stay after the rename is made: `apply` then does nothing.
  Remove it when every environment has the new key.
- A separate `schema.yaml` gets the editor's hints from the first line
  `# $schema: ./appwrite_typed.schema.json#/$defs/schema`.
- Vector collections: `dimension` (required, up to 16000) is that of the
  embedding model; also `name`, `description`, `enabled`, `permissions`,
  `documentSecurity`. Indexes: `hnsw_cosine`, `hnsw_dot`, `hnsw_euclidean` for
  the measure `nearest` is called with (not derived, and only up to 2000
  numbers), `$createdAt`, `"$updatedAt desc"`, or
  `{type: unique, attributes: [metadata], name: ..}`. The one of the metadata
  is made by the server. Another `dimension` makes the collection anew, empty,
  only with `--allow-delete`.
- Not in it: functions; project settings are in
  [`settings`](#the-project-in-the-spec-settings).

Do not add `schema` unasked to a spec whose tables are kept in the console;
`awgen pull --schema` writes it when the user wants it. Do not write a table
or collection that is already on the server from memory either: the command
takes it from the server (`--add <id>` for one more). It writes every table
and bucket of the server, and the vector collections the packages name; the
other collections it only names (`--add <database>/<collection>` takes one).
Delete from the file a table this app does not own: `apply` never touches
what the schema lacks.

A table, bucket or vector collection that is in the schema and not applied
yet is left whole by `pull`, `sync` and `pull --schema`. A column or an index
that is written for a table the server already has, and not applied yet, is
taken out of the schema by `pull --schema`, which takes what the server has
(`pull` and `sync` leave it): run `apply` before `pull --schema`.

## The project in the spec: `settings`

Optional. How the project is set up; `awgen apply` makes it so
([cli.md](cli.md#settings-of-the-project)). Inline, or a path:
`settings: settings.yaml`. What is not written is not touched.

```yaml
settings:
  platforms:
    web: {dev: [localhost], prod: [app.example.com]}
    android: {id: com.example.app, name: App}
  auth:
    methods: {email-password: true, phone: false}
    oauth2:
      google: {clientId: {env: GOOGLE_ID}, clientSecret: {env: GOOGLE_SECRET}}
      github: false
    policies: {session-limit: 5, password-strength: {min: 10}}
    mockPhones: {"+15005550100": "123456"}
  mail:
    smtp: {host: smtp.example.com, port: 587, secure: tls, username: u, password: {env: SMTP_PASSWORD}, senderEmail: a@example.com}
    templates: {verification: {en: {subject: Hello, message: {file: verify.html}}}}
  variables: {MODE: {dev: debug, prod: release}, PAY_KEY: {env: PAY_KEY}}
  webhooks:
    orders: {url: https://example.com/h, events: [users.*.create], secret: {env: HOOK}}
  domains:
    api.example.com: {type: api}
    fn.example.com: {type: function, function: orders}
    old.example.com: {type: redirect, url: https://example.com, statusCode: 301, site: web}
  messaging:
    providers: {mail: {type: resend, apiKey: {env: RESEND}, fromEmail: a@example.com}}
    topics: {news: {name: News}}
  teams: {admins: Admins}
  monitors:
    traffic: network.outbound > 5GB
    errors: {when: executions > 1000, function: orders, severity: critical}
  api: {protocols: {graphql: false}}
  keys: {backend: {scopes: [users.read]}}
```

- Also: `project.labels`, `project.prefs` (any JSON), `api.services`,
  `videoProfiles`, `platforms.apple`, `.linux`, `.windows`. Every name and
  field is as the API has it. `$defs.settings` of the project's
  `appwrite_typed.schema.json` lists them all (search it for one name, do not
  read it whole), and a wrong one is an error that lists the known ones.
- `generate` validates `settings` too, without a server: the way to check
  what you wrote. It does not tell that a field needed to make something new
  is missing (`url` of a webhook); `apply --dry-run` does.
- **A secret is written only as `{env: NAME}`**; as text it is an error. Any
  other value may be `{env: NAME}` too. With environments `NAME_<ENV>` is
  read first, then `NAME`. A variable that is not set stops `apply` before
  anything is changed (`... is read from `NAME`, which is not set`, exit 2),
  a secret's only when the secret is really sent. `check` and
  `apply --dry-run` go on without it and say `Not compared: ...`.
- `{dev: ..., prod: ...}` gives each environment its own; one that is left
  out is not touched there. It stands in place of one value, or of a whole
  list of `platforms.<kind>`, `auth.mockPhones` and `domains`.
- An entry of the other lists (a webhook, a variable, a provider, a topic, a
  monitor) is for one environment alone when every value of it is written
  for that one: `crm: {url: {prod: ...}, events: {prod: [...]}}`. On the
  others it is not a part of the settings: not made there, and one the
  server has under this id is shown as to delete, as anything a complete
  list lacks. A single plain value puts the entry on every environment.
- `{file: path}` reads a text from a file, relative to the spec. The file has
  to be there: every command that reads the spec opens it.
- Row events of a webhook: `databases.<database>.tables.<table>.rows.*.create`
  (`update`, `delete`), see [functions.md](functions.md).
- **A written list is complete**: `platforms.<kind>`, `auth.mockPhones`,
  `variables`, `webhooks`, `domains`, `messaging.providers`,
  `messaging.topics`, `videoProfiles`, `monitors`. What the server has besides is shown
  as to delete. `{}` or `[]` is an empty list, a key with nothing under it is
  not written at all.
- A project variable from `{env: ...}` is a secret one unless `secret: false`.
- `teams` holds ids and names only; no team is ever deleted. `keys` are
  changed, never created or deleted: a key is made in the console.
- `monitors` are those of usage: `when` is a metric, `>`, `>=`, `<` or `<=`
  and a number (sizes take `5GB`, `1GiB`), for the whole project or for one
  `database`, `bucket`, `function` or `site`, which has to be there already.
  `window` (over how long the metric is counted, 3600 when left out) and
  `cooldown` are in seconds, `notify` holds `owner` and `developer` (`owner`
  when left out), `severity` is `info`, `warning`, `error` or `critical`. A
  metric that is not known is an error that lists all 37. An escalation is made in the console and named in
  `escalationId`.
- Not there: escalations, alerts, and what only Appwrite Cloud has
  (`auth.ldap`, `auth.oauth2Server`, `waf`, `backups`, `dns`, `analytics`).

A separate `settings.yaml` gets the editor's hints from the first line
`# $schema: ./appwrite_typed.schema.json#/$defs/settings`.

Do not add `settings` unasked to a spec whose project is kept in the console.

## Other sections, in brief

Each has its own reference; the spec shape lives there.

| Section | Where | Summary |
|---|---|---|
| `buckets` | package | `{<bucket id>: {model, plural, operations, permissions}}`; operations `upload`, `get`, `list`, `update`, `delete`, `download`, `view`, `preview`, `watch` (Flutter), `tokens` (server); default upload, get, list, delete, download. Settings come from the server into the snapshot. [storage.md](storage.md) |
| `vectors` | package | `{<collection id>: {database, metadata: <Struct>, model}}`; dimension from the snapshot. [vectors.md](vectors.md) |
| `auth` | Flutter package | `methods`, `features`, `labels`, `prefs`; nothing pulled from the server. [auth.md](auth.md) |
| `users` | server package | `labels`, `prefs` → `ProjectUsersClient`. [server.md](server.md) |
| `teams` | package | `roles`, `prefs`; Flutter needs `auth` in the same package. [teams.md](teams.md) |
| `messaging` | package | `topics` (ids as text; required for Flutter, optional on a server), `push` kinds → `PushData`. [messaging.md](messaging.md) |
| `functions` | package | `{<function id>: {name, routes, package, env, logRequests, uses, deploy}}`; nothing pulled. [functions.md](functions.md) |
| `structs` | top level | see [custom types](#custom-column-types-structs-json-convert) |

## How spec errors look

```text
appwrite_typed.yaml:6:5: Table `orders`: unknown key `querys`. Known keys: aggregates, client, columns, convert, createWith, enums, files, json, liveQueries, model, operations, permissions, plural, queries, relations, row, streams, where.
  ╷
6 │     querys: {}
  │     ^^^^^^
  ╵
Did you mean `queries`?
```

All independent errors are printed in one run, in file order, exit code 2.
Two passes: first the spec itself (shapes, keys, rules), then against the
snapshot (columns, relations, filters); the second runs only when the first
is clean, so fixing one batch can reveal the next. Within one unit (a query,
a table setting) only the first error shows. Non-YAML gives one error at the
point parsing stopped.

## What the generator rejects

| Situation | What to do |
|---|---|
| spec line differs from the generator, or the snapshot's line from the spec | use the generator of that line; pull again |
| table of the spec not in the snapshot | `awgen pull` / `sync` |
| table or bucket of the spec not on the `pullFrom` server | `pull` writes nothing and names them; create on the server or remove from the spec |
| `environments` without `pullFrom`, with top-level `endpoint`/`project`/`database`, or without `database` while there are tables | fix as the message says |
| `package` and `packages` together; two packages in one `directory`; a package with no section | keep one form; separate directories; add a section |
| a package lists a function the top-level `functions` does not describe, or one without `routes`; a function described both at the top and under a package | describe it once at the top; leave a function without routes out of the packages |
| `target` other than `flutter`/`server` | fix the value |
| unknown key anywhere | a typo; the message suggests the key |
| wrong value shape (list for a table, number for text) | fix as the message says |
| relation to a table not in the package | add it, with `client: false` if another package owns it |
| third relation level (also via `all`); relation back to the row read | see [relations](#what-to-read-from-related-rows-relations) |
| `where`/`orderBy`/`limit` on a relation to one row, on level two, outside a sliced query; filter through two relations; `search`; `random` | see [narrowing](#what-to-read-from-related-rows-relations) |
| `by` without a unique index; `search` without a `fulltext` index | `awgen indexes`, then `awgen sync`; or read with a list |
| `search` on a related row's column | the server searches only the table's own columns; search in that table's client |
| `orCreate` without `by`, without `create`, with `model`, or with an optional `by` column | see [`orCreate`](#one-row-by-a-unique-column-by-orcreate) |
| operator not valid for the column type; sort by array or relation | use an operator from the message |
| query parameter clashing with an existing method parameter (`$limit`) | rename it |
| table `where` with a parameter, relation, array, search or `between`; `where` on a write-only client | see [table where](#rows-the-client-sees-where-of-a-table) |
| `streams` with an operator Realtime does not take, a relation or array column, a filter through a relation; a stream without `where` or without `watch` | see [realtime.md](realtime.md) |
| `live` or `liveQueries` without `list` or `watch`, on a `row:` table; a live query with a random order, a related column, a model of its own, a `limit` outside 1 to 1000 | see [realtime.md](realtime.md) |
| geometry in `orderBy`, `by`, table or stream `where`, aggregates other than `count`, `groupBy`; geometry literal | pass it as a parameter |
| `json`/`convert` on a wrong column type, array, `files` column, or a column with a default (except `duration`) | remove the key or change the column |
| JSON column compared, sorted or aggregated; `convert` column aggregated; `Uri`/`Duration` literal in the spec | `isNull`/`isNotNull` only for JSON; pass values as parameters |
| struct used by nothing, nested in itself, or referring to an unknown struct | fix `structs` |
| `createRows`, `upsertRows`, `updateRows`, `deleteRows` or `permissions` operations outside `target: server`; bulk operations on a table with a relationship column | move to a server package; drop bulk operations on tables with relations |
| `auth`, table `watch`/`live`/`streams`/`liveQueries` or bucket `watch` in a server package; `users` or bucket `tokens` in a Flutter package | move to a package of the right target |
| two tables generating the same failure type name (e.g. a table whose `model` makes `<Model>Permissions` collide with another table's names) | change `model`/`plural` |
| `messaging` without topics, a repeated topic, a numeric id unquoted, two topics with one Dart name | fix `topics` |
| function errors (`uses` without `package`, Dart runtime below 3.8, `appwrite-typed-auth` as an id, ...) | see [functions.md](functions.md) |

## Not supported / limits

- Editing generated files: every `generate` rewrites `lib/`. Change the spec.
- Choosing columns per call: the result type is fixed at generation; declare
  a slice.
- Creating tables, columns or buckets from a spec without `schema`: such a
  spec only reads the server. Do it in the console, then `pull`; with
  [`schema`](#the-server-in-the-spec-schema), write it there and `awgen apply`.
- Relations deeper than two levels; sorting by a related column; narrowing a
  relation to one row.
- Filtering inside JSON; arrays, free-key maps, discriminated unions,
  `datetime` and `uri` inside structs.
- Table `where` with parameters or "now"; put user-chosen filters in a named
  query, where they add to the table `where`.
- Geometry sorting by distance (not done by the server).
- A per-package override of the snapshot: one snapshot per spec.

## See also

- [cli.md](cli.md): running `generate`, `pull`, `sync`, `check`, `indexes`.
- [tables.md](tables.md): the generated table API, pages, writes, operators,
  permissions, transactions.
- [realtime.md](realtime.md), [storage.md](storage.md),
  [vectors.md](vectors.md), [auth.md](auth.md), [teams.md](teams.md),
  [messaging.md](messaging.md), [functions.md](functions.md),
  [server.md](server.md), [errors.md](errors.md), [limits.md](limits.md).
- README sections «Формат спеки», «Выбор операций», «Один проект — одна
  спека», «Выбор колонок», «Какие строки видит клиент: `where` таблицы»,
  «Срезы: своя модель у именованного запроса», «Что читать у связанной
  строки», «Свои типы колонок», «Именованные запросы», «Индексы под запросы»,
  «Новое значение enum на сервере», «Что генератор отклоняет».
- Examples: `examples/blog/appwrite_typed.yaml` (the fullest; its `schema`
  and `settings` are in `schema.yaml` and `settings.yaml` beside it),
  `examples/catalog`, `examples/orders`, `examples/leads`, `examples/reports`.

<!-- app-names: ClassName GetOrCreate PostUserCompanyDocument -->
