import 'dart:convert';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/schema_uses.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:path/path.dart' as p;
import 'package:source_span/source_span.dart';

/// How `check` prints what it found.
enum CheckFormat {
  /// Lines for a person.
  text,

  /// One JSON document on the standard output and nothing else there.
  json,

  /// The lines for a person, and after them the commands GitHub Actions
  /// makes annotations of.
  github,
}

/// Something of a server that is not what the spec says: where and how.
typedef Drift = ({String place, String drift});

/// What `check` found on one server.
final class CheckedServer {
  /// Creates a [CheckedServer].
  CheckedServer({
    required this.name,
    this.error,
    this.changes = const [],
    this.generation = const [],
    this.functions = const [],
    this.schema = const [],
    this.settings = const [],
    this.outside = (tables: const [], buckets: const []),
    this.notes = const [],
  });

  /// The name of the environment, or null for the only server of the spec.
  final String? name;

  /// Why the server could not be checked, or null when it was.
  final String? error;

  /// How its schema differs from the snapshot.
  final List<SchemaChange> changes;

  /// What stops the packages from being generated once its schema is
  /// pulled, each with its package.
  final List<(String, Problem)> generation;

  /// How its functions differ from the spec.
  final List<String> functions;

  /// How it differs from the `schema` of the spec.
  final List<Drift> schema;

  /// How it differs from the `settings` of the spec.
  final List<Drift> settings;

  /// The ids of its tables and buckets the spec does not name. They are no
  /// difference.
  final ({List<String> tables, List<String> buckets}) outside;

  /// What there is to say of its settings besides [settings].
  final List<String> notes;

  /// Whether it differs in anything.
  bool get differs =>
      changes.isNotEmpty ||
      functions.isNotEmpty ||
      schema.isNotEmpty ||
      settings.isNotEmpty;

  /// Whether something that works with the snapshot does not with it.
  ///
  /// A function that is not what the spec needs is one sign-in fails with.
  bool get breaks =>
      functions.isNotEmpty ||
      generation.isNotEmpty ||
      changes.any((change) => change.breaksClient);
}

/// [change] for a person: the line of it, then what it reaches in each
/// package and what it means.
String describeChange(SchemaChange change) {
  final byPackage = <String, List<SchemaUse>>{};
  for (final use in change.uses ?? const <SchemaUse>[]) {
    byPackage.putIfAbsent(use.package, () => []).add(use);
  }
  return [
    '  ${change.breaksClient ? '!' : ' '} $change\n',
    for (final MapEntry(key: package, value: uses) in byPackage.entries)
      '      $package: ${_told(uses)}\n',
    if (change.isUnused) '      no client is affected\n',
    if (change.note case final note?) '      $note\n',
  ].join();
}

/// [uses] of one package in words. That the application might filter by a
/// column says something only where nothing else uses it.
String _told(List<SchemaUse> uses) {
  final sure = uses.where((use) => use.kind != UseKind.filter);
  return sure.isNotEmpty
      ? sure.join(', ')
      : 'filters of the application in '
            '${uses.map((use) => '`${use.name}`').join(', ')}';
}

