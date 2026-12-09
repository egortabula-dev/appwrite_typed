import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// The most the server takes as the code of a function in one request.
const int maxBundleBytes = 5 * 1024 * 1024;

/// The files of the package of a function in [directory] that go to the
/// server, by their path inside it, `/`-separated.
///
/// Left out: what starts with a dot at the top (`.dart_tool`, `.git`,
/// `.env`), `build/`, `test/`, `pubspec_overrides.yaml`, which is the
/// developer's own, and links.
///
/// Fails when the package cannot be built on the server: no
/// `lib/main.dart`, a `part` the generator writes and nobody ran it, or a
/// dependency by `path:` outside [directory], which the server does not
/// have. [entrypoint] is the file the runtime starts.
Map<String, List<int>> bundleFunction(
  String directory, {
  required String function,
  String entrypoint = 'lib/main.dart',
}) {
  final root = Directory(directory);
  final at = 'Function `$function`';
  if (!root.existsSync()) {
    throw GenerationException(
      '$at: there is no package at $directory. Run `awgen generate` first.',
    );
  }
  final files = <String, List<int>>{};
  for (final entity in root.listSync(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    final path = p.posix.joinAll(
      p.split(p.relative(entity.path, from: directory)),
    );
    final top = path.split('/').first;
    if (top.startsWith('.') ||
        top == 'build' ||
        top == 'test' ||
        path == 'pubspec_overrides.yaml') {
      continue;
    }
    files[path] = entity.readAsBytesSync();
  }
  if (!files.containsKey(entrypoint)) {
    throw GenerationException(
      '$at: the package has no $entrypoint, which the runtime starts. Run '
      '`awgen generate`.',
    );
  }
  final pubspec = files['pubspec.yaml'];
  if (pubspec == null) {
    throw GenerationException('$at: the package has no pubspec.yaml.');
  }
  _checkDependencies(at, utf8.decode(pubspec), directory);
  final part = RegExp(r'''^part\s+['"]([^'"]+)['"]''', multiLine: true);
  for (final MapEntry(key: path, value: bytes) in files.entries) {
    if (!path.endsWith('.dart')) continue;
    for (final match in part.allMatches(utf8.decode(bytes))) {
      final target = p.posix.normalize(
        p.posix.join(p.posix.dirname(path), match[1]),
      );
      if (files.containsKey(target)) continue;
      throw GenerationException(
        '$at: $path needs $target, which is not there. Run `awgen generate`, '
        'which builds it.',
      );
    }
  }
  final size = files.values.fold(0, (total, bytes) => total + bytes.length);
  if (size > maxBundleBytes) {
    final largest = files.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    throw GenerationException(
      '$at: the code is ${size ~/ 1024} KB, and the server takes at most '
      '${maxBundleBytes ~/ 1024} KB at once. The largest files: '
      '${largest.take(5).map(_sized).join(', ')}.',
    );
  }
  return files;
}

String _sized(MapEntry<String, List<int>> file) =>
    '${file.key} (${file.value.length ~/ 1024} KB)';

/// Fails when a dependency of [pubspec] is taken by `path:` from outside
/// [directory]: the server builds only what is uploaded.
void _checkDependencies(String at, String pubspec, String directory) {
  final YamlMap yaml;
  try {
    yaml = loadYaml(pubspec) as YamlMap;
  } on YamlException catch (error) {
    throw GenerationException('$at: pubspec.yaml does not read: $error');
  }
  final outside = <String>[];
  for (final section in const [
    'dependencies',
    'dev_dependencies',
    'dependency_overrides',
  ]) {
    final dependencies = yaml[section];
    if (dependencies is! YamlMap) continue;
    for (final MapEntry(:key, :value) in dependencies.entries) {
      if (value case YamlMap(
        :final nodes,
      ) when nodes.keys.any((node) => (node as YamlNode).value == 'path')) {
        final path = '${value['path']}';
        final resolved = p.normalize(p.join(directory, path));
        if (!p.isWithin(p.normalize(directory), resolved)) {
          outside.add('$key ($path)');
        }
      }
    }
  }
  if (outside.isEmpty) return;
  throw GenerationException(
    '$at: the server builds only the package of the function, and it '
    'takes ${outside.join(', ')} by `path:` from outside it. Take '
    '${outside.length == 1 ? 'it' : 'them'} by `git:` or from a registry.',
    hint:
        'The packages of appwrite_typed: `git: {url: '
        'https://github.com/egortabula-dev/appwrite_typed, path: '
        'packages/<package>, ref: <commit>}`. Keep the `path:` for your '
        'own machine in pubspec_overrides.yaml, which deploy leaves out.',
  );
}

/// A version of the code in [files] and of [settings] that shape the
/// build: it changes whenever any of them does.
String bundleVersion(
  Map<String, List<int>> files, [
  List<String> settings = const [],
]) {
  // FNV-1a over the paths and the contents, in a fixed order.
  var hash = 0x811c9dc5;
  void add(int byte) => hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
  for (final path in files.keys.toList()..sort()) {
    utf8.encode(path).forEach(add);
    add(0);
    files[path]!.forEach(add);
    add(0);
  }
  for (final setting in settings) {
    utf8.encode(setting).forEach(add);
    add(0);
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

/// Packs [files] into the gzipped tar archive the server takes as the code
/// of a deployment.
///
/// A path longer than 100 bytes is split into the `prefix` and the `name`
/// of the ustar header, at a slash.
Uint8List tarGz(Map<String, List<int>> files) {
  final tar = BytesBuilder();
  for (final MapEntry(key: path, value: content) in files.entries) {
    final (prefix, name) = _splitPath(path);
    final header = Uint8List(512);
    void put(int offset, List<int> bytes) => header.setAll(offset, bytes);
    String octal(int value, int width) =>
        value.toRadixString(8).padLeft(width - 1, '0');
    put(0, name);
    put(100, ascii.encode('${octal(420, 8)}\x00'));
    put(108, ascii.encode('${octal(0, 8)}\x00'));
    put(116, ascii.encode('${octal(0, 8)}\x00'));
    put(124, ascii.encode('${octal(content.length, 12)}\x00'));
    put(136, ascii.encode('${octal(0, 12)}\x00'));
    put(148, ascii.encode('        '));
    put(156, ascii.encode('0'));
    put(257, ascii.encode('ustar\x0000'));
    put(345, prefix);
    final sum = header.fold(0, (total, byte) => total + byte);
    put(148, ascii.encode('${octal(sum, 7)}\x00 '));
    tar
      ..add(header)
      ..add(content)
      ..add(Uint8List((512 - content.length % 512) % 512));
  }
  tar.add(Uint8List(1024));
  return Uint8List.fromList(gzip.encode(tar.takeBytes()));
}

/// [path] as the `prefix` and the `name` of a ustar header, in UTF-8.
(List<int>, List<int>) _splitPath(String path) {
  final bytes = utf8.encode(path);
  if (bytes.length <= 100) return (const [], bytes);
  for (var i = bytes.length - 1; i > 0; i--) {
    if (bytes[i] != 0x2f) continue;
    final prefix = bytes.sublist(0, i);
    final name = bytes.sublist(i + 1);
    if (prefix.length <= 155 && name.length <= 100 && name.isNotEmpty) {
      return (prefix, name);
    }
  }
  throw GenerationException(
    'The path $path is too long for the archive the server takes.',
  );
}
