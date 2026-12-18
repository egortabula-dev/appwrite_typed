import 'package:appwrite_typed_core/src/call_retry.dart';
import 'package:appwrite_typed_core/src/call_timeout.dart';
import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:appwrite_typed_core/src/observer.dart';
import 'package:appwrite_typed_core/src/partial_list.dart';
import 'package:appwrite_typed_core/src/query.dart';
import 'package:appwrite_typed_core/src/transactions.dart';
import 'package:appwrite_typed_core/src/vector_exceptions.dart';
import 'package:appwrite_typed_core/src/wire.dart';
import 'package:fpdart/fpdart.dart';

/// The key of the vector in a document of VectorsDB.
const vectorEmbeddingKey = 'embeddings';

/// The key of the metadata in a document of VectorsDB.
const vectorMetadataKey = 'metadata';

/// How the nearness of two vectors is measured.
///
/// A search is fast when the collection has an index of the same measure:
/// `hnsw_cosine`, `hnsw_dot` or `hnsw_euclidean`. Without one the server
/// compares the vector with every document.
enum VectorMeasure {
  /// The angle between the vectors, whatever their length: the usual one
  /// for embeddings of text. The distance is one minus the cosine: 0 for
  /// the same direction, 1 for a right angle, 2 for the opposite one.
  cosine,

  /// The dot product, which counts the length of the vectors too. The
  /// distance is the dot product with its sign changed: the larger the
  /// product, the nearer.
  dot,

  /// The straight-line distance between the ends of the vectors.
  euclidean;

  /// The query that sorts the documents by this measure from [vector].
  String _query(List<double> vector) => switch (this) {
    cosine => WireQuery.vectorCosine(vectorEmbeddingKey, vector),
    dot => WireQuery.vectorDot(vectorEmbeddingKey, vector),
    euclidean => WireQuery.vectorEuclidean(vectorEmbeddingKey, vector),
  };
}

/// A document of a VectorsDB collection: a vector and the metadata kept
/// with it.
///
/// [I] is the type of its id and [M] the model of its metadata.
final class VectorDocument<I, M> {
  /// Creates a [VectorDocument].
  const VectorDocument({
    required this.id,
    required this.embedding,
    required this.metadata,
    required this.createdAt,
    required this.updatedAt,
    required this.permissions,
  });

