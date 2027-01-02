// Created by appwrite_typed_gen. This file is yours: the generator does not write it again.
import 'dart:async';

import 'package:reports_function/reports_function.dart';

/// The routes of the function `reports`: what each route does.
///
/// The reports themselves keep no state: what those routes answer depends
/// on what they are given, so the same calls give the same answers here, in
/// the tests and on the server. The views are rows of the table
/// `report_views`, written and counted through [clients]; [grantReader]
/// labels a user of the project through them too.
class ReportsRoutesImpl extends ReportsRoutes {
  /// Routes that take the variables of the environment from [env], or from
  /// the execution, with the clients of `uses` from [clients], or from the
  /// key of each execution.
  ReportsRoutesImpl({super.env, super.clients});

  @override
  void configure(FunctionRouter router) {
    router.onSchedule((request) {
      request.log('Reports of ${envOf(request).reportsRegion} are up to date.');
      return const RouteResponse.empty();
    });
  }

  @override
  FutureOr<Report> createReport(
    RouteRequest request, {
    required ReportRequest input,
    required String idempotencyKey,
  }) {
    switch (idempotencyKey) {
      case 'over-quota':
        throw CreateReportError.quotaExceeded(const Quota(limit: 10, used: 10));
      case 'busy':
        throw const CreateReportError.busy('Try again in a minute.');
    }
    if (input.period == ReportRequestPeriod.day && input.email != null) {
      throw const CreateReportError.invalidPeriod(
        'A daily report is not sent by email.',
      );
    }
    return Report(
      id: 'report-${input.period.name}',
      total: 42.5,
      lines: [ReportLine(title: env.reportsRegion, amount: 42.5)],
    );
  }

  /// Reports named after what the query asks for, two of them at most.
  @override
  FutureOr<List<Report>> listReports(
    RouteRequest request, {
    required String period,
    required int pageSize,
    required bool drafts,
    String? after,
  }) => [
    for (var i = 1; i <= pageSize && i <= 2; i++)
      Report(
        id: [period, ?after, if (drafts) 'draft', '$i'].join(' '),
        total: pageSize.toDouble(),
      ),
  ];

  @override
  FutureOr<Report> getReport(
    RouteRequest request, {
    required String reportId,
    String? language,
  }) {
    if (reportId == 'missing') throw const GetReportError.notFound();
    return Report(
      id: reportId,
      total: 0,
      lines: [ReportLine(title: language ?? 'en')],
    );
  }

  @override
  FutureOr<void> deleteReport(
    RouteRequest request, {
    required String reportId,
  }) {
    if (reportId == 'missing') throw const DeleteReportError.notFound();
  }

  /// The lines of a report, one by one as they are ready. The reports
  /// `missing` and `broken` stand for a refusal and for a failure midway.
  @override
  Stream<ReportLine> followLines(
    RouteRequest request, {
    required String reportId,
  }) async* {
    if (reportId == 'missing') throw const FollowLinesError.notFound();
    for (final (index, title) in const ['first', 'second', 'third'].indexed) {
      if (index > 0) {
        if (reportId == 'broken') throw StateError('No more lines.');
        await Future<void>.delayed(const Duration(milliseconds: 600));
      }
      yield ReportLine(title: '$reportId: $title', amount: index + 0.5);
    }
  }

  @override
  FutureOr<List<String>> getTags(RouteRequest request) =>
      ['daily', 'weekly', 'monthly'].take(env.reportsMaxLines).toList();

  /// The tags as they are kept: each once. An empty list is a request to
  /// remove them all; a body without the list does not get here.
  @override
  FutureOr<ReportTags> setReportTags(
    RouteRequest request, {
    required String reportId,
    required ReportTags input,
  }) => ReportTags(tags: input.tags.toSet().toList());

  @override
  Future<void> countView(
    RouteRequest request, {
    required ViewEvent input,
  }) async {
    switch (input.reportId) {
      case '':
        throw const CountViewError.noReport();
      case 'busy':
        throw const CountViewError.busy();
      case 'broken':
        throw StateError('A view that fails.');
    }
    request.log('Viewed ${input.reportId}');
    (await clients(request).reportViews
            .createReportView(
              payload: ReportViewCreatePayload(reportId: input.reportId),
            )
            .run())
        .getOrElse((failure) => throw failure);
  }

  @override
  void onReportViewCreated(RouteRequest request, ReportViewDocument row) =>
      request.log('New view of ${row.reportId}');

  @override
  Future<ViewCount> getViews(
    RouteRequest request, {
    required String reportId,
  }) async {
    final page =
        (await clients(request).reportViews
                .getReportViews(
                  where: [ReportViewFields.reportId.equal(reportId)],
                  limit: 1,
                )
                .run())
            .getOrElse((failure) => throw failure);
    return ViewCount(
      count: page.total.getOrElse(
        () => throw StateError('The server did not count the rows.'),
      ),
    );
  }

  @override
  Future<void> grantReader(
    RouteRequest request, {
    required String userId,
  }) async {
    (await clients(request).users
            .updateLabels(
              AuthUserId(userId),
              (labels) => {...labels, AuthLabel.reader},
            )
            .run())
        .getOrElse(
          (failure) => switch (failure) {
            UpdateProjectUserNotFound() =>
              throw const GrantReaderError.unknownUser(),
            _ => throw failure,
          },
        );
  }
}
