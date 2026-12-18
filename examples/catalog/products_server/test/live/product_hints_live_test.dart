// The generated client of the VectorsDB collection `product_hints` against
// the test server, through dart_appwrite, and the embeddings of text.
//
// Skipped unless APPWRITE_API_KEY is set. The client names its database,
// `catalog_vectors`, so the test makes that database with the collection of
// the snapshot, of dimension 4, and deletes it at the end, with every
// transaction of VectorsDB that was not there before it. It shares the
// database with the live test of products_client: run them one after the
// other.
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart' as enums;
import 'package:fpdart/fpdart.dart';
import 'package:products_server/products_server.dart';
import 'package:test/test.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

const _database = 'catalog_vectors';
const _collection = 'product_hints';

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

/// The failure of [task], or a failed test with its value.
Future<E> _failure<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).match(
      (failure) => failure,
      (value) => fail('expected a failure, got $value'),
    );

ProductHint _hint(
  String title, {
  ProductHintKind? kind,
  double? price,
  bool inStock = true,
  List<String> tags = const [],
}) => ProductHint(
  title: title,
  kind: Option.fromNullable(kind).map(KnownValue.new),
  price: Option.fromNullable(price),
  inStock: inStock,
  tags: tags,
);

void main() {
  late VectorsDB vectorsDB;
  late ProductHintsClient hints;
  late VectorTransactionsClient transactions;
  late TextEmbeddingsClient embeddings;
  var databaseMade = false;
  final before = <TransactionId>{};

  setUpAll(() async {
    if (_key == null) return;
    final server = AppwriteServer.connect(
      endpoint: _endpoint,
      project: _project,
      apiKey: _key!,
    );
    vectorsDB = VectorsDB(server.client);
    hints = ProductHintsClient(vectorsDB: vectorsDB);
    transactions = VectorTransactionsClient(vectorsDB: vectorsDB);
    embeddings = TextEmbeddingsClient(embeddings: Embeddings(server.client));
    before.addAll(
      (await _value(
        transactions.list(limit: 100),
      )).items.map((transaction) => transaction.id),
    );
    await vectorsDB.create(databaseId: _database, name: 'FRL-658 live test');
    databaseMade = true;
    await vectorsDB.createCollection(
      databaseId: _database,
      collectionId: _collection,
      name: 'product hints',
      dimension: 4,
      permissions: [Permission.read(Role.any())],
    );
    await vectorsDB.createIndex(
      databaseId: _database,
      collectionId: _collection,
      key: 'by_cosine',
      type: enums.VectorsDBIndexType.hnswCosine,
      attributes: ['embeddings'],
    );
  });

  tearDownAll(() async {
    if (_key == null) return;
    if (databaseMade) await vectorsDB.delete(databaseId: _database);
    final after = await _value(transactions.list(limit: 100));
    for (final transaction in after.items) {
      if (!before.contains(transaction.id)) {
        await _value(transactions.delete(transaction.id));
      }
    }
  });

  final skip = _key == null ? 'APPWRITE_API_KEY is not set' : false;

  group('a VectorsDB collection on the server', skip: skip, () {
    setUp(() async {
      // Every test starts from an empty collection.
      final page = await _value(hints.list(limit: 100));
      for (final document in page.items) {
        await _value(hints.delete(id: document.id));
      }
    });

    test('creates, reads, changes, replaces and deletes a document', () async {
      final created = await _value(
        hints.create(
          id: const Some(ProductHintId('mug')),
          embedding: [1, 0, 0, 0],
          metadata: _hint(
            'Mug',
            kind: ProductHintKind.physical,
            price: 9.5,
            tags: ['kitchen'],
          ),
        ),
      );
      expect(created.id, const ProductHintId('mug'));
      expect(created.embedding, [1.0, 0.0, 0.0, 0.0]);

      final read = await _value(hints.get(id: const ProductHintId('mug')));
      expect(read.metadata.title, 'Mug');
      expect(
        read.metadata.kind,
        const Some(KnownValue(ProductHintKind.physical)),
      );
      expect(read.metadata.price, const Some(9.5));
      expect(read.metadata.tags, ['kitchen']);

      // The metadata is replaced whole: the price is gone.
      final changed = await _value(
        hints.update(
          id: const ProductHintId('mug'),
          metadata: Some(_hint('Big mug', inStock: false)),
        ),
      );
      expect(changed.metadata.title, 'Big mug');
      expect(changed.metadata.price, const None());
      expect(changed.metadata.inStock, isFalse);
      expect(changed.embedding, [1.0, 0.0, 0.0, 0.0]);

      final replaced = await _value(
        hints.upsert(
          id: const ProductHintId('mug'),
          embedding: [0, 1, 0, 0],
          metadata: _hint('Cup'),
        ),
      );
      expect(replaced.embedding, [0.0, 1.0, 0.0, 0.0]);
      final added = await _value(
        hints.upsert(
          id: const ProductHintId('plate'),
          embedding: [0, 0, 1, 0],
          metadata: _hint('Plate'),
        ),
      );
      expect(added.metadata.title, 'Plate');

      await _value(hints.delete(id: const ProductHintId('mug')));
      expect(
        await _failure(hints.get(id: const ProductHintId('mug'))),
        isA<GetVectorNotFound>(),
      );
    });

    test('tells the failures of the server apart', () async {
      await _value(
        hints.create(
          id: const Some(ProductHintId('mug')),
          embedding: [1, 0, 0, 0],
          metadata: _hint('Mug'),
        ),
      );
      expect(
        await _failure(
          hints.create(
            id: const Some(ProductHintId('mug')),
            embedding: [1, 0, 0, 0],
            metadata: _hint('Mug'),
          ),
        ),
        isA<WriteVectorAlreadyExists>(),
      );
      expect(
        await _failure(
          hints.update(
            id: const ProductHintId('none'),
            metadata: Some(_hint('None')),
          ),
        ),
        isA<WriteVectorNotFound>(),
      );
      expect(
        await _failure(hints.delete(id: const ProductHintId('none'))),
        isA<DeleteVectorNotFound>(),
      );
      // A vector of another length is refused before it is sent.
      expect(
        await _failure(
          hints.create(embedding: [1, 0, 0], metadata: _hint('Short')),
        ),
        isA<WriteVectorInvalidEmbedding>(),
      );
    });
    test('filters by the keys of the metadata', () async {
      Future<void> put(String id, ProductHint hint) => _value(
        hints.create(
          id: Some(ProductHintId(id)),
          embedding: [1, 0, 0, 0],
          metadata: hint,
        ),
      );
      await put(
        'mug',
        _hint('Mug', kind: ProductHintKind.physical, price: 9.5, tags: ['k']),
      );
      await put('ebook', _hint('E-book', kind: ProductHintKind.digital));
      await put(
        'card',
        _hint('Gift card', kind: ProductHintKind.giftCard, inStock: false),
      );

      Future<List<String>> ids(List<Filter<ProductHintDocument>> where) async {
        final page = await _value(hints.list(where: where));
        return [for (final document in page.items) document.id.value]..sort();
      }

      expect(await ids([ProductHintFields.title.equal('Mug')]), ['mug']);
      expect(await ids([ProductHintFields.title.startsWith('E')]), ['ebook']);
      expect(await ids([ProductHintFields.title.contains('card')]), ['card']);
      expect(await ids([ProductHintFields.title.notEndsWith('k')]), [
        'card',
        'mug',
      ]);
      expect(
        await ids([ProductHintFields.kind.equal(ProductHintKind.giftCard)]),
        ['card'],
      );
      expect(
        await ids([
          ProductHintFields.kind.isIn([
            ProductHintKind.physical,
            ProductHintKind.digital,
          ]),
        ]),
        ['ebook', 'mug'],
      );
      expect(await ids([ProductHintFields.inStock.equal(false)]), ['card']);
      expect(await ids([ProductHintFields.price.equal(9.5)]), ['mug']);
      expect(await ids([ProductHintFields.price.isNotNull()]), ['mug']);
      expect(await ids([ProductHintFields.price.isNull()]), ['card', 'ebook']);
      expect(
        await ids([ProductHintFields.kind.notEqual(ProductHintKind.physical)]),
        ['card', 'ebook'],
      );
      expect(
        await ids([
          Filter.or([
            ProductHintFields.title.equal('Mug'),
            ProductHintFields.inStock.equal(false),
          ]),
        ]),
        ['card', 'mug'],
      );
      expect(
        await ids([
          ProductHintFields.id.isIn(const [ProductHintId('mug')]),
        ]),
        ['mug'],
      );
      final page = await _value(
        hints.list(orderBy: [ProductHintFields.createdAt.desc], limit: 2),
      );
      expect(page.items.map((document) => document.id.value), [
        'card',
        'ebook',
      ]);
      expect(page.total, const Some(3));
    });

    test('finds the nearest documents with their distance', () async {
      Future<void> put(
        String id,
        List<double> embedding, {
        bool stock = true,
      }) => _value(
        hints.create(
          id: Some(ProductHintId(id)),
          embedding: embedding,
          metadata: _hint(id, inStock: stock),
        ),
      );
      await put('east', [1, 0, 0, 0]);
      await put('north', [0, 1, 0, 0]);
      await put('north_east', [0.9, 0.1, 0, 0], stock: false);

      final cosine = await _value(hints.nearest([1, 0, 0, 0], limit: 3));
      expect(cosine.items.map((near) => near.document.id.value), [
        'east',
        'north_east',
        'north',
      ]);
      expect(cosine.items.first.distance, closeTo(0, 1e-6));
      expect(cosine.items.last.distance, closeTo(1, 1e-6));

      final euclidean = await _value(
        hints.nearest([0, 1, 0, 0], measure: VectorMeasure.euclidean, limit: 2),
      );
      expect(euclidean.items.map((near) => near.document.id.value), [
        'north',
        'north_east',
      ]);
      expect(euclidean.items.last.distance, closeTo(1.2728, 1e-3));

      final dot = await _value(
        hints.nearest([1, 0, 0, 0], measure: VectorMeasure.dot, limit: 1),
      );
      expect(dot.items.single.document.id.value, 'east');
      expect(dot.items.single.distance, closeTo(-1, 1e-6));

      final inStock = await _value(
        hints.nearest(
          [1, 0, 0, 0],
          where: [ProductHintFields.inStock.equal(true)],
        ),
      );
      expect(inStock.items.map((near) => near.document.id.value), [
        'east',
        'north',
      ]);

      final next = await _value(
        hints.nearest([1, 0, 0, 0], limit: 1, offset: const Some(1)),
      );
      expect(next.items.single.document.id.value, 'north_east');

      expect(
        await _failure(hints.nearest([1, 0])),
        isA<ListVectorsInvalidEmbedding>(),
      );
    });

    test('writes in one transaction, or not at all', () async {
      await _value(
        hints.create(
          id: const Some(ProductHintId('old')),
          embedding: [0, 0, 0, 1],
          metadata: _hint('Old'),
        ),
      );
      await _value(
        transactions.commit([
          hints.operations.create(
            id: const ProductHintId('a'),
            embedding: [1, 0, 0, 0],
            metadata: _hint('A'),
            permissions: const [],
          ),
          hints.operations.update(
            id: const ProductHintId('old'),
            metadata: Some(_hint('Renamed')),
          ),
          hints.operations.delete(id: const ProductHintId('old')),
        ]),
      );
      expect(
        (await _value(hints.get(id: const ProductHintId('a')))).metadata.title,
        'A',
      );
      expect(
        await _failure(hints.get(id: const ProductHintId('old'))),
        isA<GetVectorNotFound>(),
      );

      // A creation of an id that is taken fails the commit, and the other
      // creation of the transaction is not applied either.
      final refused = await transactions.commit([
        hints.operations.create(
          id: const ProductHintId('b'),
          embedding: [0, 1, 0, 0],
          metadata: _hint('B'),
          permissions: const [],
        ),
        hints.operations.create(
          id: const ProductHintId('a'),
          embedding: [0, 1, 0, 0],
          metadata: _hint('A again'),
          permissions: const [],
        ),
      ]).run();
      expect(refused.isLeft(), isTrue);
      expect(
        await _failure(hints.get(id: const ProductHintId('b'))),
        isA<GetVectorNotFound>(),
      );

      final id = await _value(
        transactions.run<WriteVectorException, ProductHintId>(
          body: (transactionId) => hints
              .staged(transactionId)
              .create(embedding: [0, 0, 1, 0], metadata: _hint('Staged')),
          onException: (exception) =>
              WriteVectorUnexpected(exception, StackTrace.current),
        ),
      );
      expect((await _value(hints.get(id: id))).metadata.title, 'Staged');
    });

    test('writes and deletes many documents in one request', () async {
      VectorDraft<ProductHintId, ProductHint> draft(
        String id,
        List<double> embedding,
        String title,
      ) => VectorDraft(
        id: Some(ProductHintId(id)),
        embedding: embedding,
        metadata: _hint(title),
      );

      final created = await _value(
        hints.bulk.createMany([
          draft('a', [1, 0, 0, 0], 'A'),
          draft('b', [0, 1, 0, 0], 'B'),
          draft('c', [0, 0, 1, 0], 'C'),
        ]),
      );
      expect(created.items.map((document) => document.id.value), [
        'a',
        'b',
        'c',
      ]);
      expect(created.failures, isEmpty);

      expect(
        await _failure(
          hints.bulk.createMany([
            draft('a', [1, 0, 0, 0], 'A again'),
          ]),
        ),
        isA<WriteVectorAlreadyExists>(),
      );
      expect(
        await _failure(
          hints.bulk.createMany([
            draft('d', [1, 0], 'Short'),
          ]),
        ),
        isA<WriteVectorInvalidEmbedding>(),
      );
      expect(
        await _failure(
          ProductHintsClient(
            vectorsDB: vectorsDB,
            bulkBatchSize: 1,
          ).bulk.createMany([
            draft('d', [1, 0, 0, 0], 'D'),
            draft('e', [1, 0, 0, 0], 'E'),
          ]),
        ),
        isA<WriteVectorTooMany>(),
      );

      final upserted = await _value(
        hints.bulk.upsertMany([
          draft('a', [0, 0, 0, 1], 'A2'),
          draft('d', [1, 1, 0, 0], 'D'),
        ]),
      );
      expect(
        upserted.items.map((document) => document.id.value).toList()..sort(),
        ['a', 'd'],
      );
      expect(
        (await _value(hints.get(id: const ProductHintId('a')))).embedding,
        [0.0, 0.0, 0.0, 1.0],
      );

      final changed = await _value(
        hints.bulk.updateWhere(
          metadata: Some(_hint('Renamed', inStock: false)),
          where: [
            ProductHintFields.id.isIn(const [
              ProductHintId('b'),
              ProductHintId('c'),
            ]),
          ],
        ),
      );
      expect(changed, 2);
      final b = await _value(hints.get(id: const ProductHintId('b')));
      expect(b.metadata.title, 'Renamed');
      expect(b.embedding, [0.0, 1.0, 0.0, 0.0]);
      expect(
        await _failure(hints.bulk.updateWhere()),
        isA<WriteVectorRejected>(),
      );

      final deleted = await _value(
        hints.bulk.deleteWhere(
          where: [ProductHintFields.title.equal('Renamed')],
        ),
      );
      expect(deleted, 2);
      final left = await _value(hints.list());
      expect(left.items.map((document) => document.id.value).toList()..sort(), [
        'a',
        'd',
      ]);
    });
  });

  group('embeddings of text', skip: skip, () {
    test('come as vectors of the dimension of the model, in the order of '
        'the texts, and close texts get close vectors', () async {
      final all = await _value(
        embeddings.embedAll(['a cup of tea', 'a mug of tea', 'tax law']),
      );
      final vectors = [
        for (final embedding in all)
          switch (embedding) {
            Embedded(:final vector) => vector,
            NotEmbedded(:final message) => fail(message),
          },
      ];
      expect(vectors, hasLength(3));
      for (final vector in vectors) {
        expect(vector, hasLength(TextEmbeddingModel.nomicEmbedText.dimension));
      }
      double dot(List<double> a, List<double> b) => [
        for (var i = 0; i < a.length; i++) a[i] * b[i],
      ].reduce((x, y) => x + y);
      expect(
        dot(vectors[0], vectors[1]),
        greaterThan(dot(vectors[0], vectors[2])),
      );

      final one = await _value(embeddings.embed('a cup of tea'));
      expect(one, hasLength(768));
      expect(await _value(embeddings.embedAll(const [])), isEmpty);
    });

    test('a model the server does not run gives its reason', () async {
      // `all-minilm` is not in _APP_EMBEDDING_MODELS of the test server.
      final failure = await _failure(
        embeddings.embed('x', model: TextEmbeddingModel.allMiniLm),
      );
      expect(failure, isA<EmbedTextFailed>());
    });
  });
}
