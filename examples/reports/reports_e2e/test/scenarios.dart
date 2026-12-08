import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:reports_client/reports_client.dart';

T success<L, T>(Either<L, T> result) =>
    result.getOrElse((failure) => fail('expected a success, got $failure'));

L failureOf<L, T>(Either<L, T> result) =>
    result.swap().getOrElse((value) => fail('expected a failure, got $value'));

/// What the client of reports gets from the function, the same in one
/// process and on the server. [region] is `REPORTS_REGION` of the function.
void reportsScenarios(
  ReportsFunctionClient Function() reports, {
  required String region,
}) {
  group('createReport', () {
    test('answers a typed report', () async {
      // Act
      final report = success(
        await reports()
            .createReport(
              input: const ReportRequest(
                period: KnownValue(ReportRequestPeriod.week),
              ),
              idempotencyKey: 'k1',
            )
            .run(),
      );

      // Assert
      expect(report.id, 'report-week');
      expect(report.total, 42.5);
      expect(report.lines.single.title, region);
    });

    test('refuses with a declared status and its typed body', () async {
      // Act
      final failure = failureOf(
        await reports()
            .createReport(
              input: const ReportRequest(
                period: KnownValue(ReportRequestPeriod.week),
              ),
              idempotencyKey: 'over-quota',
            )
            .run(),
      );

      // Assert
      expect(
        failure,
        isA<CreateReportQuotaExceeded>().having(
          (failure) => failure.body.used,
          'used',
          10,
        ),
      );
    });

    test('refuses with a declared status without a body', () async {
      // Act
      final failure = failureOf(
        await reports()
            .createReport(
              input: const ReportRequest(
                period: KnownValue(ReportRequestPeriod.day),
                email: Some('a@example.com'),
              ),
              idempotencyKey: 'k1',
            )
            .run(),
      );

      // Assert
      expect(failure, isA<CreateReportInvalidPeriod>());
    });

    test('refuses with a declared 5xx, not as a run that failed', () async {
      // Act
      final failure = failureOf(
        await reports()
            .createReport(
              input: const ReportRequest(
                period: KnownValue(ReportRequestPeriod.week),
              ),
              idempotencyKey: 'busy',
            )
            .run(),
      );

      // Assert
      expect(failure, isA<CreateReportBusy>());
    });
  });

  group('getReport', () {
    test('sends the parameter and the optional header', () async {
      // Act
      final report = success(
        await reports()
            .getReport(reportId: 'a/b', language: const Some('ru'))
            .run(),
      );

      // Assert
      expect(report.id, 'a/b');
      expect(report.lines.single.title, 'ru');
    });

    test('refuses with the 404 of the route', () async {
      // Act
      final failure = failureOf(
        await reports().getReport(reportId: 'missing').run(),
      );

      // Assert
      expect(failure, isA<GetReportNotFound>());
    });
  });

  test('deleteReport answers with nothing', () async {
    // Act
    final result = success(await reports().deleteReport(reportId: 'r1').run());

    // Assert
    expect(result, unit);
  });

  test('getTags answers a list', () async {
    // Act
    final tags = success(await reports().getTags().run());

    // Assert
    expect(tags, ['daily', 'weekly', 'monthly']);
  });

  test('countView starts the function and its execution completes', () async {
    // Arrange
    final client = reports();

    // Act
    final id = success(
      await client.countView(input: const ViewEvent(reportId: 'r1')).run(),
    );
    var execution = success(
      await client.getExecution(executionId: id).run(),
    );
    for (
      var i = 0;
      i < 30 && execution.state != ExecutionState.completed;
      i++
    ) {
      await Future<void>.delayed(const Duration(seconds: 1));
      execution = success(await client.getExecution(executionId: id).run());
    }

    // Assert
    expect(execution.state, ExecutionState.completed);
    expect(execution.statusCode, const Some(204));
  });
}
