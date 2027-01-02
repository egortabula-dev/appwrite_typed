import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:reports_client/reports_client.dart';

T success<L, T>(Either<L, T> result) =>
    result.getOrElse((failure) => fail('expected a success, got $failure'));

L failureOf<L, T>(Either<L, T> result) =>
    result.swap().getOrElse((value) => fail('expected a failure, got $value'));

/// What the client of reports gets from the function, the same in one
/// process and on the server. [region] is `REPORTS_REGION` of the function.
/// [describeExecution] tells what is known of an execution that did not end
/// as expected, such as its logs.
void reportsScenarios(
  ReportsFunctionClient Function() reports, {
  required String region,
  Future<String> Function(ExecutionId id)? describeExecution,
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

  group('listReports', () {
    test('sends the query, whatever its values hold', () async {
      // Act
      final given = success(
        await reports()
            .listReports(
              period: 'a&b=c d+é/?#',
              after: const Some('100%'),
              pageSize: 1,
              drafts: true,
            )
            .run(),
      );
      final defaults = success(await reports().listReports(period: '').run());

      // Assert
      expect(given.single.id, 'a&b=c d+é/?# 100% draft 1');
      expect(defaults.map((report) => report.id), [' 1', ' 2']);
      expect(defaults.first.total, 20);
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

  test('grantReader refuses a user the project does not have', () async {
    // Act
    final failure = failureOf(
      await reports().grantReader(userId: 'no-such-user').run(),
    );

    // Assert
    expect(failure, isA<GrantReaderUnknownUser>());
  });

  test('getTags answers a list', () async {
    // Act
    final tags = success(await reports().getTags().run());

    // Assert
    expect(tags, ['daily', 'weekly', 'monthly']);
  });

  test('setReportTags sends an empty list as one, which the function tells '
      'from no list', () async {
    // Act
    final kept = success(
      await reports()
          .setReportTags(
            reportId: 'r1',
            input: const ReportTags(tags: ['daily', 'daily', 'sales']),
          )
          .run(),
    );
    final cleared = success(
      await reports()
          .setReportTags(
            reportId: 'r1',
            input: const ReportTags(tags: []),
          )
          .run(),
    );

    // Assert
    expect(kept.tags, ['daily', 'sales']);
    expect(cleared.tags, isEmpty);
  });

  test('countView starts the function, which writes the view to its table, '
      'and getViews counts it', () async {
    // Arrange: a report of its own, so the count starts at nothing.
    final client = reports();
    final reportId = 'r-${DateTime.now().microsecondsSinceEpoch}';

    // Act
    final id = success(
      await client.countView(input: ViewEvent(reportId: reportId)).run(),
    );
    var execution = success(
      await client.getExecution(executionId: id).run(),
    );
    final deadline = DateTime.now().add(const Duration(seconds: 60));
    while (execution.state != ExecutionState.completed &&
        execution.state != ExecutionState.failed &&
        DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(seconds: 1));
      execution = success(await client.getExecution(executionId: id).run());
    }
    final details = describeExecution == null
        ? ''
        : ': ${await describeExecution(id)}';
    final ended =
        'the execution ended ${execution.state} with '
        '${execution.statusCode}$details';
    expect(execution.state, ExecutionState.completed, reason: ended);
    expect(execution.statusCode, const Some(204), reason: ended);
    final views = success(await client.getViews(reportId: reportId).run());

    // Assert
    expect(views.count, 1);
  });

  for (final (reportId, expected) in [
    ('', isA<CountViewOutcomeNoReport>()),
    ('busy', isA<CountViewOutcomeBusy>()),
    ('broken', isA<CountViewOutcomeDidNotFinish>()),
  ]) {
    test('getCountViewOutcome tells why the view `$reportId` was not '
        'counted', () async {
      // Arrange
      final client = reports();
      final id = success(
        await client.countView(input: ViewEvent(reportId: reportId)).run(),
      );

      // Act: the server writes the end of a run down a little later.
      final deadline = DateTime.now().add(const Duration(seconds: 60));
      var outcome = await client.getCountViewOutcome(executionId: id).run();
      while (outcome is! Right<GetExecutionException, CountViewOutcome> ||
          outcome.value is AsyncPending<CountViewOutcomeException>) {
        if (DateTime.now().isAfter(deadline)) break;
        await Future<void>.delayed(const Duration(seconds: 1));
        outcome = await client.getCountViewOutcome(executionId: id).run();
      }

      // Assert
      expect(
        success(outcome),
        isA<AsyncFailed<CountViewOutcomeException>>().having(
          (outcome) => outcome.failure,
          'failure',
          expected,
        ),
      );
    });
  }

  group('followLines', () {
    test('gives the lines one by one, and ends', () async {
      // Act
      final lines = await reports().followLines(reportId: 'а/б').toList();

      // Assert
      expect(
        [for (final line in lines) success(line).title],
        [
          'а/б: first',
          'а/б: second',
          'а/б: third',
        ],
      );
    });

    test('refuses before the first line with a declared status', () async {
      // Act
      final lines = await reports().followLines(reportId: 'missing').toList();

      // Assert
      expect(failureOf(lines.single), isA<FollowLinesNotFound>());
    });

    test('tells an answer that broke off from a whole one', () async {
      // Act
      final lines = await reports().followLines(reportId: 'broken').toList();

      // Assert
      expect(lines, hasLength(2));
      expect(success(lines.first).title, 'broken: first');
      expect(failureOf(lines.last), isA<FollowLinesDidNotFinish>());
    });
  });
}
