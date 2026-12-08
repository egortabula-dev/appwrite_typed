// Created by appwrite_typed_gen. This file is yours: the generator does not write it again.
import 'dart:async';

import 'package:reports_function/reports_function.dart';

/// The routes of the function `reports`: what each route does.
///
/// The example keeps no state: what a route answers depends on what it is
/// given, so the same calls give the same answers here, in the tests and on
/// the server.
class ReportsRoutesImpl extends ReportsRoutes {
  /// Routes that read the environment from [env], or from the process.
  ReportsRoutesImpl({super.env});

  @override
  void configure(FunctionRouter router) {
    router.onSchedule((request) {
      request.context.log('Reports of ${env.reportsRegion} are up to date.');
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

  @override
  FutureOr<List<String>> getTags(RouteRequest request) =>
      ['daily', 'weekly', 'monthly'].take(env.reportsMaxLines).toList();

  @override
  FutureOr<void> countView(RouteRequest request, {required ViewEvent input}) {
    request.context.log('Viewed ${input.reportId}');
  }
}
