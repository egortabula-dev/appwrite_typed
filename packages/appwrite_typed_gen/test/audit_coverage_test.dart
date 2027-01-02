import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/src/audit/coverage.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:test/test.dart';

/// The methods of the two SDKs by service, and the ones of `Query`. Tests of
/// `appwrite_typed` and `appwrite_typed_server` keep it what the SDKs have.
Map<String, Set<String>> _sdk({required bool isServer}) {
  final json =
      jsonDecode(File('test/fixtures/sdk_methods.json').readAsStringSync())
          as Map<String, dynamic>;
  final services =
      json[isServer ? 'dart_appwrite' : 'appwrite'] as Map<String, dynamic>;
  return {
    for (final MapEntry(:key, :value) in services.entries)
      key: {...(value as List<dynamic>).cast<String>()},
  };
}

/// Classes that are not among the services of the SDK but are called too.
const _besides = {'Client', 'Realtime', 'Push'};

void main() {
  for (final isServer in [false, true]) {
    group(isServer ? 'dart_appwrite' : 'appwrite', () {
      final sdk = _sdk(isServer: isServer)..remove('Query');
      final named = namedMethods(isServer: isServer);

      test('every service is known, and no other', () {
        expect(
          named.keys.toSet().difference(_besides),
          sdk.keys.toSet(),
        );
      });

      test('every method of the SDK is known', () {
        final unknown = [
          for (final MapEntry(key: service, value: methods) in sdk.entries)
            if (!coversRest(service, isServer: isServer))
              for (final method in methods.difference(named[service]!))
                '$service.$method',
        ];

        expect(unknown, isEmpty);
      });

      test('no method is named that the SDK does not have', () {
        final gone = [
          for (final MapEntry(key: service, value: methods) in named.entries)
            if (!_besides.contains(service))
              for (final method in methods.difference(sdk[service]!))
                // One set of notes is shared by the two SDKs.
                if (service != 'Databases') '$service.$method',
        ];

        expect(gone, isEmpty);
      });
    });
  }

  test('the notes on Query are about methods the SDK has', () {
    expect(
      queryCoverage.keys.toSet().difference(_sdk(isServer: false)['Query']!),
      isEmpty,
    );
  });

  test('every section is a heading of the README', () {
    final headings = {
      for (final line in File(
        '../appwrite_typed/README.md',
      ).readAsLinesSync())
        if (RegExp('^#+ (.*)').firstMatch(line) case final match?) match[1],
    };
    final sections = {
      for (final isServer in [false, true])
        for (final MapEntry(key: service, value: methods) in {
          ..._sdk(isServer: isServer)..remove('Query'),
          'Client': {'ping'},
          'Realtime': {'subscribe'},
          'Push': {'subscribe'},
        }.entries)
          for (final method in methods) ...[
            coverageOf(service, method, isServer: isServer).section,
            for (final limit in argumentsOf(service, method).values)
              limit.section,
          ],
      for (final coverage in queryCoverage.values) coverage.section,
    };

    expect(sections.difference(headings), isEmpty);
  });

  test('the operations of files are ones of the spec', () {
    expect(
      BucketSpec.allOperations,
      containsAll([
        for (final method in _sdk(isServer: true)['Storage']!)
          ?operationOf(method),
      ]),
    );
  });
}
