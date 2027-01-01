import 'dart:io';
import 'dart:math' as math;

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/package_writer.dart';
import 'package:appwrite_typed_gen/src/toolchain.dart';
import 'package:path/path.dart' as p;

/// Runs [command] in [directory].
typedef RunCommand =
    Future<ProcessResult> Function(List<String> command, String directory);

/// Runs [command] in [directory] as a process.
Future<ProcessResult> runProcess(List<String> command, String directory) =>
    Process.run(
      command.first,
      command.skip(1).toList(),
      workingDirectory: directory,
    );

/// Builds those of [packages], told by their directories, that need it.
/// Tells [onDone] of each, as soon as it is through or right away when there
/// is nothing to build, with how long it took. Writes what failed to [err].
/// [tools] are what each package that needs it is built with.
/// Returns the exit code of the first command that failed, or 0.
Future<int> buildPackages(
  Map<String, WrittenPackage> packages, {
  required RunCommand run,
  required Map<String, Toolchain> tools,
  required StringSink err,
  required void Function(String output, WrittenPackage package, Duration? took)
  onDone,
}) async {
  var code = 0;

  /// Whether [command] went through.
  Future<bool> isDone(String output, List<String> written) async {
    final command = tools[output]!(written);
    final ProcessResult result;
    try {
      result = await run(command, output);
    } on ProcessException catch (error) {
      throw GenerationException(
        'Cannot run `${command.first}` to build $output: '
        '${error.message}. The package is written; pass `--no-build` to '
        'stop there.',
      );
    }
    if (result.exitCode == 0) return true;
    err
      ..writeln('`${command.join(' ')}` failed in $output:')
      ..writeln(result.stdout)
      ..writeln(result.stderr);
    if (command.contains('pub')) {
      err.writeln(
        'If pub cannot get appwrite_typed, appwrite_typed_server or '
        'appwrite_functions_router: they are not on pub.dev yet, so '
        '$output/pubspec.yaml has to take them by `path:` or `git:`, and '
        'git has to be let into the repository, which is private. The '
        'generator does not rewrite that file.',
      );
    }
    if (code == 0) code = result.exitCode;
    return false;
  }

  final due = <String, WrittenPackage>{};
  final spent = <String, Stopwatch>{};
  // The whole of a workspace is resolved at once, by any of its members.
  final resolved = <String, bool>{};
  for (final MapEntry(key: output, value: written) in packages.entries) {
    if (!written.needsBuild) {
      onDone(output, written, null);
      continue;
    }
    final watch = Stopwatch()..start();
    // One after another: they share the cache of pub and the lock of Flutter.
    if (written.needsPub &&
        !(resolved[workspaceOf(output) ?? output] ??= await isDone(
          output,
          written.package.build.first,
        ))) {
      continue;
    }
    spent[output] = watch..stop();
    due[output] = written;
  }

  final left = due.entries.iterator;
  Future<void> work() async {
    while (left.moveNext()) {
      final MapEntry(key: output, value: written) = left.current;
      final watch = spent[output]!..start();
      var isBuilt = true;
      for (final command in written.package.build.skip(1)) {
        isBuilt = isBuilt && await isDone(output, command);
      }
      if (!isBuilt) continue;
      BuildStamp(output).write();
      onDone(output, written, watch.elapsed);
    }
  }

  await Future.wait([
    for (var i = math.min(4, Platform.numberOfProcessors); i > 0; i--) work(),
  ]);
  return code;
}

/// What a run did to the package at [output], in one line. [took] is how
/// long the build was, or null when there was none. With [isLeft] it was not
/// to be built.
String summaryOf(
  String output,
  WrittenPackage written, {
  required int width,
  Duration? took,
  bool isLeft = false,
}) {
  final count = written.changes.length;
  return [
    p.basename(output).padRight(width),
    '  ',
    switch (count) {
      0 => 'nothing changed',
      1 => '1 file changed',
      _ => '$count files changed',
    },
    if (took != null)
      ', built in ${(took.inMilliseconds / 1000).ceil()} s'
    else if (isLeft && written.needsBuild)
      ', not built'
    else
      ', no build needed',
  ].join();
}
