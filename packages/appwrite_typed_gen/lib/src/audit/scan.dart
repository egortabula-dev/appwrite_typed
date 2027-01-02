import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context.dart';
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:appwrite_typed_gen/src/audit/coverage.dart';
import 'package:appwrite_typed_gen/src/audit/values.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// What a call of the SDK works on.
enum TargetKind {
  /// The rows of a table.
  table('Table'),

  /// The files of a bucket.
  bucket('Bucket'),

  /// A cloud function.
  function('Function'),

  /// The service as a whole, such as the account.
  service('');

  const TargetKind(this.title);

  /// What the report calls it.
  final String title;
}

/// A place in an application that uses the Appwrite SDK.
final class SdkUse {
  /// Creates a [SdkUse].
  const SdkUse({
    required this.file,
    required this.line,
    required this.isServer,
    required this.service,
    required this.method,
    required this.coverage,
    required this.kind,
    this.targets = Values.unknown,
    this.database = Values.unknown,
    this.operation,
    this.queries,
    this.permissions,
  });

  /// The file, relative to the directory looked at, with `/` on every
  /// system.
  final String file;

  /// The line, counted from 1.
  final int line;

  /// Whether the SDK is `dart_appwrite`.
  final bool isServer;

  /// The class of the SDK, such as `TablesDB`.
  final String service;

  /// The method of it.
  final String method;

  /// Whether a generated client does the same.
  final Coverage coverage;

  /// What the call works on.
  final TargetKind kind;

  /// The ids of it that were found.
  final Values targets;

  /// The id of the database of a table.
  final Values database;

  /// The operation of the spec that gives it, if one does.
  final String? operation;

  /// The code of the `queries` of the call.
  final String? queries;

  /// The code of the `permissions` of the call.
  final String? permissions;

  /// `file:line`.
  String get place => '$file:$line';
}

/// The SDK some packages of the application are resolved with.
typedef SdkInUse = ({String name, String version, List<String> packages});

/// What was found in an application.
final class Audit {
  /// Creates an [Audit].
  const Audit({
    required this.files,
    required this.sdks,
    required this.uses,
    required this.endpoint,
    required this.project,
  });

  /// How many files were read.
  final int files;

  /// The SDKs in use.
  final List<SdkInUse> sdks;

  /// The uses of them, in the order of the files.
  final List<SdkUse> uses;

  /// The address the application gives its clients.
  final Values endpoint;

  /// The id of the project it gives them.
  final Values project;
}

const _sdkNames = {'appwrite', 'dart_appwrite'};

/// The directories of a package that hold no code of the application, or
/// only its tests.
const _skipped = {
  'build',
  'test',
  'integration_test',
  'test_driver',
  'ios',
  'android',
  'macos',
  'linux',
  'windows',
  'web',
  'node_modules',
};

/// Finds what the packages in [directory] use of the Appwrite SDK.
///
/// The packages have to be resolved by `pub get`: what a call is called on
/// is told by its type. Tests and generated code are not looked at.
Future<Audit> audit(String directory) async {
  final root = p.normalize(p.absolute(directory));
  if (!Directory(root).existsSync()) {
    throw GenerationException('There is no directory $root.');
  }
  final packages = _withSdk(_packagesIn(root), root);
  final files = [
    for (final package in packages) ..._sourcesOf(package),
  ]..sort();
  if (files.isEmpty) {
    return const Audit(
      files: 0,
      sdks: [],
      uses: [],
      endpoint: Values.unknown,
      project: Values.unknown,
    );
  }
  final collection = AnalysisContextCollection(
    includedPaths: [for (final package in packages) package.root],
  );
  final units = <ResolvedUnitResult>[];
  final index = ValueIndex();
  try {
    for (final file in files) {
      final result = await _contextOf(
        collection,
        file,
      ).currentSession.getResolvedLibrary(file);
      // A part is read with the library it is a part of.
      if (result is! ResolvedLibraryResult) continue;
      for (final unit in result.units) {
        if (!_isGenerated(unit.path, unit.content)) units.add(unit);
      }
    }
    for (final unit in units) {
      index.add(unit.unit);
    }
    final uses = <SdkUse>[];
    final servers = (endpoint: <Values>[], project: <Values>[]);
    for (final unit in units) {
      unit.unit.accept(
        _Uses(
          file: p.posix.joinAll(p.split(p.relative(unit.path, from: root))),
          lines: unit.lineInfo,
          index: index,
          uses: uses,
          servers: servers,
        ),
      );
    }
    uses.sort((a, b) {
      final byFile = a.file.compareTo(b.file);
      return byFile != 0 ? byFile : a.line.compareTo(b.line);
    });
    return Audit(
      files: units.length,
      sdks: _sdksOf(packages, root),
      uses: uses,
      endpoint: _all(servers.endpoint),
      project: _all(servers.project),
    );
  } finally {
    await collection.dispose();
  }
}

