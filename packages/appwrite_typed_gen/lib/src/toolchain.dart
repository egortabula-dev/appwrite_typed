import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:path/path.dart' as p;

/// The Flutter and the Dart a package is built with.
final class Toolchain {
  const Toolchain._(this.root, this.origin, {this._isInPath = false});

  /// The toolchain of the package at [directory].
  ///
  /// It is the one `AWGEN_FLUTTER_ROOT` of [environment] names, or the one
  /// FVM keeps for the project the package is in, or whatever is in `PATH`.
  /// Fails when FVM is to keep one and does not have it yet.
  factory Toolchain.of(String directory, Map<String, String> environment) {
    if (environment[_variable] case final root? when root.isNotEmpty) {
      if (!File(_binary(root, 'flutter')).existsSync()) {
        throw GenerationException(
          '$_variable is `$root`, and there is no Flutter: no '
          '${_binary(root, 'flutter')}.',
        );
      }
      return Toolchain._(p.absolute(root), _variable);
    }
    var at = p.normalize(p.absolute(directory));
    while (true) {
      final root = p.join(at, '.fvm', 'flutter_sdk');
      if (File(_binary(root, 'flutter')).existsSync()) {
        return Toolchain._(root, root);
      }
      final config = File(p.join(at, '.fvmrc'));
      if (config.existsSync()) {
        throw GenerationException(
          '${config.path} says the project has its own Flutter, and '
          '$root is not there. Run `fvm install` in $at, or name another '
          'Flutter in $_variable.',
        );
      }
      if (at == p.dirname(at)) break;
      at = p.dirname(at);
    }
    return Toolchain._(_rootInPath(environment), 'PATH', isInPath: true);
  }

  static const _variable = 'AWGEN_FLUTTER_ROOT';

  static String _binary(String root, String name) =>
      p.join(root, 'bin', Platform.isWindows ? '$name.bat' : name);

  /// Where the Flutter in `PATH` is, when it can be told.
  static String? _rootInPath(Map<String, String> environment) {
    for (final directory in (environment['PATH'] ?? '').split(
      Platform.isWindows ? ';' : ':',
    )) {
      if (directory.isEmpty) continue;
      final binary = File(
        p.join(directory, Platform.isWindows ? 'flutter.bat' : 'flutter'),
      );
      if (!binary.existsSync()) continue;
      return p.dirname(p.dirname(binary.resolveSymbolicLinksSync()));
    }
    return null;
  }

  /// The directory of Flutter, when it is known.
  final String? root;

  /// What gave it: the variable, the directory of FVM, or `PATH`. Two
  /// toolchains of one origin are the same.
  final String origin;

  final bool _isInPath;

  /// [command] with its tool, `flutter` or `dart`, of this toolchain.
  List<String> call(List<String> command) => [
    if (_isInPath) command.first else _binary(root!, command.first),
    ...command.skip(1),
  ];

  /// The version of Flutter, when it has noted it.
  String? get version {
    final root = this.root;
    if (root == null) return null;
    final file = File(p.join(root, 'bin', 'cache', 'flutter.version.json'));
    if (!file.existsSync()) return null;
    try {
      return switch (jsonDecode(file.readAsStringSync())) {
        {'frameworkVersion': final String version} => version,
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  @override
  String toString() => ['Flutter', ?version, 'from', origin].join(' ');
}
