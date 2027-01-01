# VectorsDB and embeddings

VectorsDB collections keep documents made of a vector (`embedding`) and an
object of metadata; they are searched by nearness to a query vector. Read this
file when the app or a function stores vectors, searches nearest documents
with a distance, filters by metadata, writes several documents in one
transaction, or turns text into vectors on the server (`TextEmbeddingsClient`).
The same generated collection client exists in a Flutter package
(`appwrite_typed`, SDK `appwrite`) and a server package
(`appwrite_typed_server`, SDK `dart_appwrite`); embeddings are server only.

## Contents

- Spec
- What is generated
- Create the client
- Search the nearest documents
- Filter by metadata
- Create, read, update, upsert, delete, list
- Transactions
- Many documents in one request (server only)
- Failures
- Make embeddings of text (server only)
- Server notes
- Not supported / limits
- See also

## Spec

The metadata is a struct of `structs`; the collection has no columns of its
own.

```yaml
structs:
  ProductHint:
    title: string!
    kind: {type: enum, values: [physical, digital, gift-card]}
    price: double
    in_stock: {type: bool, default: true, name: inStock}
    tags: {list: string}

packages:
  products_client:
    vectors:
      product_hints:               # collection id on the server
        database: catalog_vectors  # VectorsDB database id (required)
        metadata: ProductHint      # struct of the metadata (required)
        model: ProductHint         # optional; default: singular of the collection id

  products_server:
    target: server
    vectors:
      product_hints:
        database: catalog_vectors
        metadata: ProductHint
```

