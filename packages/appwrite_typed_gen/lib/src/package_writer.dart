import 'dart:io';

import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/preview.dart';
import 'package:path/path.dart' as p;

/// A package a run of the generator wrote.
final class WrittenPackage {
  /// Creates a [WrittenPackage].
  const WrittenPackage(
    this.package, {
    required this.changes,
    required this.needsPub,
    required this.needsBuild,
  });

  /// What the spec gives.
  final GeneratedPackage package;

  /// What was not so on the disk before.
  final List<FileChange> changes;

  /// Whether the dependencies have to be resolved: they never were, or the
  /// pubspec is not the one they were resolved for.
  final bool needsPub;

  /// Whether build_runner has anything to do.
  final bool needsBuild;
}

/// Brings the package at [output] to what [package] says, and touches
/// nothing that is so already.
///
/// A `*.mapper.dart` stays when the file it was built from did, and goes
/// with it otherwise. With [isAnew] every one goes, for all to be built.
WrittenPackage writePackage(
  String output,
  GeneratedPackage package, {
  bool isAnew = false,
}) {
  final changes = changesOf(
    output,
    package.files,
    scaffold: package.scaffold,
    owned: package.owned,
  );
  final changed = {for (final change in changes) change.path};
  final stamp = BuildStamp(output);
  for (final FileChange(:path, :after) in changes) {
    final file = File(p.join(output, path));
    if (after == null) {
      file.deleteSync();
    } else {
      file
        ..createSync(recursive: true)
        ..writeAsStringSync(after);
    }
  }
  for (final owned in package.owned) {
    final directory = Directory(p.join(output, owned));
    if (!directory.existsSync()) continue;
    for (final mapper in directory.listSync(recursive: true)) {
      if (mapper is! File || !mapper.path.endsWith(_mapper)) continue;
      final source = _sourceOf(
        p.posix.joinAll(p.split(p.relative(mapper.path, from: output))),
      );
      if (isAnew ||
          changed.contains(source) ||
          !package.files.containsKey(source)) {
        mapper.deleteSync();
      }
    }
    _deleteEmpty(directory);
  }
  final models = _modelsOf(package);
  final needsPub = isAnew || !stamp.isCurrent;
  final needsBuild =
      needsPub ||
      changes.any(
        (change) =>
            change.kind == FileChangeKind.removed &&
            (change.before?.contains("$_mapper';") ?? false),
      ) ||
      missingMappers(output, package).isNotEmpty ||
      _reaches(package.files, models, changed);
  // Until the build is through, the next run has to know it is due.
  if (needsBuild) stamp.clear();
  return WrittenPackage(
    package,
    changes: changes,
    needsPub: needsPub,
    needsBuild: needsBuild,
  );
}

/// The files of [package] that build_runner writes a mapper for.
List<String> _modelsOf(GeneratedPackage package) => [
  for (final MapEntry(key: path, value: source) in package.files.entries)
    if (source.contains("$_mapper';")) path,
];

/// The `*.mapper.dart` files [package] needs and [output] does not have.
List<String> missingMappers(String output, GeneratedPackage package) => [
  for (final path in _modelsOf(package).map(_mapperOf))
    if (!File(p.join(output, path)).existsSync()) path,
];

const _mapper = '.mapper.dart';

String _mapperOf(String source) =>
    '${source.substring(0, source.length - '.dart'.length)}$_mapper';

String _sourceOf(String mapper) =>
    '${mapper.substring(0, mapper.length - _mapper.length)}.dart';

/// Whether any of [changed] is among [models] or what they import: the types
/// of the fields decide what build_runner writes.
bool _reaches(
  Map<String, String> files,
  List<String> models,
  Set<String> changed,
) {
  if (changed.isEmpty) return false;
  final seen = <String>{};
  final left = [...models];
  while (left.isNotEmpty) {
    final path = left.removeLast();
    if (!seen.add(path)) continue;
    if (changed.contains(path)) return true;
    for (final match in _import.allMatches(files[path]!)) {
      final uri = Uri.parse(match[1]!);
      final imported = switch (uri.scheme) {
        '' => p.posix.normalize(p.posix.join(p.posix.dirname(path), uri.path)),
        // One of another package is not among the files.
        'package' => 'lib/${uri.pathSegments.skip(1).join('/')}',
        _ => '',
      };
      if (files.containsKey(imported)) left.add(imported);
    }
  }
  return false;
}

final _import = RegExp(r'''^(?:import|export)\s+'([^']+)''', multiLine: true);

void _deleteEmpty(Directory directory) {
  directory.listSync().whereType<Directory>().forEach(_deleteEmpty);
  if (directory.listSync().isEmpty) directory.deleteSync();
}

/// The note a finished build leaves in the `.dart_tool` of a package, which
/// git does not keep: what the package was built with.
final class BuildStamp {
  /// The stamp of the package at [output].
  const BuildStamp(this.output);

  /// The directory of the package.
  final String output;

  File get _file => File(p.join(output, '.dart_tool', 'awgen_build'));

  /// What the dependencies come from.
  String get _inputs => [
    generatorVersion,
    for (final name in const ['pubspec.yaml', 'pubspec_overrides.yaml'])
      if (File(p.join(output, name)) case final file when file.existsSync())
        file.readAsStringSync(),
  ].join('\n');

  /// Whether the last build went through with the dependencies of now.
  bool get isCurrent =>
      _file.existsSync() &&
      _file.readAsStringSync() == _inputs &&
      _isResolved(workspaceOf(output) ?? output);

  /// Notes a build that went through.
  void write() => _file
    ..createSync(recursive: true)
    ..writeAsStringSync(_inputs);

  /// Forgets the last build.
  void clear() {
    if (_file.existsSync()) _file.deleteSync();
  }

  static bool _isResolved(String root) =>
      File(p.join(root, '.dart_tool', 'package_config.json')).existsSync();
}

/// The root of the pub workspace the package at [output] is a member of, or
/// null when it is on its own.
String? workspaceOf(String output) {
  final pubspec = File(p.join(output, 'pubspec.yaml'));
  if (!pubspec.existsSync() ||
      !RegExp(
        r'^resolution:\s*workspace\b',
        multiLine: true,
      ).hasMatch(pubspec.readAsStringSync())) {
    return null;
  }
  for (
    var at = p.dirname(p.absolute(output));
    at != p.dirname(at);
    at = p.dirname(at)
  ) {
    final root = File(p.join(at, 'pubspec.yaml'));
    if (root.existsSync() &&
        RegExp(
          '^workspace:',
          multiLine: true,
        ).hasMatch(root.readAsStringSync())) {
      return at;
    }
  }
  return null;
}
