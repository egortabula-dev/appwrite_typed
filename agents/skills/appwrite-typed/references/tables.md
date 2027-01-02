# Tables

How to read and write rows through a client that appwrite_typed generated for
a table: models and ids, the CRUD methods and the other operations a spec can
switch on, typed filters and column operators, named queries, paging, row
permissions, relationships, aggregations, transactions and the server-only
operations on many rows. Read it whenever the code calls a generated
`<Table>sClient` (Flutter, `appwrite_typed`) or its server twin
(`target: server`, `appwrite_typed_server`). Realtime streams of a table
(`watch`, `live`, `streams`, `liveQueries`) are in [realtime.md](realtime.md).

Names below come from the generated examples: `PostsClient`
(`examples/blog/posts_client`), `OrdersClient` (`examples/orders/orders_client`),
`ProductsClient` (`examples/catalog/products_client` and
`examples/catalog/products_server`), `LeadsClient` (`examples/leads/leads_client`).
For a table `orders` read `Order`/`Orders` wherever these say `Post`/`Posts`.

## Contents

- Create the client
- What a table generates: models, ids, fields
- Choose the operations in the spec
- Read one row
- Read a page, filter, sort
- Typed filters reference
- Paging: cursors and every page
- Named queries
- One row by a unique column: `by`
- Read or create: `orCreate`
- Slices: a model of its own for a query
- Relationships: reading related rows, writing related ids
- The table's own `where`
- Create, update, upsert, delete
- Values checked before the request: `checkValues`
- Counters: `increment` / `decrement`
- Atomic column operators
- Row permissions
- Aggregations
- Transactions
- Server only: many rows in one request
- Server only: replace the permissions of a row
- Enum values the build does not know
- JSON and converted columns
- Failures common to every call
- Not supported / limits
- See also

## Create the client

Flutter (`package:appwrite`, `appwrite_typed`):

```dart
final posts = PostsClient(
  tablesDB: TablesDB(client),
  databaseId: 'production',              // optional when the spec names one database
  realtime: Realtime(client),            // only when the table has `watch`
  observer: Some(LineObserver(log)),     // optional
  timeout: const Some(Duration(seconds: 30)), // default: defaultCallTimeout (30 s); None waits forever
  retry: const Some(RetryPolicy(attempts: 3)), // optional; repeats reads only
);
```

Server (`target: server`, `package:dart_appwrite`, `appwrite_typed_server`,
Dart `^3.8`): same models, failures, filters, queries and aggregations; the
constructor takes ordinary named parameters and has no `realtime`.

```dart
final products = ProductsClient(
  tablesDB: TablesDB(server.client),     // the function's API key
  databaseId: 'production',
  bulkBatchSize: defaultBulkBatchSize,   // only with createRows/upsertRows; 100
  observer: Some(LineObserver(context.log)),
);
// Acting as the caller instead: server.asUser.map(TablesDB.new) -> Option<TablesDB>
```

Whose rights a call uses is decided by the `TablesDB` passed in, not by the
client.

## What a table generates: models, ids, fields

For `posts` (package `posts_client`), in `lib/src/models/`:

| Class | What it is |
|---|---|
| `PostId` | `extension type const PostId(String value)`. Every id is its own type, so a `PostId` cannot go where a `CommentId` is expected. Wrap a raw string with `PostId('...')` |
| `PostDocument` | the row as read: `id`, `createdAt`, `updatedAt`, then the columns. Required column → `T`; optional → `Option<T>`; array → `List<T>` (empty when absent); enum → `EnumValue<PostType>`; relation → `Option<PostUserDocument>` / `List<...>` (see Relationships) |
| `PostCreatePayload` | columns for create and upsert: required columns are required parameters, optional ones `Option<T>` |
| `PostUpdatePayload` | every column `Option`: `None` = do not touch. An optional column is `Option<Option<T>>`: `Some(None())` clears it, `Some(Some(v))` sets it |
| `PostFields` | typed column references for filters and sorting (`PostFields.views`, `PostFields.id`, `PostFields.createdAt`) |
| `PostOperators` | only with `operators` in the spec: atomic changes per column |
| `PostEventDocument` | only with `watch` and relation columns: the row of a Realtime event, without relations |
| `PostType` | a generated enum of a column; constants follow the server values |
| `ProductDraft` | server only, with `createRows`/`upsertRows` (`<Model>Draft`; from `examples/catalog/products_server`): one row of a bulk write |

`testing: true` in the spec adds `lib/testing.dart` with `fakePost(...)`,
`fakePostPreview(...)`, `fakePostEvent(...)` and so on for tests (see
testing.md).

`columns: [...]` on the table narrows the model, the payloads and the
server-side select to those columns (all required ones must be among them for
create). Filters may still use any column of the table.

## Choose the operations in the spec

```yaml
tables:
  posts:
    operations: [get, list, create, update, upsert, increment, decrement, delete, watch, operators]
```

| Operation | Methods | Default |
|---|---|---|
| `get` | `getPost` | yes |
| `list` | `getPosts`, `getAllPosts` | yes |
| `create` | `createPost` | yes |
| `update` | `updatePost` | yes |
| `delete` | `deletePost` | yes |
| `upsert` | `upsertPost` | no |
| `increment`, `decrement` | `incrementPost`, `decrementPost` | no |
| `watch` | `watchPosts`, `watchPost` (realtime.md) | no, Flutter only |
| `live` | `livePosts`: a list that follows the table by itself (realtime.md); needs `list` and `watch` | no, Flutter only |
| `operators` | `operators:` parameter of update/upsert, class `PostOperators` | no |
| `createRows`, `upsertRows`, `updateRows`, `deleteRows` | `createProducts`, `upsertProducts`, `updateProducts`, `deleteProducts` | no, server only |
| `permissions` | `getProductPermissions`, `setProductPermissions` | no, server only |

Without the key you get the five defaults. A method, its payload and its
failure class exist only if the operation is listed: if `createPost` does not
exist, add `create` to the spec and regenerate (spec.md, cli.md), never write
it by hand. `client: false` generates models only (for a table that is only
the target of a relationship). Named queries always exist; when `list` is not
listed they run through a private list method.

## Read one row

```dart
final result = await posts.getPost(postId: id).run();
result.match(
  (failure) => switch (failure) {
    GetPostNotFound() => showMissing(),
    GetPostMalformedRow(:final failure) => report(failure),
    GetPostNoConnection() || GetPostTimedOut() => showOffline(),
    _ => report(failure),
  },
  (post) => show(post),
);
```

