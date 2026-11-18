import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:args/args.dart';
import 'package:path/path.dart' as p;

const _usage = '''
Usage: awgen <command> [options]

Commands:
  pull      Read the schema from the server and write the snapshot.
  check     Fail if the server schema differs from the snapshot.
  generate  Write the packages described by the spec from the snapshot.
  sync      pull, then generate.
  deploy    Create or update the sign-in function on the server, when a
            provider of the spec signs in through it. Writes to the server.

pull, check, sync and deploy read the API key from APPWRITE_API_KEY. deploy
needs the functions.read and functions.write scopes; check needs
functions.read when the spec has a provider that signs in through the
function.

endpoint and project come from the spec, or from APPWRITE_ENDPOINT and
APPWRITE_PROJECT when the spec leaves them out.

A required column that is empty in some rows is reported as a warning and
never stops a command.

Exit codes: 0 done; 1 check found a difference between the server and the
snapshot; 2 the command could not do its work (a wrong spec, no key, no
snapshot, no connection); 64 wrong usage.
''';

/// The exit code of `check` when the server differs from the snapshot.
const _differs = 1;

/// The exit code of a command that could not do its work: a wrong spec, no
/// key, no snapshot, a server that cannot be reached.
const _failed = 2;

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption(
      'spec',
      abbr: 's',
      defaultsTo: 'appwrite_typed.yaml',
      help: 'The path of the YAML spec.',
    )
    ..addFlag(
      'data',
      help:
          'Look for missing values in every required column, not only in '
          'the ones that became required since the last pull. One query per '
          'column.',
    )
    ..addFlag(
      'build',
      defaultsTo: true,
      help: 'Run pub get and build_runner in the generated package.',
    );
  final ArgResults options;
  try {
    options = parser.parse(arguments);
  } on FormatException catch (error) {
    stderr.writeln('${error.message}\n\n$_usage\n${parser.usage}');
    exitCode = 64;
    return;
  }
  final specPath = options.option('spec')!;
  try {
    switch (options.rest.firstOrNull) {
      case 'pull':
        await _pull(specPath, allData: options.flag('data'));
      case 'check':
        await _check(specPath, allData: options.flag('data'));
      case 'generate':
        await _generate(specPath, build: options.flag('build'));
      case 'sync':
        await _pull(specPath, allData: options.flag('data'));
        await _generate(specPath, build: options.flag('build'));
      case 'deploy':
        await _deploy(specPath);
      default:
        stderr.writeln('$_usage\n${parser.usage}');
        exitCode = 64;
    }
  } on GenerationException catch (error) {
    stderr.writeln(error.message);
    exitCode = _failed;
  } on FileSystemException catch (error) {
    stderr.writeln('${error.message}: ${error.path}');
    exitCode = _failed;
  }
}

ProjectSpec _spec(String specPath) =>
    ProjectSpec.fromYaml(File(specPath).readAsStringSync());

File _snapshotFile(String specPath, ProjectSpec spec) =>
    File(p.join(p.dirname(p.absolute(specPath)), spec.snapshot));

Future<PullResult> _fromServer(
  ProjectSpec spec,
  File snapshotFile, {
  required bool allData,
}) async {
  final result = await pull(
    spec,
    sourceFor(spec, Platform.environment),
    previous: snapshotFile.existsSync()
        ? Snapshot.fromJson(snapshotFile.readAsStringSync())
        : null,
    dataCheck: allData ? DataCheck.all : DataCheck.changed,
  );
  for (final warning in result.warnings) {
    stderr.writeln('Warning: $warning');
  }
  return result;
}

/// Whether [spec] reads anything from the schema of the server.
bool _hasSchema(ProjectSpec spec) =>
    spec.tableIds.isNotEmpty || spec.bucketIds.isNotEmpty;

Future<void> _pull(String specPath, {required bool allData}) async {
  final spec = _spec(specPath);
  if (!_hasSchema(spec)) {
    stdout.writeln(
      'Nothing to pull: the spec has no tables and no buckets, so it needs '
      'no snapshot.',
    );
    return;
  }
  final file = _snapshotFile(specPath, spec);
  final content = (await _fromServer(
    spec,
    file,
    allData: allData,
  )).snapshot.toJson();
  final changed = !file.existsSync() || file.readAsStringSync() != content;
  file.writeAsStringSync(content);
  stdout.writeln(
    changed ? 'Updated ${file.path}' : 'The snapshot is up to date',
  );
}

Future<void> _check(String specPath, {required bool allData}) async {
  final spec = _spec(specPath);
  final file = _snapshotFile(specPath, spec);
  if (_hasSchema(spec) && !file.existsSync()) {
    throw GenerationException('No schema snapshot at ${file.path}.');
  }
  final changes = [
    if (_hasSchema(spec))
      ...diffSnapshots(
        Snapshot.fromJson(file.readAsStringSync()),
        (await _fromServer(spec, file, allData: allData)).snapshot,
      ),
    if (functionProvidersOf(spec).isNotEmpty)
      ...await checkAuthFunction(
        spec,
        functionServerFor(spec, Platform.environment),
      ),
  ];
  if (changes.isEmpty) {
    stdout.writeln('The server schema matches the snapshot');
    return;
  }
  stderr
    ..writeln('The server schema differs from the snapshot:')
    ..writeln(changes.map((change) => '  $change').join('\n'))
    ..writeln(
      'Run `awgen sync` to regenerate the package, or '
      '`awgen deploy` when it is the function that differs.',
    );
  exitCode = _differs;
}

Future<void> _deploy(String specPath) async {
  final spec = _spec(specPath);
  if (functionProvidersOf(spec).isEmpty) {
    stdout.writeln(
      'Nothing to deploy: no provider of the spec signs in through the '
      'function.',
    );
    return;
  }
  (await deployAuthFunction(
    spec,
    functionServerFor(spec, Platform.environment),
  )).forEach(stdout.writeln);
}

Future<void> _generate(String specPath, {required bool build}) async {
  for (final output in generateToDisk(specPath)) {
    stdout.writeln('Generated $output');
    if (!build) continue;
    for (final command in [
      ['flutter', 'pub', 'get'],
      ['dart', 'run', 'build_runner', 'build'],
    ]) {
      stdout.writeln('Running ${command.join(' ')}');
      final result = await Process.run(
        command.first,
        command.skip(1).toList(),
        workingDirectory: output,
      );
      if (result.exitCode != 0) {
        stderr
          ..writeln(result.stdout)
          ..writeln(result.stderr);
        exitCode = result.exitCode;
        return;
      }
    }
  }
}
