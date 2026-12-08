import 'package:reports_function/reports_function.dart';
import 'package:reports_function/routes.dart';
import 'package:test/test.dart';
import 'package:appwrite_functions_router/testing.dart';

FunctionTester _tester({ReportsEnv? env}) => FunctionTester(
  buildReportsRouter(
    ReportsRoutesImpl(env: env ?? const ReportsEnv(reportsRegion: 'eu')),
  ).handle,
);

void main() {
  group('createReport', () {
    test('answers the report', () async {
      // Act
      final response = await _tester().post(
        '/reports',
        json: {'period': 'week'},
        headers: {'Idempotency-Key': 'k1'},
      );

      // Assert
      expect(response.status, 200);
      expect(response.json, {
        'id': 'report-week',
        'total': 42.5,
        'lines': [
          {'title': 'eu', 'amount': 42.5},
        ],
      });
    });

    test('refuses with a declared status and its body', () async {
      // Act
      final response = await _tester().post(
        '/reports',
        json: {'period': 'week'},
        headers: {'Idempotency-Key': 'over-quota'},
      );

      // Assert
      expect(response.status, 429);
      expect(response.json, {'limit': 10, 'used': 10});
    });

    test('refuses with a declared 5xx, with a body', () async {
      // Act
      final response = await _tester().post(
        '/reports',
        json: {'period': 'week'},
        headers: {'Idempotency-Key': 'busy'},
      );

      // Assert
      expect(response.status, 503);
      expect(response.json, {
        'type': 'busy',
        'message': 'Try again in a minute.',
      });
    });

    for (final (what, body) in [
      ('a value the enum does not list', {'period': 'year'}),
      ('no required key', {'email': 'a@b.c'}),
      (
        'a key of the wrong type',
        {
          'period': ['week'],
        },
      ),
    ]) {
      test('answers 400 for $what', () async {
        // Act
        final response = await _tester().post(
          '/reports',
          json: body,
          headers: {'Idempotency-Key': 'k1'},
        );

        // Assert
        expect(response.status, 400);
        expect(response.json, containsPair('type', 'bad_request'));
      });
    }

    test('answers 400 for a body that is not JSON', () async {
      // Act
      final response = await _tester().post(
        '/reports',
        text: '{',
        headers: {'Idempotency-Key': 'k1'},
      );

      // Assert
      expect(response.status, 400);
    });

    test('answers 400 without the required header', () async {
      // Act
      final response = await _tester().post(
        '/reports',
        json: {'period': 'week'},
      );

      // Assert
      expect(response.status, 400);
      expect(
        response.json,
        containsPair('message', 'The header `Idempotency-Key` is required.'),
      );
    });
  });

  group('getReport', () {
    test('reads the parameter of the path and an optional header', () async {
      // Act
      final response = await _tester().get(
        '/reports/a%2Fb',
        headers: {'Accept-Language': 'ru'},
      );

      // Assert
      expect(response.status, 200);
      expect(response.json, {
        'id': 'a/b',
        'total': 0.0,
        'lines': [
          {'title': 'ru', 'amount': 0.0},
        ],
      });
    });

    test('refuses with 404 of its own, not of the router', () async {
      // Act
      final response = await _tester().get('/reports/missing');

      // Assert
      expect(response.status, 404);
      expect(response.json, containsPair('type', 'not_found'));
    });
  });

  test('deleteReport answers 204', () async {
    // Act
    final response = await _tester().delete('/reports/r1');

    // Assert
    expect(response.status, 204);
    expect(response.bytes, isEmpty);
  });

  test('getTags answers a list, as long as the environment allows', () async {
    // Act
    final response = await _tester(
      env: const ReportsEnv(reportsRegion: 'eu', reportsMaxLines: 2),
    ).get('/tags');

    // Assert
    expect(response.json, ['daily', 'weekly']);
  });

  test('countView logs the view and answers 204', () async {
    // Act
    final response = await _tester().post('/views', json: {'reportId': 'r1'});

    // Assert
    expect(response.status, 204);
    expect(response.logs, contains('Viewed r1'));
  });

  test('logs a line per request', () async {
    // Act
    final response = await _tester().get('/tags');

    // Assert
    expect(response.logs.last, startsWith('GET /tags → 200'));
  });

  test('configure adds the schedule', () async {
    // Act
    final response = await _tester().schedule();

    // Assert
    expect(response.status, 204);
    expect(response.logs, contains('Reports of eu are up to date.'));
  });

  group('ReportsEnv', () {
    test('reads the variables, with defaults', () {
      // Act
      final env = ReportsEnv.read({'REPORTS_REGION': 'eu'});

      // Assert
      expect(env.reportsRegion, 'eu');
      expect(env.reportsMaxLines, 100);
    });

    test('names a variable that does not read, not its value', () {
      // Act and assert
      expect(
        () => ReportsEnv.read({
          'REPORTS_REGION': 'eu',
          'REPORTS_MAX_LINES': 'many',
        }),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'The variable REPORTS_MAX_LINES is not an int.',
          ),
        ),
      );
    });

    test('without a required variable, every route answers 500', () async {
      // Arrange
      final tester = FunctionTester(
        buildReportsRouter(ReportsRoutesImpl(env: null)).handle,
      );

      // Act
      final response = await tester.get('/tags');

      // Assert
      expect(response.status, 500);
      expect(response.json, containsPair('type', 'internal_error'));
      expect(response.errors.join('\n'), contains('REPORTS_REGION'));
    });
  });
}