`GetPostException` variants: `NoConnection`, `TimedOut`, `NotFound` (no row or
not readable, the server does not tell them apart), `Forbidden`,
`MalformedRow` (the row came but does not decode: the model is out of sync with
the schema; carries `failure: MappingFailure`), `RateLimited`, `ServerError`
(`statusCode`), `Unexpected` (`error`, `stackTrace`).

## Read a page, filter, sort

```dart
TaskEither<GetPostsException, PartialList<PostDocument>> getPosts({
  List<Filter<PostDocument>> where = const [],
  List<Sort<PostDocument>> orderBy = const [],
  int limit = 25,
  Option<int> offset = const Option.none(),
  Option<PostId> cursorAfter = const Option.none(),
  Option<PostId> cursorBefore = const Option.none(),
  bool countTotal = true,
  Option<Duration> cacheFor = const Option.none(),
});
```

```dart
final page = await posts.getPosts(
  where: [
    PostFields.type.equal(PostType.video),
    PostFields.views.greaterThanEqual(100),
    PostFields.user.where(AuthorFields.name.equal('Ann')), // column of the related row
  ],
  orderBy: [PostFields.views.desc, PostFields.createdAt.asc],
  limit: 20,
).run();
```

`PartialList<T>`:

| Member | Meaning |
|---|---|
| `items` | rows that decoded |
| `failures` | `List<MappingFailure>`: rows that did not decode. One bad row never fails the page |
| `total` | `Option<int>`; `None` when called with `countTotal: false` (spares the server counting) |
| `nextCursor`, `previousCursor` | `Option<PostId>` (generated extension on the page), see Paging |
| `isComplete` | `failures.isEmpty` |
| `received` | items + failures |

`cacheFor: Some(Duration(seconds: 30))` lets the server answer repeated
identical requests from its cache.

`GetPostsException` variants: `NoConnection`, `TimedOut`, `Forbidden`,
`CursorNotFound` (the cursor row is gone: restart paging), `Rejected`
(`message: Option<String>`; e.g. a `search` on a column without a fulltext
index), `RateLimited`, `ServerError`, `Unexpected`. `MalformedRow` exists in
this family only when the table has a `by` or `allRows` query (those cannot
put a bad row into `failures`).

## Typed filters reference

Filters are built from `PostFields`; a filter that makes no sense for a column
type does not compile. Three filter types, each a subtype of the one before:

| Type | What | Accepted by |
|---|---|---|
| `Filter<R>` | any filter, including through a relationship (`PostFields.user.where(...)`) | `where` of reads |
| `ColumnFilter<R>` | filters on the row's own columns | also inside `Filter.or([...])` / `Filter.and([...])` |
| `EventFilter<R>` | comparisons and null checks | also `watch` methods (realtime.md); combine with `EventFilter.or` / `EventFilter.and` |

| Column class (`PostFields.x`) | Methods |
|---|---|
| every column (`Column`) | `equal`, `notEqual`, `isIn(list)`, `isNotIn(list)`, `isNull()`, `isNotNull()`, `asc`, `desc` |
| `NumColumn`, `DateTimeColumn`, `StringColumn`, `DurationColumn` | also `greaterThan`, `greaterThanEqual`, `lessThan`, `lessThanEqual`, `between(a, b)`, `notBetween(a, b)` |
| `StringColumn`, `UriColumn` | also `startsWith`, `endsWith`, `contains`, `notStartsWith`, `notEndsWith`, `notContains`, `regex`, `search`, `notSearch` |
| `EnumColumn` | the common ones, taking the enum itself: `PostFields.type.equal(PostType.video)` |
| `IdColumn` (`PostFields.id`) | the common ones with the id type: `PostFields.id.isNotIn(seenIds)` |
| `ListColumn` (arrays) | `contains(v)`, `notContains(v)`, `containsAny(list)`, `containsAll(list)`, `isNull()`, `isNotNull()`; no sorting |
| `RelationColumn` | `where(filterOnRelatedTable)` (returns `Filter`, not `ColumnFilter`), `isNull()`, `isNotNull()` |
| `JsonColumn` | `isNull()`, `isNotNull()` only |
| `GeometryColumn` | `distanceLessThan(geo, meters)`, `distanceGreaterThan`, `distanceEqual`, `distanceNotEqual`, `intersects`, `crosses`, `overlaps`, `touches`, `covers`, `spatialEquals` and their `not...`, `isNull`, `isNotNull` |

- `Sort.random()` sorts randomly. Sorting by an array, relation, JSON or
  geometry column is not available.
- `Filter.or([a, b])` and `Filter.and([...])` take `ColumnFilter`s. A filter
  through a relationship cannot go into a group (the server rejects it, so it
  does not compile): put it next to the group in `where`.
- `isNotIn` is sent as `and` of `notEqual`s. One Appwrite query is at most
  4096 characters, about 60 ids of 20 chars; a longer list gives
  `...Rejected`. An empty list sends nothing.
- Dates: `createdAt.lessThan(...)` replaces `createdBefore` and the like.
- Text comparisons (`>`, `between`) follow the database collation, which may
  differ from Dart ordering.
- `search` needs a fulltext index on that one column; without it the read is
  `Rejected`. `awgen indexes` creates missing indexes (cli.md).

## Paging: cursors and every page

```dart
// Next page: the cursor comes from the page itself.
final second = posts
    .getPosts(limit: 20)
    .flatMap((page) => posts.getPosts(limit: 20, cursorAfter: page.nextCursor));
```

- `nextCursor` is the id of the last row the server sent, decoded or not; `None`
  when the page came shorter than `limit` (nothing follows). Do not take the
  cursor from `items.last`: a bad last row would come again.
- A page of exactly `limit` rows has a cursor even if it was the last; the next
  page is then empty with `nextCursor == None`.