  /// Reads a document from the map the SDK gives, `Document.toMap()`, with
  /// [fromMetadata] for its metadata. A failure when the metadata or a date
  /// does not decode.
  static Either<MappingFailure, VectorDocument<I, M>> fromMap<I, M>(
    Map<String, dynamic> map, {
    required I Function(String id) toId,
    required M Function(Map<String, dynamic> metadata) fromMetadata,
  }) => Either.tryCatch(
    () => VectorDocument(
      id: toId(map[r'$id'] as String),
      embedding: List.unmodifiable([
        for (final value in map[vectorEmbeddingKey] as List? ?? const [])
          (value as num).toDouble(),
      ]),
      metadata: fromMetadata(
        Map<String, dynamic>.from(map[vectorMetadataKey] as Map? ?? const {}),
      ),
      createdAt: DateTime.parse(map[r'$createdAt'] as String),
      updatedAt: DateTime.parse(map[r'$updatedAt'] as String),
      permissions: List.unmodifiable([
        for (final permission in map[r'$permissions'] as List? ?? const [])
          '$permission',
      ]),
    ),
    (error, stackTrace) => MappingFailure(
      itemId: '${map[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// The document id.
  final I id;

  /// The vector, as many values as the dimension of the collection.
  final List<double> embedding;

  /// What is kept with the vector.
  final M metadata;

  /// When the document was created.
  final DateTime createdAt;

  /// When the document was last changed.
  final DateTime updatedAt;

  /// The permissions of the document.
  final List<String> permissions;

  @override
  String toString() => 'VectorDocument($id, $metadata)';
}

/// A document found by a search for the nearest vectors, with how far it
/// is from the vector searched for.
final class NearDocument<I, M> {
  /// Creates a [NearDocument].
  const NearDocument(this.document, this.distance);

  /// The document.
  final VectorDocument<I, M> document;

  /// How far the vector of [document] is from the one searched for, as the
  /// [VectorMeasure] of the search counts it: the smaller, the nearer.
  final double distance;

  @override
  String toString() => 'NearDocument($distance, $document)';
}

/// What a client of a VectorsDB collection asks of the server, through the
/// `VectorsDB` of one SDK. Each package of an SDK implements it; the steps
/// are the same in both.
///
/// A document goes in and out as a map: `data` of the SDK on the way in,
/// `Document.toMap()` on the way out.
abstract interface class VectorStore {
  /// Reads the document [documentId].
  Future<Map<String, dynamic>> get(
    String databaseId,
    String collectionId,
    String documentId,
  );

  /// Reads the documents that match [queries], and how many match when
  /// [total] is set.
  Future<({int total, List<Map<String, dynamic>> documents})> list(
    String databaseId,
    String collectionId,
    List<String> queries, {
    required bool total,
  });

  /// Creates the document [documentId] from [data].
  Future<Map<String, dynamic>> create(
    String databaseId,
    String collectionId,
    String documentId,
    Map<String, dynamic> data, {
    List<String>? permissions,
    String? transactionId,
  });

  /// Changes the document [documentId] with [data].
  Future<Map<String, dynamic>> update(
    String databaseId,
    String collectionId,
    String documentId,
    Map<String, dynamic> data, {
    List<String>? permissions,
    String? transactionId,
  });

  /// Creates the document [documentId] from [data], or replaces it.
  Future<Map<String, dynamic>> upsert(
    String databaseId,
    String collectionId,
    String documentId,
    Map<String, dynamic> data, {
    List<String>? permissions,
    String? transactionId,
  });

  /// Deletes the document [documentId].
  Future<void> delete(
    String databaseId,
    String collectionId,
    String documentId, {
    String? transactionId,
  });

  /// A new unique id, as the SDK makes it.
  String uniqueId();

  /// What [error], thrown by [get], means.
  GetVectorException getFailure(Object error, StackTrace stackTrace);

  /// What [error], thrown by [list], means.
  ListVectorsException listFailure(Object error, StackTrace stackTrace);

  /// What [error], thrown by [create], [update] or [upsert], means.
  WriteVectorException writeFailure(Object error, StackTrace stackTrace);

  /// What [error], thrown by [delete], means.
  DeleteVectorException deleteFailure(Object error, StackTrace stackTrace);
}

/// What [VectorBulk] asks of the server besides what [VectorStore] does:
/// writes of many documents in one request, which only a server key may
/// make. `appwrite_typed_server` implements it.
abstract interface class BulkVectorStore implements VectorStore {
  /// Creates the [documents], each a map with its `$id`, and returns them.
  Future<List<Map<String, dynamic>>> createMany(
    String databaseId,
    String collectionId,
    List<Map<String, dynamic>> documents,
  );

  /// Creates the [documents], or replaces those that exist, and returns
  /// the ones the server wrote.
  Future<List<Map<String, dynamic>>> upsertMany(
    String databaseId,
    String collectionId,
    List<Map<String, dynamic>> documents,
  );

  /// Changes every document that matches [queries] with [data], and
  /// returns how many changed.
  Future<int> updateWhere(
    String databaseId,
    String collectionId,
    Map<String, dynamic> data,
    List<String> queries,
  );

  /// Deletes every document that matches [queries], and returns how many
  /// were deleted.
  Future<int> deleteWhere(
    String databaseId,
    String collectionId,
    List<String> queries,
  );
}

/// A document to write with [VectorBulk.createMany] or
/// [VectorBulk.upsertMany]: what `create` and `upsert` of
/// [VectorCollection] take, as one value.
final class VectorDraft<I, M> {
  /// Creates a [VectorDraft].
  ///
  /// Without [id] the client makes a unique one. Without [permissions] the
  /// document gets none: a write with a key has no user to give them to.
  const VectorDraft({
    required this.embedding,
    required this.metadata,
    this.id = const Option.none(),
    this.permissions = const Option.none(),
  });

  /// The id of the document.
  final Option<I> id;

  /// The vector.
  final List<double> embedding;

  /// The metadata.
  final M metadata;

  /// The permissions of the document.
  final Option<List<String>> permissions;
}

/// The problem with [vector] in a collection of [dimension], if it has one.
Option<String> _problemOf(List<double> vector, int dimension) {
  if (vector.length != dimension) {
    return Some('has ${vector.length} values, the collection takes $dimension');
  }
  for (final (index, value) in vector.indexed) {
    if (value.isNaN || value.isInfinite) {
      return Some('value $index is $value, not a finite number');
    }
  }
  return const None();
}

/// What a client of one VectorsDB collection needs to know about it.
final class _Collection<I extends Object, M> {
  const _Collection({
    required this.store,
    required this.databaseId,
    required this.collectionId,
    required this.dimension,
    required this.toId,
    required this.fromMetadata,
    required this.toMetadata,
    required this.client,
    required this.observer,
    required this.timeout,
  });

  final VectorStore store;
  final String databaseId;
  final String collectionId;
  final int dimension;
  final I Function(String id) toId;
  final M Function(Map<String, dynamic> metadata) fromMetadata;
  final Map<String, dynamic> Function(M metadata) toMetadata;
  final String client;
  final Option<ClientObserver> observer;
  final Option<Duration> timeout;

  ClientCall call(String method, [Option<I> id = const None()]) => ClientCall(
    client: client,
    method: method,
    targetKind: CallTargetKind.vectors,
    target: collectionId,
    itemId: id.map((id) => id as String),
  );

  Either<MappingFailure, VectorDocument<I, M>> decode(
    Map<String, dynamic> map,
  ) => VectorDocument.fromMap(map, toId: toId, fromMetadata: fromMetadata);

  /// The data of a document, or why [embedding] does not fit.
  Either<WriteVectorException, Map<String, dynamic>> data(
    Option<List<double>> embedding,
    Option<M> metadata,
  ) => switch (embedding.flatMap((vector) => _problemOf(vector, dimension))) {
    Some(:final value) => Left(WriteVectorInvalidEmbedding(value)),
    None() => Right({
      if (embedding case Some(:final value)) vectorEmbeddingKey: value,
      if (metadata case Some(:final value))
        vectorMetadataKey: toMetadata(value),
    }),
  };

  TaskEither<WriteVectorException, Map<String, dynamic>> write(
    Future<Map<String, dynamic>> Function(Map<String, dynamic> data) send,
    Option<List<double>> embedding,
    Option<M> metadata,
  ) =>
      TaskEither<WriteVectorException, Map<String, dynamic>>.fromEither(
        data(embedding, metadata),
      ).flatMap(
        (data) => TaskEither.tryCatch(() => send(data), store.writeFailure),
      );
}

/// Everything a client of one VectorsDB collection does with its
/// documents.
///
/// The generated clients are this class with the types of the collection:
/// the id, the model of the metadata and the dimension.
base class VectorCollection<I extends Object, M> {
  /// Creates a [VectorCollection].
  ///
  /// [toId] makes an id of the collection from a string, [fromMetadata] and
  /// [toMetadata] read and write the model of the metadata. [client] is the
  /// name observers see.
  VectorCollection({
    required VectorStore store,
    required String databaseId,
    required String collectionId,
    required int dimension,
    required I Function(String id) toId,
    required M Function(Map<String, dynamic> metadata) fromMetadata,
    required Map<String, dynamic> Function(M metadata) toMetadata,
    String client = 'VectorCollection',
    Option<ClientObserver> observer = const Option.none(),
    Option<Duration> timeout = const Some(defaultCallTimeout),
    Option<RetryPolicy> retry = const Option.none(),
  }) : _retry = retry,
       _c = _Collection(
         store: store,
         databaseId: databaseId,
         collectionId: collectionId,
         dimension: dimension,
         toId: toId,
         fromMetadata: fromMetadata,
         toMetadata: toMetadata,
         client: client,
         observer: observer,
         timeout: timeout,
       );

  final _Collection<I, M> _c;
  final Option<RetryPolicy> _retry;

  /// The number of values in a vector of this collection.
  int get dimension => _c.dimension;

  /// Reads the document with [id].
  TaskEither<GetVectorException, VectorDocument<I, M>> get({required I id}) =>
      TaskEither.tryCatch(
            () => _c.store.get(_c.databaseId, _c.collectionId, id as String),
            _c.store.getFailure,
          )
          .chainEither((map) => _c.decode(map).mapLeft(GetVectorMalformed.new))
          .retried(
            _retry,
            _c.observer,
            _c.call('get', Some(id)),
            within: _c.timeout,
          )
          .timedOut(_c.timeout, GetVectorTimedOut.new)
          .observed(_c.observer, _c.call('get', Some(id)));

  /// Reads a page of the documents matching every filter in [where].
  ///
  /// The metadata of a document that does not decode is in the failures
  /// of the page, not a failure of the read.
  TaskEither<ListVectorsException, PartialList<VectorDocument<I, M>>> list({
    List<Filter<VectorDocument<I, M>>> where = const [],
    List<Sort<VectorDocument<I, M>>> orderBy = const [],
    int limit = 25,
    Option<int> offset = const Option.none(),
    Option<I> cursorAfter = const Option.none(),
    Option<I> cursorBefore = const Option.none(),
    bool countTotal = true,
  }) =>
      TaskEither.tryCatch(
            () => _c.store.list(
              _c.databaseId,
              _c.collectionId,
              rowQueries<VectorDocument<I, M>, I>(
                select: const ['*'],
                where: where,
                orderBy: orderBy,
                limit: Some(limit),
                offset: offset,
                cursorAfter: cursorAfter,
                cursorBefore: cursorBefore,
              ),
              total: countTotal,
            ),
            _c.store.listFailure,
          )
          .map(
            (page) => page.documents
                .map(_c.decode)
                .toPartialList(
                  total: countTotal ? Some(page.total) : const None(),
                  ids: [
                    for (final document in page.documents)
                      document[r'$id'] as String,
                  ],
                  limit: limit,
                ),
          )
          .retried(_retry, _c.observer, _c.call('list'), within: _c.timeout)
          .timedOut(_c.timeout, ListVectorsTimedOut.new)
          .observed(_c.observer, _c.call('list'));

  /// Reads the [limit] documents nearest to [vector], the nearest first,
  /// among those matching every filter in [where].
  ///
  /// [measure] says how nearness is counted; the collection should have an
  /// index of the same measure. Each document comes with its distance.
  /// [offset] skips the nearest ones, for the next page.
  TaskEither<ListVectorsException, PartialList<NearDocument<I, M>>> nearest(
    List<double> vector, {
    VectorMeasure measure = VectorMeasure.cosine,
    List<Filter<VectorDocument<I, M>>> where = const [],
    int limit = 10,
    Option<int> offset = const Option.none(),
  }) => switch (_problemOf(vector, _c.dimension)) {
    Some(:final value) => TaskEither.left(ListVectorsInvalidEmbedding(value)),
    None() =>
      TaskEither.tryCatch(
            () => _c.store.list(_c.databaseId, _c.collectionId, [
              measure._query(vector),
              ...rowQueries<VectorDocument<I, M>, I>(
                select: const ['*'],
                where: where,
                limit: Some(limit),
                offset: offset,
              ),
            ], total: false),
            _c.store.listFailure,
          )
          .map(
            (page) => page.documents
                .map(
                  (map) => _c
                      .decode(map)
                      .map(
                        (document) => NearDocument(
                          document,
                          (map[r'$distance'] as num? ?? double.nan).toDouble(),
                        ),
                      ),
                )
                .toPartialList(total: const None()),
          )
          .retried(_retry, _c.observer, _c.call('nearest'), within: _c.timeout)
          .timedOut(_c.timeout, ListVectorsTimedOut.new)
          .observed(_c.observer, _c.call('nearest')),
  };

  /// Creates a document of [embedding] and [metadata].
  ///
  /// Without [id] the server makes one. Without [permissions] the document
  /// gets those of its creator, in a collection with document security.
  TaskEither<WriteVectorException, VectorDocument<I, M>> create({
    required List<double> embedding,
    required M metadata,
    Option<I> id = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
  }) => _written(
    'create',
    id,
    (data) => _c.store.create(
      _c.databaseId,
      _c.collectionId,
      id.map((id) => id as String).getOrElse(_c.store.uniqueId),
      data,
      permissions: permissions.toNullable(),
    ),
    Some(embedding),
    Some(metadata),
  );

  /// Changes the document with [id]: its vector when [embedding] is given,
  /// its metadata when [metadata] is, its permissions when [permissions]
  /// are.
  ///
  /// The metadata is replaced whole: a key [metadata] does not have is gone
  /// from the document afterwards.
  TaskEither<WriteVectorException, VectorDocument<I, M>> update({
    required I id,
    Option<List<double>> embedding = const Option.none(),
    Option<M> metadata = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
  }) => _written(
    'update',
    Some(id),
    (data) => _c.store.update(
      _c.databaseId,
      _c.collectionId,
      id as String,
      data,
      permissions: permissions.toNullable(),
    ),
    embedding,
    metadata,
  );

  /// Creates the document with [id] from [embedding] and [metadata], or
  /// replaces both when it exists.
  TaskEither<WriteVectorException, VectorDocument<I, M>> upsert({
    required I id,
    required List<double> embedding,
    required M metadata,
    Option<List<String>> permissions = const Option.none(),
  }) => _written(
    'upsert',
    Some(id),
    (data) => _c.store.upsert(
      _c.databaseId,
      _c.collectionId,
      id as String,
      data,
      permissions: permissions.toNullable(),
    ),
    Some(embedding),
    Some(metadata),
  );

  /// Deletes the document with [id].
  TaskEither<DeleteVectorException, Unit> delete({required I id}) =>
      TaskEither.tryCatch(() async {
            await _c.store.delete(_c.databaseId, _c.collectionId, id as String);
            return unit;
          }, _c.store.deleteFailure)
          .timedOut(_c.timeout, DeleteVectorTimedOut.new)
          .observed(_c.observer, _c.call('delete', Some(id)));

  TaskEither<WriteVectorException, VectorDocument<I, M>> _written(
    String method,
    Option<I> id,
    Future<Map<String, dynamic>> Function(Map<String, dynamic> data) send,
    Option<List<double>> embedding,
    Option<M> metadata,
  ) => _c
      .write(send, embedding, metadata)
      .chainEither((map) => _c.decode(map).mapLeft(WriteVectorMalformed.new))
      .timedOut(_c.timeout, WriteVectorTimedOut.new)
      .observed(_c.observer, _c.call(method, id));

  /// The writes of this collection, staged in the transaction
  /// [transactionId] instead of applied at once.
  ///
  /// The transaction is opened and committed by `run` of the transactions
  /// client of VectorsDB, not of TablesDB: each database keeps its own.
  StagedVectorCollection<I, M> staged(TransactionId transactionId) =>
      StagedVectorCollection._(_c, transactionId);

  /// The writes of this collection as values, sent together by `commit` of
  /// the transactions client of VectorsDB.
  VectorOperations<I, M> get operations => VectorOperations._(_c);
}

/// Writes and deletes many documents of a [VectorCollection] in one
/// request each: what only a server key may do.
///
/// Obtained from `bulk` of a generated server client. A call that writes
/// documents takes at most [batchSize] of them; with more it fails with
/// [WriteVectorTooMany] and sends nothing. Calls are not retried: a write
/// that timed out may have gone through.
final class VectorBulk<I extends Object, M> {
  /// The bulk writes of [collection], whose store must be a
  /// [BulkVectorStore]: the one of `appwrite_typed_server` is.
  ///
  /// [batchSize] is `_APP_LIMIT_DATABASE_BATCH` of the server, 100 unless
  /// it is changed.
  VectorBulk(VectorCollection<I, M> collection, {this.batchSize = 100})
    : _c = collection._c,
      _store = switch (collection._c.store) {
        final BulkVectorStore store => store,
        final store => throw ArgumentError.value(
          store,
          'collection',
          'its store writes no documents in bulk',
        ),
      };

  final _Collection<I, M> _c;
  final BulkVectorStore _store;

  /// How many documents a call that writes them takes.
  final int batchSize;

  /// Creates the documents of [documents] in one request.
  ///
  /// An empty [documents] sends nothing. An id that is taken, or that two
  /// documents share, fails the whole call with [WriteVectorAlreadyExists].
  /// A vector that does not fit the collection fails it with
  /// [WriteVectorInvalidEmbedding] before anything is sent. Documents of
  /// the answer whose metadata does not decode are in
  /// [PartialList.failures].
  TaskEither<WriteVectorException, PartialList<VectorDocument<I, M>>>
  createMany(List<VectorDraft<I, M>> documents) =>
      _many('createMany', documents, _store.createMany);

  /// Creates the documents of [documents], or replaces the vector and the
  /// metadata of those that exist, in one request.
  ///
  /// As [createMany] otherwise. The answer leaves out the documents that
  /// were already as given: the server did not write them.
  TaskEither<WriteVectorException, PartialList<VectorDocument<I, M>>>
  upsertMany(List<VectorDraft<I, M>> documents) =>
      _many('upsertMany', documents, _store.upsertMany);

  /// Replaces the metadata, the permissions or both of every document
  /// matching every filter in [where], in one request, and returns how many
  /// changed.
  ///
  /// Without filters every document of the collection changes. With
  /// neither [metadata] nor [permissions] the call fails with
  /// [WriteVectorRejected] and sends nothing. The server answers once it
  /// has changed every document: [WriteVectorTimedOut] does not mean
  /// nothing changed.
  TaskEither<WriteVectorException, int> updateWhere({
    Option<M> metadata = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
    List<Filter<VectorDocument<I, M>>> where = const [],
  }) =>
      (metadata.isNone() && permissions.isNone()
              ? TaskEither<WriteVectorException, int>.left(
                  const WriteVectorRejected(
                    Some('nothing to change: give metadata or permissions'),
                  ),
                )
              : TaskEither<WriteVectorException, int>.tryCatch(
                  () => _store.updateWhere(_c.databaseId, _c.collectionId, {
                    if (metadata case Some(:final value))
                      vectorMetadataKey: _c.toMetadata(value),
                    if (permissions case Some(:final value))
                      r'$permissions': value,
                  }, filterQueries(where)),
                  _store.writeFailure,
                ))
          .timedOut(_c.timeout, WriteVectorTimedOut.new)
          .observed(_c.observer, _call('updateWhere'));

  /// Deletes every document matching every filter in [where], in one
  /// request, and returns how many were deleted.
  ///
  /// Without filters every document of the collection is deleted. The
  /// server answers once it has deleted every document:
  /// [DeleteVectorTimedOut] does not mean nothing was deleted.
  TaskEither<DeleteVectorException, int> deleteWhere({
    List<Filter<VectorDocument<I, M>>> where = const [],
  }) =>
      TaskEither<DeleteVectorException, int>.tryCatch(
            () => _store.deleteWhere(
              _c.databaseId,
              _c.collectionId,
              filterQueries(where),
            ),
            _store.deleteFailure,
          )
          .timedOut(_c.timeout, DeleteVectorTimedOut.new)
          .observed(_c.observer, _call('deleteWhere'));

  ClientCall _call(String method) => ClientCall(
    client: _c.client,
    method: method,
    targetKind: CallTargetKind.vectors,
    target: _c.collectionId,
  );

  TaskEither<WriteVectorException, PartialList<VectorDocument<I, M>>> _many(
    String method,
    List<VectorDraft<I, M>> documents,
    Future<List<Map<String, dynamic>>> Function(
      String databaseId,
      String collectionId,
      List<Map<String, dynamic>> documents,
    )
    send,
  ) {
    if (documents.length > batchSize) {
      return TaskEither.left(WriteVectorTooMany(documents.length, batchSize));
    }
    final maps = <Map<String, dynamic>>[];
    for (final document in documents) {
      switch (_c.data(Some(document.embedding), Some(document.metadata))) {
        case Left(:final value):
          return TaskEither.left(value);
        case Right(:final value):
          maps.add({
            r'$id': document.id
                .map((id) => id as String)
                .getOrElse(_store.uniqueId),
            ...value,
            if (document.permissions case Some(:final value))
              r'$permissions': value,
          });
      }
    }
    if (maps.isEmpty) {
      return TaskEither.right(
        PartialList(items: const [], failures: const [], total: const Some(0)),
      );
    }
    return TaskEither<
          WriteVectorException,
          List<Map<String, dynamic>>
        >.tryCatch(
          () => send(_c.databaseId, _c.collectionId, maps),
          _store.writeFailure,
        )
        .map(
          (written) =>
              written.map(_c.decode).toPartialList(total: Some(written.length)),
        )
        .timedOut(_c.timeout, WriteVectorTimedOut.new)
        .observed(_c.observer, _call(method));
  }
}

/// The writes of a [VectorCollection] staged in a transaction.
///
/// Obtained from [VectorCollection.staged]. Nothing staged here is applied,
/// or visible to other reads, until the transaction is committed. A staged
/// call returns no document: the server checks the data again at the
/// commit, so a wrong value fails the commit, not the call.
final class StagedVectorCollection<I extends Object, M> {
  const StagedVectorCollection._(this._c, this._transactionId);

  final _Collection<I, M> _c;
  final TransactionId _transactionId;

  /// Stages the creation of a document and returns the id it will have.
  TaskEither<WriteVectorException, I> create({
    required List<double> embedding,
    required M metadata,
    Option<I> id = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
  }) {
    final documentId = id
        .map((id) => id as String)
        .getOrElse(_c.store.uniqueId);
    return _staged(
      'create',
      (data) => _c.store.create(
        _c.databaseId,
        _c.collectionId,
        documentId,
        data,
        permissions: permissions.toNullable(),
        transactionId: _transactionId.value,
      ),
      Some(embedding),
      Some(metadata),
    ).map((_) => _c.toId(documentId));
  }

  /// Stages a change of the document with [id], as
  /// [VectorCollection.update] makes it.
  TaskEither<WriteVectorException, Unit> update({
    required I id,
    Option<List<double>> embedding = const Option.none(),
    Option<M> metadata = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
  }) => _staged(
    'update',
    (data) => _c.store.update(
      _c.databaseId,
      _c.collectionId,
      id as String,
      data,
      permissions: permissions.toNullable(),
      transactionId: _transactionId.value,
    ),
    embedding,
    metadata,
  );

  /// Stages the creation or the replacement of the document with [id].
  TaskEither<WriteVectorException, Unit> upsert({
    required I id,
    required List<double> embedding,
    required M metadata,
    Option<List<String>> permissions = const Option.none(),
  }) => _staged(
    'upsert',
    (data) => _c.store.upsert(
      _c.databaseId,
      _c.collectionId,
      id as String,
      data,
      permissions: permissions.toNullable(),
      transactionId: _transactionId.value,
    ),
    Some(embedding),
    Some(metadata),
  );

  /// Stages the deletion of the document with [id].
  TaskEither<DeleteVectorException, Unit> delete({required I id}) =>
      TaskEither.tryCatch(() async {
            await _c.store.delete(
              _c.databaseId,
              _c.collectionId,
              id as String,
              transactionId: _transactionId.value,
            );
            return unit;
          }, _c.store.deleteFailure)
          .timedOut(_c.timeout, DeleteVectorTimedOut.new)
          .observed(_c.observer, _call('delete'));

  ClientCall _call(String method) => ClientCall(
    client: 'Staged${_c.client}',
    method: method,
    targetKind: CallTargetKind.vectors,
    target: _c.collectionId,
  );

  TaskEither<WriteVectorException, Unit> _staged(
    String method,
    Future<Map<String, dynamic>> Function(Map<String, dynamic> data) send,
    Option<List<double>> embedding,
    Option<M> metadata,
  ) => _c
      .write(send, embedding, metadata)
      .map((_) => unit)
      .timedOut(_c.timeout, WriteVectorTimedOut.new)
      .observed(_c.observer, _call(method));
}

/// The writes of a [VectorCollection] as values, for `commit` of the
/// transactions client of VectorsDB.
///
/// The operations are those of rows: a document of VectorsDB is written by
/// the same steps, and the client of VectorsDB sends them under the names
/// of its documents.
final class VectorOperations<I extends Object, M> {
  const VectorOperations._(this._c);

  final _Collection<I, M> _c;

  /// The creation of the document [id]; the id is made by the caller.
  ///
  /// A document created this way gets [permissions] and no others. Pass
  /// `const []` for a collection without document security.
  ///
  /// Throws an [ArgumentError] when [embedding] does not fit the
  /// collection.
  RowOperation create({
    required I id,
    required List<double> embedding,
    required M metadata,
    required List<String> permissions,
  }) => RowOperation.create(
    databaseId: _c.databaseId,
    tableId: _c.collectionId,
    rowId: id as String,
    data: _data(Some(embedding), Some(metadata)),
    permissions: permissions,
  );

  /// The change of the document [id], as [VectorCollection.update] makes
  /// it.
  RowOperation update({
    required I id,
    Option<List<double>> embedding = const Option.none(),
    Option<M> metadata = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
  }) => RowOperation.update(
    databaseId: _c.databaseId,
    tableId: _c.collectionId,
    rowId: id as String,
    data: _data(embedding, metadata),
    permissions: permissions,
  );

  /// The creation or the replacement of the document [id].
  RowOperation upsert({
    required I id,
    required List<double> embedding,
    required M metadata,
    required List<String> permissions,
  }) => RowOperation.upsert(
    databaseId: _c.databaseId,
    tableId: _c.collectionId,
    rowId: id as String,
    data: _data(Some(embedding), Some(metadata)),
    permissions: permissions,
  );

  /// The deletion of the document [id].
  RowOperation delete({required I id}) => RowOperation.delete(
    databaseId: _c.databaseId,
    tableId: _c.collectionId,
    rowId: id as String,
  );

  Map<String, dynamic> _data(
    Option<List<double>> embedding,
    Option<M> metadata,
  ) => _c
      .data(embedding, metadata)
      .getOrElse(
        (failure) => throw ArgumentError.value(
          embedding.toNullable(),
          'embedding',
          (failure as WriteVectorInvalidEmbedding).problem,
        ),
      );
}

/// The operations of rows, as [RowOperation.toMap] gives them, under the
/// names VectorsDB reads: a collection for a table, a document for a row.
List<Map<String, dynamic>> vectorOperationMaps(
  List<Map<String, dynamic>> operations,
) => [
  for (final operation in operations)
    {
      for (final MapEntry(:key, :value) in operation.entries)
        switch (key) {
          'tableId' => 'collectionId',
          'rowId' => 'documentId',
          _ => key,
        }: value,
    },
];
