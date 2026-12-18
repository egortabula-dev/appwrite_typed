import 'dart:convert';

import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_core/internal.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

extension type const NoteId(String value) implements Object {}

final class Note {
  const Note(this.text);

  final String text;

  static Note fromMap(Map<String, dynamic> map) => Note(map['text'] as String);

  Map<String, dynamic> toMap() => {'text': text};
}

typedef NoteDocument = VectorDocument<NoteId, Note>;

const _text = MetadataText<NoteDocument>('text');
const _rank = MetadataValue<NoteDocument, int>('rank');

Map<String, dynamic> _document(
  String id, {
  List<num> embedding = const [1, 0],
  Map<String, dynamic>? metadata,
  num? distance,
}) => {
  r'$id': id,
  r'$createdAt': '2026-12-10T13:18:32.411+00:00',
  r'$updatedAt': '2026-12-10T13:18:32.411+00:00',
  r'$permissions': ['read("any")'],
  'embeddings': embedding,
  'metadata': metadata ?? {'text': id},
  r'$distance': ?distance,
};

/// A store that answers with what the test gives and keeps what it was
/// asked.
final class _Store implements VectorStore {
  final calls = <String>[];
  final queries = <List<String>>[];
  final data = <Map<String, dynamic>>[];
  final transactions = <String?>[];
  Object? error;
  List<Map<String, dynamic>> documents = [];

  Future<T> _answer<T>(T value) async {
    if (error case final error?) throw error;
    return value;
  }

  @override
  Future<Map<String, dynamic>> get(String db, String c, String id) {
    calls.add('get $db/$c/$id');
    return _answer(_document(id));
  }

  @override
  Future<({int total, List<Map<String, dynamic>> documents})> list(
    String db,
    String c,
    List<String> queries, {
    required bool total,
  }) {
    calls.add('list $db/$c total:$total');
    this.queries.add(queries);
    return _answer((total: documents.length, documents: documents));
  }

