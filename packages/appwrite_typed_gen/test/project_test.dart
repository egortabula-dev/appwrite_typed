import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.8", "tables": [{"$id": "notes", "columns": [
  {"key": "text", "type": "varchar", "size": 64, "required": true}
]}], "indexes": {}}''';

Map<String, String> _generate(String server, {String package = 'notes_api'}) =>
    generate(
      ProjectSpec.fromYaml(
        'appwrite: "2.8"\n$server'
        'package: {name: $package}\n'
        'tables: {notes: {}}\n',
      ).packages.single,
      Snapshot.fromJson(_snapshot),
    );

String _squashed(String? source) =>
    source!.replaceAll(RegExp(r'\s+'), '').replaceAll(',)', ')');

void main() {
  const one =
      'endpoint: https://example.com/v1\nproject: demo\ndatabase: main\n';

  String several(String dev, String prod) =>
      'environments:\n'
      '  dev: {endpoint: https://dev.example.com/v1, project: demo$dev}\n'
      '  new: {endpoint: https://example.com/v1, project: live$prod}\n'
      'pullFrom: dev\n';

  group('the constants of the server', () {
    test('are what the spec says, in a library of their own', () {
      final files = _generate(one);

      expect(
        _squashed(files['lib/project.dart']),
        allOf(
          contains('abstractfinalclassAppwriteProject{'),
          contains("staticconstendpoint='https://example.com/v1';"),
          contains("staticconstprojectId='demo';"),
          contains("staticconstdatabaseId='main';"),
        ),
      );
      expect(files['lib/notes_api.dart'], isNot(contains('project.dart')));
    });

    test('hold only what the spec names, and nothing makes no file', () {
      final project = _generate('database: main\n')['lib/project.dart'];
      expect(project, contains('databaseId'));
      expect(project, isNot(contains('endpoint')));
      expect(_generate('').keys, isNot(contains('lib/project.dart')));
    });

    test('are one per environment, when there are several', () {
      final project = _squashed(
        _generate(
          several(', database: main', ', database: live'),
        )['lib/project.dart'],
      );

      expect(project, isNot(contains('AppwriteProject{')));
      expect(
        project,
        contains(
          "dev(endpoint:'https://dev.example.com/v1',projectId:'demo',"
          "databaseId:'main'),///`new`newServer(",
        ),
      );
      expect(project, contains('finalStringdatabaseId;'));
    });

    test('leave alone a package whose own library has the name', () {
      final files = _generate(one, package: 'project');

      expect(files['lib/project.dart'], contains("export 'src/notes_client"));
    });
  });

  group('the database of a client', () {
    String client(String server) =>
        _squashed(_generate(server)['lib/src/notes_client.dart']);

    test('is the one of the spec unless another is given', () {
      expect(client(one), contains("this._databaseId='main',"));
      expect(
        client(several(', database: main', ', database: main')),
        contains("this._databaseId='main',"),
      );
    });

    test('has to be given when the servers differ, or none is named', () {
      for (final server in [
        '',
        several(', database: main', ', database: live'),
      ]) {
        expect(client(server), contains('requiredthis._databaseId,'));
      }
    });

    test('has a default in a server package too', () {
      final files = generate(
        ProjectSpec.fromYaml(
          'appwrite: "2.8"\n$one'
          'package: {name: notes_server, target: server}\n'
          'tables: {notes: {}}\n',
        ).packages.single,
        Snapshot.fromJson(_snapshot),
      );

      expect(
        _squashed(files['lib/src/notes_client.dart']),
        contains("StringdatabaseId='main',"),
      );
    });
  });
}
