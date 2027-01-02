import 'dart:io';

import 'package:appwrite_typed_gen/src/emit/failure_kinds.dart';
import 'package:test/test.dart';

void main() {
  test('every kind the generator writes is one of the core', () {
    // Arrange
    final source = File(
      '../appwrite_typed_core/lib/src/failures.dart',
    ).readAsStringSync();
    final start = source.indexOf('enum FailureKind {');
    final kinds = {
      for (final match in RegExp(
        r'^  (\w+)[,;]$',
        multiLine: true,
      ).allMatches(source.substring(start, source.indexOf('\n}\n', start))))
        match[1]!,
    };

    // Assert
    expect(kinds, hasLength(16));
    expect(kinds, containsAll(kindOfVariant.values.toSet()));
    for (var status = 100; status < 600; status++) {
      expect(kinds, contains(kindOfStatus(status)));
    }
  });

  test('a refusal of a function has the kind of its status', () {
    expect(
      {
        for (final status in [401, 403, 404, 409, 422, 429, 500, 503, 504])
          status: kindOfStatus(status),
      },
      {
        401: 'notSignedIn',
        403: 'forbidden',
        404: 'notFound',
        409: 'conflict',
        422: 'rejected',
        429: 'rateLimited',
        500: 'serverError',
        503: 'unavailable',
        504: 'timedOut',
      },
    );
  });
}
