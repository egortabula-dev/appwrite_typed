import 'package:appwrite_typed_gen/src/audit/coverage.dart';
import 'package:appwrite_typed_gen/src/audit/scan.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/preview.dart';

/// Where the sections the report names are.
const _readme =
    'https://github.com/egortabula-dev/appwrite_typed/blob/main/packages/'
    'appwrite_typed/README.md';

/// What the uses of the SDK [audit] found come to, as `awgen audit` prints
/// it.
final class AuditReport {
  /// The report of [audit]; with [color] the marks are in color.
  const AuditReport(this.audit, {required this.color});

  /// What was found.
  final Audit audit;

  /// Whether to use color.
  final bool color;

  int _count(Cover cover) =>
      audit.uses.where((use) => use.coverage.cover == cover).length;

  /// Whether nothing stands in the way of moving all of it to generated
  /// clients.
  bool get isFine => _count(Cover.no) == 0 && audit.sdks.every(_isFitting);

  static bool _isFitting(SdkInUse sdk) => sdk.version == _versionFor(sdk.name);

  static String _versionFor(String name) =>
      name == 'appwrite' ? appwriteSdkVersion : dartAppwriteSdkVersion;

  /// Prints the report to [out].
  void write(StringSink out) {
    out.writeln(
      'awgen $generatorVersion, Appwrite $appwriteServerVersion: looked at '
      '${audit.files} ${audit.files == 1 ? 'file' : 'files'}',
    );
    if (audit.sdks.isNotEmpty) _heading(out, 'SDK');
    for (final sdk in audit.sdks) {
      final wanted = _versionFor(sdk.name);
      final where = sdk.packages.join(', ');
      if (_isFitting(sdk)) {
        _line(out, Cover.yes, '${sdk.name} ${sdk.version}: $where');
      } else {
        _line(
          out,
          Cover.no,
          '${sdk.name} ${sdk.version}, the generated packages need $wanted: '
          '$where',
        );
      }
    }
    if (audit.uses.isEmpty) {
      out.writeln('\nNo calls of the Appwrite SDK were found.');
      return;
    }
    _groups().forEach((title, uses) {
      final sections = {
        for (final use in uses)
          if (use.coverage.cover == Cover.yes) '«${use.coverage.section}»',
      };
      _heading(
        out,
        title,
        sections.isEmpty ? '' : ': ${sections.join(', ')}',
      );
      for (final use in uses) {
        final operation = use.operation;
        _line(
          out,
          use.coverage.cover,
          [
            '${use.place}  ${use.method}',
            if (operation != null && use.coverage.cover != Cover.no)
              ' -> $operation',
            if (use.coverage.cover != Cover.yes)
              ': ${[
                ?use.coverage.note,
                '«${use.coverage.section}»',
              ].join(', ')}',
          ].join(),
        );
      }
    });
    final total = audit.uses.length;
    out
      ..writeln(
        '\n$total ${total == 1 ? 'use' : 'uses'} of the SDK to move: '
        '${_count(Cover.yes)} covered (✓), '
        '${_count(Cover.partly)} with a caveat (!), '
        '${_count(Cover.no)} not covered (✗)',
      )
      ..write(
        audit.sdks.every(_isFitting)
            ? ''
            : 'The SDK is of another version than the generated packages '
                  'need (✗): see SDK above\n',
      )
      ..writeln('The sections in «» are of $_readme');
  }

  /// The uses by what they work on: tables, buckets, functions, the rest.
  Map<String, List<SdkUse>> _groups() {
    final found = <(int, String), List<SdkUse>>{};
    for (final use in audit.uses) {
      final order = use.kind.index * 2;
      if (use.kind == TargetKind.service) {
        (found[(order, use.service)] ??= []).add(use);
        continue;
      }
      for (final id in use.targets.found) {
        (found[(order, '${use.kind.title} $id')] ??= []).add(use);
      }
      if (!use.targets.isComplete) {
        // In a group of its own, after the known ones.
        final title = '${use.kind.title} that cannot be told from the code';
        (found[(order + 1, title)] ??= []).add(use);
      }
    }
    final keys = found.keys.toList()
      ..sort((a, b) {
        final byOrder = a.$1.compareTo(b.$1);
        return byOrder != 0 ? byOrder : a.$2.compareTo(b.$2);
      });
    return {for (final key in keys) key.$2: found[key]!};
  }

  void _heading(StringSink out, String text, [String rest = '']) =>
      out.writeln('\n${color ? Ink.bold(text) : text}$rest');

  void _line(StringSink out, Cover cover, String text) {
    final (mark, ink) = switch (cover) {
      Cover.yes => ('✓', Ink.green),
      Cover.partly => ('!', Ink.yellow),
      Cover.no => ('✗', Ink.red),
    };
    out.writeln('  ${color ? ink(mark) : mark} $text');
  }
}