Values _all(List<Values> values) =>
    values.isEmpty ? Values.unknown : values.reduce((all, one) => all | one);

/// The context of the package [file] is in. `contextFor` of the collection
/// refuses what the `analysis_options.yaml` of the application excludes.
AnalysisContext _contextOf(AnalysisContextCollection collection, String file) {
  final around = <AnalysisContext>[
    for (final context in collection.contexts)
      if (p.isWithin(context.contextRoot.root.path, file)) context,
  ];
  // The innermost, when one package is in another.
  return around.reduce(
    (a, b) => a.contextRoot.root.path.length >= b.contextRoot.root.path.length
        ? a
        : b,
  );
}

bool _isGenerated(String path, String content) =>
    content.startsWith('// Generated by appwrite_typed_gen') ||
    RegExp(r'\.(g|freezed|mapper|gr|config)\.dart$').hasMatch(path);

final class _Package {
  _Package(this.root, this.pubspec);

  final String root;
  final YamlMap pubspec;

  /// Where `pub get` has put the packages this one depends on, by name.
  /// Null when it has not run.
  Map<String, String>? resolved;

  String get name => '${pubspec['name'] ?? p.basename(root)}';

  Set<String> get dependencies => {
    for (final section in ['dependencies', 'dev_dependencies'])
      if (pubspec[section] case final YamlMap map)
        for (final name in map.keys) '$name',
  };
}

List<_Package> _packagesIn(String root) {
  final found = <_Package>[];
  void visit(Directory directory) {
    final pubspec = File(p.join(directory.path, 'pubspec.yaml'));
    if (pubspec.existsSync()) {
      try {
        if (loadYaml(pubspec.readAsStringSync()) case final YamlMap yaml) {
          found.add(
            _Package(directory.path, yaml)
              ..resolved = _configOf(
                directory.path,
              ),
          );
        }
      } on YamlException catch (error) {
        throw GenerationException('${pubspec.path}: ${error.message}');
      }
    }
    for (final child in directory.listSync(followLinks: false)) {
      if (child is! Directory) continue;
      final name = p.basename(child.path);
      // A package may be called after a platform or `test`; what is skipped
      // is the directory of a package with that name.
      if (name.startsWith('.') ||
          name == 'node_modules' ||
          (_skipped.contains(name) && pubspec.existsSync())) {
        continue;
      }
      visit(child);
    }
  }

  visit(Directory(root));
  return found..sort((a, b) => a.root.compareTo(b.root));
}

/// The packages `pub get` has resolved for the package at [root]: its own
/// file, or the one of the workspace it is in.
Map<String, String>? _configOf(String root) {
  for (var at = root; ; at = p.dirname(at)) {
    final own = File(p.join(at, '.dart_tool', 'package_config.json'));
    if (own.existsSync()) {
      final json = jsonDecode(own.readAsStringSync());
      final base = p.toUri('${p.dirname(own.path)}/');
      return {
        if (json case {'packages': final List<dynamic> packages})
          for (final package in packages)
            if (package case {
              'name': final String name,
              'rootUri': final String uri,
            })
              name: p.fromUri(base.resolve(uri)),
      };
    }
    if (at == p.dirname(at)) return null;
  }
}

/// The ones of [packages] whose code can reach the SDK.
///
/// Fails when one is not resolved: its calls would be missed.
List<_Package> _withSdk(List<_Package> packages, String root) {
  final reaching = <String>{..._sdkNames};
  for (var size = 0; size != reaching.length;) {
    size = reaching.length;
    for (final package in packages) {
      if (package.dependencies.any(reaching.contains)) {
        reaching.add(package.name);
      }
    }
  }
  final found = [
    for (final package in packages)
      if (reaching.contains(package.name) ||
          (package.resolved?.keys.any(_sdkNames.contains) ?? false))
        package,
  ];
  final unresolved = [
    for (final package in found)
      if (!package.dependencies
          .where(reaching.contains)
          .every(
            (name) => switch (package.resolved?[name]) {
              final String path => Directory(path).existsSync(),
              null => false,
            },
          ))
        p.relative(package.root, from: root),
  ];
  if (unresolved.isNotEmpty) {
    throw GenerationException(
      'These packages use the Appwrite SDK and their dependencies are not '
      'there, so their calls cannot be told: ${unresolved.join(', ')}. Run '
      '`flutter pub get` (`dart pub get` for a package without Flutter) in '
      'them and try again.',
    );
  }
  return found;
}

