import 'dart:io';

import 'package:appwrite_typed_gen/src/deploy.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

/// The exit code of `check` when the server differs from the snapshot.
const exitDiffers = 1;

/// The exit code of a command that could not do its work: a wrong spec, no
/// key, no snapshot, a server that cannot be reached.
const exitFailed = 2;

/// The exit code of a command line that cannot be read.
const exitUsage = 64;

/// The exit code of a mistake in the generator itself.
const exitBug = 70;

/// Runs the command line of the generator and returns its exit code.
///
/// [out] and [err] take what the commands print, [environment] is where the
/// API key and the server come from, and [color] says whether the place of a
/// problem in the spec may be highlighted.
Future<int> runAwgen(
  List<String> arguments, {
  required StringSink out,
  required StringSink err,
  Map<String, String> environment = const {},
  bool color = false,
}) async {
  final runner = _Runner(_Io(out, err, environment));
  try {
    return await runner.run(arguments) ?? 0;
  } on UsageException catch (error) {
    err.writeln('${error.message}\n\n${error.usage}');
    return exitUsage;
  } on GenerationException catch (error) {
    err.writeln(renderProblems(error.problems, color: color));
    return exitFailed;
  } on FileSystemException catch (error) {
    err.writeln('${error.message}: ${error.path}');
    return exitFailed;
    // Anything else is a mistake in the generator, not in what it was given:
    // it is said so, with everything needed to find it.
    // ignore: avoid_catches_without_on_clauses
  } catch (error, stackTrace) {
    err
      ..writeln(
        'awgen $generatorVersion: internal error. This is a bug in awgen, '
        'not in your spec.',
      )
      ..writeln(error)
      ..writeln(stackTrace)
      ..writeln('Please report it with the command you ran and the spec.');
    return exitBug;
  }
}

/// What a command prints to and reads its settings from.
final class _Io {
  const _Io(this.out, this.err, this.environment);

  final StringSink out;
  final StringSink err;
  final Map<String, String> environment;
}

final class _Runner extends CommandRunner<int> {
  _Runner(this._io)
    : super(
        'awgen',
        'Generates typed Appwrite clients from a YAML spec and the schema of '
            'the server.',
      ) {
    argParser.addFlag(
      'version',
      negatable: false,
      help: 'Print the version of awgen.',
    );
    addCommand(_Pull(_io));
    addCommand(_Check(_io));
    addCommand(_Generate(_io));
    addCommand(_Sync(_io));
    addCommand(_Deploy(_io));
  }

  final _Io _io;

  @override
  String get usageFooter =>
      '\n'
      'pull, check, sync and deploy read the API key from APPWRITE_API_KEY.\n'
      'endpoint and project come from the spec, or from APPWRITE_ENDPOINT '
      'and\n'
      'APPWRITE_PROJECT when the spec leaves them out.\n'
      '\n'
      'Exit codes: 0 done; 1 check found a difference between the server and '
      'the\n'
      'snapshot; 2 the command could not do its work (a wrong spec, no key, '
      'no\n'
      'snapshot, no connection); 64 wrong usage; 70 a bug in awgen.';

  @override
  void printUsage() => _io.out.writeln(usage);

  @override
  Future<int?> runCommand(ArgResults topLevelResults) async {
    if (topLevelResults.flag('version')) {
      _io.out.writeln(
        'awgen $generatorVersion (Appwrite $appwriteServerVersion, appwrite '
        'SDK $appwriteSdkVersion)',
      );
      return 0;
    }
    if (topLevelResults.command == null &&
        topLevelResults.rest.isEmpty &&
        !topLevelResults.flag('help')) {
      usageException('Missing command.');
    }
    return super.runCommand(topLevelResults);
  }
}

/// A command that works from the spec file.
abstract class _SpecCommand extends Command<int> {
  _SpecCommand(this.io) {
    argParser.addOption(
      'spec',
      abbr: 's',
      defaultsTo: 'appwrite_typed.yaml',
      help: 'The path of the YAML spec.',
    );
  }

  final _Io io;

  String get specPath => argResults!.option('spec')!;

  @override
  void printUsage() => io.out.writeln(usage);

  void addDataFlag() => argParser.addFlag(
    'data',
    help:
        'Look for missing values in every required column, not only in the '
        'ones that became required since the last pull. One query per '
        'column.',
  );

  void addBuildFlag() => argParser.addFlag(
    'build',
    defaultsTo: true,
    help: 'Run pub get and build_runner in the generated package.',
  );

  File snapshotFile(ProjectSpec spec) =>
      File(p.join(p.dirname(p.absolute(specPath)), spec.snapshot));

  /// Whether [spec] reads anything from the schema of the server.
  bool hasSchema(ProjectSpec spec) =>
      spec.tableIds.isNotEmpty || spec.bucketIds.isNotEmpty;

  Future<PullResult> fromServer(ProjectSpec spec, File snapshotFile) async {
    final result = await pull(
      spec,
      sourceFor(spec, io.environment),
      previous: snapshotFile.existsSync()
          ? Snapshot.fromJson(snapshotFile.readAsStringSync())
          : null,
      dataCheck: argResults!.flag('data') ? DataCheck.all : DataCheck.changed,
    );
    for (final warning in result.warnings) {
      io.err.writeln('Warning: $warning');
    }
    return result;
  }