- `previousCursor` + `cursorBefore` pages backwards.
- In tests build pages with `PartialList.of(items)` or
  `PartialList(items:, failures:, total:, nextRowId:, previousRowId:)`; see
  [testing.md, Pages and equality](testing.md#pages-and-equality).

Every page, as a stream (for sync, export, cache warm-up):

```dart
await for (final page in posts.getAllPosts(
  orderBy: [PostFields.createdAt.asc, PostFields.id.asc], // never change
  pageSize: 200,
)) {
  page.match(
    (failure) => log('$failure'),       // the stream ends after a failure
    (page) => cache.addAll(page.items),
  );
}
```

`getAllPosts({where, orderBy, int pageSize = defaultPageSize /*100*/, Option<int> maxPages})`
returns `Stream<Either<GetPostsException, PartialList<PostDocument>>>`. The next
page is requested only when the listener is ready (pause/cancel stops
requests). It ends after the last (short) page, the first failure or
`maxPages`. Bad rows stay in each page's `failures`. `total` is never asked for.
The client timeout applies per page. It is not a snapshot: rows changed during
the walk may or may not appear.

**A long list of values** (ids from another table, say): one filter takes at
most 500 values and 4096 characters (about 170 ids of 20 characters). Do not
chunk by hand:

```dart
final page = await posts
    .getPostsByValues(ids, filter: PostFields.id.isIn, where: [PostFields.isPinned.equal(true)])
    .run();        // Either<GetPostsException, PartialList<PostDocument>>
```

It splits the list, reads every page of each part and joins them: no row
twice, in the order of the parts, no sort. `filter` must match on *any* value
(`isIn`, `containsAny`), never `isNotIn`. The first failure is the answer. It
comes with `list`, unless a named query has that name.

**A column named by data** (a rule stored in the database):
`PostFields.byKey<StringColumn<PostDocument>>(name)` is `Option<StringColumn<PostDocument>>`,
`None` for an unknown key or a column of another kind. Never build
`StringColumn<PostDocument>(name)` from a name.

**Walk in an order no write can change: `$createdAt`, then `$id`.** Each page
starts after the cursor row's *current* sort values. Sorted by a column that
changes (`views`, `title`), a row updated during the walk moves: past the
cursor it is read twice, behind it it is skipped. `$createdAt` never changes,
and `$id` breaks ties between rows created in the same millisecond. Give the
two sorts explicitly for a full re-read (sync, export, cache rebuild), and
sort the result in the app if it must be shown in another order. Rows
created during the walk come at its end.

The whole list in one value is a named query with `allRows: true` (see Named
queries). The core functions `pages(fetch)` and `everyRow(fetch, onMalformed:)`
page any method of your own that reads by cursor.

## Named queries

A query in the spec becomes a method; its filters are checked against the
schema at generation time.

```yaml
posts:
  queries:
    searchPosts:
      doc: Reads the posts of the [type] whose title or body contains [query].
      where:
        - type == $?type                # $? = optional parameter
        - or:
            - title contains $?query
            - body contains $?query
        - $id notIn $?excludeIds
        - user.name == $?authorName     # column of the related row
      orderBy:
        - views: desc
    getTopPosts:
      limit: 10                         # default of the `limit` parameter
      orderBy: [{views: desc}]
    getPostsByUser:
      where: [user.$id == $userId]
```

```dart
posts.searchPosts(
  type: const Some(PostType.video),
  excludeIds: Some(seenIds),
);                                       // TaskEither<GetPostsException, PartialList<PostDocument>>
posts.getTopPosts();                     // limit 10
posts.getPostsByUser(userId: authorId);  // AuthorId
```

- Parameters: `$name` becomes a required parameter typed from the column;
  `$?name` an `Option<T>` (for `in`/`notIn`: `Option<List<T>>`) defaulting to
  `None`, and its filter is sent only when given. A group left with one filter
  becomes that filter; an empty group disappears. `between $?from $?to` is sent
  only when both are given.
- Every list query also takes `limit`, `offset`, `cursorAfter`, `cursorBefore`,
  `countTotal`, `cacheFor`, and returns the list method's failure type.
- Operators: `==`, `!=`, `>`, `>=`, `<`, `<=`, `in`, `notIn`, `between`,
  `notBetween`, `startsWith`, `endsWith`, `contains`, `notContains`,
  `containsAny`, `containsAll`, `search`, `notSearch`, `regex`, `isNull`,
  `isNotNull`, the `not...` text forms, geo operators. Literals: `true`, `42`,
  `'text'`, `'2026-01-31'` (UTC), enum values bare, `[a, b]`.
- `orderBy: [- random]` sorts randomly.
- `allRows: true` (or `allRows: {pageSize: 500}`) makes the method return
  `TaskEither<GetAuthorsException, List<AuthorDocument>>`: it reads page after
  page until a short one. The first bad row fails the whole call with
  `...MalformedRow` (the list is whole or absent). No page parameters, no
  ceiling: only for tables known to be small. Not with `limit` or `by`.
- Example: `authors.getEveryAuthor()` in `posts_client`.

### Joins (Appwrite 2.8)

`joins` adds rows of another table, matched on equal columns, and lets
`where` and `orderBy` use their columns as `<alias>.<column>`:

```yaml
posts:
  queries:
    getPostsByAuthorAge:
      joins:
        author: {table: users, on: user == $id}       # kind: inner (default)
      where: [author.age >= $minAge]
      orderBy: [{author.age: desc}]
    getPostsWithoutAuthor:
      joins:
        author: {table: users, on: user == $id, kind: left}
      where: [author.$id isNull]
```

- The method still returns the table's own rows (`PartialList<PostDocument>`):
  the join only picks and orders them. To read the related row use
  `relations`.
- `on`: `<own column> == <joined column>`, or a list of pairs; a relationship
  holds an id, so compare it with `$id`. The left side may be a column of an
  earlier join (`author.team == $id`). The joined table must be in the
  package's spec (`client: false` is fine).
- `inner` drops rows without a match; `left` keeps them with empty joined
  columns.
- The joined table's permissions apply: rows whose match the reader cannot
  see are dropped (inner) or unmatched (left).
- A join on a non-unique column can return a row once per match.
- Refused: an alias equal to an own column, a table outside the spec, pairs
  that can never match, `search` on a joined column, paths deeper than one
  dot, joins with `by`/`orCreate`. `rightJoin`, `fullOuterJoin`, `crossJoin`
  are not supported.
- In Dart the client keeps a `static const Join<PostDocument, AuthorDocument>` and filters
  with `join.where(AuthorFields.age.greaterThan(30))`, `join.sort(...)`;
  `rowQueries(joins: [...])` sends it.

## One row by a unique column: `by`

```yaml
orders:
  queries:
    getOrderByNumber:
      by: number               # or by: [authorId, slug] for a pair
```

```dart
final order = await orders.getOrderByNumber(number: 'A-17').run();
// Right(Some(order))  found
// Right(None())       no row, not readable, or hidden by the table's where
// Left(GetOrdersMalformedRow(...)) the row exists but does not decode
```

Returns `TaskEither<GetOrdersException, Option<OrderDocument>>`. The server must
have a unique index on exactly those columns (the generator refuses otherwise;
`awgen indexes` creates it). Columns: text, number, date, bool, enum, file id,
`uri`, `duration`; not relation, array or JSON. No `where`, `orderBy`, `limit`
or `allRows` with `by`. `by: $id` with a `model` is a slice read by id (see
Slices).

## Read or create: `orCreate`

```yaml
getOrPlaceOrder:
  by: number
  orCreate: true
getOrSendOrder:
  by: $id
  orCreate: true
```

```dart
// Looks up by payload.number; creates when absent.
orders.getOrPlaceOrder(payload: payload, ownerId: userId);
// Looks up by id; creates with that id when absent. The id is required.
orders.getOrSendOrder(orderId: OrderId(localId), payload: payload, ownerId: userId);
// -> TaskEither<GetOrCreateOrderException, OrderDocument>
```

- A found row is returned as it is; the payload is not written to it.
- Two devices racing both get the same row: the unique index or the id lets
  one create through, the other's `UniqueViolation`/`AlreadyExists` makes it
  read again. So the call is safe to repeat after any failure, `TimedOut` too.
- `GetOrCreateOrderUniqueViolation` / `AlreadyExists` returned to you means the
  create was blocked and there is still nothing to read: another unique
  value or id is taken, or the row exists but the user cannot read it or the
  table's `where` hides it.
- With `by: $id`, never pass `ID.unique()`: it would create every time. Use
  `createOrder` for that.
- The `by` columns must have a value on a new row (required or with a
  default). `create` must be in `operations`. 1 to 3 requests; the client
  timeout covers the whole call. Not available in `staged(...)`.
- Parameters are those of `createOrder` (payload, permissions or the policy's
  `ownerId`, optional id).

## Slices: a model of its own for a query

```yaml
posts:
  queries:
    getPostPreviews:
      model: PostPreview
      columns: [title, views, likes, user]
      relations:
        user: [name]
      orderBy: [{views: desc}]
    getPostCard:
      by: $id
      model: PostCard
      columns: [title, body, views, likes, type, user]
      relations:
        user: [name, gender, bio]
```

```dart
posts.getPostPreviews();                // PartialList<PostPreviewDocument>, GetPostsException
posts.getPostCard(postId: id);          // PostCardDocument, GetPostException (NotFound like getPost)
```

- Class name: `model` + `Document`; a related model inside: `PostPreviewUserDocument`.
- Only the listed columns are requested from the server. Filters may still use any column.
- Queries with the same `model`, `columns` and `relations` share one class.
  The same name with different shapes is a generation error.
- `model` needs `columns` or `relations`, and they need `model`.
- The set of columns cannot be chosen at call time: the result type must be
  known at generation.

## Relationships: reading related rows, writing related ids

What is read is set per relation in the spec, for every read of the client:

```yaml
posts:
  relations:
    user: [name, gender]       # id + these columns -> Option<PostUserDocument>
    # user: id                 # Option<AuthorId> (default for a to-one relation)
    # user: none               # no field (default for a to-many relation)
    # user: all                # Option<AuthorDocument>, the whole row
    # user: {columns: [name], relations: {company: [title]}}   # second level
```

```dart
post.user.match(() => 'anonymous', (author) => author.name); // PostUserDocument
```

Writing always uses ids, whatever the read mode:

```dart
PostCreatePayload(title: 't', views: 0, likes: 0, type: PostType.text,
    user: Some(authorId), comments: [commentId]);       // Option<AuthorId>, List<CommentId>
PostUpdatePayload(user: const Some(None()));            // unlink the author
```

- To-one relation (many-to-one, one-to-one, child side of one-to-many):
  `Option<Model>` on read, `Option<Id>` on write. To-many: `List<Model>` /
  `List<Id>`.
- At most two levels (the server silently drops a third). `all` on the
  second level only for a table whose model reads no relations. A relation
  back to the row being read (`posts.comments.post`) is not sent by the
  server: list the comment's columns or set `post: none`.
- A column list takes `$createdAt` and `$updatedAt` of the related row too:
  `user: [name, $createdAt]` -> `post.user` has `createdAt`. Its id is always
  there.
- A map without `columns` reads the related row's id and the `relations`,
  nothing else, and `awgen` warns. Add `columns`, or `columns: [$id]` when
  that is meant.
- Filter by a related row's column: `PostFields.user.where(AuthorFields.name.equal(n))`
  or `user.name == $n` in the spec. Filter by the relation itself:
  `PostFields.user.isNull()`.
- Which related rows of a to-many relation (e.g. three latest comments) is
  only in a named query with a slice, first level only:

```yaml
getPostFeed:
  model: PostFeed
  columns: [title, user, comments]
  relations:
    comments:
      columns: [text, rating]
      relations: {user: [name]}
      where: [rating >= $minRating]
      orderBy: [$createdAt: desc]
      limit: 3
```

`posts.getPostFeed(minRating: 4)`: the server applies it to each post
separately.

## The table's own `where`

```yaml
products:
  operations: [get, list, watch]
  where:
    - is_active == true
    - released_at isNotNull
```

Every read of this package keeps to the condition: lists, `getAll...`, named
queries, slices and aggregates send it to the server; `getProduct` and
`by: $id` reads check it on the client and give `NotFound` when the row does
not match; watch streams turn a row that stops matching into `RowDeleted`.
Writes are not limited, and neither are rows read through a relationship.
Bulk server writes do not add it. It is a convenience, not security: protect
rows with permissions. Allowed: `==`, `!=`, `in`, `notIn`, `isNull`,
`isNotNull` on text/enum/bool/id; plus comparisons on numbers and dates; only
null checks on JSON/`uri`/`duration`; no arrays, relations or parameters.
`!=`/`notIn` on an optional column also exclude empty values (the generator adds
`isNotNull`).

## Create, update, upsert, delete

```dart
// Create. Pass your own id to make a retry safe: the repeat fails with
// CreatePostAlreadyExists instead of creating a duplicate.
posts.createPost(
  payload: const PostCreatePayload(title: 'Hi', views: 0, likes: 0, type: PostType.text),
  postId: Some(PostId(ID.unique())),   // optional; without it the client uses ID.unique()
  permissions: Some(RowPermissions.publicRead(ownerId: userId)), // optional without a policy
);                                     // TaskEither<CreatePostException, PostDocument>

// Update only what is set.
posts.updatePost(
  postId: id,
  payload: const PostUpdatePayload(title: Some('New'), body: Some(None())),
);                                     // TaskEither<UpdatePostException, PostDocument>

// Update what an edit screen changed: the payload holds only the columns that differ.
final changes = post.changesTo(post.copyWith(title: 'New', subtitle: const None()));
if (!changes.isEmpty) posts.updatePost(postId: post.id, payload: changes);

// Upsert: create, or replace the columns of an existing row. Same payload as create.
posts.upsertPost(postId: id, payload: payload);   // TaskEither<UpsertPostException, PostDocument>

posts.deletePost(postId: id);          // TaskEither<DeletePostException, Unit>
```

| Failure | Meaning / what to do |
|---|---|
| `CreatePostAlreadyExists` | the id is taken. After a retry with your own id: the first attempt went through, read the row. `upsertPost` makes the repeat succeed instead, but it overwrites **any** row with that id the caller may update (with a server key: anyone's). Use it only with a random id made for this write |
| `...UniqueViolation` | a unique index rejects a value |
| `...Rejected(message)` | the server rejected the data: out of range, too long, bad format |
| `...MalformedRow` | written, but the answer does not decode: regenerate against the current schema |
| `UpdatePostNothingToUpdate` | no column, no operator, no permissions: nothing was sent |
| `UpdatePostNotFound`, `DeletePostNotFound` | no row or not readable |
| `UpdatePostConflict` | the row on the server is newer than the one being written |
| `DeletePostRestricted` | a relationship with `restrict` on delete still references the row |
| `...InvalidValue(column, problem)` | only with `checkValues: true` in the spec: a value breaks a limit of its column, nothing was sent; see the next section |
| `...InvalidOperator(problem)` | see Atomic column operators |
| `...TimedOut` | no answer in time; a write may have gone through. Writes are never retried by the client |

- `changesTo` is on every row model (main, slices, events) when the client has
  `update` or `updateRows`. It compares related rows by id, skips a relation
  read with `where`/`orderBy`/`limit`, and neither writes nor erases an enum
  value this build does not know. From loose form fields build the payload
  with `ColumnChanges.of(saved, edited)` and
  `ColumnChanges.optional(value, clear: ...)`; do not write such helpers.
- Upsert finds the row only by id, and needs every required column even for an
  existing row. An optional column missing from the payload keeps its value;
  to clear it, update. Upsert does not tell created from replaced.
- `create` returns the row with server defaults and dates filled.

## Values checked before the request: `checkValues`

**Always there:** the column references know the limits of the snapshot. Use
them in forms instead of copying a number from the schema.

```dart
UserFields.name.maxLength;            // Option<int>, text columns
UserFields.age.min; UserFields.age.max; // Option<int>/Option<double>, number columns
UserFields.phoneNumber.check(text);   // Option<ValueProblem>; for a list column: one element

validator: (text) => switch (UserFields.phoneNumber.check(text ?? '')) {
  Some(value: ValueTooLong(:final maxLength)) => 'At most $maxLength characters',
  Some(value: ValueOutOfRange()) => 'Out of range',
  Some(value: ValueMalformed()) => 'Wrong format',
  None() => null,
},
```

**With `checkValues: true` in the spec** (top level or one package) writes are
checked too:

- `create`, `update`, `upsert`, their `staged` twins, `getOrCreate` and the
  bulk writes fail with `...InvalidValue(column, problem)` before any request;
  `createRows`/`upsertRows` also give `index`. Its `kind` is `rejected`.
- `commit` refuses such an operation with `TransactionRejected`.
- Payloads get `invalidValues`: every wrong value, one per column
  (`comments.text` for a row of `createWith`). The failure holds the first.
- Off by default because the new variant breaks exhaustive switches. Turning it
  on is a change of the user's code too: offer it, do not slip it in.

The client refuses only what the server surely refuses, so keep handling
`...Rejected`. Left to the server: `text`/`mediumtext`/`longtext` (limits in
bytes), encrypted columns (the server measures the ciphertext), doubtful
emails and URLs, and the result of an operator.

Length is counted in Unicode code points, as on the server: not
`String.length`, not what the `maxLength` of a Flutter text field counts. An empty string is not
a valid `email` or `url`: clear the column with `None`. The limits are those of
the build: an app in a store keeps refusing at the old limit after the column
was widened.

## Counters: `increment` / `decrement`

```dart
posts.incrementPost(postId: id, column: PostFields.views);
posts.incrementPost(postId: id, column: PostFields.views, by: 5, max: const Some(1000));
posts.decrementPost(postId: id, column: PostFields.likes, min: const Option.of(0));
// -> TaskEither<IncrementPostException, PostDocument>
```

`column` is a `NumColumn` of this table only. One server step, so concurrent
changes are not lost. When the result would pass the column's bound or
`max`/`min`, the call fails with `IncrementPostLimitReached` /
`DecrementPostLimitReached` and changes nothing.

## Atomic column operators

With `operators` in `operations`, `updatePost` and `upsertPost` take
`operators: List<ColumnOperator<PostDocument>>`, computed by the server from
the value the row has at that moment: two users appending a tag both keep
theirs.

```dart
posts.updatePost(
  postId: id,
  payload: const PostUpdatePayload(title: Some('New title')),
  operators: [
    PostOperators.views.increment(),
    PostOperators.tags.append(['dart']),
    PostOperators.isPinned.toggle(),
    PostOperators.publishedAt.setNow(),
    PostOperators.rating.multiply(1.1, onlyUpTo: const Some(5)),
  ],
);
```

| Column | Class | Operators |
|---|---|---|
| int, double | `NumOperators` | `increment({by, onlyUpTo})`, `decrement({by, onlyDownTo})`, `multiply(f, {onlyUpTo})`, `divide(d, {onlyDownTo})`, `modulo(d)`, `power(e, {onlyUpTo})` |
| bool | `BoolOperators` | `toggle()` |
| datetime | `DateTimeOperators` | `addDays(n)`, `subtractDays(n)`, `setNow()` |
| plain text | `StringOperators` | `append(text)`, `replace(search, replacement)` |
| array (also enum and file-id arrays) | `ListOperators` | `append(list)`, `prepend(list)`, `insert(i, v)`, `remove(v)`, `unique()`, `intersect(list)`, `diff(list)`, `filter(ArrayCondition...)` |
| array of dates | `ArrayOperators` | `append`, `prepend`, `insert`, `unique` |

`ArrayCondition.equal`, `notEqual`, `isNull`, `isNotNull`; for numbers also
`greaterThan`, `greaterThanEqual`, `lessThan`, `lessThanEqual`.

No operators on enum, email, url, ip, file-id, relation, `json`/`convert`
columns, or arrays of email/url/ip: the server would not check the result
against the format. Write them as values.

**Bounds skip, they do not fail.** The operator sends the column's bound from
the snapshot (`increment`/`multiply`/`power` the upper, `decrement`/`divide`
the lower) and the stricter of it and `onlyUpTo`/`onlyDownTo`. If the result
would pass it, the server leaves the column as it was and the call
**succeeds**. The other side is not guarded (`multiply` by a negative can go
below the minimum). If you need to know that the limit was hit, use
`incrementPost` (fails with `LimitReached`); if you need several columns in
one request, use operators.

Empty cells count as zero / empty: `increment(by: 5)` on an empty cell gives 5;
`toggle` gives `true`; `addDays` leaves it empty; `replace` gives `''`. On a row
that `upsert` creates, every column with an operator starts empty (its payload
value is not sent). `unique` does not keep order on PostgreSQL. Integer
`divide` truncates.

Failures:

- `UpdatePostInvalidOperator(problem)` / `UpsertPostInvalidOperator`: found by
  the client, nothing sent. `problem` is an `OperatorProblem` with `column`:
  `OperatorZeroDivisor`, `OperatorNotFinite`, `OperatorNegativeAmount`,
  `OperatorNegativeIndex`, `OperatorEmptyValues` (do not add `append([])`),
  `OperatorEmptySearch`, `OperatorColumnRepeated` (two operators on one column),
  `OperatorColumnAlsoSet` (the payload sets the column too).
- `UpdatePostRejected`: e.g. text longer than the column, `insert` past the end.

`create` takes no operators. Operators also work in `staged(tx).updatePost` and
`operations.updatePost`.

## Row permissions

Without a policy, create/update/upsert take `permissions: Option<List<String>>`;
an update may change only permissions with an empty payload.

```dart
posts.createPost(
  payload: payload,
  permissions: Option.of(RowPermissions.publicRead(ownerId: userId)),
);
posts.updatePost(postId: id, permissions: Option.of([Permission.read(Role.any())]));
```

| `RowPermissions.` | Reads | Updates and deletes |
|---|---|---|
| `private(ownerId:)` | owner | owner |
| `publicRead(ownerId:)` | everyone, guests too | owner |
| `usersRead(ownerId:)` | signed-in users | owner |
| `teamRead(teamId:, ownerId:)` | team members (`TeamId`) | owner |
| `team(teamId:)` | team members | team members |
| `readOnly()` | everyone | nobody through the client SDK |

They return `List<String>`; mix with `Permission`/`Role` of the SDK for other
cases. No `create` on a row (it is a table permission; the server rejects it).
Row permissions only work when row security is on for the table.

**Policy in the spec** fixes the set so it cannot be forgotten:

```yaml
orders:
  permissions: usersRead           # or private, publicRead, teamRead, team, readOnly
messages:
  permissions:                     # or per action
    read: [owner, user:$peerId]
    update: [owner]
    delete: [owner]
```

With a policy: `createOrder`/`upsertOrder`/`orCreate` methods require `ownerId:
String` (and `teamId: TeamId` for team sets, and one parameter per `$name`
role: `user:$x` → `String`, `team:$x` → `TeamId`, `member:$x` →
`MembershipId`) and take no `permissions`; `updateOrder` does not change
permissions and its payload is required. Example:
`orders.createOrder(payload: p, ownerId: userId)`. Roles: `any`, `guests`,
`users`, `users/verified`, `users/unverified`, `owner`, `user:<id>`,
`user:<id>/verified`, `team:<id>`, `team:<id>/<role>`, `member:<id>`,
`label:<name>`; `write` = update + delete. Access granted later (a courier
assigned to an order) is a server job: `setOrderPermissions` below.

## Aggregations

```yaml
users:
  aggregates:
    getUserStats:
      model: UserStats
      select:
        count: count(*)
        averageAge: avg(age)
        oldest: max(age)
      where: [age >= $minAge]
    countUsersByGender:
      model: UsersByGender
      groupBy: [gender]
      select: {count: count(*), averageAge: avg(age)}
      having: [count >= $minCount]
      orderBy: [{count: desc}]
```

```dart
users.getUserStats(minAge: 18);
// TaskEither<AggregateUsersException, UserStats>
// UserStats { int count, Option<double> averageAge, Option<int> oldest }
users.countUsersByGender(minCount: 5, limit: 25);
// TaskEither<AggregateUsersException, List<UsersByGender>>
// UsersByGender { EnumValue<UserGender> gender, int count, Option<double> averageAge }
```

- Functions: `count(*)`, `count(col)`, `countDistinct(col)` → `int`; `sum` →
  `Option<int|double>`; `avg`, `stddev`, `stddevPop`, `stddevSamp`,
  `variance`, `varPop`, `varSamp` → `Option<double>`; `bitAnd`, `bitOr`,
  `bitXor` (integer columns) → `Option<int>`; `min`, `max` (number, date,
  string, enum) → `Option` of the column type. Everything but counts is
  `Option`: with no matching rows the server sends them empty.
- `joins` works as in named queries; joined columns go into `where`,
  `groupBy`, functions and `orderBy`. `groupBy: [author.gender]` gives the
  field `authorGender`; with `kind: left` it is an `Option`.
- Without `groupBy` one object; with it a list and a `limit` parameter
  (default 25).
- `AggregateUsersException`: `NoConnection`, `TimedOut`, `Forbidden`,
  `Rejected`, `MalformedRow`, `RateLimited`, `ServerError`, `Unexpected`.
- Sent with `createQuery` (body, not URL). The table's `where` applies.
- Not supported: `distinct`.

## Transactions

Writes of several clients applied all or none. `TransactionsClient` exists in
both packages (`appwrite_typed` and `appwrite_typed_server`), same API; ids,
`RowOperation` and `Transaction...` failures come from the core.

```dart
final transactions = TransactionsClient(
  tablesDB: tablesDB,                         // server: TablesDB(server.client)
  retry: const Some(RetryPolicy(attempts: 3)),
);
```

| | `commit([...])` (default) | `run` + `staged(tx)` |
|---|---|---|
| Requests | 3, whatever the count | one per step + 2 |
| Failure | one for the whole write | per step |
| Logic between steps | no | yes |
| New row id | the app gives it | server may give it |
| New row permissions | always passed | creator's by default |

Take `commit` unless the app must know **which step failed** (the server does
not say it for a `commit`) or a step needs the result of the one before: then
`run` + `staged`, with `mapLeft` on each step.

**One request: `commit`.** Every writing client has `operations`: the same
writes as values, nothing sent.

```dart
TaskEither<SendFailure, Unit> addComment(CommentId id, CommentCreatePayload payload) {
  final create = _comments.operations.createComment(
    commentId: id,                               // required: your own id
    payload: payload,
    permissions: RowPermissions.publicRead(ownerId: me), // required (or ownerId with a policy)
  );
  return _transactions
      .commit(
        [
          create,
          _posts.operations.incrementPost(postId: postId, column: PostFields.likes),
          _posts.operations.updatePost(
            postId: postId,
            payload: const PostUpdatePayload(isPinned: Some(Some(true))),
          ),
        ],
        idempotentBy: Option.of(create),
      )
      .mapLeft(SendFailure.fromTransaction);   // your own mapping
}
```

- Ids are the app's: the server returns no rows; read after the commit.
- Permissions are always passed: a row created this way gets only them, not
  the creator's. For a table without row security pass `const []`.
- An update with nothing to change, or an operator with a bad argument, is
  `TransactionRejected` before sending. An empty list is a success with no
  request.
- An operator past its bound is skipped here too, whereas `incrementPost` past
  its limit cancels the whole commit.

**Step by step: `run` + `staged`.**

```dart
TaskEither<SavePostFailure, PostId> savePost(PostCreatePayload payload) =>
    _transactions.run(
      onException: SavePostFailure.fromTransaction,
      body: (tx) => _posts
          .staged(tx)
          .createPost(payload: payload)                // -> PostId
          .mapLeft(SavePostFailure.fromCreate)
          .flatMap(
            (postId) => _comments
                .staged(tx)
                .createComment(payload: first(postId))
                .mapLeft(SavePostFailure.fromComment)
                .map((_) => postId),
          ),
    );
```

`body` succeeds → commit, its value returned. `body` fails → rollback, its
failure returned as is. Opening or commit fails → nothing applied, the failure
goes through `onException`. Staged `create...` returns only the id; other
staged writes return `Unit` (the server's answer inside a transaction is
incomplete). Rows are invisible to reads until the commit.

**Lost answers and retries.**

- A lost commit answer is resolved by asking the server for the transaction
  state: `committed` → success; `pending` → commit again; `committing` → with
  `RetryPolicy` wait and ask again, else `TransactionUnconfirmed`; `failed` →
  `TransactionRejected` without text.
- A whole write repeated later (after restart, a "retry" button) is safe only
  with `commit(..., idempotentBy: Some(oneOfTheCreations))` and the same ids: on
  `TransactionConflict`/`TransactionRejected` the client reads that marker row;
  if it is there the earlier write was applied and the result is success.
  The marker id must be made once per write and stored (not derived from data
  like `userId + chatId`), and the user must be able to read it. A marker not
  among the creations is `TransactionRejected` before sending.
- `TransactionUnconfirmed(transactionId)` means it may have been applied. It is
  deliberately not a `NoConnectionFailure`, so generic "no network, retry"
  code does not double a `run` write.
- `timeToLive: Some(Duration(...))` on `run`/`commit` (test server default 5 min).

Behaviour checked on a server: values are checked at commit (a bad value or a
counter past its limit fails the commit with `TransactionRejected`, not the
step); permissions at staging (`TransactionForbidden` early); a row changed
from outside after staging, or a taken id → `TransactionConflict`; updating or
deleting a missing row fails at staging (`...NotFound` for the step,
`TransactionRejected` for `commit`); expired → `TransactionExpired`; operation
limit (100 on Free, 1000 on Pro) → `TransactionLimitExceeded`. The client never
splits a write, on purpose: it would no longer be all or nothing. Splitting it
yourself gives that up too, so say so to the user and make every part safe to
repeat.

**Related rows created together.** Create the row pointed at first, then the
rows that point at it, and write the link on the side that stores it: the
comment gets `post: Some(postId)`, the post never gets
`comments: [commentId]`. Checked on 2.8.2, the same for `commit` and
`staged`: listing the new children in the parent (one-to-many), or a two-way
one-to-one whose target was created earlier, fails the commit with
`TransactionConflict`; listing ids of rows created later in the transaction
commits but leaves the relation **empty**. A one-to-many without a back column
has no working order: use `createWith`. Never build a nested map by hand with
`RowOperation.create`.

**A row with its new related rows: `createWith`.** With `createWith:
[comments]` on `posts` in the spec, `PostCreatePayload` takes
`newComments: [CommentDraft(payload: ..., id: ..., permissions: ...)]` next to
`comments` (ids); a relation to one row gets an `Option`, `newUser`. Works for
every kind of relation in `create`, `upsert`, `orCreate`, `staged` and
`operations`; all or nothing, one operation of the transaction limit.

```dart
final create = posts.operations.createPost(
  postId: postId,
  payload: PostCreatePayload(
    title: title, views: 0, likes: 0, type: PostType.text,
    newComments: [
      for (final text in texts)
        CommentDraft(payload: CommentCreatePayload(text: text)),
    ],
  ),
  permissions: permissions,
);
transactions.commit([create], idempotentBy: Some(create));
```

- `permissions: None` of a draft: the permissions of the parent row. With a
  `permissions` policy on the related table the draft requires its parameters
  (`ownerId`) instead.
- **A taken id of a draft is not refused**: the server overwrites that row
  when the caller may update it. Leave `id` out unless it is needed.
- **No events for the new related rows**: `watch`, functions and webhooks of
  that table do not see them. When they must, create the rows with operations
  of their own, in the order above.
- The caller needs the create permission of the related table.
- Do not set both `user` and `newUser`. `update` payloads take ids only.

`TransactionException` variants: `TransactionConflict`, `TransactionRejected(message)`,
`TransactionExpired`, `TransactionLimitExceeded`, `TransactionForbidden`,
`TransactionRateLimited`, `TransactionNoConnection`, `TransactionTimedOut`,
`TransactionUnconfirmed(transactionId)`, `TransactionServerError(statusCode)`,
`TransactionUnexpected`.

**Stored transactions.**

```dart
transactions.list(
  where: [TransactionFields.state.equal(TransactionState.pending)],
  orderBy: [TransactionFields.createdAt.desc],
);                                    // PartialList<StoredTransaction>, ListTransactionsException
transactions.delete(transactionId);   // DeleteTransactionException; an open one is dropped unapplied
```

`StoredTransaction`: `id`, `state` (`pending`, `committing`, `committed`,
`failed` — a rollback shows as `failed` — `other`), `operations`,
`expiresAt`, `createdAt`, `updatedAt`. Fields: `id`, `state`, `expiresAt`,
`createdAt`, `updatedAt`. Paging only by `offset` (the server answers 500 to a
cursor). A user sees only their own transactions; the API key sees all.

## Server only: many rows in one request

`createRows`, `upsertRows`, `updateRows`, `deleteRows` need an API key, so
only a `target: server` package has them.

```dart
final created = await products.createProducts(
  rows: [
    for (final item in batch)
      ProductDraft(
        payload: ProductCreatePayload(title: item.title, sku: item.sku, price: item.price),
        id: Some(ProductId(item.sku)),    // optional, else ID.unique()
        // permissions: Some([...])       // or the policy's ownerId per draft
      ),
  ],
).run();   // Either<CreateProductsException, PartialList<ProductDocument>>

final changed = await products.updateProducts(
  payload: const ProductUpdatePayload(isActive: Some(false)),
  where: [ProductFields.kind.equal(ProductKind.digital)],
).run();   // Either<UpdateProductsException, int>

final deleted = await products.deleteProducts(
  where: [ProductFields.stock.equal(0)],
).run();   // Either<DeleteProductsException, int>
```

- At most `bulkBatchSize` (100) rows per `createProducts`/`upsertProducts`
  call; more gives `...TooManyRows(count, limit)` with nothing sent. The client
  never splits. An empty list sends nothing.
- One failure for the whole call: a taken or repeated id or unique value →
  `...AlreadyExists` / `...UniqueViolation`, and no row is written.
- create/upsert return the written rows (bad ones in `failures`).
  update/delete return the number of rows changed.
- **No `where` means the whole table** is updated or deleted.
- `updateProducts` takes the update payload, `operators` (if enabled) and,
  without a policy, `permissions` for every matched row; an empty change →
  `UpdateProductsNothingToUpdate`. `DeleteProductsRestricted` when a
  relationship restricts it.
- The table's `where` is not added. Tables with relationship columns are
  refused by the server and the generator. Not part of transactions (no
  `staged`, no `operations`). Never retried; a `...TimedOut` does not mean
  nothing changed, give a larger `timeout` for big tables.

## Server only: replace the permissions of a row

```yaml
orders_server:
  target: server
  tables:
    products:            # examples/catalog, package products_server
      operations: [get, update, permissions]
```

```dart
products.setProductPermissions(
  productId: product.id,
  permissions: [
    ...RowPermissions.private(ownerId: ownerId),
    Permission.read(Role.user(courierId)),
  ],
);   // TaskEither<SetProductPermissionsException, List<String>>: what the server stored
products.getProductPermissions(productId: product.id); // TaskEither<GetProductPermissionsException, List<String>>
```

The list replaces the old one entirely (empty removes all); the policy is not
added, pass it yourself. The server normalizes (`write` → `update` +
`delete`, duplicates dropped). Build the list from what you know about the row
rather than read-add-write: there is no atomic "grant one", and two concurrent
writers would lose a change. Failures: `NotFound`, `Forbidden`, `Rejected`
(bad permission string or `create`), `Conflict`, plus the common ones.
`get...Permissions` is a read (retried, respects the table's `where`);
`set...Permissions` is a write. Works on tables with relationships.

## Enum values the build does not know

Reads give `EnumValue<E>`: `KnownValue(value)` or `UnknownValue(raw)`, so a
value added on the server later does not break old builds.

```dart
final label = switch (post.type) {
  KnownValue(value: PostType.text) => 'Text',
  KnownValue(value: PostType.image) => 'Image',
  KnownValue(value: PostType.video) => 'Video',
  UnknownValue(:final raw) => 'Update the app ($raw)',
};
```

- `post.type == PostType.text` compiles and is **always false**; compare with
  `const KnownValue(PostType.text)` or `switch`. Same for `expect(post.type,
  PostType.text)` in tests.
- Writes and filters take the enum itself (`PostFields.type.equal(PostType.video)`,
  payload `type: PostType.video`). An array of enums is written whole, so its
  payload is `List<EnumValue<E>>`: keep the items you read.

The helpers (`known`, `raw`, `unknownValues`), what the observer hears and
the mappers for your own `@MappableClass` are in
[errors.md](errors.md#enum-values-the-build-does-not-know); rolling out a new
value is in [spec.md](spec.md#a-new-enum-value-on-the-server).

## JSON and converted columns

From `examples/leads`:

```yaml
tables:
  leads:
    json:
      messengers: {list: LeadContact}   # structs: section at the spec top level
      settings: LeadSettings
    convert:
      website: uri
      callLength: {type: duration, unit: seconds}
```

```dart
lead.messengers;   // Option<List<LeadContact>>
lead.website;      // Option<Uri>
lead.callLength;   // Duration
leads.updateLead(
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
LeadFields.messengers.isNotNull();     // JSON: only null checks
```

A JSON write replaces the whole value: read, `copyWith`, write. Unknown keys
survive in `unknownKeys`; enums inside structs are written as `EnumValue`.
Unreadable JSON makes the row malformed. `duration` columns have no counters,
operators or aggregates. Details: [spec.md](spec.md).

## Failures common to every call

Each operation has its own sealed family (`GetPostForbidden` and
`CreatePostForbidden` are different classes). Shared meanings implement core
interfaces, so generic handling is written once:

```dart
bool isPassing(Object failure) => switch (failure) {
  NoConnectionFailure() || RateLimitedFailure() || ServerErrorFailure() => true,
  _ => false,
};
```

`NoConnectionFailure`, `TimedOutFailure`, `RateLimitedFailure`,
`ServerErrorFailure` (`statusCode`), `ForbiddenFailure`, `MalformedFailure`
(`failure`), `UnexpectedFailure` (`error`, `stackTrace`). `RetryPolicy` repeats
only reads; writes never. Details: [errors.md](errors.md).

## Not supported / limits

- Choosing columns at call time (`Query.select`): declare a slice in the spec.
- `Query.relationship` (filter/sort/limit related rows) outside a named query
  with a slice, or below the first level.
- Reads inside a transaction (`getRow`/`listRows` with `transactionId`); bulk
  operations inside a transaction; bulk operations on tables with
  relationships. Use `commit`/`staged` row by row.
- `rightJoin`, `fullOuterJoin`, `crossJoin`, `exists`, `elemMatch`, `distinct`.
- Sorting by array, relation, JSON or geometry; geometry arrays.
- Lists use `listRows` (query in the URL); a very long `isIn`/`isNotIn` can hit
  the 4096-character query limit → `Rejected`.
- `allRows` has no ceiling: do not use it on large tables, use `getAll...` with
  `maxPages` or paging.
- Atomic "grant/revoke one permission": not available; replace the list.
- `total` is counted only up to 5000 by the server.
- Generated files under `lib/src` are never edited: change the spec and run
  `awgen generate` (cli.md).

## See also

[spec.md](spec.md) (tables, queries, structs syntax), [cli.md](cli.md) (`generate`, `sync`,
`indexes`), [realtime.md](realtime.md) (`watch`, `streams`), [errors.md](errors.md), [server.md](server.md) (functions
and `AppwriteServer`), [storage.md](storage.md) (file-id columns), [testing.md](testing.md) (fakes),
[limits.md](limits.md). README sections «Выбор операций», «Именованные запросы»,
«Срезы: своя модель у именованного запроса», «Что читать у связанной строки»,
«Агрегации», «Транзакции», «Клиенты таблиц на сервере: `target: server`»,
«Новое значение enum на сервере».

<!-- app-names: SavePostFailure SendFailure -->
