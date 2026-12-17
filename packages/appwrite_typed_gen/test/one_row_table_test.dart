import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.8",
 "tables": [
  {"$id": "app_settings", "columns": [
    {"key": "supportPhone", "type": "varchar", "size": 32, "required": false}
  ]}
 ]}''';

Map<String, String> _generate(String table) => generate(
  Spec.fromYaml('''
appwrite: "2.8"
package: {name: settings_client}
tables:
  app_settings:
$table
'''),
  Snapshot.fromJson(_snapshot),
);

/// [source] without whitespace, so a check does not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (error) => error.toString(),
    'message',
    contains(fragment),
  ),
);

void main() {
  group('a table of one row (`row`)', () {
    test('keeps the name of the table for its model, and takes the id of '
        'the row by default', () {
      // Act
      final files = _generate(
        '    row: global\n    operations: [get, update, watch]\n',
      );

      // Assert
      expect(files, contains('lib/src/models/app_settings_document.dart'));
      final client = _squashed(files['lib/src/app_settings_client.dart']!);
      expect(
        client,
        contains(
          'getAppSettings({AppSettingsIdappSettingsId='
          "constAppSettingsId('global'),",
        ),
      );
      expect(
        client,
        contains(
          'updateAppSettings({AppSettingsIdappSettingsId='
          "constAppSettingsId('global'),",
        ),
      );
      expect(
        client,
        contains(
          'watchAppSettings({AppSettingsIdappSettingsId='
          "constAppSettingsId('global'),",
        ),
      );
      expect(client, isNot(contains('requiredAppSettingsId')));
    });

    test('gets and updates by default', () {
      // Act
      final client = _generate(
        '    row: global\n',
      )['lib/src/app_settings_client.dart']!;

      // Assert
      expect(client, contains('getAppSettings('));
      expect(client, contains('updateAppSettings('));
      expect(client, isNot(contains('createAppSettings(')));
      expect(client, isNot(contains('deleteAppSettings(')));
    });

    test('creates the row under its id unless told otherwise', () {
      // Act
      final client = _squashed(
        _generate(
          '    row: global\n    operations: [create]\n',
        )['lib/src/app_settings_client.dart']!,
      );

      // Assert
      expect(
        client,
        contains(
          'Option<AppSettingsId>appSettingsId='
          "constSome(AppSettingsId('global'))",
        ),
      );
    });

    test('takes a model of its own', () {
      // Act
      final files = _generate(
        '    row: global\n    model: Settings\n    plural: SettingsRows\n',
      );

      // Assert
      expect(
        files.values.join(),
        contains("SettingsId settingsId = const SettingsId('global')"),
      );
    });

    test('refuses `list`', () {
      expect(
        () => _generate('    row: global\n    operations: [get, list]\n'),
        _fails('holds the one row `global`, so it has no `list`'),
      );
    });

    test('refuses an id no row can have', () {
      expect(
        () => _generate('    row: _global\n'),
        _fails('`row: _global` is not the id of a row'),
      );
    });
  });
}
