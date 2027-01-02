import 'dart:io';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:test/test.dart';

/// The kind every variant of an interface has.
const _kinds = {
  'NoConnectionFailure': 'noConnection',
  'TimedOutFailure': 'timedOut',
  'RateLimitedFailure': 'rateLimited',
  'ServerErrorFailure': 'serverError',
  'ForbiddenFailure': 'forbidden',
  'NotSignedInFailure': 'notSignedIn',
  'BlockedFailure': 'blocked',
  'MalformedFailure': 'malformed',
  'UnexpectedFailure': 'unexpected',
  'NotFoundFailure': 'notFound',
  'AlreadyExistsFailure': 'alreadyExists',
};

void main() {
  test('every variant has the kind of its interface, and every family is a '
      'ClientFailure', () {
    // Arrange
    final sources = [
      for (final file in Directory('lib/src').listSync().whereType<File>())
        file.readAsStringSync(),
    ];
    final kinds = {
      for (final source in sources)
        for (final match in RegExp(
          r'(\w+)\(\) =>\s+FailureKind\.(\w+),',
        ).allMatches(source))
          match[1]!: match[2]!,
    };
    final variants = {
      for (final source in sources)
        for (final match in RegExp(
          r'^final class (\w+)\s+extends\s+\w+Exception'
          r'(?:\s+implements\s+(\w+))?\s*\{',
          multiLine: true,
        ).allMatches(source))
          match[1]!: match[2],
    };

    // Assert
    expect(variants.length, greaterThan(100));
    expect(kinds.keys.toSet(), variants.keys.toSet());
    for (final MapEntry(key: name, value: interface) in variants.entries) {
      if (interface != null) expect(kinds[name], _kinds[interface]);
      if (kinds[name] case 'notFound' || 'alreadyExists') {
        expect(_kinds[interface], kinds[name], reason: name);
      }
    }
    for (final source in sources) {
      expect(source, isNot(contains('Exception implements Exception {')));
    }
  });

  test('rows deleted one by one may be gone whatever the failure is', () {
    expect(const DeleteRowsWhereForbidden().mayHaveBeenApplied, isTrue);
    expect(const ListRowsWhereTimedOut().mayHaveBeenApplied, isFalse);
  });
}