- The vector dimension is not in the spec: `awgen pull` reads it from the
  server into the snapshot and `awgen check` reports when it changed. Databases,
  collections and indexes are created by `awgen apply` from `schema.vectors`
  of the spec ([spec.md](spec.md#the-server-in-the-spec-schema)) or in the
  console. A new collection of `schema.vectors` goes into the package in the
  same edit; `apply` puts it into the snapshot, then `generate`.
- Example: `examples/catalog/appwrite_typed.yaml`, generated
  `examples/catalog/products_client/lib/src/product_hints_client.dart` and
  `examples/catalog/products_server/lib/src/product_hints_client.dart`
  (identical apart from imports).

## What is generated

| Name | What |
|---|---|
| `ProductHintsClient` | `final class ... extends VectorCollection<ProductHintId, ProductHint>`; all methods come from `VectorCollection` |
| `ProductHintId` | extension type over `String` |
| `typedef ProductHintDocument = VectorDocument<ProductHintId, ProductHint>` | `id`, `embedding` (`List<double>`), `metadata` (`ProductHint`), `createdAt`, `updatedAt`, `permissions` |
| `ProductHintFields` | filter fields: `id`, `createdAt`, `updatedAt`, and one per metadata key |
| `ProductHint`, `ProductHintKind` | the struct (dart_mappable, `copyWith`, `unknownKeys`) and its enum |

Struct fields: `title: String` (required, `string!`), `kind:
Option<EnumValue<ProductHintKind>>`, `price: Option<double>`, `inStock: bool`
(default true), `tags: List<String>`. Keys the struct does not know are kept in
`unknownKeys` and written back by `copyWith`.

## Create the client

```dart
// Flutter
final hints = ProductHintsClient(vectorsDB: VectorsDB(client));
// Server
final hints = ProductHintsClient(vectorsDB: VectorsDB(server.client));
```

Optional: `observer`, `timeout` (default `defaultCallTimeout`), `retry`
(reads only). `hints.dimension` is the vector length of the collection.

## Search the nearest documents

```dart
final near = await hints
    .nearest(
      queryVector,                          // List<double> of the collection's dimension
      measure: VectorMeasure.cosine,        // cosine (default), dot, euclidean
      where: [ProductHintFields.inStock.equal(true)],
      limit: 5,                             // default 10
    )
    .run();                                 // Either<ListVectorsException, PartialList<NearDocument<ProductHintId, ProductHint>>>

near.match(
  (failure) => switch (failure) {
    ListVectorsInvalidEmbedding(:final problem) => log(problem),   // wrong length, NaN, infinity
    ListVectorsRejected() => log('filter not accepted'),
    _ => showError(failure),
  },
  (page) {
    for (final item in page.items) {
      show(item.document.metadata.title, item.distance);   // smaller is nearer
    }
  },
);
```

- `distance` is what the server returns (`$distance`); for all three measures
  smaller is nearer:
  - `cosine`: one minus the cosine (0 same direction, 1 right angle, 2
    opposite). Usual for text embeddings.
  - `euclidean`: distance between the ends of the vectors.
  - `dot`: the dot product with its sign changed.
- Search is fast when the collection has an index of the same measure
  (`hnsw_cosine`, `hnsw_dot`, `hnsw_euclidean`); without it the server compares
  with every document. Write the index in `schema.vectors`, or create it
  in the console.
- Paging: `offset: Some(n)` only. There is no cursor and no `orderBy`: the
  distance sets the order.
- A vector of another length or containing `NaN`/infinity is not sent:
  `ListVectorsInvalidEmbedding` (or `WriteVectorInvalidEmbedding` on writes)
  with a description in `problem`.
- Documents whose metadata does not parse land in `page.failures`
  (`MappingFailure`) instead of failing the read.

## Filter by metadata

VectorsDB filters metadata keys more narrowly than table columns: equality,
text and presence only. The generated fields offer exactly what the server
accepts.

| Struct key | Field class | Filters |
|---|---|---|
| `string` | `MetadataText` | `equal`, `notEqual`, `isIn`, `startsWith`, `notStartsWith`, `endsWith`, `notEndsWith`, `contains`, `notContains`, `isNull`, `isNotNull` |
| `int`, `double`, `bool`, `enum` | `MetadataValue<_, T>` | `equal`, `notEqual`, `isIn`, `isNull`, `isNotNull` |
| list, nested struct | `MetadataField` | `isNull`, `isNotNull` |

```dart
final where = [
  Filter.or([
    ProductHintFields.kind.equal(ProductHintKind.digital),
    ProductHintFields.title.startsWith('Gift'),
  ]),
  ProductHintFields.price.isNotNull(),
  ProductHintFields.createdAt.greaterThan(since),     // id/createdAt/updatedAt compare and sort
];
final page = await hints
    .list(where: where, orderBy: [ProductHintFields.createdAt.desc])
    .run();
```

- Equality is sent as object equality (`{"price": 9.5}`), because the server
  does not compare numbers and flags by the path `metadata.price`.
- `notEqual` also matches documents that lack the key.
- No `greaterThan`, `between` or sorting on metadata keys: the server rejects
  them (400), so the fields do not have them. `id`, `createdAt` and
  `updatedAt` support comparisons and `asc`/`desc` in `list`.
- Combine with `Filter.or` and `Filter.and`, as for tables. Metadata keys use
  the server name (`in_stock`) on the wire and the Dart name (`inStock`) in
  `ProductHintFields`.

## Create, read, update, upsert, delete, list

```dart
final created = await hints
    .create(
      embedding: vector,
      metadata: const ProductHint(title: 'Mug', price: Some(9.5)),
      id: const Some(ProductHintId('mug')),       // optional; makes a retry safe
    )
    .run();                                       // Either<WriteVectorException, ProductHintDocument>

await hints.get(id: id).run();                    // Either<GetVectorException, ProductHintDocument>

await hints.update(id: id, metadata: Some(hint)).run();       // metadata replaced whole; vector kept
await hints.update(id: id, embedding: Some(newVector)).run(); // vector only

await hints.upsert(id: id, embedding: vector, metadata: hint).run();  // create or replace both
await hints.delete(id: id).run();                 // Either<DeleteVectorException, Unit>

final page = await hints
    .list(where: [ProductHintFields.title.startsWith('M')], limit: 50)
    .run();                                       // PartialList<ProductHintDocument>
// next page: cursorAfter: page.nextRowId.map(ProductHintId.new), or offset
```

- `update` replaces the metadata entirely: a key missing from the new object
  is gone. To change one key, read the document and pass
  `doc.metadata.copyWith(...)`.
- Without `permissions`, a created document gets its creator's permissions
  (in a collection with document security). Pass `permissions: Some([...])`
  (e.g. `RowPermissions.publicRead(ownerId: me)`) to set them.
- Writing with your own `id`: a repeat fails with `WriteVectorAlreadyExists`
  instead of creating a duplicate.
- Guests can read collections that grant `read("any")`; writes need the
  collection's create/update/delete permissions (`WriteVectorForbidden`,
  `DeleteVectorForbidden` otherwise).

## Transactions

VectorsDB has its own transactions, separate from TablesDB: one transaction
cannot write both a table row and a vector document.
`VectorTransactionsClient` mirrors `TransactionsClient`.

```dart
final transactions = VectorTransactionsClient(vectorsDB: VectorsDB(client));

// All or nothing, in one request:
await transactions
    .commit([
      hints.operations.create(
        id: ProductHintId(ID.unique()),          // operations need your own id
        embedding: v1,
        metadata: h1,
        permissions: const [],                   // required; [] for no document security
      ),
      hints.operations.update(id: id2, metadata: Some(h2)),
      hints.operations.delete(id: id3),
    ])
    .run();                                      // Either<TransactionException, Unit>

// Step by step: staged writes inside run.
final result = await transactions
    .run<SaveHintFailure, ProductHintId>(
      onException: SaveHintFailure.fromTransaction,
      body: (tx) => hints
          .staged(tx)
          .create(embedding: v1, metadata: h1)
          .mapLeft(SaveHintFailure.fromWrite),
    )
    .run();
```

- `hints.operations.create/update/upsert/delete` return `RowOperation`
  values; `create` and `upsert` require `permissions` (a document created this
  way gets only those). They throw `ArgumentError` for a vector that does not
  fit the collection.
- `hints.staged(transactionId)` has `create` (returns the id), `update`,
  `upsert`, `delete`. A staged call returns no document; the server checks the
  data again at commit, so a bad value fails the commit.
- `commit(operations, {idempotentBy, timeToLive})`: `idempotentBy` is one of
  the creations; after a conflict the client reads that document, and if it
  exists the commit counts as applied before. `run` maps a body failure
  through as is and a transaction failure through `onException`;
  `SaveHintFailure` above stands for your repository's failure type.
- `list(...)` and `delete(transactionId)` manage VectorsDB transactions
  themselves.
- `TransactionException` variants: `NoConnection`, `TimedOut`, `Conflict`,
  `Expired`, `LimitExceeded`, `Forbidden`, `RateLimited`, `Rejected`,
  `ServerError`, `Unconfirmed`, `Unexpected` (prefix `Transaction…`). See
  [tables.md](tables.md) for retries without duplicates.

## Many documents in one request (server only)

A server client has `bulk`, a `VectorBulk`; only a key may write in bulk.

```dart
final hints = ProductHintsClient(vectorsDB: VectorsDB(server.client)); // bulkBatchSize: 100
final created = await hints.bulk.createMany([
  VectorDraft(id: Some(ProductHintId('mug')), embedding: v1, metadata: mug),
  VectorDraft(embedding: v2, metadata: plate), // id made by the client
]).run();                                      // Either<WriteVectorException, PartialList<ProductHintDocument>>
await hints.bulk.upsertMany(drafts).run();      // answer omits documents already as given
final changed = await hints.bulk.updateWhere(   // Either<WriteVectorException, int>
  metadata: Some(archived),                      // replaces the metadata whole
  where: [ProductHintFields.title.startsWith('Old')],
).run();
final deleted = await hints.bulk.deleteWhere(   // Either<DeleteVectorException, int>
  where: [ProductHintFields.inStock.equal(false)],
).run();
```

- More than `bulkBatchSize` drafts: `WriteVectorTooMany`, nothing sent. A
  vector that does not fit: `WriteVectorInvalidEmbedding`, nothing sent. An
  empty list sends nothing.
- A taken id fails the whole `createMany` (`WriteVectorAlreadyExists`).
- `updateWhere` takes `metadata`, `permissions` or both; with neither it fails
  with `WriteVectorRejected` and sends nothing. Without `where`, `updateWhere`
  and `deleteWhere` touch every document of the collection.
- A document written with a key gets only the `permissions` of its draft.

## Failures

Shared variants: `…NoConnection`, `…TimedOut`, `…Forbidden`, `…RateLimited`,
`…ServerError`, `…Unexpected`.

| Type | Methods | Specific variants |
|---|---|---|
| `GetVectorException` | `get` | `NotFound`, `Malformed` |
| `ListVectorsException` | `list`, `nearest` | `InvalidEmbedding` (before the request), `Rejected` (filter the server refuses) |
| `WriteVectorException` | `create`, `update`, `upsert`, staged writes, `bulk.createMany/upsertMany/updateWhere` | `NotFound`, `AlreadyExists`, `InvalidEmbedding` (before the request), `TooMany(count, limit)` (bulk, before the request), `Rejected` (metadata the server refused; `updateWhere` with nothing to change), `Malformed` |
| `DeleteVectorException` | `delete`, `bulk.deleteWhere` | `NotFound`, `Rejected` (filter the server refuses) |

Full names: `GetVectorNotFound`, `ListVectorsInvalidEmbedding`,
`WriteVectorAlreadyExists`, `DeleteVectorNotFound`, ...

## Make embeddings of text (server only)

`TextEmbeddingsClient` in `appwrite_typed_server` asks the Appwrite server to
turn text into vectors. The key needs `embeddings.write`.

```dart
final embeddings = TextEmbeddingsClient(embeddings: Embeddings(server.client));

// One text: the vector, or EmbedTextFailed with the server's reason.
final vector = await embeddings.embed('a cup of tea').run();   // Either<EmbedTextException, List<double>>

// Many texts: one answer per text, same order; no request for an empty list.
final all = await embeddings
    .embedAll(texts, model: TextEmbeddingModel.allMiniLm)
    .run();                                                    // Either<EmbedTextException, List<TextEmbedding>>
all.match(log, (list) {
  for (final (i, embedding) in list.indexed) {
    switch (embedding) {
      case Embedded(:final vector):
        store(texts[i], vector);
      case NotEmbedded(:final message):
        log('${texts[i]}: $message');
    }
  }
});

// Embed and store in one TaskEither chain, with your own failure type:
TaskEither<SaveHintFailure, ProductHintDocument> saveHint(ProductHint hint) =>
    embeddings
        .embed(hint.title)
        .mapLeft(SaveHintFailure.fromEmbed)
        .flatMap(
          (vector) => hints
              .create(embedding: vector, metadata: hint)
              .mapLeft(SaveHintFailure.fromWrite),
        );
```

- Models (`TextEmbeddingModel`): `nomicEmbedText` (default, `dimension` 768)
  and `allMiniLm` (384); `.id` is the server name. Create the collection with
  the `dimension` of the model whose vectors it keeps.
- The server answers per text: `embedAll` can mix `Embedded` and
  `NotEmbedded`.
- Vectors are computed by the separate container `appwrite-embedding`. In
  Appwrite's `docker-compose.yml` it is in the profile `embedding` and does not
  start by default. Start it with
  `docker compose --profile embedding up -d appwrite-embedding` (the Appwrite
  installer does not recreate profile services on upgrade: pull and start it
  again). Only models in `_APP_EMBEDDING_MODELS` (default just
  `nomic-embed-text`) work. On Appwrite 2.8 another model fails the whole
  request with 503 `general_embedding_unavailable`, which `embed` and
  `embedAll` give as `EmbedTextFailed`; Appwrite 2.7 answered per text
  "Error while generating embedding" (`NotEmbedded`).
- `EmbedTextException`: `Failed` (from `embed`: no vector for the text),
  `Rejected`, `NoConnection`, `TimedOut`, `Forbidden`, `RateLimited`,
  `ServerError`, `Unexpected`.
- A Flutter app that needs a query vector calls a function that embeds the
  text (and can run `nearest` there too).

## Server notes

- The server `ProductHintsClient` is the same class on `VectorsDB` of
  `dart_appwrite`; with an API key it writes to any collection whatever its
  permissions. `VectorTransactionsClient` and `VectorCollection` (for a
  collection not in the spec, built with `store: VectorsDBStore(vectorsDB)`,
  `databaseId`, `collectionId`, `dimension`, `toId`, `fromMetadata`,
  `toMetadata`) exist in both packages.
- Key scopes: `vectorsdb.documents.read`, `vectorsdb.documents.write`;
  `awgen pull` needs `vectorsdb.collections.read`.

## Not supported / limits

- Comparisons by order (`greaterThan`, `between`) and sorting on metadata
  keys: the server rejects them. Filter by equality/`isIn`, or keep a value
  you need to compare in a table row.
- Cursor paging and `orderBy` in `nearest`: use `offset`.
- Realtime events of VectorsDB documents: not implemented (whether the
  server sends them on `vectorsdb.*` channels is unverified).
- Creating databases, collections, indexes from app code: `awgen apply` or the
  console does it; `pull` snapshots
  them.
- Bulk document operations in a Flutter package: `bulk` is of a server
  client only; use a transaction `commit` for several writes.
- An index of vectors longer than 2000 numbers: the server cannot build it,
  and awgen rejects `hnsw_*` in `schema` for such a collection. `nearest`
  then compares with every document; where the collection will be large,
  prefer a model that gives 2000 numbers or fewer.
- A row of a table and a vector document in one transaction: impossible on
  the server.
- Embeddings on Flutter: server only.

## See also

- [spec.md](spec.md): `structs` grammar (types, `!`, `default`, `name`, `list`).
- [tables.md](tables.md): `Filter`, `Sort`, `PartialList`, `RowPermissions`,
  `TransactionsClient`, retries without duplicates.
- [server.md](server.md): `AppwriteServer.connect`, API key scopes.
- [functions.md](functions.md): calling a function from the app for embeddings or search.
- [cli.md](cli.md): `pull`, `check`; [errors.md](errors.md), [testing.md](testing.md), [limits.md](limits.md).
- README sections «VectorsDB: векторы и поиск ближайших», «VectorsDB и
  Embeddings на сервере», «Транзакции».

<!-- app-names: SaveHintFailure -->
