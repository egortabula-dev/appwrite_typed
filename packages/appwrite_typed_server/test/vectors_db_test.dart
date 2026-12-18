import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart' as enums;
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

extension type const NoteId(String value) implements Object {}

models.Document _document(String id, {num? distance}) =>
    models.Document.fromMap({
      r'$id': id,
      r'$createdAt': '2026-12-10T00:00:00.000+00:00',
      r'$updatedAt': '2026-12-10T00:00:00.000+00:00',
      r'$permissions': <String>[],
      'embeddings': [1, 0],
      'metadata': {'text': id},
      r'$distance': ?distance,
    });

models.Transaction _transaction(String status) => models.Transaction.fromMap({
  r'$id': 't1',
  r'$createdAt': '2026-12-10T00:00:00.000+00:00',
  r'$updatedAt': '2026-12-10T00:00:00.000+00:00',
  'status': status,
  'operations': 0,
  'expiresAt': '2026-12-10T00:05:00.000+00:00',
});

/// The VectorsDB of dart_appwrite with its calls written down.
class _FakeVectorsDB implements VectorsDB {
  _FakeVectorsDB({this.error});

  final Object? error;
  final calls = <String>[];
  final operations = <List<Map<dynamic, dynamic>>>[];

  @override
  Future<models.Document> getDocument({
    required String databaseId,
    required String collectionId,
    required String documentId,
    List<String>? queries,
    String? transactionId,
  }) async {
    calls.add('get $databaseId/$collectionId/$documentId');
    if (error case final error?) throw error;
    return _document(documentId);
  }

  @override
  Future<models.DocumentList> createDocuments({
    required String databaseId,
    required String collectionId,
    required List<Map<dynamic, dynamic>> documents,
    String? transactionId,
  }) async {
    calls.add('createMany ${documents.map((d) => d[r'$id']).join(',')}');
    if (error case final error?) throw error;
    return models.DocumentList(
      total: documents.length,
      documents: [for (final d in documents) _document(d[r'$id'] as String)],
    );
  }

  @override
  Future<models.DocumentList> upsertDocuments({
    required String databaseId,
    required String collectionId,
    required List<Map<dynamic, dynamic>> documents,
    String? transactionId,
  }) async {
    calls.add('upsertMany ${documents.length}');
    if (error case final error?) throw error;
    return models.DocumentList(total: 0, documents: const []);
  }

  @override
  Future<models.DocumentList> updateDocuments({
    required String databaseId,
    required String collectionId,
    Map<dynamic, dynamic>? data,
    List<String>? queries,
    String? transactionId,
  }) async {
    calls.add('updateWhere $data ${queries?.length}');
    if (error case final error?) throw error;
    return models.DocumentList(total: 4, documents: const []);
  }

  @override
  Future<models.DocumentList> deleteDocuments({
    required String databaseId,
    required String collectionId,
    List<String>? queries,
    String? transactionId,
  }) async {
    calls.add('deleteWhere ${queries?.length}');
    if (error case final error?) throw error;
    return models.DocumentList(total: 5, documents: const []);
  }

  @override
  Future<models.DocumentList> createQuery({
    required String databaseId,
    required String collectionId,
    List<String>? queries,
    String? transactionId,
    bool? total,
    int? ttl,
  }) async {
    calls.add('list total=$total');
    if (error case final error?) throw error;
    return models.DocumentList(
      total: 2,
      documents: [_document('a', distance: 0), _document('b', distance: 0.5)],
    );
  }

