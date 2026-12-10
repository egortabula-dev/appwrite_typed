import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.7", "databaseId": "main",
 "tables": [
  {"$id": "places", "columns": [
    {"key": "title", "type": "text", "required": true},
    {"key": "location", "type": "vector", "required": REQUIRED}
  ]}
 ]}''';

Map<String, String> _generate(String table, {bool required = false}) =>
    generate(
      Spec.fromYaml('''
appwrite: "2.7"
package:
  name: places_client
tables:
  places:
$table
'''),
      Snapshot.fromJson(_snapshot.replaceFirst('REQUIRED', '$required')),
    );

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

void main() {
  group('a column of a type the generator does not know', () {
    test('stops a table that uses it', () {
      expect(
        () => _generate('    operations: [get]'),
        _fails('type `vector` is not supported'),
      );
    });

    test('is left out when `columns` leaves it out', () {
      // Act
      final files = _generate('    columns: [title]');

      // Assert
      expect(
        files['lib/src/models/place_document.dart'],
        isNot(contains('location')),
      );
    });

    test('stops `create` when a row cannot exist without it', () {
      expect(
        () => _generate('    columns: [title]', required: true),
        _fails('cannot be created without the required column `location`'),
      );
      expect(
        _generate(
          '    columns: [title]\n    operations: [get, list]',
          required: true,
        ),
        isNotEmpty,
      );
    });
  });

  group('the manifest', () {
    test('says nothing about a workspace by default', () {
      expect(
        _generate('    columns: [title]')['pubspec.yaml'],
        isNot(contains('resolution')),
      );
    });

    test('joins the workspace when the spec says so', () {
      // Act
      final files = generate(
        Spec.fromYaml('''
appwrite: "2.7"
workspace: true
package:
  name: places_client
tables:
  places:
    columns: [title]
'''),
        Snapshot.fromJson(_snapshot.replaceFirst('REQUIRED', 'false')),
      );

      // Assert
      expect(
        files['pubspec.yaml'],
        contains('  sdk: ^3.12.0\n\nresolution: workspace\n\ndependencies:'),
      );
    });
  });

  group('a spec with auth alone', () {
    late Directory directory;

    setUp(() => directory = Directory.systemTemp.createTempSync('awgen'));
    tearDown(() => directory.deleteSync(recursive: true));

    test('is generated without a snapshot', () {
      // Arrange
      final spec = File(p.join(directory.path, 'appwrite_typed.yaml'))
        ..writeAsStringSync('''
appwrite: "2.7"
package:
  name: auth_client
auth:
  methods: [emailPassword]
''');

      // Act
      final outputs = generateToDisk(spec.path);

      // Assert
      expect(
        File(
          p.join(outputs.keys.single, 'lib', 'auth_client.dart'),
        ).existsSync(),
        isTrue,
      );
    });

    test('still needs the snapshot once it has a table', () {
      // Arrange
      final spec = File(p.join(directory.path, 'appwrite_typed.yaml'))
        ..writeAsStringSync('''
appwrite: "2.7"
package:
  name: places_client
tables:
  places: {}
''');

      // Act and assert
      expect(() => generateToDisk(spec.path), _fails('No schema snapshot'));
    });
  });
}
