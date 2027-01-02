import 'package:appwrite_typed_gen/src/audit/coverage.dart';
import 'package:appwrite_typed_gen/src/audit/scan.dart';
import 'package:appwrite_typed_gen/src/audit/values.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/schema_import.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// A first spec for the application [audit] is of: its tables and buckets,
/// each with the operations the application uses. What the code does not
/// settle is a comment.
///
/// [editorComment] is the line that points an editor at the JSON schema of
/// the spec.
String draftSpec(Audit audit, {required String editorComment}) {
  final databases = {
    for (final use in audit.uses)
      if (use.kind == TargetKind.table) ...use.database.found,
  };
  final packages = [
    for (final isServer in [false, true])
      ?_package(
        audit.uses.where((use) => use.isServer == isServer).toList(),
        isServer: isServer,
      ),
  ];
  final lines = [
    editorComment,
    '# Drafted by `awgen audit` from the calls of the Appwrite SDK. The',
    '# tables the relationships lead to are missing here: `awgen pull` and',
    '# `awgen generate` name what else the spec needs.',
    '',
    'appwrite: "$appwriteServerVersion"',
    'awgen: ^$generatorVersion',
    _setting('endpoint', audit.endpoint, 'https://example.com/v1'),
    _setting('project', audit.project, 'my-project'),
    _setting('database', Values(databases, isComplete: true), 'main'),
    '',
    if (packages.isEmpty)
      '# No table, bucket or sign-in was found.'
    else
      'packages:',
    for (final package in packages) ...package,
  ];
  return '${lines.join('\n')}\n';
}

/// The line of [key]: with the value when the code has one and no other, as a
/// comment to fill in otherwise.
String _setting(String key, Values values, String example) => switch (values
    .found
    .where((value) => value.isNotEmpty && !value.contains('*'))
    .toList()) {
  [final only] when values.isComplete => '$key: ${yamlScalar(only)}',
  [final only] =>
    '# The code may take another $key too, such as one typed in.\n'
        '# $key: ${yamlScalar(only)}',
  [] => '# $key: $example',
  final several =>
    '# One spec describes one $key, and the code has several: '
        '${several.join(', ')}.\n'
        '# $key: ${yamlScalar(several.first)}',
};

List<String>? _package(List<SdkUse> uses, {required bool isServer}) {
  final tables = _byTarget(uses, TargetKind.table);
  final buckets = _byTarget(uses, TargetKind.bucket);
  final signIns = isServer
      ? const <String>{}
      : {
          for (final use in uses)
            if (use.service == 'Account') ?signInOf(use.method),
        };
  final lost = [
    for (final use in uses)
      if (const {TargetKind.table, TargetKind.bucket}.contains(use.kind) &&
          !use.targets.isComplete)
        '${use.place} ${use.method}',
  ];
  final functions = _byTarget(uses, TargetKind.function);
  final account = {
    for (final use in uses)
      if (use.service == 'Account' && signInOf(use.method) == null) use.method,
  };
  if (tables.isEmpty && buckets.isEmpty && signIns.isEmpty) return null;
  return [
    '  ${isServer ? 'appwrite_server' : 'appwrite_client'}:',
    if (isServer) '    target: server',
    for (final place in lost)
      '    # The id cannot be told from the code: $place',
    for (final MapEntry(key: id, value: calls) in functions.entries)
      ..._comment(
        'The function $id is called at ${_places(calls)}: describe its routes '
        'under `functions`.',
        indent: 4,
      ),
    if (buckets.isNotEmpty) ...[
      '    buckets:',
      for (final MapEntry(key: id, value: calls) in buckets.entries)
        ..._target(id, calls, BucketSpec.allOperations),
    ],
    if (signIns.isNotEmpty) ...[
      '    auth:',
      if (account.isNotEmpty)
        ..._comment('Also called: ${account.join(', ')}.', indent: 6),
      '      methods: [${signIns.join(', ')}]',
    ],
    if (tables.isNotEmpty) ...[
      '    tables:',
      for (final MapEntry(key: id, value: calls) in tables.entries)
        ..._target(id, calls, _rowOperations),
    ],
  ];
}

/// The operations of a table, in the order they are written in.
const _rowOperations = [
  'get',
  'list',
  'create',
  'update',
  'upsert',
  'delete',
  'increment',
  'decrement',
  'createRows',
  'upsertRows',
  'updateRows',
  'deleteRows',
  'watch',
];

Map<String, List<SdkUse>> _byTarget(List<SdkUse> uses, TargetKind kind) {
  final ids = {
    for (final use in uses)
      if (use.kind == kind) ...use.targets.found,
  }.toList()..sort();
  return {
    for (final id in ids)
      id: [
        for (final use in uses)
          if (use.kind == kind && use.targets.found.contains(id)) use,
      ],
  };
}

List<String> _target(String id, List<SdkUse> uses, List<String> order) {
  final operations = {
    // `watch` and the many rows at once are not in every kind of package.
    for (final use in uses)
      if (use.operation case final operation?
          when use.isServer
              ? operation != 'watch'
              : !(operation.endsWith('Rows') || operation == 'tokens'))
        operation,
  };
  if (operations.isEmpty) {
    return _comment(
      '$id: no operation of the spec does ${_places(uses)}.',
      indent: 6,
    );
  }
  return [
    '      ${yamlScalar(id)}:',
    for (final use in uses) ...[
      if (use.queries case final queries?)
        ..._comment('${use.place} ${use.method}: $queries'),
      if (use.permissions case final permissions?)
        ..._comment('${use.place} ${use.method}, permissions: $permissions'),
    ],
    '        operations: [${order.where(operations.contains).join(', ')}]',
  ];
}

String _places(List<SdkUse> uses) => uses.map((use) => use.place).join(', ');

/// [text] as a comment, broken into lines between its words.
List<String> _comment(String text, {int indent = 8}) {
  final lines = <String>[];
  for (final word in text.split(RegExp(r'\s+'))) {
    if (lines.isEmpty || lines.last.length + word.length > 76 - indent) {
      lines.add(word);
    } else {
      lines.last = '${lines.last} $word';
    }
  }
  return [
    for (final (index, line) in lines.indexed)
      '${' ' * indent}#${index == 0 ? ' ' : '   '}$line',
  ];
}