  @override
  Future<models.Document> createDocument({
    required String databaseId,
    required String collectionId,
    required String documentId,
    required Map<dynamic, dynamic> data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    calls.add('create $documentId in $transactionId');
    if (error case final error?) throw error;
    return _document(documentId);
  }

  @override
  Future<dynamic> deleteDocument({
    required String databaseId,
    required String collectionId,
    required String documentId,
    String? transactionId,
  }) async {
    calls.add('delete $documentId');
    if (error case final error?) throw error;
  }

  @override
  Future<models.Transaction> createTransaction({int? ttl}) async {
    calls.add('open');
    return _transaction('pending');
  }

  @override
  Future<models.Transaction> createOperations({
    required String transactionId,
    List<Map<dynamic, dynamic>>? operations,
  }) async {
    calls.add('stage $transactionId');
    this.operations.add(operations!);
    return _transaction('pending');
  }

  @override
  Future<models.Transaction> updateTransaction({
    required String transactionId,
    bool? commit,
    bool? rollback,
  }) async {
    calls.add(commit ?? false ? 'commit' : 'roll back');
    return _transaction(commit ?? false ? 'committed' : 'rolled_back');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeEmbeddings implements Embeddings {
  _FakeEmbeddings(this.embeddings);

  final List<models.Embedding> embeddings;
  final calls = <String>[];

  @override
  Future<models.EmbeddingList> createTextEmbeddings({
    required List<String> texts,
    enums.EmbeddingModel? model,
  }) async {
    calls.add('${model?.value} ${texts.length}');
    return models.EmbeddingList(
      total: embeddings.length,
      embeddings: embeddings,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

models.Embedding _embedding(List<double> vector, [String error = '']) =>
    models.Embedding(
      model: 'nomic-embed-text',
      dimension: 768,
      embedding: vector,
      error: error,
    );

VectorCollection<NoteId, String> _notes(VectorsDB vectorsDB) =>
    VectorCollection(
      store: VectorsDBStore(vectorsDB),
      databaseId: 'db',
      collectionId: 'notes',
      dimension: 2,
      toId: NoteId.new,
      fromMetadata: (metadata) => metadata['text'] as String,
      toMetadata: (text) => {'text': text},
    );

void main() {
  group('VectorsDBStore', () {
    test('reads the documents as the server sends them', () async {
      final vectorsDB = _FakeVectorsDB();
      final document =
          (await _notes(vectorsDB).get(id: const NoteId('a')).run()).getOrElse(
            (failure) => fail('$failure'),
          );
      expect(document.metadata, 'a');
      expect(document.embedding, [1.0, 0.0]);
      expect(vectorsDB.calls, ['get db/notes/a']);
    });

    test('reads the distance of a search', () async {
      final page = (await _notes(
        _FakeVectorsDB(),
      ).nearest([0, 1]).run()).getOrElse((failure) => fail('$failure'));
      expect(page.items.map((near) => near.distance), [0.0, 0.5]);
    });

    test('classifies the errors of the server', () async {
      AppwriteException error(int code, String type) =>
          AppwriteException('', code, type, '{}');
      final missing = _notes(
        _FakeVectorsDB(error: error(404, 'document_not_found')),
      );
      expect(
        (await missing.get(id: const NoteId('a')).run()).getLeft().toNullable(),
        isA<GetVectorNotFound>(),
      );
      expect(
        (await missing.delete(id: const NoteId('a')).run())
            .getLeft()
            .toNullable(),
        isA<DeleteVectorNotFound>(),
      );
      final taken = _notes(
        _FakeVectorsDB(error: error(409, 'document_already_exists')),
      );
      expect(
        (await taken.create(embedding: [1, 0], metadata: 'a').run())
            .getLeft()
            .toNullable(),
        isA<WriteVectorAlreadyExists>(),
      );
      final invalid = _notes(
        _FakeVectorsDB(error: error(400, 'document_invalid_structure')),
      );
      expect(
        (await invalid.create(embedding: [1, 0], metadata: 'a').run())
            .getLeft()
            .toNullable(),
        isA<WriteVectorRejected>(),
      );
      final refused = _notes(
        _FakeVectorsDB(error: error(400, 'general_query_invalid')),
      );
      expect(
        (await refused.list().run()).getLeft().toNullable(),
        isA<ListVectorsRejected>(),
      );
      final down = _notes(_FakeVectorsDB(error: error(503, 'general_unknown')));
      expect(
        (await down.list().run()).getLeft().toNullable(),
        isA<ListVectorsServerError>(),
      );
      final unauthorized = _notes(
        _FakeVectorsDB(error: error(401, 'user_unauthorized')),
      );
      expect(
        (await unauthorized.get(id: const NoteId('a')).run())
            .getLeft()
            .toNullable(),
        isA<GetVectorForbidden>(),
      );
    });
  });

  group('VectorBulk', () {
    test('writes and deletes through the bulk calls of the SDK', () async {
      final vectorsDB = _FakeVectorsDB();
      final bulk = VectorBulk(_notes(vectorsDB));
      final created = (await bulk.createMany([
        const VectorDraft(
          id: Some(NoteId('a')),
          embedding: [1, 0],
          metadata: 'a',
        ),
      ]).run()).getOrElse((failure) => fail('$failure'));
      expect(created.items.single.id, const NoteId('a'));
      final upserted = (await bulk.upsertMany([
        const VectorDraft(
          id: Some(NoteId('a')),
          embedding: [1, 0],
          metadata: 'a',
        ),
      ]).run()).getOrElse((failure) => fail('$failure'));
      expect(upserted.items, isEmpty);
      expect(
        await bulk.updateWhere(metadata: const Some('z')).run(),
        right<WriteVectorException, int>(4),
      );
      expect(
        await bulk.deleteWhere().run(),
        right<DeleteVectorException, int>(5),
      );
      expect(vectorsDB.calls, [
        'createMany a',
        'upsertMany 1',
        'updateWhere {metadata: {text: z}} 0',
        'deleteWhere 0',
      ]);
    });

    test('classifies the errors of the server', () async {
      AppwriteException error(int code, String type) =>
          AppwriteException('', code, type, '{}');
      final taken = VectorBulk(
        _notes(_FakeVectorsDB(error: error(409, 'document_already_exists'))),
      );
      expect(
        (await taken.createMany([
          const VectorDraft(embedding: [1, 0], metadata: 'a'),
        ]).run()).getLeft().toNullable(),
        isA<WriteVectorAlreadyExists>(),
      );
      final refused = VectorBulk(
        _notes(_FakeVectorsDB(error: error(400, 'general_query_invalid'))),
      );
      expect(
        (await refused.deleteWhere().run()).getLeft().toNullable(),
        isA<DeleteVectorRejected>(),
      );
    });
  });

  group('VectorTransactionsClient', () {
    test('sends the operations under the names of documents', () async {
      final vectorsDB = _FakeVectorsDB();
      final notes = _notes(vectorsDB);
      final result = await VectorTransactionsClient(vectorsDB: vectorsDB)
          .commit([
            notes.operations.create(
              id: const NoteId('a'),
              embedding: [1, 0],
              metadata: 'a',
              permissions: const [],
            ),
            notes.operations.delete(id: const NoteId('b')),
          ])
          .run();
      expect(result, right<TransactionException, Unit>(unit));
      expect(vectorsDB.calls, ['open', 'stage t1', 'commit']);
      expect(vectorsDB.operations.single.map((operation) => operation.keys), [
        ['action', 'databaseId', 'collectionId', 'documentId', 'data'],
        ['action', 'databaseId', 'collectionId', 'documentId'],
      ]);
    });

    test('runs staged writes in the transaction', () async {
      final vectorsDB = _FakeVectorsDB();
      final notes = _notes(vectorsDB);
      final result = await VectorTransactionsClient(vectorsDB: vectorsDB)
          .run<WriteVectorException, NoteId>(
            body: (transactionId) => notes
                .staged(transactionId)
                .create(
                  id: const Some(NoteId('a')),
                  embedding: [1, 0],
                  metadata: 'a',
                ),
            onException: (exception) =>
                WriteVectorUnexpected(exception, StackTrace.empty),
          )
          .run();
      expect(result, right<WriteVectorException, NoteId>(const NoteId('a')));
      expect(vectorsDB.calls, ['open', 'create a in t1', 'commit']);
    });
  });

  group('TextEmbeddingsClient', () {
    test('gives each text its embedding or the reason', () async {
      final embeddings = _FakeEmbeddings([
        _embedding([0.5, 0.25]),
        _embedding([], 'Error while generating embedding'),
      ]);
      final result =
          (await TextEmbeddingsClient(embeddings: embeddings).embedAll(
            ['a', 'b'],
            model: TextEmbeddingModel.allMiniLm,
          ).run()).getOrElse((failure) => fail('$failure'));
      expect(result.first, isA<Embedded>());
      expect((result.first as Embedded).vector, [0.5, 0.25]);
      expect(
        result.last,
        isA<NotEmbedded>().having(
          (embedding) => embedding.message,
          'message',
          'Error while generating embedding',
        ),
      );
      expect(embeddings.calls, ['all-minilm 2']);
    });

    test('fails one text the server could not embed', () async {
      final embeddings = _FakeEmbeddings([_embedding([], 'no model')]);
      final result = await TextEmbeddingsClient(
        embeddings: embeddings,
      ).embed('a').run();
      expect(
        result.getLeft().toNullable(),
        isA<EmbedTextFailed>().having(
          (failure) => failure.message,
          'message',
          'no model',
        ),
      );
    });

    test('a model the server does not run fails the whole request on '
        'Appwrite 2.8', () {
      const message = 'The embedding service could not generate embeddings.';
      expect(
        embedTextExceptionOf(
          AppwriteException(message, 503, 'general_embedding_unavailable'),
          StackTrace.empty,
        ),
        isA<EmbedTextFailed>().having(
          (failure) => failure.message,
          'message',
          message,
        ),
      );
      expect(
        embedTextExceptionOf(
          AppwriteException('', 503, 'general_unknown', '{}'),
          StackTrace.empty,
        ),
        isA<EmbedTextServerError>(),
      );
    });

    test('sends nothing for no text', () async {
      final embeddings = _FakeEmbeddings([]);
      final result = await TextEmbeddingsClient(
        embeddings: embeddings,
      ).embedAll([]).run();
      expect(result.getOrElse((_) => fail('failed')), isEmpty);
      expect(embeddings.calls, isEmpty);
    });

    test('knows the dimension of each model', () {
      expect(TextEmbeddingModel.nomicEmbedText.dimension, 768);
      expect(TextEmbeddingModel.allMiniLm.id, 'all-minilm');
    });
  });
}
