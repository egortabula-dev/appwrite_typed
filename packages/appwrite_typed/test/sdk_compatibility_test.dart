import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:test/test.dart';

/// Query methods the typed columns and the client produce.
const _supported = {
  'equal', 'notEqual', 'lessThan', 'lessThanEqual', 'greaterThan',
  'greaterThanEqual', 'between', 'notBetween', 'isNull', 'isNotNull',
  'startsWith', 'notStartsWith', 'endsWith', 'notEndsWith', 'contains',
  'notContains', 'containsAny', 'containsAll', 'search', 'notSearch',
  'regex', 'or', 'and', 'select', 'orderAsc', 'orderDesc', 'orderRandom',
  'limit', 'offset', 'cursorAfter', 'cursorBefore', //
  'distanceEqual', 'distanceNotEqual', 'distanceGreaterThan',
  'distanceLessThan', 'intersects', 'notIntersects', 'crosses', 'notCrosses',
  'overlaps', 'notOverlaps', 'touches', 'notTouches', 'covers', 'notCovers',
  'spatialEquals', 'notSpatialEquals', //
  'vectorDot', 'vectorCosine', 'vectorEuclidean', //
  'join', 'on',
};

/// Joins the core sends as a kind of `join`: the method is a value of
/// `JoinKind`, not a call of its own.
const _joinKinds = {'join', 'leftJoin'};

/// Shorthands of the SDK for comparisons the typed columns already express.
const _expressedOtherwise = {
  'createdBefore', 'createdAfter', 'createdBetween', //
  'updatedBefore', 'updatedAfter', 'updatedBetween',
};

/// Query methods the generator writes into the aggregate methods of the
/// clients it generates.
const _aggregates = {
  'count', 'countDistinct', 'sum', 'avg', 'min', 'max', 'stddev', 'stddevPop',
  'stddevSamp', 'variance', 'varPop', 'varSamp', 'bitAnd', 'bitOr', 'bitXor',
  'groupBy', 'having', //
};

/// Query methods that are deliberately not supported.
///
/// Every one of them must be listed in the README of the repository.
const _unsupported = {
  'exists', 'notExists', 'elemMatch', 'relationship', 'distinct', //
  'rightJoin', 'fullOuterJoin', 'crossJoin', //
};

/// The root of the resolved `appwrite` package.
Uri _sdkRoot() {
  final config =
      jsonDecode(File('.dart_tool/package_config.json').readAsStringSync())
          as Map<String, dynamic>;
  final package = (config['packages'] as List<dynamic>)
      .cast<Map<String, dynamic>>()
      .firstWhere((p) => p['name'] == 'appwrite');
  return Uri.parse('${package['rootUri']}/');
}

/// Reads a library file of the resolved `appwrite` package.
String _sdkSource(String path) =>
    File.fromUri(_sdkRoot().resolve('lib/$path')).readAsStringSync();

/// The sources of the services of the SDK.
Iterable<String> _sdkServices() => Directory.fromUri(
  _sdkRoot().resolve('lib/services/'),
).listSync().whereType<File>().map((file) => file.readAsStringSync());

/// The sources of this package and of the core, which builds the queries.
String _librarySources() =>
    [Directory('lib'), Directory('../appwrite_typed_core/lib')]
        .expand((dir) => dir.listSync(recursive: true))
        .whereType<File>()
        .where(
          (f) => f.path.endsWith('.dart') && !f.path.endsWith('.mapper.dart'),
        )
        .map((f) => f.readAsStringSync())
        .join('\n');