Iterable<String> _sourcesOf(_Package package) sync* {
  Iterable<String> visit(Directory directory) sync* {
    for (final child in directory.listSync(followLinks: false)) {
      final name = p.basename(child.path);
      if (child is File && name.endsWith('.dart')) yield child.path;
      if (child is Directory &&
          !name.startsWith('.') &&
          !File(p.join(child.path, 'pubspec.yaml')).existsSync() &&
          !(p.equals(directory.path, package.root) &&
              _skipped.contains(name))) {
        yield* visit(child);
      }
    }
  }

  yield* visit(Directory(package.root));
}

List<SdkInUse> _sdksOf(List<_Package> packages, String root) {
  final found = <(String, String), List<String>>{};
  for (final package in packages) {
    for (final name in _sdkNames.where(package.dependencies.contains)) {
      final pubspec = File(p.join(package.resolved![name]!, 'pubspec.yaml'));
      final version = switch (pubspec.existsSync()
          ? loadYaml(pubspec.readAsStringSync())
          : null) {
        {'version': final Object version} => '$version',
        _ => 'unknown',
      };
      (found[(name, version)] ??= []).add(
        p.relative(package.root, from: root),
      );
    }
  }
  return [
    for (final MapEntry(key: (name, version), value: packages) in found.entries)
      (name: name, version: version, packages: packages..sort()),
  ];
}

class _Uses extends RecursiveAstVisitor<void> {
  _Uses({
    required this.file,
    required this.lines,
    required this.index,
    required this.uses,
    required this.servers,
  });

  final String file;
  final LineInfo lines;
  final ValueIndex index;
  final List<SdkUse> uses;
  final ({List<Values> endpoint, List<Values> project}) servers;

