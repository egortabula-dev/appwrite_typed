import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
// The generated packages import the SDK next to this package: no name of
// one may hide a name of the other.
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:test/test.dart';

/// The root of the resolved `dart_appwrite` package.
Uri _sdkRoot() {
  final config =
      jsonDecode(File('.dart_tool/package_config.json').readAsStringSync())
          as Map<String, dynamic>;
  final package = (config['packages'] as List<dynamic>)
      .cast<Map<String, dynamic>>()
      .firstWhere((p) => p['name'] == 'dart_appwrite');
  return Uri.parse('${package['rootUri']}/');
}

/// Reads a library file of the resolved `dart_appwrite` package.
String _sdkSource(String path) =>
    File.fromUri(_sdkRoot().resolve('lib/$path')).readAsStringSync();

/// The sources of the services of the SDK.
Iterable<String> _sdkServices() => Directory.fromUri(
  _sdkRoot().resolve('lib/services/'),
).listSync().whereType<File>().map((file) => file.readAsStringSync());

String _version(String pubspec) =>
    RegExp(r'^version: (\S+)', multiLine: true).firstMatch(pubspec)!.group(1)!;

void main() {
  group('dart_appwrite compatibility', () {
    test('the pinned SDK targets the declared Appwrite release line', () {
      // Arrange
      final source = _sdkSource('src/client_io.dart');

      // Act
      final responseFormat = RegExp(
        "'X-Appwrite-Response-Format': '([^']+)'",
      ).firstMatch(source)!.group(1)!;

      // Assert: the SDK may still ask for the format of an older line, when
      // the responses have not changed since, but not of a newer one.
      int line(String version) {
        final [major, minor, ...] = version.split('.').map(int.parse).toList();
        return major * 1000 + minor;
      }

      expect(
        line(responseFormat),
        lessThanOrEqualTo(line(appwriteServerVersion)),
      );
    });

    test('the generator knows the methods of the SDK `awgen audit` tells '
        'about', () {
      // Arrange
      final known =
          (jsonDecode(
                    File(
                      '../appwrite_typed_gen/test/fixtures/sdk_methods.json',
                    ).readAsStringSync(),
                  )
                  as Map<String, dynamic>)['dart_appwrite']
              as Map<String, dynamic>;

      // Act
      final sdk = {
        for (final file in _sdkServices())
          if (RegExp(r'class (\w+) extends Service').firstMatch(file)
              case final service?)
            service[1]!: {
              for (final method in RegExp(
                r'^  Future[\w<>?., ]* (\w+)\(',
                multiLine: true,
              ).allMatches(file))
                method[1],
            },
        'Query': {
          for (final method in RegExp(
            r'static String ([a-z]\w*)\(',
          ).allMatches(_sdkSource('query.dart')))
            method[1],
        },
      };

      // Assert: after an update of the SDK write the new methods there, and
      // the tests of the generator ask what `awgen audit` says of them.
      expect({
        for (final MapEntry(:key, :value) in known.entries)
          key: {...value as List},
      }, sdk);
    });

    test('the core has the version of this package', () {
      // Act
      final core = _version(
        File('../appwrite_typed_core/pubspec.yaml').readAsStringSync(),
      );

      // Assert
      expect(core, _version(File('pubspec.yaml').readAsStringSync()));
    });

    test('the names of the SDK and of this package go together', () {
      // Arrange
      final row = models.Row(
        $id: 'a',
        $sequence: '1',
        $tableId: 't',
        $databaseId: 'd',
        $createdAt: 'c',
        $updatedAt: 'u',
        $permissions: const [],
        data: const {'title': 'x'},
      );

      // Act
      final queries = [
        Query.limit(1),
        ...filterQueries<models.Row>([
          const StringColumn<models.Row>('title').equal('x'),
        ]),
      ];

      // Assert
      expect(row.toModelMap()[r'$id'], 'a');
      expect(queries, [Query.limit(1), Query.equal('title', 'x')]);
    });

    test('the generator knows exactly the key scopes of the SDK', () {
      // Arrange
      final source = File(
        '../appwrite_typed_gen/lib/src/key_scope.dart',
      ).readAsStringSync();

      // Act
      final known = {
        for (final match in RegExp(
          r"^  (\w+)\('([^']+)'\)[,;]$",
          multiLine: true,
        ).allMatches(source))
          match[1]!: match[2]!,
      };

      // Assert
      expect(known, {
        for (final scope in ProjectKeyScopes.values) scope.name: scope.value,
      });
    });
  });
}