void main() {
  group('Appwrite SDK compatibility', () {
    test('every Query method of the SDK is classified', () {
      // Arrange
      final source = _sdkSource('query.dart');
      final sdkMethods = RegExp(
        r'static String ([a-z]\w*)\(',
      ).allMatches(source).map((m) => m.group(1)!).toSet();

      // Act
      final classified = {
        ..._supported,
        ..._expressedOtherwise,
        ..._aggregates,
        ..._joinKinds,
        ..._unsupported,
      };

      // Assert
      expect(
        sdkMethods.difference(classified),
        isEmpty,
        reason:
            'The SDK has Query methods this package knows nothing about. '
            'Support them or add them to the unsupported list and the README.',
      );
      expect(
        classified.difference(sdkMethods),
        isEmpty,
        reason: 'These Query methods no longer exist in the SDK.',
      );
    });

    test('every supported Query method is really used', () {
      // Arrange
      final sources = _librarySources();

      // Act
      final unused = _supported.where(
        (m) => !sources.contains('WireQuery.$m('),
      );

      // Assert
      expect(unused, isEmpty);
    });

    test('every kind of join is a value of JoinKind', () {
      // Arrange
      final source = File(
        '../appwrite_typed_core/lib/src/query.dart',
      ).readAsStringSync();

      // Act
      final missing = _joinKinds.where((m) => !source.contains("('$m')"));

      // Assert
      expect(missing, isEmpty);
    });

    test('every aggregate Query method is written by the generator', () {
      // Arrange
      final generator = File(
        '../appwrite_typed_gen/lib/src/emit/aggregates.dart',
      ).readAsStringSync();

      // Act
      final missing = _aggregates.where(
        (method) => !RegExp('\\b$method\\b').hasMatch(generator),
      );

      // Assert
      expect(missing, isEmpty);
    });

    test('every unsupported Query method is listed in the README', () {
      // Arrange
      final readme = File('README.md').readAsStringSync();

      // Act
      final missing = _unsupported.where((m) => !readme.contains('`$m`'));

      // Assert
      expect(missing, isEmpty);
    });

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
                  as Map<String, dynamic>)['appwrite']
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
      expect(
        {
          for (final MapEntry(:key, :value) in known.entries)
            key: {...value as List},
        },
        sdk,
      );
    });

    test('the core has the version of this package', () {
      // Arrange
      String version(String path) => RegExp(
        r'^version: (\S+)',
        multiLine: true,
      ).firstMatch(File(path).readAsStringSync())!.group(1)!;

      // Act
      final core = version('../appwrite_typed_core/pubspec.yaml');

      // Assert
      expect(core, version('pubspec.yaml'));
    });
  });

  group('OAuth providers', () {
    test('the generator knows exactly the providers of the SDK', () {
      // Arrange
      final spec = File(
        '../appwrite_typed_gen/lib/src/spec.dart',
      ).readAsStringSync();
      final list = spec.substring(
        spec.indexOf('static const allOAuthProviders = ['),
      );
      final known = RegExp(
        "'([A-Za-z0-9]+)'",
      ).allMatches(list.substring(0, list.indexOf('];'))).map((m) => m[1]);

      // Assert
      expect(known.toSet(), OAuthProvider.values.map((p) => p.value).toSet());
    });
  });

  group('presence over a connection', () {
    test('the SDK keeps the last presence, sends it again on every '
        'connection, forgets it on disconnect, and goes again after an '
        'error that is not a refusal', () {
      // Arrange
      final source = _sdkSource('src/realtime_mixin.dart');

      // Assert: PresenceClient relies on each of these.
      expect(source, contains('_pendingPresence = data;'));
      expect(
        RegExp(
          r'_appConnected = true;\s*_sendPendingSubscribes\(\);\s*'
          r'_flushPendingPresence\(\);',
        ).hasMatch(source),
        isTrue,
      );
      expect(
        RegExp(
          r'_pendingPresence = null;\s*await _closeConnection\(\);',
        ).hasMatch(source),
        isTrue,
      );
      expect(
        RegExp(
          r"jsonEncode\(\{'type': 'presence', 'data': data\}\)",
        ).hasMatch(source),
        isTrue,
      );
      expect(
        RegExp(
          r'status\.policyViolation\) \{[^}]*\}[^}]*\} else \{\s*'
          r'_retry\(\);',
        ).hasMatch(source),
        isTrue,
      );
    });
  });
}