  Future<void> pullSnapshot() async {
    final spec = readProjectSpec(specPath);
    if (!hasSchema(spec)) {
      io.out.writeln(
        'Nothing to pull: the spec has no tables and no buckets, so it needs '
        'no snapshot.',
      );
      return;
    }
    final file = snapshotFile(spec);
    final content = (await fromServer(spec, file)).snapshot.toJson();
    final changed = !file.existsSync() || file.readAsStringSync() != content;
    file.writeAsStringSync(content);
    io.out.writeln(
      changed ? 'Updated ${file.path}' : 'The snapshot is up to date',
    );
  }

  /// Writes the packages and, with `--build`, builds each. Returns the exit
  /// code.
  Future<int> generatePackages() async {
    for (final output in generateToDisk(specPath)) {
      io.out.writeln('Generated $output');
      if (!argResults!.flag('build')) continue;
      for (final command in [
        ['flutter', 'pub', 'get'],
        ['dart', 'run', 'build_runner', 'build'],
      ]) {
        io.out.writeln('Running ${command.join(' ')}');
        final ProcessResult result;
        try {
          result = await Process.run(
            command.first,
            command.skip(1).toList(),
            workingDirectory: output,
          );
        } on ProcessException catch (error) {
          throw GenerationException(
            'Cannot run `${command.first}` to build $output: '
            '${error.message}. The package is written; pass `--no-build` to '
            'stop there.',
          );
        }
        if (result.exitCode != 0) {
          io.err
            ..writeln(result.stdout)
            ..writeln(result.stderr);
          return result.exitCode;
        }
      }
    }
    return 0;
  }
}

final class _Pull extends _SpecCommand {
  _Pull(super.io) {
    addDataFlag();
  }

  @override
  String get name => 'pull';

  @override
  String get description =>
      'Read the schema from the server and write the snapshot.';

  @override
  Future<int> run() async {
    await pullSnapshot();
    return 0;
  }
}

final class _Check extends _SpecCommand {
  _Check(super.io) {
    addDataFlag();
  }

  @override
  String get name => 'check';

  @override
  String get description =>
      'Fail if the server schema differs from the snapshot.';

  @override
  String get usageFooter =>
      '\n'
      'Needs the functions.read scope when the spec has a provider that signs '
      'in\n'
      'through the function. A required column that is empty in some rows is\n'
      'reported as a warning and never fails the command.';

  @override
  Future<int> run() async {
    final spec = readProjectSpec(specPath);
    final file = snapshotFile(spec);
    if (hasSchema(spec) && !file.existsSync()) {
      throw GenerationException('No schema snapshot at ${file.path}.');
    }
    final changes = [
      if (hasSchema(spec))
        ...diffSnapshots(
          Snapshot.fromJson(file.readAsStringSync()),
          (await fromServer(spec, file)).snapshot,
        ),
      if (functionProvidersOf(spec).isNotEmpty)
        ...await checkAuthFunction(
          spec,
          functionServerFor(spec, io.environment),
        ),
    ];
    if (changes.isEmpty) {
      io.out.writeln('The server schema matches the snapshot');
      return 0;
    }
    io.err
      ..writeln('The server schema differs from the snapshot:')
      ..writeln(changes.map((change) => '  $change').join('\n'))
      ..writeln(
        'Run `awgen sync` to regenerate the package, or '
        '`awgen deploy` when it is the function that differs.',
      );
    return exitDiffers;
  }
}

final class _Generate extends _SpecCommand {
  _Generate(super.io) {
    addBuildFlag();
  }

  @override
  String get name => 'generate';

  @override
  String get description =>
      'Write the packages described by the spec from the snapshot.';

  @override
  Future<int> run() => generatePackages();
}

final class _Sync extends _SpecCommand {
  _Sync(super.io) {
    addDataFlag();
    addBuildFlag();
  }

  @override
  String get name => 'sync';

  @override
  String get description => 'pull, then generate.';

  @override
  Future<int> run() async {
    await pullSnapshot();
    return generatePackages();
  }
}

final class _Deploy extends _SpecCommand {
  _Deploy(super.io);

  @override
  String get name => 'deploy';

  @override
  String get description =>
      'Create or update the sign-in function on the server.';

  @override
  String get usageFooter =>
      '\n'
      'Does something only when a provider of the spec signs in through the\n'
      'function. Writes to the server. Needs the functions.read and\n'
      'functions.write scopes.';

  @override
  Future<int> run() async {
    final spec = readProjectSpec(specPath);
    if (functionProvidersOf(spec).isEmpty) {
      io.out.writeln(
        'Nothing to deploy: no provider of the spec signs in through the '
        'function.',
      );
      return 0;
    }
    (await deployAuthFunction(
      spec,
      functionServerFor(spec, io.environment),
    )).forEach(io.out.writeln);
    return 0;
  }
}
