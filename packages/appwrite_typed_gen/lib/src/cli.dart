import 'dart:io';

import 'package:appwrite_typed_gen/src/deploy.dart';
import 'package:appwrite_typed_gen/src/environment.dart';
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
      'endpoint, project and database come from the spec, or from\n'
      'APPWRITE_ENDPOINT, APPWRITE_PROJECT and APPWRITE_DATABASE when the '
      'spec\n'
      'leaves them out. A spec with `environments` names its servers: pull '
      'and\n'
      'sync read the one `pullFrom` names, check compares all of them, and '
      'the\n'
      'key of each is read from APPWRITE_API_KEY_<NAME>.\n'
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

  void addEnvOption({required String help}) =>
      argParser.addOption('env', abbr: 'e', valueHelp: 'name', help: help);

  /// The schema of the server of [environment], with its warnings printed.
  Future<PullResult> fromServer(
    ProjectSpec spec,
    ServerEnvironment environment, {
    required Snapshot? previous,
  }) async {
    final result = await pull(
      spec,
      sourceFor(environment),
      previous: previous,
      dataCheck: argResults!.flag('data') ? DataCheck.all : DataCheck.changed,
    );
    for (final warning in result.warnings) {
      io.err.writeln('Warning: ${environment.label}$warning');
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
    final environment = pullEnvironmentOf(spec, io.environment);
    final file = snapshotFile(spec);
    final pulled = await fromServer(
      spec,
      environment,
      previous: file.existsSync()
          ? Snapshot.fromJson(file.readAsStringSync())
          : null,
    );
    // A snapshot without a table of the spec is one no package of that
    // table can be generated from.
    final absent = [
      for (final id in pulled.missingTables) 'the table `$id`',
      for (final id in pulled.missingBuckets) 'the bucket `$id`',
    ];
    if (absent.isNotEmpty) {
      throw GenerationException(
        '${environment.label}the server does not have ${absent.join(', ')}, '
        'which the spec names. Nothing was written.',
      );
    }
    final content = pulled.snapshot.toJson();
    final changed = !file.existsSync() || file.readAsStringSync() != content;
    file.writeAsStringSync(content);
    final origin = switch (environment.name) {
      final name? => ' from the environment `$name`',
      null => '',
    };
    io.out.writeln(
      changed
          ? 'Updated ${file.path}$origin'
          : 'The snapshot is up to date$origin',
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
    addEnvOption(
      help:
          'The environment of the spec to compare with the snapshot, or '
          '`all`. Every one of them when left out. Only for a spec with '
          '`environments`.',
    );
    argParser.addFlag(
      'breaking',
      negatable: false,
      help:
          'Fail only for a difference marked `!`: one a client generated '
          'from the snapshot may not survive. The others are still printed.',
    );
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
      'reported as a warning and never fails the command.\n'
      '\n'
      'With `environments` in the spec every one of them is compared with '
      'the\n'
      'snapshot. One that cannot be asked does not stop the others, and the\n'
      'command then ends with 2 whatever the others say.\n'
      '\n'
      'A difference a client generated from the snapshot may not survive is\n'
      'marked with `!`: a read that fails to decode, or a write the server\n'
      'refuses. It is judged by the schema alone, so a column the spec leaves\n'
      'out of its packages is marked too.';

  @override
  Future<int> run() async {
    final spec = readProjectSpec(specPath);
    final checked = checkedEnvironmentsOf(
      spec,
      io.environment,
      selected: argResults!.option('env'),
    );
    final hasFunction = functionProvidersOf(spec).isNotEmpty;
    if (!hasSchema(spec) && !hasFunction) {
      io.out.writeln(
        'Nothing to check: the spec has no tables, no buckets and no '
        'provider that signs in through the function.',
      );
      return 0;
    }
    // What is wrong with the files is wrong once, not once for every
    // server.
    final file = snapshotFile(spec);
    if (hasSchema(spec) && !file.existsSync()) {
      throw GenerationException('No schema snapshot at ${file.path}.');
    }
    final snapshot = hasSchema(spec)
        ? Snapshot.fromJson(file.readAsStringSync())
        : null;
    var differs = false;
    var breaks = false;
    var failed = false;
    for (final environment in checked) {
      final List<SchemaChange> schema;
      final List<String> function;
      try {
        schema = snapshot == null
            ? const []
            : diffSnapshots(
                snapshot,
                await fromServer(spec, environment, previous: snapshot),
              );
        function = hasFunction
            ? await checkAuthFunction(spec, functionServerFor(environment))
            : const [];
      } on GenerationException catch (error) {
        // One server that cannot be asked does not hide what the others
        // say; a run with a single one fails as any command does.
        if (checked.length == 1) rethrow;
        failed = true;
        io.err.writeln(
          [
            '${environment.label}could not be checked: ${error.message}',
            ?error.hint,
          ].join('\n'),
        );
        continue;
      }
      if (schema.isEmpty && function.isEmpty) {
        io.out.writeln(
          _sentence(environment, 'the server schema matches the snapshot'),
        );
        continue;
      }
      differs = true;
      // A function that is not what the spec needs is one sign-in fails
      // with.
      breaks =
          breaks ||
          function.isNotEmpty ||
          schema.any((change) => change.breaksClient);
      io.err
        ..writeln(
          _sentence(
            environment,
            'the server schema differs from the snapshot:',
          ),
        )
        ..writeAll([
          for (final change in schema)
            '  ${change.breaksClient ? '!' : ' '} $change\n',
          for (final difference in function) '  ! $difference\n',
        ]);
    }
    if (differs) {
      if (breaks) {
        io.err.writeln(
          '`!` marks what a client generated from the snapshot may not '
          'survive: a read that fails to decode, or a write the server '
          'refuses.',
        );
      }
      io.err.writeln(switch (spec.pullFrom) {
        null =>
          'Run `awgen sync` to regenerate the package, or '
              '`awgen deploy` when it is the function that differs.',
        final source =>
          'The snapshot is the schema of `$source`. Where it is `$source` '
              'that differs, `awgen sync` regenerates the packages; '
              'another environment has to catch up with it. '
              '`awgen deploy --env <name>` when it is the function that '
              'differs.',
      });
    }
    if (failed) return exitFailed;
    return (argResults!.flag('breaking') ? breaks : differs) ? exitDiffers : 0;
  }

  /// [text] about [environment]: after its name, or as a sentence of its
  /// own for the single server of a spec without `environments`.
  static String _sentence(ServerEnvironment environment, String text) =>
      environment.name == null
      ? '${text[0].toUpperCase()}${text.substring(1)}'
      : '${environment.label}$text';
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
  _Deploy(super.io) {
    addEnvOption(
      help:
          'The environment of the spec whose server the function goes to. '
          'Only for a spec with `environments`, which needs it.',
    );
  }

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
    final environment = environmentOf(
      spec,
      io.environment,
      selected: argResults!.option('env'),
    );
    if (functionProvidersOf(spec).isEmpty) {
      io.out.writeln(
        'Nothing to deploy: no provider of the spec signs in through the '
        'function.',
      );
      return 0;
    }
    (await deployAuthFunction(
      spec,
      functionServerFor(environment),
    )).forEach(io.out.writeln);
    return 0;
  }
}