  @override
  void visitComment(Comment node) {}

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    final owner = element?.enclosingElement;
    final package = element?.library?.uri.pathSegments.firstOrNull;
    if (element is! MethodElement ||
        owner is! InterfaceElement ||
        element.library.uri.scheme != 'package' ||
        !_sdkNames.contains(package) ||
        node.inDeclarationContext()) {
      return;
    }
    final parent = node.parent;
    final arguments = parent is MethodInvocation && parent.methodName == node
        ? parent.argumentList.arguments
        : const <Argument>[];
    final service = owner.name ?? '';
    final isServer = package == 'dart_appwrite';
    if (service == 'Query') {
      if (queryCoverage[node.name] case final coverage?) {
        _add(node, service, isServer, coverage);
      }
      return;
    }
    if (service == 'Client' || service == 'ClientBase') {
      final first = arguments.firstOrNull?.argumentExpression;
      switch (node.name) {
        case 'setEndpoint':
          servers.endpoint.add(index.of(first));
        case 'setProject':
          servers.project.add(index.of(first));
        case 'call' || 'ping':
          _add(
            node,
            'Client',
            isServer,
            coverageOf('Client', node.name, isServer: isServer),
          );
      }
      return;
    }
    if (!owner.allSupertypes.any((type) => type.element.name == 'Service') &&
        !const {'Realtime', 'Push'}.contains(service)) {
      return;
    }
    final named = {
      for (final argument in arguments)
        if (argument is NamedArgument)
          argument.name.lexeme: argument.argumentExpression,
    };
    if (service == 'Realtime' && node.name == 'subscribe') {
      _channels(node, isServer, arguments.firstOrNull?.argumentExpression);
      return;
    }
    _call(node, service, isServer, named);
  }

  void _call(
    SimpleIdentifier node,
    String service,
    bool isServer,
    Map<String, Expression> arguments,
  ) {
    final method = node.name;
    var coverage = coverageOf(service, method, isServer: isServer);
    for (final MapEntry(key: name, value: limit) in argumentsOf(
      service,
      method,
    ).entries) {
      final argument = arguments[name];
      if (argument != null &&
          argument is! NullLiteral &&
          limit.cover.index > coverage.cover.index) {
        coverage = limit;
      }
    }
    final (kind, id) = switch (service) {
      'TablesDB' when arguments.containsKey('tableId') => (
        TargetKind.table,
        arguments['tableId'],
      ),
      'Databases' when arguments.containsKey('collectionId') => (
        TargetKind.table,
        arguments['collectionId'],
      ),
      'Storage' || 'Tokens' when arguments.containsKey('bucketId') => (
        TargetKind.bucket,
        arguments['bucketId'],
      ),
      'Functions' when arguments.containsKey('functionId') => (
        TargetKind.function,
        arguments['functionId'],
      ),
      _ => (TargetKind.service, null),
    };
    _add(
      node,
      service,
      isServer,
      coverage,
      kind: kind,
      targets: id == null ? Values.unknown : _ids(index.of(id)),
      database: _ids(index.of(arguments['databaseId'])),
      operation: kind == TargetKind.table || kind == TargetKind.bucket
          ? operationOf(method)
          : null,
      queries: arguments['queries'],
      permissions: arguments['permissions'],
    );
  }

  /// The ids among [values]: a string with a part that is not known is none,
  /// and neither is an empty one, which stands for a value that is missing.
  static Values _ids(Values values) {
    final known = {
      for (final value in values.found)
        if (value.isNotEmpty && !value.contains('*')) value,
    };
    return Values(
      known,
      isComplete: values.isComplete && known.length == values.found.length,
    );
  }

  /// A subscription to Realtime: each channel is a use of its own.
  void _channels(SimpleIdentifier node, bool isServer, Expression? channels) {
    final each = switch (channels) {
      ListLiteral(:final elements) => [
        for (final element in elements)
          if (element is Expression) index.of(element) else Values.unknown,
      ],
      _ => [index.of(channels)],
    };
    final uses = {
      for (final values in each) ...[
        // One that is known says more than what is not known of the same.
        for (final channel in values.found)
          if (!channel.startsWith('*')) _channelOf(channel),
        if (values.found.every((channel) => channel.startsWith('*')))
          _unknownChannel,
      ],
    };
    for (final (coverage, kind, id) in uses) {
      _add(
        node,
        'Realtime',
        isServer,
        coverage,
        kind: kind,
        targets: id == null || id == '*' ? Values.unknown : Values.of(id),
        operation: kind == TargetKind.table || kind == TargetKind.bucket
            ? 'watch'
            : null,
      );
    }
  }

  static const _rows = Coverage(
    Cover.yes,
    section: 'Realtime: события строк',
  );

  static const (Coverage, TargetKind, String?) _unknownChannel = (
    Coverage(
      Cover.partly,
      section: 'Realtime: события строк',
      note: 'the channel cannot be told from the code',
    ),
    TargetKind.service,
    null,
  );

  static (Coverage, TargetKind, String?) _channelOf(String channel) {
    (Coverage, TargetKind, String?) whole(String section) =>
        (Coverage(Cover.yes, section: section), TargetKind.service, null);
    (Coverage, TargetKind, String?) every(String what) => (
      Coverage(
        Cover.partly,
        section: 'Realtime: события строк',
        note: 'the events of every $what: a client watches its own',
      ),
      TargetKind.service,
      null,
    );
    return switch (channel.split('.')) {
      [
        'databases' || 'tablesdb',
        _,
        'tables' || 'collections',
        final id,
        'rows' || 'documents',
        ...,
      ] =>
        (_rows, TargetKind.table, id),
      ['buckets', final id, 'files', ...] => (_rows, TargetKind.bucket, id),
      ['rows' || 'documents'] => every('table'),
      ['files'] => every('bucket'),
      ['account', ...] => whole('Авторизация'),
      ['teams' || 'memberships', ...] => whole('События команд и участников'),
      ['executions' || 'functions', ...] => whole('Функции: вызов с клиента'),
      ['presences', ...] => whole('Presence: кто онлайн'),
      _ => (
        Coverage(
          Cover.no,
          section: 'Покрытие API Appwrite',
          note: 'no client watches the channel `$channel`',
        ),
        TargetKind.service,
        null,
      ),
    };
  }

  void _add(
    SimpleIdentifier node,
    String service,
    bool isServer,
    Coverage coverage, {
    TargetKind kind = TargetKind.service,
    Values targets = Values.unknown,
    Values database = Values.unknown,
    String? operation,
    Expression? queries,
    Expression? permissions,
  }) => uses.add(
    SdkUse(
      file: file,
      line: lines.getLocation(node.offset).lineNumber,
      isServer: isServer,
      service: service,
      method: node.name,
      coverage: coverage,
      kind: kind,
      targets: targets,
      database: database,
      operation: operation,
      queries: queries?.toSource(),
      permissions: permissions?.toSource(),
    ),
  );
}
