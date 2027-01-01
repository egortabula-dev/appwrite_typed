import 'dart:convert';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/schema_spec.dart';

/// When a monitor of usage raises an alert, such as
/// `network.outbound > 5GB`.
final class MonitorRule {
  const MonitorRule._(this.metric, this.comparator, this.threshold);

  /// Reads [text]; fails with what is wrong in it, for the thing at [place].
  factory MonitorRule.parse(String text, {required String place}) {
    Never wrong(String why, {String? hint}) =>
        throw GenerationException('`$place`: $why', hint: hint);
    final match = RegExp(
      r'^\s*([A-Za-z0-9.]+)\s*(>=|<=|>|<)\s*(\d+(?:\.\d+)?)\s*([A-Za-z]*)\s*$',
    ).firstMatch(text);
    if (match == null) {
      wrong(
        '`when` is a metric, one of > >= < <= and a number, such as '
        '`network.outbound > 5GB`, and not `$text`.',
      );
    }
    final metric = match[1]!;
    if (!monitorMetrics.containsKey(metric)) {
      wrong(
        'there is no metric `$metric`. Known: '
        '${monitorMetrics.keys.join(', ')}.',
        hint: didYouMean(metric, monitorMetrics.keys),
      );
    }
    final number = num.parse(match[3]!);
    final unit = match[4]!;
    if (unit.isEmpty) return MonitorRule._(metric, match[2]!, number);
    if (!_isInBytes(metric)) {
      wrong('`$metric` is a number without a unit, and not `$number$unit`.');
    }
    final bytes = fileSizeUnits[unit];
    if (bytes == null) {
      wrong(
        'there is no unit `$unit`. Known: ${fileSizeUnits.keys.join(', ')}.',
      );
    }
    return MonitorRule._(metric, match[2]!, (number * bytes).round());
  }

  /// The rule among [queries], the way a server has them, or null when there
  /// is none this knows how to write.
  static MonitorRule? ofQueries(Iterable<Map<String, dynamic>> queries) {
    for (final query in queries) {
      final comparator = _methods.entries
          .where((entry) => entry.value == query['method'])
          .firstOrNull
          ?.key;
      if (comparator == null) continue;
      return MonitorRule._(
        query['attribute'] as String,
        comparator,
        (query['values'] as List).single as num,
      );
    }
    return null;
  }

  static const _methods = {
    '>': 'greaterThan',
    '>=': 'greaterThanEqual',
    '<': 'lessThan',
    '<=': 'lessThanEqual',
  };

  static bool _isInBytes(String metric) =>
      metric.endsWith('bound') ||
      metric.endsWith('bandwidth') ||
      metric.endsWith('storage');

  /// What is measured.
  final String metric;

  /// `>`, `>=`, `<` or `<=`.
  final String comparator;

  /// What [metric] is compared with, in bytes for a size.
  final num threshold;

  /// The queries of a server that say this of the thing [id] of [type], or of
  /// the whole project.
  List<String> toQueries({String? type, String? id}) => [
    jsonEncode({
      'method': _methods[comparator],
      'attribute': metric,
      'values': [threshold],
    }),
    if (type != null)
      for (final (name, value) in [('resourceType', type), ('resourceId', id)])
        jsonEncode({
          'method': 'equal',
          'attribute': name,
          'values': [value],
        }),
  ];

  @override
  String toString() {
    final number = switch (threshold) {
      final int bytes when _isInBytes(metric) => writeFileSize(bytes),
      final number => '$number',
    };
    return '$metric $comparator $number';
  }
}

/// The metrics a monitor of Appwrite 2.8 can watch, each with what it is
/// counted for besides the whole project.
const monitorMetrics = <String, Set<String>>{
  'network.requests': {},
  'network.inbound': {},
  'network.outbound': {},
  'network.bandwidth': {},
  'executions': {'function', 'site'},
  'executions.mbSeconds': {'function', 'site'},
  'functions.executions': {},
  'sites.executions': {},
  'compute.mbSeconds': {},
  'functions.mbSeconds': {},
  'sites.mbSeconds': {},
  'realtime.connections': {},
  'realtime.messages.sent': {},
  'realtime.bandwidth': {},
  'webhooks.events.sent': {},
  'webhooks.events.failed': {},
  'webhooks': {},
  'users.mau': {},
  'auth.method.phone': {},
  'users': {},
  'databases.operations.reads': {'database'},
  'databases.operations.writes': {'database'},
  'collections': {'database'},
  'documents': {'database'},
  'databases.storage': {'database'},
  'storage': {'bucket', 'database', 'function', 'site'},
  'files.storage': {},
  'messages.sent': {},
  'messages.sms.sent': {},
  'messages.failed': {},
  'topics': {},
  'avatars.screenshotsGenerated': {},
  'renditions.success': {},
  'renditions.failed': {},
  'videos.mbSeconds': {},
  'videos': {},
  'videos.storage': {},
};
