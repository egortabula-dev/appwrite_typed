// The generated client of the VectorsDB collection `product_hints` on the
// device, as a guest, against the test server.
//
// Skipped unless APPWRITE_API_KEY is set. The key makes the database
// `catalog_vectors` with the collection of the snapshot, of dimension 4,
// which anyone may read, puts three documents in it, and deletes the
// database at the end. It shares the database with the live test of
// products_server: run them one after the other.
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:products_client/products_client.dart';

const _endpoint = 'https://appwrite.egortabula.dev/v1';
const _database = 'catalog_vectors';
const _collection = 'product_hints';

Future<int> _asServer(
  String method,
  String path,
  String apiKey, {
  Map<String, dynamic>? body,
}) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(method, Uri.parse('$_endpoint$path'));
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', apiKey)
      ..contentType = ContentType.json;
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode;
  } finally {
    client.close();
  }
}

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

/// The failure of [task], or a failed test with its value.
Future<E> _failure<E, T>(TaskEither<E, T> task) async => (await task.run())
    .match((failure) => failure, (value) => fail('expected a failure: $value'));

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );

  final hints = ProductHintsClient(
    vectorsDB: VectorsDB(
      Client().setEndpoint(_endpoint).setProject('testproject'),
    ),
  );

  setUpAll(() async {
    expect(
      await _asServer(
        'POST',
        '/vectorsdb',
        apiKey,
        body: {
          'databaseId': _database,
          'name': 'FRL-658 live test',
        },
      ),
      201,
    );
    expect(
      await _asServer(
        'POST',
        '/vectorsdb/$_database/collections',
        apiKey,
        body: {
          'collectionId': _collection,
          'name': 'product hints',
          'dimension': 4,
          'permissions': ['read("any")'],
        },
      ),
      201,
    );
    for (final (id, embedding, title, inStock) in [
      ('east', [1, 0, 0, 0], 'Mug', true),
      ('north', [0, 1, 0, 0], 'Plate', true),
      ('north_east', [0.9, 0.1, 0, 0], 'Cup', false),
    ]) {
      expect(
        await _asServer(
          'POST',
          '/vectorsdb/$_database/collections/$_collection/documents',
          apiKey,
          body: {
            'documentId': id,
            'data': {
              'embeddings': embedding,
              'metadata': {'title': title, 'in_stock': inStock},
            },
          },
        ),
        201,
      );
    }
  });

  tearDownAll(() async {
    await _asServer('DELETE', '/vectorsdb/$_database', apiKey);
  });

  test('a guest reads a document with its typed metadata', () async {
    final document = await _value(
      hints.get(id: const ProductHintId('north_east')),
    );
    expect(document.metadata.title, 'Cup');
    expect(document.metadata.inStock, isFalse);
    expect(document.metadata.price.isNone(), isTrue);
    expect(document.embedding, hasLength(4));
  });

  test('a guest finds the nearest documents, filtered', () async {
    final near = await _value(hints.nearest([1, 0, 0, 0], limit: 3));
    expect(near.items.map((item) => item.document.id.value), [
      'east',
      'north_east',
      'north',
    ]);
    expect(near.items.first.distance, closeTo(0, 1e-6));

    final inStock = await _value(
      hints.nearest(
        [1, 0, 0, 0],
        where: [ProductHintFields.inStock.equal(true)],
      ),
    );
    expect(inStock.items.map((item) => item.document.id.value), [
      'east',
      'north',
    ]);

    final page = await _value(
      hints.list(where: [ProductHintFields.title.startsWith('P')]),
    );
    expect(page.items.single.id.value, 'north');
  });

  test('a guest may not write', () async {
    expect(
      await _failure(
        hints.create(
          embedding: [0, 0, 1, 0],
          metadata: const ProductHint(title: 'Bowl'),
        ),
      ),
      isA<WriteVectorForbidden>(),
    );
    expect(
      await _failure(hints.delete(id: const ProductHintId('east'))),
      isA<DeleteVectorForbidden>(),
    );
    expect(
      await _failure(hints.get(id: const ProductHintId('none'))),
      isA<GetVectorNotFound>(),
    );
  });
}
