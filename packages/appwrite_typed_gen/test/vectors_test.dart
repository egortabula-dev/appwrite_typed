import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.8",
 "tables": [],
 "vectors": [
  {"$id": "notes", "databaseId": "memory", "dimension": 3,
   "documentSecurity": false, "enabled": true}
 ]}''';

const _structs = '''
structs:
  Note:
    text: string!
    rank: int
    kind: {type: enum, values: [idea, gift-card]}
    tags: {list: string}
''';

/// A spec of one package of [target] with the collection `notes` described
/// by [collection].
String _spec({
  String collection = '{database: memory, metadata: Note}',
  String target = 'flutter',
  String structs = _structs,
}) =>
    '''
appwrite: "2.8"
database: production
$structs
package: {name: memory_client, target: $target}
vectors:
  notes: $collection
''';

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (error) => error.toString(),
    'message',
    contains(fragment),
  ),
);

/// [source] without whitespace, so a check does not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('vectors_');
    File(
      p.join(directory.path, 'schema.snapshot.json'),
    ).writeAsStringSync(_snapshot);
  });

  tearDown(() => directory.deleteSync(recursive: true));

  Map<String, String> files(String source) {
    final file = File(p.join(directory.path, 'appwrite_typed.yaml'))
      ..writeAsStringSync(source);
    return generateProject(
      file.path,
    )[p.join(directory.path, 'memory_client')]!.files;
  }

  group('`vectors`', () {
    test('gives a collection a client with its dimension and metadata', () {
      // Act
      final generated = files(_spec());

      // Assert
      final client = _squashed(generated['lib/src/notes_client.dart']!);
      expect(client, contains('extensiontypeconstNoteId(Stringvalue)'));
      expect(
        client,
        contains('typedefNoteDocument=VectorDocument<NoteId,Note>;'),
      );
      expect(
        client,
        allOf(
          contains("databaseId:'memory'"),
          contains("collectionId:'notes'"),
          contains('dimension:3'),
          contains('fromMetadata:Note.fromMap'),
          contains('finalclassNotesClientextendsVectorCollection<NoteId,Note>'),
          contains('requiredVectorsDBvectorsDB'),
        ),
      );
      expect(
        generated['lib/memory_client.dart'],
        contains("export 'src/notes_client.dart';"),
      );
      expect(generated.keys, contains('lib/src/models/note.dart'));
    });

    test('types the keys of the metadata by what they hold', () {
      // Act
      final client = _squashed(files(_spec())['lib/src/notes_client.dart']!);

      // Assert
      expect(
        client,
        allOf(
          contains("consttext=MetadataText<NoteDocument>('text');"),
          contains("constrank=MetadataValue<NoteDocument,int>('rank');"),
          contains("constkind=MetadataValue<NoteDocument,NoteKind>('kind');"),
          contains("consttags=MetadataField<NoteDocument>('tags');"),
          contains(
            r"constcreatedAt=DateTimeColumn<NoteDocument>(r'$createdAt');",
          ),
        ),
      );
    });

    test('on the server, builds on dart_appwrite', () {
      // Act
      final client = files(
        _spec(target: 'server'),
      )['lib/src/notes_client.dart']!;

      // Assert
      expect(
        client,
        allOf(
          contains("import 'package:dart_appwrite/dart_appwrite.dart';"),
          contains(
            "import 'package:appwrite_typed_server/appwrite_typed_server.dart';",
          ),
        ),
      );
    });

    test('on the server, writes in bulk; in Flutter, does not', () {
      // Act
      final server = _squashed(
        files(_spec(target: 'server'))['lib/src/notes_client.dart']!,
      );
      final flutter = _squashed(files(_spec())['lib/src/notes_client.dart']!);

      // Assert
      expect(
        server,
        allOf(
          contains('intbulkBatchSize=defaultBulkBatchSize'),
          contains(
            'VectorBulk<NoteId,Note>getbulk=>VectorBulk(this,'
            'batchSize:_bulkBatchSize);',
          ),
        ),
      );
      expect(flutter, isNot(contains('bulk')));
    });

    test('takes the name of a document from `model`', () {
      // Act
      final client = files(
        _spec(collection: '{database: memory, metadata: Note, model: Memo}'),
      )['lib/src/notes_client.dart']!;

      // Assert
      expect(client, contains('MemoDocument'));
      expect(client, contains('MemoFields'));
    });

    test('needs a database and a struct of the spec', () {
      expect(
        () => files(_spec(collection: '{metadata: Note}')),
        _fails('needs `database`'),
      );
      expect(
        () => files(_spec(collection: '{database: memory, metadata: Nope}')),
        _fails('there is no struct `Nope`'),
      );
    });

    test('needs the collection in the snapshot', () {
      expect(
        () => files(_spec(collection: '{database: other, metadata: Note}')),
        _fails('`other/notes` is in the spec but not in the schema snapshot'),
      );
    });

    test('refuses a key of the metadata named as a field of every '
        'document', () {
      expect(
        () => files(
          _spec(
            structs: '''
structs:
  Note:
    id: string!
''',
          ),
        ),
        _fails('the field `id` of struct `Note`'),
      );
    });
  });

  group('the snapshot', () {
    test('keeps the collections of VectorsDB', () {
      // Arrange
      final snapshot = Snapshot.fromJson(_snapshot);

      // Act
      final again = Snapshot.fromJson(snapshot.toJson());

      // Assert
      expect(again.vectors.single.dimension, 3);
      expect(again.vectors.single.path, 'memory/notes');
      expect(
        (jsonDecode(snapshot.toJson()) as Map<String, dynamic>)['vectors'],
        [
          {
            r'$id': 'notes',
            'databaseId': 'memory',
            'dimension': 3,
            'documentSecurity': false,
            'enabled': true,
          },
        ],
      );
    });

    test('refuses a collection without a dimension', () {
      expect(
        () => Snapshot.fromJson(
          '{"appwrite": "2.8", "tables": [], '
          r'"vectors": [{"$id": "notes", "databaseId": "memory"}]}',
        ),
        throwsA(isA<GenerationException>()),
      );
    });
  });
}