/// [servers] as the JSON document of `--format json`. The paths in it are
/// relative to [root].
String checkJson(List<CheckedServer> servers, {required String root}) {
  Map<String, Object?> place(SourceSpan? span) => {
    if (span?.sourceUrl case final url?) 'file': _pathOf(url, root),
    if (span != null) ...{
      'line': span.start.line + 1,
      'column': span.start.column + 1,
    },
  };
  List<Map<String, Object?>> drifts(List<Drift> found) => [
    for (final (:place, :drift) in found) {'place': place, 'message': drift},
  ];
  return const JsonEncoder.withIndent('  ').convert({
    'differs': servers.any((server) => server.differs),
    'breaks': servers.any((server) => server.breaks),
    'servers': [
      for (final server in servers)
        {
          'environment': server.name,
          'error': server.error,
          'differs': server.differs,
          'breaks': server.breaks,
          'changes': [
            for (final change in server.changes)
              {
                'place': change.place,
                'message': change.description,
                'breaks': change.breaksClient,
                'note': change.note,
                // Null when it is not known.
                'affects': switch (change.uses) {
                  null => null,
                  final uses => [
                    for (final use in uses)
                      {
                        'package': use.package,
                        'kind': use.kind.name,
                        'name': use.name,
                        'in': use.parts.toList(),
                        ...place(use.span),
                      },
                  ],
                },
              },
          ],
          'generation': [
            for (final (package, problem) in server.generation)
              {
                'package': package,
                'message': problem.message,
                'hint': problem.hint,
                ...place(problem.span),
              },
          ],
          'functions': server.functions,
          'schema': drifts(server.schema),
          'settings': drifts(server.settings),
          'notes': server.notes,
          'outside': {
            'tables': server.outside.tables,
            'buckets': server.outside.buckets,
          },
        },
    ],
  });
}

/// [servers] as commands GitHub Actions makes annotations of, one on a line:
/// an error for what breaks something, a warning for any other difference.
///
/// Each is put on the line of the spec it reaches, or on the first one of
/// [specPath] when there is none. The paths are relative to [root], the
/// directory the repository is checked out to.
List<String> checkAnnotations(
  List<CheckedServer> servers, {
  required String specPath,
  required String root,
}) {
  final lines = <(bool, String)>[];
  void add(
    CheckedServer server,
    String message, {
    required bool isError,
    SourceSpan? span,
  }) {
    final url = span?.sourceUrl;
    final properties = {
      'file': _pathOf(url ?? p.toUri(p.absolute(specPath)), root),
      'line': '${url == null ? 1 : span!.start.line + 1}',
      if (url != null) 'col': '${span!.start.column + 1}',
      'title': server.name == null
          ? 'awgen check'
          : 'awgen check: ${server.name}',
    };
    final where = [
      for (final MapEntry(:key, :value) in properties.entries)
        '$key=${_property(value)}',
    ].join(',');
    lines.add((
      isError,
      '::${isError ? 'error' : 'warning'} $where::${_data(message)}',
    ));
  }

  for (final server in servers) {
    if (server.error case final error?) add(server, error, isError: true);
    for (final (package, problem) in server.generation) {
      add(
        server,
        [
          '`$package` will not be generated from this schema.',
          problem.message,
          ?problem.hint,
        ].join('\n'),
        isError: true,
        span: problem.span,
      );
    }
    for (final change in server.changes) {
      add(
        server,
        [
          for (final line in const LineSplitter().convert(
            describeChange(change),
          ))
            line.replaceFirst(RegExp(r'^\s*(! )?\s*'), ''),
        ].join('\n'),
        isError: change.breaksClient,
        span: change.uses?.map((use) => use.span).nonNulls.firstOrNull,
      );
    }
    for (final difference in server.functions) {
      add(server, difference, isError: true);
    }
    for (final (:place, :drift) in [...server.schema, ...server.settings]) {
      add(server, '$place: $drift', isError: false);
    }
  }
  // GitHub keeps the first ten errors and the first ten warnings of a step.
  return [
    for (final (isError, line) in lines)
      if (isError) line,
    for (final (isError, line) in lines)
      if (!isError) line,
  ];
}

/// The path of [url] from [root], with forward slashes, or the whole one
/// when it is outside.
String _pathOf(Uri url, String root) {
  final path = url.isScheme('file') || !url.hasScheme
      ? p.normalize(p.absolute(p.fromUri(url)))
      : '$url';
  final shown = p.isWithin(root, path) ? p.relative(path, from: root) : path;
  return p.split(shown).join('/').replaceFirst('//', '/');
}

/// [text] as the message of a command of GitHub Actions.
String _data(String text) =>
    text.replaceAll('%', '%25').replaceAll('\r', '%0D').replaceAll('\n', '%0A');

/// [text] as the value of a property of such a command.
String _property(String text) =>
    _data(text).replaceAll(':', '%3A').replaceAll(',', '%2C');