  Future<Map<String, dynamic>> _write(
    String what,
    String id,
    Map<String, dynamic> data,
    String? transactionId,
  ) {
    calls.add('$what $id');
    this.data.add(data);
    transactions.add(transactionId);
    return _answer(
      _document(
        id,
        embedding: data['embeddings'] as List<num>? ?? const [1, 0],
        metadata: data['metadata'] as Map<String, dynamic>?,
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> create(
    String db,
    String c,
    String id,
    Map<String, dynamic> data, {
    List<String>? permissions,
    String? transactionId,
  }) => _write('create', id, data, transactionId);

  @override
  Future<Map<String, dynamic>> update(
    String db,
    String c,
    String id,
    Map<String, dynamic> data, {
    List<String>? permissions,
    String? transactionId,
  }) => _write('update', id, data, transactionId);

  @override
  Future<Map<String, dynamic>> upsert(
    String db,
    String c,
    String id,
    Map<String, dynamic> data, {
    List<String>? permissions,
    String? transactionId,
  }) => _write('upsert', id, data, transactionId);

  @override
  Future<void> delete(String db, String c, String id, {String? transactionId}) {
    calls.add('delete $id');
    transactions.add(transactionId);
    return _answer(null);
  }

  @override
  String uniqueId() => 'unique';

  @override
  GetVectorException getFailure(Object error, StackTrace stackTrace) =>
      GetVectorUnexpected(error, stackTrace);

  @override
  ListVectorsException listFailure(Object error, StackTrace stackTrace) =>
      ListVectorsUnexpected(error, stackTrace);

  @override
  WriteVectorException writeFailure(Object error, StackTrace stackTrace) =>
      WriteVectorUnexpected(error, stackTrace);

  @override
  DeleteVectorException deleteFailure(Object error, StackTrace stackTrace) =>
      DeleteVectorUnexpected(error, stackTrace);
}

/// A [_Store] that also writes in bulk.
final class _BulkStore extends _Store implements BulkVectorStore {
  final sent = <List<Map<String, dynamic>>>[];

  @override
  Future<List<Map<String, dynamic>>> createMany(
    String db,
    String c,
    List<Map<String, dynamic>> documents,
  ) {
    calls.add('createMany $db/$c');
    sent.add(documents);
    return _answer([
      for (final document in documents)
        _document(
          document[r'$id'] as String,
          metadata: document['metadata'] as Map<String, dynamic>,
        ),
    ]);
  }

  @override
  Future<List<Map<String, dynamic>>> upsertMany(
    String db,
    String c,
    List<Map<String, dynamic>> documents,
  ) {
    calls.add('upsertMany $db/$c');
    sent.add(documents);
    return _answer([
      _document('x', metadata: {'bad': 1}),
    ]);
  }

  @override
  Future<int> updateWhere(
    String db,
    String c,
    Map<String, dynamic> data,
    List<String> queries,
  ) {
    calls.add('updateWhere $db/$c');
    this.data.add(data);
    this.queries.add(queries);
    return _answer(3);
  }

  @override
  Future<int> deleteWhere(String db, String c, List<String> queries) {
    calls.add('deleteWhere $db/$c');
    this.queries.add(queries);
    return _answer(2);
  }
}

void main() {
  late _Store store;
  late VectorCollection<NoteId, Note> notes;

  setUp(() {
    store = _Store();
    notes = VectorCollection(
      store: store,
      databaseId: 'db',
      collectionId: 'notes',
      dimension: 2,
      toId: NoteId.new,
      fromMetadata: Note.fromMap,
      toMetadata: (note) => note.toMap(),
    );
  });

  group('metadata filters', () {
    String query(ColumnFilter<NoteDocument> filter) =>
        filter.toQuery().getOrElse(() => fail('no query'));

    test('compare plain values as objects', () {
      expect(jsonDecode(query(_rank.equal(2))), {
        'method': 'equal',
        'attribute': 'metadata',
        'values': [
          {'rank': 2},
        ],
      });
      expect(jsonDecode(query(_rank.isIn([1, 2]))), {
        'method': 'equal',
        'attribute': 'metadata',
        'values': [
          {'rank': 1},
          {'rank': 2},
        ],
      });
      expect(jsonDecode(query(_rank.notEqual(2))), {
        'method': 'notEqual',
        'attribute': 'metadata',
        'values': [
          {'rank': 2},
        ],
      });
    });

    test('send a ServerEnum by its value', () {
      const kind = MetadataValue<NoteDocument, _Kind>('kind');
      expect(jsonDecode(query(kind.equal(_Kind.giftCard)))['values'], [
        {'kind': 'gift-card'},
      ]);
    });

    test('encode values of an enum', () {
      final kind = MetadataValue<NoteDocument, VectorMeasure>(
        'kind',
        (measure) => measure.name.toUpperCase(),
      );
      expect(jsonDecode(query(kind.equal(VectorMeasure.dot)))['values'], [
        {'kind': 'DOT'},
      ]);
    });

    test('filter text by the path of the key', () {
      expect(jsonDecode(query(_text.startsWith('al'))), {
        'method': 'startsWith',
        'attribute': 'metadata.text',
        'values': ['al'],
      });
      expect(
        jsonDecode(query(_text.notContains('x')))['method'],
        'notContains',
      );
      expect(jsonDecode(query(_text.isNull())), {
        'method': 'isNull',
        'attribute': 'metadata.text',
      });
    });

    test('join with or', () {
      final either = Filter.or([_text.equal('a'), _rank.equal(1)]);
      expect(jsonDecode(query(either))['method'], 'or');
    });
  });

  group('get', () {
    test('decodes the document', () async {
      final document = (await notes.get(id: const NoteId('a')).run()).getOrElse(
        (failure) => fail('$failure'),
      );
      expect(document.id, const NoteId('a'));
      expect(document.embedding, [1.0, 0.0]);
      expect(document.metadata.text, 'a');
      expect(document.permissions, ['read("any")']);
      expect(store.calls, ['get db/notes/a']);
    });

    test('fails with Malformed when the metadata does not decode', () async {
      store.documents = [];
      final broken = VectorCollection<NoteId, Note>(
        store: store,
        databaseId: 'db',
        collectionId: 'notes',
        dimension: 2,
        toId: NoteId.new,
        fromMetadata: (_) => throw const FormatException('no'),
        toMetadata: (note) => note.toMap(),
      );
      final result = await broken.get(id: const NoteId('a')).run();
      expect(result.getLeft().toNullable(), isA<GetVectorMalformed>());
    });

    test('classifies an error by the store', () async {
      store.error = StateError('down');
      final result = await notes.get(id: const NoteId('a')).run();
      expect(result.getLeft().toNullable(), isA<GetVectorUnexpected>());
    });
  });

  group('list', () {
    test('sends the filters and keeps the failures of the page', () async {
      store.documents = [
        _document('a'),
        _document('b', metadata: {'text': 7}),
      ];
      final page =
          (await notes.list(where: [_text.startsWith('a')], limit: 2).run())
              .getOrElse((failure) => fail('$failure'));
      expect(page.items.map((document) => document.id), [const NoteId('a')]);
      expect(page.failures.single.itemId, 'b');
      expect(page.total, const Some(2));
      expect(page.nextRowId, const Some('b'));
      expect(store.queries.single.map((query) => jsonDecode(query)['method']), [
        'select',
        'startsWith',
        'limit',
      ]);
    });
  });

  group('nearest', () {
    test('sends the vector query first and reads the distance', () async {
      store.documents = [
        _document('a', distance: 0),
        _document('b', distance: 0.25),
      ];
      final page =
          (await notes
                  .nearest(
                    [1, 0],
                    measure: VectorMeasure.euclidean,
                    where: [_rank.equal(1)],
                    limit: 2,
                  )
                  .run())
              .getOrElse((failure) => fail('$failure'));
      expect(page.items.map((near) => near.distance), [0.0, 0.25]);
      expect(page.items.last.document.id, const NoteId('b'));
      expect(page.nextRowId, const None());
      expect(jsonDecode(store.queries.single.first), {
        'method': 'vectorEuclidean',
        'attribute': 'embeddings',
        'values': [
          [1.0, 0.0],
        ],
      });
      expect(store.calls.single, 'list db/notes total:false');
    });

    test('refuses a vector of another dimension without a request', () async {
      final result = await notes.nearest([1, 0, 0]).run();
      expect(
        result.getLeft().toNullable(),
        isA<ListVectorsInvalidEmbedding>().having(
          (failure) => failure.problem,
          'problem',
          contains('3 values'),
        ),
      );
      expect(store.calls, isEmpty);
    });

    test('refuses a value that is not finite', () async {
      final result = await notes.nearest([double.nan, 0]).run();
      expect(result.getLeft().toNullable(), isA<ListVectorsInvalidEmbedding>());
      expect(store.calls, isEmpty);
    });
  });

  group('writes', () {
    test('create sends the vector and the metadata', () async {
      final document =
          (await notes
                  .create(embedding: [0, 1], metadata: const Note('hi'))
                  .run())
              .getOrElse((failure) => fail('$failure'));
      expect(document.id, const NoteId('unique'));
      expect(store.data.single, {
        'embeddings': [0.0, 1.0],
        'metadata': {'text': 'hi'},
      });
    });

    test('create refuses a vector of another dimension', () async {
      final result = await notes
          .create(embedding: [1], metadata: const Note('hi'))
          .run();
      expect(result.getLeft().toNullable(), isA<WriteVectorInvalidEmbedding>());
      expect(store.calls, isEmpty);
    });

    test('update sends only what is given', () async {
      await notes
          .update(id: const NoteId('a'), metadata: const Some(Note('new')))
          .run();
      expect(store.data.single, {
        'metadata': {'text': 'new'},
      });
    });

    test('upsert and delete', () async {
      await notes
          .upsert(
            id: const NoteId('a'),
            embedding: [1, 1],
            metadata: const Note('x'),
          )
          .run();
      expect(
        await notes.delete(id: const NoteId('a')).run(),
        right<DeleteVectorException, Unit>(unit),
      );
      expect(store.calls, ['upsert a', 'delete a']);
    });
  });

  group('bulk', () {
    late _BulkStore bulkStore;
    late VectorBulk<NoteId, Note> bulk;

    setUp(() {
      bulkStore = _BulkStore();
      bulk = VectorBulk(
        VectorCollection(
          store: bulkStore,
          databaseId: 'db',
          collectionId: 'notes',
          dimension: 2,
          toId: NoteId.new,
          fromMetadata: Note.fromMap,
          toMetadata: (note) => note.toMap(),
        ),
        batchSize: 2,
      );
    });

    test('needs a store that writes in bulk', () {
      expect(() => VectorBulk(notes), throwsArgumentError);
    });

    test('createMany sends ids, vectors, metadata and permissions', () async {
      final created = await bulk.createMany([
        const VectorDraft(
          id: Some(NoteId('a')),
          embedding: [1, 0],
          metadata: Note('a'),
          permissions: Some(['read("any")']),
        ),
        const VectorDraft(embedding: [0, 1], metadata: Note('b')),
      ]).run();
      expect(bulkStore.sent.single, [
        {
          r'$id': 'a',
          'embeddings': [1.0, 0.0],
          'metadata': {'text': 'a'},
          r'$permissions': ['read("any")'],
        },
        {
          r'$id': 'unique',
          'embeddings': [0.0, 1.0],
          'metadata': {'text': 'b'},
        },
      ]);
      final page = created.getOrElse((failure) => fail('$failure'));
      expect(page.items.map((document) => document.id), [
        const NoteId('a'),
        const NoteId('unique'),
      ]);
    });

    test(
      'refuses too many documents or a bad vector without a request',
      () async {
        const note = VectorDraft<NoteId, Note>(
          embedding: [1, 0],
          metadata: Note('a'),
        );
        final many = await bulk.createMany([note, note, note]).run();
        expect(many.getLeft().toNullable(), isA<WriteVectorTooMany>());
        final short = await bulk.upsertMany([
          const VectorDraft(embedding: [1], metadata: Note('a')),
        ]).run();
        expect(
          short.getLeft().toNullable(),
          isA<WriteVectorInvalidEmbedding>(),
        );
        final empty = await bulk.createMany([]).run();
        expect(empty.getOrElse((failure) => fail('$failure')).items, isEmpty);
        expect(bulkStore.calls, isEmpty);
      },
    );

    test('upsertMany keeps documents that do not decode as failures', () async {
      final page = await bulk.upsertMany([
        const VectorDraft(
          id: Some(NoteId('x')),
          embedding: [1, 0],
          metadata: Note('x'),
        ),
      ]).run();
      expect(
        page.getOrElse((failure) => fail('$failure')).failures,
        hasLength(1),
      );
    });

    test(
      'updateWhere sends the metadata, the permissions and the filters',
      () async {
        final changed = await bulk
            .updateWhere(
              metadata: const Some(Note('z')),
              permissions: const Some([]),
              where: [_text.equal('a')],
            )
            .run();
        expect(changed, right<WriteVectorException, int>(3));
        expect(bulkStore.data.single, {
          'metadata': {'text': 'z'},
          r'$permissions': <String>[],
        });
        expect(bulkStore.queries.single, hasLength(1));
        final nothing = await bulk.updateWhere().run();
        expect(nothing.getLeft().toNullable(), isA<WriteVectorRejected>());
        expect(bulkStore.calls, ['updateWhere db/notes']);
      },
    );

    test('deleteWhere returns how many were deleted', () async {
      final deleted = await bulk.deleteWhere().run();
      expect(deleted, right<DeleteVectorException, int>(2));
      expect(bulkStore.queries.single, isEmpty);
    });
  });

  group('transactions', () {
    test('staged writes carry the transaction', () async {
      final staged = notes.staged(const TransactionId('t'));
      final id = await staged
          .create(embedding: [1, 0], metadata: const Note('a'))
          .run();
      expect(id, right<WriteVectorException, NoteId>(const NoteId('unique')));
      await staged.delete(id: const NoteId('b')).run();
      expect(store.transactions, ['t', 't']);
    });

    test('operations are renamed for VectorsDB', () {
      final create = notes.operations.create(
        id: const NoteId('a'),
        embedding: [1, 0],
        metadata: const Note('a'),
        permissions: const [],
      );
      expect(vectorOperationMaps([create.toMap()]), [
        {
          'action': 'create',
          'databaseId': 'db',
          'collectionId': 'notes',
          'documentId': 'a',
          'data': {
            'embeddings': [1.0, 0.0],
            'metadata': {'text': 'a'},
            r'$permissions': <String>[],
          },
        },
      ]);
    });

    test('an operation with a vector that does not fit throws', () {
      expect(
        () => notes.operations.update(
          id: const NoteId('a'),
          embedding: const Some([1]),
        ),
        throwsArgumentError,
      );
    });
  });
}

enum _Kind implements ServerEnum {
  giftCard('gift-card');

  const _Kind(this.value);

  @override
  final String value;
}
