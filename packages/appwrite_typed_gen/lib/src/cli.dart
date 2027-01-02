// The messages are long sentences split over lines.
// ignore_for_file: no_adjacent_strings_in_list

import 'dart:io';
import 'dart:math' as math;

import 'package:appwrite_typed_gen/src/audit/draft.dart';
import 'package:appwrite_typed_gen/src/audit/report.dart';
import 'package:appwrite_typed_gen/src/audit/scan.dart';
import 'package:appwrite_typed_gen/src/check_report.dart';
import 'package:appwrite_typed_gen/src/config_source.dart';
import 'package:appwrite_typed_gen/src/delivery.dart';
import 'package:appwrite_typed_gen/src/deploy.dart';
import 'package:appwrite_typed_gen/src/deploy/functions.dart';
import 'package:appwrite_typed_gen/src/deploy/manage.dart';
import 'package:appwrite_typed_gen/src/doctor.dart';
import 'package:appwrite_typed_gen/src/editor_schema.dart';
import 'package:appwrite_typed_gen/src/environment.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/file_watch.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/index_builder.dart';
import 'package:appwrite_typed_gen/src/indexes.dart';
import 'package:appwrite_typed_gen/src/init.dart';
import 'package:appwrite_typed_gen/src/json_format.dart';
import 'package:appwrite_typed_gen/src/package_builder.dart';
import 'package:appwrite_typed_gen/src/package_writer.dart';
import 'package:appwrite_typed_gen/src/pending.dart';
import 'package:appwrite_typed_gen/src/preview.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/schema_apply.dart';
import 'package:appwrite_typed_gen/src/schema_import.dart';
import 'package:appwrite_typed_gen/src/schema_plan.dart';
import 'package:appwrite_typed_gen/src/schema_spec.dart';
import 'package:appwrite_typed_gen/src/schema_uses.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:appwrite_typed_gen/src/settings_import.dart';
import 'package:appwrite_typed_gen/src/settings_plan.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:appwrite_typed_gen/src/toolchain.dart';
import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

/// The exit code of `check` when the server differs from the snapshot, and of
/// `generate --check` when the packages differ from the spec.
const exitDiffers = 1;

/// The exit code of a command that could not do its work: a wrong spec, no
/// key, no snapshot, a server that cannot be reached.
const exitFailed = 2;

/// The exit code of a command line that cannot be read.
const exitUsage = 64;

/// The exit code of a mistake in the generator itself.
const exitBug = 70;

/// Asks the person at the terminal a question and returns the answer, or
/// null when there will be none. What is typed is not shown when it is a
/// secret.
typedef Ask = Future<String?> Function(String question, {bool isSecret});

/// Runs the command line of the generator and returns its exit code.
///
/// [out] and [err] take what the commands print, [environment] is where the
/// API key and the server come from. [color] says whether [err] may be in
/// color, [colorOut] whether [out] may. [ask] is null when there is nobody to
/// ask: no command waits for an answer then. [run] runs the tools that build
/// a package, [waitForChange] is what `generate --watch` waits with.
Future<int> runAwgen(
  List<String> arguments, {
  required StringSink out,
  required StringSink err,
  Map<String, String> environment = const {},
  bool color = false,
  bool colorOut = false,
  Ask? ask,
  RunCommand run = runProcess,
  WaitForChange waitForChange = changedFiles,
}) async {
  final runner = _Runner(
    _Io(out, err, environment, ask, run, waitForChange, color: colorOut),
  );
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
  const _Io(
    this.out,
    this.err,
    this.environment,
    this.ask,
    this.run,
    this.waitForChange, {
    required this.color,
  });

  final StringSink out;
  final StringSink err;
  final Map<String, String> environment;
  final Ask? ask;
  final RunCommand run;
  final WaitForChange waitForChange;

  /// Whether what goes to [out] may be in color.
  final bool color;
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
    addCommand(_Init(_io));
    addCommand(_Pull(_io));
    addCommand(_Check(_io));
    addCommand(_Generate(_io));
    addCommand(_Sync(_io));
    addCommand(_EditorSchema(_io));
    addCommand(_Apply(_io));
    addCommand(_Indexes(_io));
    addCommand(_Deploy(_io));
    addCommand(_Rollback(_io));
    addCommand(_DoctorCommand(_io));
    addCommand(_Audit(_io));
  }

  final _Io _io;

  @override
  String get usageFooter =>
      '\n'
      'init, pull, check, sync, apply, indexes and deploy read the API key\n'
      'from APPWRITE_API_KEY; init asks for it when it is not set.\n'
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
      'snapshot or the schema, generate --check one between the packages and '
      'the\n'
      'spec, or sync and pull one between the server and the schema with no\n'
      'terminal to ask in, doctor something that is not in order, or audit a\n'
      'call no generated client covers; '
      '2 the command could not do its work (a wrong spec, no key, '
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

/// [text] about [environment]: after its name, or as a sentence of its own
/// for the single server of a spec without `environments`.
String _sentence(ServerEnvironment environment, String text) =>
    environment.name == null
    ? '${text[0].toUpperCase()}${text.substring(1)}'
    : '${environment.label}$text';

/// A command that works from the spec file.
abstract class _SpecCommand extends Command<int> {
  _SpecCommand(this.io) {
    argParser.addOption(
      'spec',
      abbr: 's',
      help:
          'The path of the spec, in YAML or JSON. '
          '$_yamlSpec or $_jsonSpec when left out.',
    );
  }

  final _Io io;

  static const _yamlSpec = 'appwrite_typed.yaml';
  static const _jsonSpec = 'appwrite_typed.json';

  /// The path of the spec. Found once: a command may write the file.
  late final String specPath = argResults!.option('spec') ?? _findSpec();

  static String _findSpec() {
    if (!File(_jsonSpec).existsSync()) return _yamlSpec;
    if (!File(_yamlSpec).existsSync()) return _jsonSpec;
    throw const GenerationException(
      'Both $_yamlSpec and $_jsonSpec are here, and only one can be the '
      'spec. Remove the other, or name the one to use with `--spec`.',
    );
  }

  /// Whether the spec is JSON, and so are the files awgen writes for it.
  bool get isJson => isJsonFile(specPath);

  @override
  void printUsage() => io.out.writeln(usage);

  void addDataFlag() => argParser.addFlag(
    'data',
    help:
        'Look for missing values in every required column, not only in the '
        'ones that became required since the last pull. One query per '
        'column.',
  );

  void addConfigOption() => argParser.addOption(
    'from-config',
    valueHelp: 'path',
    help:
        'Read the schema from this file of the Appwrite CLI, such as '
        'appwrite.config.json, and not from the server. Needs no key.',
  );

  /// The file of the Appwrite CLI that `--from-config` names, or null
  /// without it. [without] are the options that are for a server.
  String? configPath({List<String> without = const []}) {
    final path = argResults!.option('from-config');
    if (path == null) return null;
    for (final option in without) {
      if (argResults!.wasParsed(option)) {
        usageException('`--$option` needs the server: not with --from-config.');
      }
    }
    return path;
  }

  void addBuildFlag() => argParser
    ..addFlag(
      'build',
      defaultsTo: true,
      help:
          'Run pub get and build_runner in the packages whose dependencies or '
          'models changed.',
    )
    ..addFlag(
      'rebuild',
      negatable: false,
      help: 'Build every package, whether it changed or not.',
    );

  void addStrictFlag() => argParser.addFlag(
    'strict',
    negatable: false,
    help:
        'Fail when a query has no index to find its rows by, instead of '
        'warning about it.',
  );

  File snapshotFile(ProjectSpec spec) =>
      File(p.join(p.dirname(p.absolute(specPath)), spec.snapshot));

  /// Whether [spec] reads anything from the schema of the server.
  bool hasSchema(ProjectSpec spec) =>
      spec.tableIds.isNotEmpty ||
      spec.bucketIds.isNotEmpty ||
      spec.vectorCollections.isNotEmpty;

  void addEnvOption({required String help}) =>
      argParser.addOption('env', abbr: 'e', valueHelp: 'name', help: help);

  /// Whether the spec has a `schema`, once [readSpec] has read it.
  bool _hasDeclaredSchema = false;

  /// Whether the notes of the spec are printed already.
  bool _isNoted = false;

  /// The spec, with what can be better in it printed.
  ProjectSpec readSpec() {
    final spec = readProjectSpec(specPath);
    _hasDeclaredSchema = spec.schema != null;
    if (spec.notes.isNotEmpty && !_isNoted) {
      _isNoted = true;
      io.err.writeln('Warning: ${renderProblems(spec.notes)}');
    }
    return spec;
  }

  /// The snapshot of [spec] as the last `pull` left it, if there is one.
  Snapshot? snapshotOf(ProjectSpec spec) {
    final file = snapshotFile(spec);
    return file.existsSync()
        ? Snapshot.fromJson(file.readAsStringSync())
        : null;
  }

  /// What the server of [source] has of what [schema], the one of [spec],
  /// speaks of. [vectors] are the ids of more VectorsDB databases to read.
  Future<ServerState> stateFor(
    ProjectSpec spec,
    DeclaredSchema schema,
    HttpSchemaSource source, {
    bool withBuckets = false,
    Iterable<String> vectors = const [],
  }) => ServerState.read(
    source,
    withBuckets: withBuckets || schema.buckets.isNotEmpty,
    withName: schema.databaseName != null,
    withTables:
        schema.tables.isNotEmpty ||
        schema.databaseName != null ||
        spec.tableIds.isNotEmpty,
    vectors: {for (final database in schema.vectors) database.id, ...vectors},
  );

  /// Asks [question] and returns whether the answer is yes.
  Future<bool> isAgreed(String question) async {
    final answer = await io.ask!(question);
    return const {'y', 'yes'}.contains(answer?.trim().toLowerCase());
  }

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
      dataCheck:
          argResults!.options.contains('data') && argResults!.flag('data')
          ? DataCheck.all
          : DataCheck.changed,
    );
    for (final warning in result.warnings) {
      io.err.writeln('Warning: ${environment.label}$warning');
    }
    return result;
  }

  /// The server of [environment] for what needs no database.
  AppwriteApi apiFor(
    ServerEnvironment environment, {
    String purpose = 'read the settings of the project',
    String scopes = 'project.read',
  }) {
    final server = environment.access(purpose: purpose, scopes: scopes);
    return AppwriteApi(
      endpoint: server.endpoint,
      project: server.project,
      apiKey: server.apiKey,
    );
  }

  /// What the file of the Appwrite CLI at [path] has of what [spec] names,
  /// with its warnings printed.
  Future<({ConfigSchemaSource source, PullResult pulled})> fromConfig(
    ProjectSpec spec,
    String path,
  ) async {
    final source = ConfigSchemaSource.read(
      path,
      database: pullEnvironmentOf(spec, io.environment).database,
    );
    final pulled = await pull(spec, source, dataCheck: DataCheck.none);
    for (final warning in pulled.warnings) {
      io.err.writeln('Warning: $path: $warning');
    }
    return (source: source, pulled: pulled);
  }

  /// [pulled], read from a file of the Appwrite CLI, with the vector
  /// collections of [previous] that [spec] names: the file never has any, so
  /// it does not say that they are gone.
  PullResult _withVectorsOf(
    Snapshot? previous,
    ProjectSpec spec,
    PullResult pulled,
  ) {
    final named = {
      for (final (:database, :id) in spec.vectorCollections) '$database/$id',
    };
    final kept = [
      for (final collection
          in previous?.vectors ?? const <VectorCollectionSchema>[])
        if (named.contains(collection.path)) collection,
    ];
    final paths = {for (final collection in kept) collection.path};
    return (
      snapshot: Snapshot(
        appwrite: pulled.snapshot.appwrite,
        tables: pulled.snapshot.tables,
        buckets: pulled.snapshot.buckets,
        vectors: kept,
      ),
      warnings: pulled.warnings,
      missingTables: pulled.missingTables,
      missingBuckets: pulled.missingBuckets,
      missingVectors: [
        for (final path in pulled.missingVectors)
          if (!paths.contains(path)) path,
      ],
    );
  }

  /// Writes the snapshot of the server, or of the file of the Appwrite CLI
  /// at [config].
  Future<void> pullSnapshot({String? config}) async {
    final spec = readProjectSpec(specPath);
    if (!hasSchema(spec)) {
      io.out.writeln(
        'Nothing to pull: the spec has no tables, no buckets and no vector '
        'collections, so it needs no snapshot.',
      );
      writeEditorSchema(spec);
      return;
    }
    final environment = pullEnvironmentOf(spec, io.environment);
    final file = snapshotFile(spec);
    final previous = snapshotOf(spec);
    final PullResult pulled;
    final String holder;
    String? why;
    if (config == null) {
      pulled = await fromServer(spec, environment, previous: previous);
      holder = '${environment.label}the server';
    } else {
      final read = await fromConfig(spec, config);
      pulled = _withVectorsOf(previous, spec, read.pulled);
      holder = config;
      why = read.source.whyMissing(
        tables: pulled.missingTables,
        vectors: pulled.missingVectors,
      );
    }
    final absent = [
      for (final id in pulled.missingTables) 'the table `$id`',
      for (final id in pulled.missingBuckets) 'the bucket `$id`',
      for (final path in pulled.missingVectors) 'the vector collection `$path`',
    ];
    // No package can be generated of what neither the snapshot nor the
    // `schema` has. And what the last snapshot has is gone from the server:
    // that is no news to pass over.
    final pending = notAppliedYet(spec, previous);
    final gone = [
      for (final one in absent)
        if (!pending.contains(one)) one,
    ];
    if (gone.isNotEmpty) {
      final isDeclared = gone.every(notAppliedYet(spec, null).contains);
      final it = gone.length == 1 ? 'it' : 'them';
      throw GenerationException(
        '$holder does not have ${gone.join(', ')}, '
        'which the spec names. Nothing was written.'
        '${why == null ? '' : ' $why'}'
        '${isDeclared ? ' The `schema` of the spec has $it: `awgen apply` '
                  'makes $it.' : ''}',
      );
    }
    if (absent.isNotEmpty) {
      io.err.writeln(
        'Warning: $holder does not have '
        '${absent.join(', ')} yet. The snapshot is without '
        '${absent.length == 1 ? 'it' : 'them'}, and `awgen generate` takes '
        '${absent.length == 1 ? 'it' : 'them'} from the `schema`. '
        '`awgen apply` makes ${absent.length == 1 ? 'it' : 'them'}.',
      );
    }
    final content = pulled.snapshot.toJson();
    final changed = !file.existsSync() || file.readAsStringSync() != content;
    file.writeAsStringSync(content);
    final origin = switch (environment.name) {
      _ when config != null => ' from $config',
      final name? => ' from the environment `$name`',
      null => '',
    };
    io.out.writeln(
      changed
          ? 'Updated ${file.path}$origin'
          : config == null
          ? 'The snapshot is up to date$origin'
          : 'The snapshot is up to date with $config',
    );
    if (config != null) {
      io.out.writeln(
        'Not checked, for that takes the server: which Appwrite it runs, and '
        'whether every row has a value in the required columns.',
      );
    }
    writeEditorSchema(spec);
  }

  /// The schema an editor checks the spec with, and where it goes.
  ({File file, String content}) editorSchema(ProjectSpec spec) => (
    file: File(editorSchemaPath(specPath)),
    content: editorSchemaOf(spec, snapshotOf(spec)),
  );

  /// Writes the schema an editor checks [spec] with, when it is not that
  /// already. Returns whether it was written.
  ///
  /// The first time also tells how the editor gets to know of it.
  bool writeEditorSchema(ProjectSpec spec, {bool tellsHow = false}) {
    final (:file, :content) = editorSchema(spec);
    final isNew = !file.existsSync();
    final changed = isNew || file.readAsStringSync() != content;
    if (changed) {
      file.writeAsStringSync(content);
      io.out.writeln('${isNew ? 'Wrote' : 'Updated'} ${file.path}');
    }
    if ((isNew || tellsHow) &&
        !namesEditorSchema(specPath, File(specPath).readAsStringSync())) {
      final (:line, :place) = editorSchemaLine(specPath);
      io.out.writeln(
        'For hints in the editor put this $place of $specPath:\n$line',
      );
    }
    return changed;
  }

  static const _applyThenGenerate =
      'Run `awgen apply` to create them, then `awgen generate`.';
  static const _indexesThenSync =
      'Run `awgen indexes` to create them, then `awgen sync`.';

  /// Warns about the indexes the queries lack, or fails with `--strict`.
  void tellMissingIndexes(List<MissingIndex> missing) {
    final text =
        'the snapshot has no index for some queries, so the server looks '
        'through the whole table for them:\n'
        '${missing.map((index) => '  $index\n').join()}'
        '${_hasDeclaredSchema ? _applyThenGenerate : _indexesThenSync}';
    if (argResults!.flag('strict')) {
      throw GenerationException(
        'With `--strict`: $text\nNothing was generated.',
      );
    }
    io.err.writeln('Warning: $text');
  }

  /// Warns when the snapshot is not what the schema of [spec] says: the
  /// packages are generated from the snapshot, and from the schema what the
  /// snapshot does not have.
  void tellAheadOfSnapshot(ProjectSpec spec) {
    final schema = spec.schema;
    final snapshot = snapshotOf(spec);
    final pending = notAppliedYet(spec, snapshot);
    if (pending.isNotEmpty && !needsSnapshot(spec, snapshot)) {
      final it = pending.length == 1 ? 'it' : 'them';
      io.err.writeln(
        'Warning: not in the schema snapshot, so taken from the `schema` of '
        'the spec: ${pending.join(', ')}. The code does not work with a '
        'server that does not have $it: `awgen apply` makes $it, `awgen '
        'check` tells which server lacks $it.',
      );
    }
    if (schema == null || snapshot == null) return;
    final lines = [
      for (final step in planSchema(
        schema,
        ServerState.ofSnapshot(snapshot),
        databaseId: '',
        isPartial: true,
      ))
        // An index a query lacks is told on its own.
        if (step is! AddIndex && step is! DropIndex)
          '  ${step.place}: '
              '${step.drift.replaceAll('on the server', 'in the snapshot')}\n',
    ];
    if (lines.isEmpty) return;
    io.err.writeln(
      'Warning: the packages are generated from the snapshot, and the schema '
      'differs from it:\n'
      '${lines.join()}'
      'Run `awgen apply` to bring the schema to the server, then `awgen '
      'generate`.',
    );
  }

  /// Writes the packages and, with `--build`, builds each. Returns the exit
  /// code.
  Future<int> generatePackages({bool tellsSchema = true}) async {
    final spec = readSpec();
    if (tellsSchema) tellAheadOfSnapshot(spec);
    final isBuilt = argResults!.flag('build');
    final isAnew = argResults!.flag('rebuild');
    if (isAnew && !isBuilt) {
      usageException('`--rebuild` does not go with `--no-build`.');
    }
    final only = argResults!.options.contains('only')
        ? argResults!.multiOption('only')
        : const <String>[];
    final written = generateToDisk(
      specPath,
      onMissingIndexes: tellMissingIndexes,
      isAnew: isAnew,
      only: only.isEmpty ? null : only.toSet(),
    );
    writeEditorSchema(spec);
    final width = written.keys.fold(
      0,
      (width, output) => math.max(width, p.basename(output).length),
    );
    void tell(String output, WrittenPackage package, [Duration? took]) =>
        io.out.writeln(
          summaryOf(
            output,
            package,
            width: width,
            took: took,
            isLeft: !isBuilt,
          ),
        );
    if (!isBuilt) {
      written.forEach(tell);
      return 0;
    }
    final due = {
      for (final MapEntry(key: output, value: package) in written.entries)
        if (package.needsBuild) output: Toolchain.of(output, io.environment),
    };
    if (due.isNotEmpty) {
      io.out.writeln('Building ${due.keys.map(p.basename).join(', ')}');
      due.values.map((tools) => '$tools').toSet().forEach(io.out.writeln);
    }
    return buildPackages(
      written,
      run: io.run,
      tools: due,
      err: io.err,
      onDone: tell,
    );
  }
}

final class _Init extends _SpecCommand {
  _Init(super.io) {
    argParser
      ..addOption(
        'endpoint',
        valueHelp: 'url',
        help:
            'The address of the API, such as https://example.com/v1. '
            'APPWRITE_ENDPOINT when left out.',
      )
      ..addOption(
        'project',
        valueHelp: 'id',
        help: 'The id of the project. APPWRITE_PROJECT when left out.',
      )
      ..addOption(
        'database',
        valueHelp: 'id',
        help:
            'The id of the database. APPWRITE_DATABASE when left out, or the '
            'only database of the project.',
      )
      ..addMultiOption(
        'tables',
        valueHelp: 'a,b',
        help: 'The tables to generate clients for. All when left out.',
      )
      ..addMultiOption(
        'buckets',
        valueHelp: 'a,b',
        help: 'The buckets to generate clients for. All when left out.',
      )
      ..addOption(
        'split',
        allowed: [for (final split in PackageSplit.values) split.option],
        defaultsTo: PackageSplit.single.option,
        help: 'One package for everything, or one for each table and bucket.',
      )
      ..addOption(
        'package',
        valueHelp: 'name',
        defaultsTo: 'appwrite_client',
        help: 'The name of the package of `--split single`.',
      )
      ..addOption(
        'directory',
        valueHelp: 'path',
        help:
            'The directory the packages go to, relative to the spec. '
            '`packages` when it is there, or the one of the spec.',
      )
      ..addFlag(
        'tool',
        negatable: false,
        help:
            'Also write tool/awgen/pubspec.yaml, a package that brings this '
            'version of awgen to everybody who works on the project, and to '
            'CI.',
      );
  }

  @override
  String get name => 'init';

  @override
  String get description =>
      'Write the first spec and snapshot from what the server has.';

  @override
  String get usageFooter =>
      '\n'
      'Asks for the endpoint, the project, the API key and the database when\n'
      'neither an option nor a variable gives them. The key is read from\n'
      'APPWRITE_API_KEY, is not shown when typed, and is written nowhere.\n'
      '\n'
      'The key needs the tables.read and columns.read scopes; databases.read\n'
      'to list the databases, and buckets.read for clients of the buckets.\n'
      '\n'
      'Never replaces a spec or a snapshot. Writes nothing to the server.';

  /// The option or the variable that gives [option], if any.
  String? _given(String? option, String variable) {
    for (final value in [
      if (option != null) argResults!.option(option),
      io.environment[variable],
    ]) {
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  /// What [check] makes of [given], or of the answer to [question] when
  /// nothing is given. An answer the server does not take is asked for
  /// again; a given one fails the command.
  Future<T> _settle<T>(
    String? given,
    String question,
    Future<T> Function(String value) check, {
    bool isSecret = false,
  }) async {
    if (given != null) return check(given);
    while (true) {
      final answer = (await io.ask!(question, isSecret: isSecret))?.trim();
      if (answer == null) {
        throw const GenerationException('No answer. Nothing was written.');
      }
      if (answer.isEmpty) continue;
      try {
        return await check(answer);
      } on GenerationException catch (error) {
        // Another answer does not give the key a scope it lacks.
        if (error is ServerRefusal && error.isMissingScope) rethrow;
        io.err.writeln([error.message, ?error.hint].join('\n'));
      }
    }
  }

  @override
  Future<int> run() async {
    final root = p.dirname(p.absolute(specPath));
    final snapshot = File(p.join(root, 'schema.snapshot.json'));
    for (final file in [File(specPath), snapshot]) {
      if (!file.existsSync()) continue;
      throw GenerationException(
        '${file.path} is already there, and `init` does not replace it. '
        'Add tables to the spec by hand and run `awgen sync`, or remove the '
        'file.',
      );
    }
    final options = argResults!;
    final packageName = options.option('package')!;
    if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(packageName)) {
      usageException(
        '`--package`: the name of a package is lower case letters, digits '
        'and underscores, and starts with a letter.',
      );
    }

    final given = (
      endpoint: _given('endpoint', 'APPWRITE_ENDPOINT'),
      project: _given('project', 'APPWRITE_PROJECT'),
      key: _given(null, ServerEnvironment.keyVariableOf(null)),
      database: _given('database', 'APPWRITE_DATABASE'),
    );
    final lacking = [
      if (given.endpoint == null) '--endpoint (or APPWRITE_ENDPOINT)',
      if (given.project == null) '--project (or APPWRITE_PROJECT)',
      if (given.key == null) 'the APPWRITE_API_KEY environment variable',
    ];
    if (io.ask == null && lacking.isNotEmpty) {
      throw GenerationException(
        'There is no terminal to ask in, so `init` needs: '
        '${lacking.join(', ')}.',
      );
    }

    final endpoint = await _settle(
      given.endpoint,
      'Endpoint of the API, such as https://example.com/v1: ',
      (value) async {
        final endpoint = _endpoint(value);
        lineOf(await AppwriteApi(endpoint: endpoint).version());
        return endpoint;
      },
    );
    final project = await _settle(
      given.project,
      'Project id: ',
      (value) async {
        // The version is told to anyone, but not for a project that is not
        // there.
        await AppwriteApi(endpoint: endpoint, project: value).version();
        return value;
      },
    );
    final (:apiKey, :databases) = await _settle(
      given.key,
      'API key with the scopes databases.read, tables.read, columns.read and '
      'buckets.read (not shown): ',
      isSecret: true,
      (value) async => (
        apiKey: value,
        databases: await _databases(
          AppwriteApi(endpoint: endpoint, project: project, apiKey: value),
        ),
      ),
    );
    final (:source, :tables) = await _database(
      given.database,
      databases,
      (id) => HttpSchemaSource(
        endpoint: endpoint,
        project: project,
        database: id,
        apiKey: apiKey,
      ),
    );
    final buckets = await _buckets(source);

    final chosenTables = _chosen('tables', tables);
    final chosenBuckets = _chosen('buckets', buckets);
    if (chosenTables.isEmpty && chosenBuckets.isEmpty) {
      throw GenerationException(
        'The database `${source.database}` has no tables and the project has '
        'no buckets, so there is nothing to generate yet.',
      );
    }

    final yaml = FirstSpec(
      endpoint: endpoint,
      project: project,
      database: source.database,
      tables: tables,
      buckets: chosenBuckets,
      chosen: {for (final table in chosenTables) table.id},
      split: PackageSplit.values.firstWhere(
        (split) => split.option == options.option('split'),
      ),
      packageName: packageName,
      directory: p.posix.joinAll(
        p.split(
          options.option('directory') ??
              (Directory(p.join(root, 'packages')).existsSync()
                  ? 'packages'
                  : ''),
        ),
      ),
      editorComment: editorSchemaComment(specPath),
    ).toYaml();
    final content = isJson
        ? yamlToJson(yaml, schema: editorSchemaAddress(specPath))
        : yaml;
    final spec = ProjectSpec.fromYaml(content, sourceUrl: p.toUri(specPath));
    final pulled = await pull(spec, source);
    for (final warning in pulled.warnings) {
      io.err.writeln('Warning: $warning');
    }
    File(specPath)
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
    snapshot.writeAsStringSync(pulled.snapshot.toJson());
    io.out
      ..writeln('Wrote $specPath: ${_counted(spec)}')
      ..writeln('Wrote ${snapshot.path}');
    writeEditorSchema(spec);
    if (options.flag('tool')) _writeTool();

    for (final package in spec.packages) {
      if (!Directory(p.join(root, package.directory)).existsSync()) continue;
      io.err.writeln(
        'Warning: ${package.directory} is already there, and `awgen '
        'generate` replaces its `lib`. If that is not a generated package, '
        'give this one another `directory`.',
      );
    }
    final problems = problemsOf(spec, pulled.snapshot);
    if (problems.isNotEmpty) {
      io.err.writeln(
        'Warning: no package can be generated until this is settled in the '
        'spec:\n${renderProblems(problems)}',
      );
    }
    io.out.writeln(
      'Next: look through the spec, then run `awgen generate`. It writes '
      'pubspec.yaml of each package once; from then on the file is yours. '
      '`pull`, `check` and `sync` read the key from APPWRITE_API_KEY.',
    );
    return 0;
  }

  /// Writes the package that brings awgen, unless there is one.
  void _writeTool() {
    final file = toolFile(specPath);
    if (file.existsSync()) {
      io.err.writeln(
        'Warning: ${file.path} is already there, and was left as it is.',
      );
      return;
    }
    file
      ..createSync(recursive: true)
      ..writeAsStringSync(toolPubspec());
    io.out.writeln(
      'Wrote ${file.path}. In ${file.parent.path}: `dart pub get`, then '
      '`dart run appwrite_typed_gen generate --spec '
      '${p.join('..', '..', p.basename(specPath))}`.',
    );
  }

  /// [value] as the address of an API: a person may leave out the scheme
  /// and the `/v1`.
  static String _endpoint(String value) {
    final uri = Uri.tryParse(
      value.contains('://') ? value : 'https://$value',
    );
    if (uri == null ||
        // What no host is named with, such as a space, is there as `%20`.
        uri.host.isEmpty ||
        uri.host.contains('%') ||
        !(uri.isScheme('https') || uri.isScheme('http'))) {
      throw GenerationException(
        '`$value` is not the address of an API, such as '
        'https://example.com/v1.',
      );
    }
    final path = uri.path.replaceAll(RegExp(r'/+$'), '');
    return '${uri.origin}${path.isEmpty ? '/v1' : path}';
  }

  /// The databases of the project, or null when the key may not list them.
  static Future<List<({String id, String name})>?> _databases(
    AppwriteApi api,
  ) async {
    try {
      return await api.databases();
    } on ServerRefusal catch (refusal) {
      if (refusal.isMissingScope) return null;
      rethrow;
    }
  }

  /// The source of the database to read, with its tables.
  Future<({HttpSchemaSource source, List<ServerItem> tables})> _database(
    String? given,
    List<({String id, String name})>? known,
    HttpSchemaSource Function(String id) sourceOf,
  ) async {
    Future<({HttpSchemaSource source, List<ServerItem> tables})> read(
      String id,
    ) async {
      final source = sourceOf(id);
      return (
        source: source,
        tables: [
          for (final table in await source.tables()) ServerItem.fromJson(table),
        ],
      );
    }

    if (given != null) return read(given);
    if (known != null && known.isEmpty) {
      throw const GenerationException('The project has no databases yet.');
    }
    if (known != null && known.length == 1) {
      io.out.writeln('Database: ${known.single.id}, the only one');
      return read(known.single.id);
    }
    final listed = [
      for (final (index, database) in (known ?? const []).indexed)
        '  ${index + 1}. ${database.id} (${database.name})',
    ];
    if (io.ask == null) {
      throw GenerationException(
        [
          'There is no terminal to ask in, so `init` needs: --database.',
          if (listed.isNotEmpty) 'The project has:',
          ...listed,
        ].join('\n'),
      );
    }
    listed.forEach(io.out.writeln);
    return _settle(
      null,
      listed.isEmpty ? 'Database id: ' : 'Database, its number or id: ',
      (value) {
        final number = int.tryParse(value);
        return read(
          known != null &&
                  number != null &&
                  number >= 1 &&
                  number <= known.length &&
                  known.every((database) => database.id != value)
              ? known[number - 1].id
              : value,
        );
      },
    );
  }

  /// The buckets of the project: none, with a warning, when the key may not
  /// list them and none is asked for by name.
  Future<List<ServerItem>> _buckets(SchemaSource source) async {
    try {
      return [
        for (final bucket in await source.buckets())
          ServerItem.fromJson(bucket),
      ];
    } on ServerRefusal catch (refusal) {
      if (!refusal.isMissingScope ||
          argResults!.multiOption('buckets').isNotEmpty) {
        rethrow;
      }
      io.err.writeln(
        'Warning: the key has no buckets.read scope, so the spec has no '
        'buckets.',
      );
      return const [];
    }
  }

  /// The ones of [items] the option [name] lists, or all of them.
  List<ServerItem> _chosen(String name, List<ServerItem> items) {
    final listed = {
      for (final id in argResults!.multiOption(name)) id.trim(),
    };
    if (listed.isEmpty) return items;
    final known = [for (final item in items) item.id];
    for (final id in listed) {
      if (known.contains(id)) continue;
      throw GenerationException(
        '`--$name`: the server has no `$id`. It has: ${known.join(', ')}.',
        hint: didYouMean(id, known),
      );
    }
    return [
      for (final item in items)
        if (listed.contains(item.id)) item,
    ];
  }

  static String _counted(ProjectSpec spec) => [
    for (final (count, what) in [
      (spec.packages.length, 'package'),
      (spec.tableIds.length, 'table'),
      (spec.bucketIds.length, 'bucket'),
    ])
      if (count > 0) '$count $what${count == 1 ? '' : 's'}',
  ].join(', ');
}

/// What a command makes of a server that is not what the schema says.
abstract class _SchemaCommand extends _SpecCommand {
  _SchemaCommand(super.io);

  /// How [schema], the one of [spec], and the server it is pulled from
  /// differ. The first list is what can be taken into the schema, the second
  /// what is for `apply`.
  ///
  /// With [hasPrevious] a difference the snapshot of the last pull has too
  /// is for `apply`: the server did not change since, so the schema did.
  Future<
    ({ServerState state, List<SchemaStep> toTake, List<SchemaStep> toApply})
  >
  _differences(
    ProjectSpec spec,
    DeclaredSchema schema, {
    required bool hasPrevious,
  }) async {
    final source = sourceFor(pullEnvironmentOf(spec, io.environment));
    final added = argResults!.options.contains('add')
        ? argResults!.multiOption('add')
        : const <String>[];
    final state = await stateFor(
      spec,
      schema,
      source,
      withBuckets: added.any((id) => !id.contains('/')),
      vectors: [
        for (final id in added)
          if (id.contains('/')) id.split('/').first,
      ],
    );
    final steps = [
      for (final step in planSchema(
        schema,
        state,
        databaseId: source.database,
        needs: needsNow(spec, state),
      ))
        // An index a query lacks is no difference from the schema. The
        // columns and indexes of a table that is not there go with the table:
        // taken on their own, they would be removed from the schema.
        if ((step is! AddIndex || step.queries.isEmpty) &&
            !_isPartOfNew(step, state))
          step,
    ];
    final previous = hasPrevious ? snapshotOf(spec) : null;
    final before = <String>{};
    if (previous != null) {
      final was = ServerState.ofSnapshot(previous);
      for (final step in planSchema(
        schema,
        was,
        databaseId: source.database,
        needs: needsNow(spec, was),
        isPartial: true,
      )) {
        before.add('${step.place}: ${step.drift}');
      }
    }
    bool isNew(SchemaStep step) =>
        canTake(step) && !before.contains('${step.place}: ${step.drift}');
    return (
      state: state,
      toTake: steps.where(isNew).toList(),
      toApply: [
        for (final step in steps)
          if (!isNew(step)) step,
      ],
    );
  }

  /// Whether [step] makes a part of a table or a vector collection that the
  /// server with [state] does not have.
  bool _isPartOfNew(SchemaStep step, ServerState state) => switch (step) {
    CreateTable() || CreateVectorCollection() => false,
    TableStep(:final tableId) => !state.tables.containsKey(tableId),
    VectorCollectionStep(:final databaseId, :final collectionId) =>
      !(state.vectors[databaseId]?.collections.containsKey(collectionId) ??
          false),
    _ => false,
  };

  void _list(StringSink to, List<SchemaStep> steps) => to.writeAll([
    for (final step in steps) '  ${step.place}: ${step.drift}\n',
  ]);

  /// Writes [steps] and the whole [tables] and [buckets] of [state] into
  /// the file with the schema of [spec].
  void _take(
    ProjectSpec spec,
    ServerState state,
    List<SchemaStep> steps, {
    List<String> tables = const [],
    List<String> buckets = const [],
    List<(String, String)> collections = const [],
  }) {
    final schema = spec.schema!;
    final file = File(
      schema.path == null
          ? specPath
          : p.join(p.dirname(p.absolute(specPath)), schema.path),
    );
    final before = file.readAsStringSync();
    final needs = needsNow(spec, state);
    _write(
      {
        file: takeIntoSchema(
          before,
          steps,
          state,
          schema: schema,
          isJson: isJsonFile(file.path),
          root: [if (schema.path == null) 'schema'],
          tables: tables,
          buckets: buckets,
          collections: collections,
          needs: needs,
        ),
      },
      state,
      isTaken: (step) =>
          steps.any(
            (taken) => taken.place == step.place && taken.drift == step.drift,
          ) ||
          (step is TableStep && tables.contains(step.tableId)) ||
          (step is VectorCollectionStep &&
              collections.contains((step.databaseId, step.collectionId))),
    );
    io.out.writeln('Updated ${file.path}');
  }

  /// Writes [files], and puts them back unless the schema then says of the
  /// server with [state] what [isTaken] is asked about.
  void _write(
    Map<File, String> files,
    ServerState state, {
    required bool Function(SchemaStep step) isTaken,
  }) {
    final before = {
      for (final file in files.keys)
        file: file.existsSync() ? file.readAsStringSync() : null,
    };
    files.forEach((file, content) => file.writeAsStringSync(content));
    void restore() => before.forEach(
      (file, content) =>
          content == null ? file.deleteSync() : file.writeAsStringSync(content),
    );
    final List<SchemaStep> left;
    try {
      final spec = readProjectSpec(specPath);
      left = [
        for (final step in planSchema(
          spec.schema!,
          state,
          databaseId: '',
          needs: needsNow(spec, state),
        ))
          if ((step is! AddIndex || step.queries.isEmpty) && isTaken(step))
            step,
      ];
    } on GenerationException {
      restore();
      rethrow;
    }
    if (left.isEmpty) return;
    restore();
    throw GenerationException(
      'The schema cannot say this of the server, and was left as it was:\n'
      '${left.map((step) => '  ${step.place}: ${step.drift}').join('\n')}',
    );
  }

  /// Tells how the server differs from the schema of [spec], if it has one,
  /// and asks whether to take it. Returns whether the two differ and there
  /// was nobody to ask.
  Future<bool> settleSchema(ProjectSpec spec) async {
    final schema = spec.schema;
    if (schema == null) return false;
    final (:state, :toTake, :toApply) = await _differences(
      spec,
      schema,
      hasPrevious: true,
    );
    final isSilent = io.ask == null;
    final out = isSilent ? io.err : io.out;
    if (toTake.isNotEmpty) {
      out.writeln('The server differs from the schema:');
      _list(out, toTake);
      if (!isSilent && await isAgreed('Take it into the schema? [y/N] ')) {
        _take(spec, state, toTake);
      } else {
        out.writeln(
          'The schema is left as it is. `awgen pull --schema` takes this '
          'into it, `awgen apply` brings the server back to the schema.',
        );
      }
    }
    if (toApply.isNotEmpty) {
      out.writeln('In the schema, and not on the server yet:');
      _list(out, toApply);
      out.writeln(
        'Run `awgen apply` to bring it to the server, or `awgen pull '
        '--schema` to take what the server has instead.',
      );
    }
    return isSilent && (toTake.isNotEmpty || toApply.isNotEmpty);
  }
}

final class _Pull extends _SchemaCommand {
  _Pull(super.io) {
    addDataFlag();
    addConfigOption();
    argParser
      ..addFlag(
        'schema',
        negatable: false,
        help:
            'Write what the server has into the `schema` of the spec too. '
            'Without one, all tables, buckets and vector collections go to a '
            'new schema.yaml, or schema.json next to a spec in JSON.',
      )
      ..addMultiOption(
        'add',
        valueHelp: 'id',
        help:
            'With --schema: take this table, bucket or vector collection '
            '(database/collection) of the server, which the schema does not '
            'have, into it.',
      )
      ..addFlag(
        'yes',
        abbr: 'y',
        negatable: false,
        help: 'With --schema: change the schema without asking.',
      )
      ..addFlag(
        'settings',
        negatable: false,
        help:
            'Write how the project is set up into a new settings.yaml, or '
            'settings.json next to a spec in JSON, and nothing else. Without '
            'secrets. For a spec without `settings`.',
      );
  }

  @override
  String get name => 'pull';

  @override
  String get description =>
      'Read the schema from the server and write the snapshot.';

  @override
  String get usageFooter =>
      '\n'
      'With a `schema` in the spec also shows how the server differs from it\n'
      'and asks whether to take that into the schema. Without a terminal the\n'
      'schema is left as it is, and a difference ends the command with 1.\n'
      '\n'
      '--schema edits only what differs: comments and the order stay.';

  @override
  Future<int> run() async {
    final options = argResults!;
    final config = configPath(
      without: const ['data', 'schema', 'add', 'yes', 'settings'],
    );
    final spec = readSpec();
    if (config != null) {
      await pullSnapshot(config: config);
      return 0;
    }
    if (options.flag('settings')) {
      if (options.flag('schema')) {
        usageException('`--settings` and `--schema` go one at a time.');
      }
      await _settings(spec);
      return 0;
    }
    if (!options.flag('schema')) {
      if (options.flag('yes') || options.multiOption('add').isNotEmpty) {
        usageException('`--yes` and `--add` go with `--schema`.');
      }
      final differs = await settleSchema(spec);
      await pullSnapshot();
      return differs ? exitDiffers : 0;
    }
    if (spec.schema == null) {
      if (options.multiOption('add').isNotEmpty) {
        usageException(
          '`--add` goes with a spec that has a `schema`. The first `pull '
          '--schema` takes every table and bucket.',
        );
      }
      await _first(spec);
    } else {
      await _again(spec, spec.schema!);
    }
    await pullSnapshot();
    return 0;
  }

  /// Writes the first settings of [spec].
  Future<void> _settings(ProjectSpec spec) async {
    final path = isJson ? 'settings.json' : 'settings.yaml';
    if (spec.settings != null) {
      throw const GenerationException(
        'The spec has `settings` already, and `pull --settings` does not '
        'change them. `awgen check` shows how the server differs from them.',
      );
    }
    final file = File(p.join(p.dirname(p.absolute(specPath)), path));
    if (file.existsSync()) {
      throw GenerationException(
        '${file.path} is already there, and the spec does not name it. Add '
        '`settings: $path` to the spec, or remove the file.',
      );
    }
    final environment = pullEnvironmentOf(spec, io.environment);
    final api = apiFor(environment);
    lineOf(await api.version());
    final (:yaml, :notes) = await importSettings(api);
    final before = File(specPath).readAsStringSync();
    file.writeAsStringSync(
      isJson
          ? yamlToJson(
              yaml,
              schema: editorSchemaAddress(specPath, part: 'settings'),
            )
          : '${editorSchemaComment(specPath, part: 'settings')}\n'
                '# How the project is set up. `awgen apply` brings a change '
                'here to the server.\n'
                '$yaml',
    );
    File(specPath).writeAsStringSync(
      nameSchemaFile(before, path, key: 'settings', isJson: isJson),
    );
    final Set<String> secrets;
    try {
      // What was written has to read, and to say what the server has.
      final written = readProjectSpec(specPath).settings!;
      secrets = written.variables;
      final (:steps, notes: _) = await planSettings(
        written,
        api,
        environment: environment.name,
        variables: io.environment,
      );
      if (steps.isNotEmpty) {
        throw GenerationException(
          'The settings cannot say this of the server:\n'
          '${steps.map((step) => '  ${step.place}: ${step.drift}').join('\n')}'
          '\nNothing was written.',
        );
      }
    } on GenerationException {
      file.deleteSync();
      File(specPath).writeAsStringSync(before);
      rethrow;
    }
    for (final note in notes) {
      io.err.writeln('Warning: $note');
    }
    io.out
      ..writeln('Wrote ${file.path}')
      ..writeln('Added `settings: $path` to $specPath');
    if (secrets.isNotEmpty) {
      io.out.writeln(
        'The server does not give secrets. `awgen apply` reads them from: '
        '${secrets.join(', ')}',
      );
    }
  }

  /// Writes the first schema of [spec].
  Future<void> _first(ProjectSpec spec) async {
    final path = isJson ? 'schema.json' : 'schema.yaml';
    final file = File(p.join(p.dirname(p.absolute(specPath)), path));
    if (file.existsSync()) {
      throw GenerationException(
        '${file.path} is already there, and the spec does not name it. Add '
        '`schema: $path` to the spec, or remove the file.',
      );
    }
    final source = sourceFor(pullEnvironmentOf(spec, io.environment));
    ServerState state;
    try {
      state = await ServerState.read(source, withBuckets: true, withName: true);
    } on ServerRefusal catch (refusal) {
      if (!refusal.isMissingScope) rethrow;
      state = await ServerState.read(
        source,
        withBuckets: false,
        withName: true,
      );
      io.err.writeln(
        'Warning: the key has no buckets.read scope, so the schema has no '
        'buckets.',
      );
    }
    // The tables are those of the database of the spec. A server may hold
    // the vector collections of other apps too: only the ones a package
    // names are taken, and the others are told.
    final leftOut = <String>[];
    try {
      final named = {
        for (final (:database, :id) in spec.vectorCollections) '$database/$id',
      };
      final all = await ServerState.vectorsOf(source, [
        for (final database in await source.vectorDatabases())
          database[r'$id'] as String,
      ]);
      final taken = <String, ServerVectorDatabase>{};
      for (final database in all.values) {
        final own = <String, ServerVectorCollection>{};
        for (final MapEntry(key: id, value: collection)
            in database.collections.entries) {
          final path = '${database.id}/$id';
          if (named.contains(path)) {
            own[id] = collection;
          } else {
            leftOut.add(path);
          }
        }
        if (own.isEmpty) continue;
        taken[database.id] = ServerVectorDatabase(
          id: database.id,
          settings: database.settings,
          collections: own,
        );
      }
      state = ServerState(
        tables: state.tables,
        buckets: state.buckets,
        hasDatabase: state.hasDatabase,
        databaseName: state.databaseName,
        vectors: taken,
      );
    } on ServerRefusal catch (refusal) {
      // A server may have no VectorsDB at all.
      if (refusal.isMissingScope || spec.vectorCollections.isNotEmpty) {
        io.err.writeln(
          'Warning: the schema has no vector collections, because they could '
          'not be read: ${refusal.message}',
        );
      }
    }
    if (!state.hasDatabase) {
      throw GenerationException(
        'The server has no database `${source.database}`.',
      );
    }
    final moves = <String>[];
    final stays = <String>[];
    final facts = columnFactsOf(spec, moves: moves.add, stays: stays.add)
      ..removeWhere(
        (place, _) => state.tables[place.$1]?.column(place.$2) == null,
      );
    final content = schemaToYaml(
      state,
      needs: needsNow(spec, state),
      facts: facts,
    );
    _write(
      {
        file: isJson
            ? yamlToJson(
                content,
                schema: editorSchemaAddress(specPath, part: 'schema'),
              )
            : '${editorSchemaComment(specPath, part: 'schema')}\n'
                  '# What the server has to have. `awgen apply` brings a '
                  'change here to the\n'
                  '# server, `awgen pull --schema` a change of the server '
                  'here.\n'
                  '$content',
        File(specPath): nameSchemaFile(
          File(specPath).readAsStringSync(),
          path,
          isJson: isJson,
        ),
      },
      state,
      isTaken: canTake,
    );
    io.out
      ..writeln(
        [
          'Wrote ${file.path}: ${state.tables.length} tables',
          '${state.buckets.length} buckets',
          if (state.vectors.isNotEmpty)
            '${[
              for (final database in state.vectors.values) //
              ...database.collections.keys,
            ].length} vector collections',
        ].join(', '),
      )
      ..writeln('Added `schema: $path` to $specPath');
    if (leftOut.isNotEmpty) {
      io.out.writeln(
        'Vector collections of the server that no package of the spec names '
        'are not in the schema: ${leftOut.join(', ')}. Add one with `awgen '
        'pull --schema --add <database>/<collection>`.',
      );
    }
    if (moves.isNotEmpty) {
      io.out
        ..writeln(
          'What these say is in the schema now. They can be removed from the '
          'spec:',
        )
        ..writeAll([for (final place in moves) '  $place\n']);
    }
    if (stays.isNotEmpty) {
      io.out
        ..writeln(
          'These are not the same in every package with the column, so they '
          'stay where they are:',
        )
        ..writeAll([for (final place in stays) '  $place\n']);
    }
  }

  /// Takes what changed on the server into the [schema] of [spec].
  Future<void> _again(ProjectSpec spec, DeclaredSchema schema) async {
    final (:state, :toTake, :toApply) = await _differences(
      spec,
      schema,
      hasPrevious: false,
    );
    final others = [
      for (final id in state.tables.keys)
        if (schema.table(id) == null) id,
    ];
    final otherBuckets = [
      for (final id in state.buckets.keys)
        if (schema.bucket(id) == null) id,
    ];
    final otherCollections = {
      for (final database in state.vectors.values)
        for (final id in database.collections.keys)
          if (schema.vectorCollection(database.id, id) == null)
            '${database.id}/$id': (database.id, id),
    };
    final added = argResults!.multiOption('add').toSet();
    for (final id in added) {
      if (others.contains(id) ||
          otherBuckets.contains(id) ||
          otherCollections.containsKey(id)) {
        continue;
      }
      final isThere = switch (id.split('/')) {
        [final database, final collection] =>
          schema.vectorCollection(database, collection) != null,
        _ => schema.table(id) != null || schema.bucket(id) != null,
      };
      throw GenerationException(
        isThere
            ? '`--add`: the schema has `$id` already.'
            : id.contains('/')
            ? '`--add`: the server has no vector collection `$id`.'
            : '`--add`: the server has no table and no bucket `$id`. A vector '
                  'collection is written as `<database>/<collection>`.',
        hint: didYouMean(id, [
          ...others,
          ...otherBuckets,
          ...otherCollections.keys,
        ]),
      );
    }
    if (toApply.isNotEmpty) {
      io.out.writeln('Only `awgen apply` can settle these:');
      _list(io.out, toApply);
    }
    final left = others.where((id) => !added.contains(id));
    if (left.isNotEmpty) {
      io.out.writeln(
        'Tables of the server that are not in the schema: ${left.join(', ')}. '
        'Add one with `--add <id>`.',
      );
    }
    final leftCollections = otherCollections.keys.where(
      (id) => !added.contains(id),
    );
    if (leftCollections.isNotEmpty) {
      io.out.writeln(
        'Vector collections of the server that are not in the schema: '
        '${leftCollections.join(', ')}. Add one with `--add '
        '<database>/<collection>`.',
      );
    }
    if (toTake.isEmpty && added.isEmpty) {
      io.out.writeln('Nothing to take: the schema has what the server has');
      return;
    }
    if (toTake.isNotEmpty) {
      io.out.writeln('The server differs from the schema:');
      _list(io.out, toTake);
    }
    if (added.isNotEmpty) io.out.writeln('To add: ${added.join(', ')}');
    if (!argResults!.flag('yes')) {
      if (io.ask == null) {
        throw const GenerationException(
          'There is no terminal to ask in: pass `--yes` to change the '
          'schema. Nothing was written.',
        );
      }
      if (!await isAgreed('Take it into the schema? [y/N] ')) {
        io.out.writeln('The schema is left as it is.');
        return;
      }
    }
    _take(
      spec,
      state,
      toTake,
      tables: others.where(added.contains).toList(),
      buckets: otherBuckets.where(added.contains).toList(),
      collections: [
        for (final MapEntry(:key, :value) in otherCollections.entries)
          if (added.contains(key)) value,
      ],
    );
  }
}

final class _Check extends _SpecCommand {
  _Check(super.io) {
    addDataFlag();
    addConfigOption();
    addEnvOption(
      help:
          'The environment of the spec to compare with the snapshot, or '
          '`all`. Every one of them when left out. Only for a spec with '
          '`environments`.',
    );
    argParser
      ..addFlag(
        'breaking',
        negatable: false,
        help:
            'Fail only for a difference marked `!`: one a client generated '
            'from the snapshot may not survive, or packages that can no longer '
            'be generated. The others are still printed.',
      )
      ..addOption(
        'format',
        allowed: [for (final format in CheckFormat.values) format.name],
        defaultsTo: CheckFormat.text.name,
        allowedHelp: {
          CheckFormat.text.name: 'Lines for a person.',
          CheckFormat.json.name: 'One JSON document on the standard output.',
          CheckFormat.github.name:
              'The lines, and annotations of GitHub Actions on the lines of '
              'the spec.',
        },
        help: 'How to print what was found.',
      );
  }

  @override
  String get name => 'check';

  @override
  String get description =>
      'Fail if the server differs from the snapshot, or from the schema or '
      'the settings of the spec.';

  @override
  String get usageFooter =>
      '\n'
      'Tables and buckets of the server that the spec does not name are '
      'listed,\n'
      'and never fail the command.\n'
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
      'marked with `!`: a read that fails to decode, or a request the server\n'
      'refuses. Under it is what it reaches in each package: queries, models,\n'
      'methods. One that reaches none is not marked. This is read from the\n'
      'spec as it is now: a build of the application made before may use '
      'more.';

  CheckFormat get _format =>
      CheckFormat.values.byName(argResults!.option('format')!);

  /// Where the lines for a person go: nowhere when the JSON document, which
  /// has everything they say, is all there is on the standard output.
  ({StringSink out, StringSink err}) get _sinks => _format == CheckFormat.json
      ? (out: StringBuffer(), err: StringBuffer())
      : (out: io.out, err: io.err);

  /// Prints [servers] in the format asked for, when it is not the lines for
  /// a person, and returns the exit code.
  int _finish(List<CheckedServer> servers) {
    final root = switch (io.environment['GITHUB_WORKSPACE']) {
      final String workspace when workspace.isNotEmpty => workspace,
      _ => p.current,
    };
    switch (_format) {
      case CheckFormat.text:
        break;
      case CheckFormat.json:
        io.out.writeln(checkJson(servers, root: root));
      case CheckFormat.github:
        checkAnnotations(
          servers,
          specPath: specPath,
          root: root,
        ).forEach(io.out.writeln);
    }
    if (servers.any((server) => server.error != null)) return exitFailed;
    final isFailed = argResults!.flag('breaking')
        ? servers.any((server) => server.breaks)
        : servers.any((server) => server.differs);
    return isFailed ? exitDiffers : 0;
  }

  /// What the packages of [spec] do with [generated], what they are
  /// generated from. Warns of the packages that do not fit it.
  SchemaUses _usesOf(ProjectSpec spec, Snapshot generated) {
    final uses = SchemaUses.of(spec, generated);
    for (final MapEntry(key: package, value: error) in uses.unknown.entries) {
      io.err.writeln(
        'Warning: `$package` does not fit the snapshot, so what it uses is not '
        'known, and every difference that may break it is marked: '
        '${error.message}',
      );
    }
    return uses;
  }

  /// What stops the packages of [spec], generated from [generated] until
  /// now, once the schema [found] is pulled.
  List<(String, Problem)> _generationWith(
    ProjectSpec spec, {
    required Snapshot generated,
    required Snapshot found,
  }) {
    final next = withPending(spec, found);
    return _hasAll(spec, next)
        ? newGenerationProblems(spec, before: generated, after: next)
        : const [];
  }

  void _tellGeneration(StringSink err, List<(String, Problem)> generation) {
    if (generation.isEmpty) return;
    err
      ..writeln('With this schema these will not be generated:')
      ..writeln(
        renderProblems([
          for (final (package, problem) in generation)
            Problem(
              '$package: ${problem.message}',
              span: problem.span,
              hint: problem.hint,
            ),
        ]),
      );
  }

  @override
  Future<int> run() async {
    final config = configPath(without: const ['data', 'env']);
    final spec = readSpec();
    if (config != null) return _config(spec, config);
    final (:out, :err) = _sinks;
    final servers = <CheckedServer>[];
    final declared = spec.schema;
    final checked = checkedEnvironmentsOf(
      spec,
      io.environment,
      selected: argResults!.option('env'),
    );
    final hasAuth = functionProvidersOf(spec).isNotEmpty;
    final deployed = [
      for (final function in spec.functionPackages)
        if (function.deploy != null) function,
    ];
    final hasFunction = hasAuth || deployed.isNotEmpty;
    final settings = spec.settings;
    final hasServer = hasSchema(spec) || hasFunction;
    if (!hasServer && declared == null && settings == null) {
      io.out.writeln(
        'Nothing to check: the spec has no tables, no buckets, no settings, '
        'no function to deploy and no provider that signs in through the '
        'function.',
      );
      return _finish(servers);
    }
    // Values only the process has: a secret left out of CI is not checked.
    final values = {
      for (final function in deployed)
        for (final variable in function.env)
          variable.key: ?io.environment[variable.key],
    };
    final directory = p.dirname(p.absolute(specPath));
    // What is wrong with the files is wrong once, not once for every
    // server.
    final pulled = snapshotOf(spec);
    if (needsSnapshot(spec, pulled)) {
      throw GenerationException(
        'No schema snapshot at ${snapshotFile(spec).path}.',
      );
    }
    final snapshot = hasSchema(spec)
        ? pulled ?? Snapshot(appwrite: spec.appwrite, tables: const [])
        : null;
    final generated = snapshot == null ? null : withPending(spec, snapshot);
    final uses = generated == null ? null : _usesOf(spec, generated);
    for (final environment in checked) {
      final List<SchemaChange> schema;
      final List<String> function;
      final List<SchemaStep> ahead;
      final SettingsPlan? project;
      var generation = const <(String, Problem)>[];
      try {
        if (snapshot == null) {
          schema = const [];
        } else {
          final found = await fromServer(
            spec,
            environment,
            previous: snapshot,
          );
          schema = [
            ...diffSnapshots(
              snapshot,
              found,
              generated: generated,
              uses: uses,
            ),
            ...diffPending(spec, snapshot, found.snapshot, uses: uses),
          ];
          // Only the schema of this one is ever pulled.
          if (environment.name == spec.pullFrom && schema.isNotEmpty) {
            generation = _generationWith(
              spec,
              generated: generated!,
              found: found.snapshot,
            );
          }
        }
        ahead = declared == null
            ? const []
            : await _againstSchema(spec, declared, environment, snapshot);
        project = settings == null
            ? null
            : await planSettings(
                settings,
                apiFor(environment),
                environment: environment.name,
                variables: io.environment,
                isLookOnly: true,
              );
        function = [
          if (hasAuth)
            ...await checkAuthFunction(spec, functionServerFor(environment)),
          for (final own in deployed)
            ...(await planFunction(
              own,
              directory: p.join(directory, own.package!.directory),
              values: values,
              database: environment.database,
              server: functionServerFor(environment),
              requireValues: false,
            )).lines,
        ];
      } on GenerationException catch (error) {
        // One server that cannot be asked does not hide what the others
        // say; a run with a single one fails as any command does.
        // The other formats have a place for it.
        if (checked.length == 1 && _format == CheckFormat.text) rethrow;
        servers.add(
          CheckedServer(name: environment.name, error: error.message),
        );
        io.err.writeln(
          [
            '${environment.label}could not be checked: ${error.message}',
            ?error.hint,
          ].join('\n'),
        );
        continue;
      }
      final outside = hasSchema(spec)
          ? await outsideOf(spec, sourceFor(environment))
          : (tables: const <String>[], buckets: const <String>[]);
      servers.add(
        CheckedServer(
          name: environment.name,
          outside: outside,
          notes: project?.notes ?? const [],
          changes: schema,
          generation: generation,
          functions: function,
          schema: [
            for (final step in ahead) (place: step.place, drift: step.drift),
          ],
          settings: [
            for (final step in project?.steps ?? const <SettingsStep>[])
              (place: step.place, drift: step.drift),
          ],
        ),
      );
      for (final (what, ids) in [
        ('tables', outside.tables),
        ('buckets', outside.buckets),
      ]) {
        if (ids.isEmpty) continue;
        out.writeln(
          _sentence(
            environment,
            '$what of the server that are not in the spec: '
            '${ids.join(', ')}',
          ),
        );
      }
      if (hasServer && schema.isEmpty && function.isEmpty) {
        out.writeln(
          _sentence(environment, 'the server schema matches the snapshot'),
        );
      }
      if (declared != null) {
        if (ahead.isEmpty) {
          out.writeln(
            _sentence(environment, 'the server is what the schema says'),
          );
        } else {
          err
            ..writeln(
              _sentence(environment, 'the server is not what the schema says:'),
            )
            ..writeAll([
              for (final step in ahead) '    ${step.place}: ${step.drift}\n',
            ])
            ..writeln(
              '`awgen apply` brings the server to the schema, `awgen pull '
              '--schema` the schema to the server.',
            );
        }
      }
      if (project case (:final steps, :final notes)) {
        for (final note in notes) {
          out.writeln(_sentence(environment, note));
        }
        if (steps.isEmpty) {
          out.writeln(
            _sentence(environment, 'the project is set up as the spec says'),
          );
        } else {
          err
            ..writeln(
              _sentence(
                environment,
                'the project is not set up as the spec says:',
              ),
            )
            ..writeAll([
              for (final step in steps) '    ${step.place}: ${step.drift}\n',
            ])
            ..writeln('`awgen apply` brings the project to the spec.');
        }
      }
      if (schema.isEmpty && function.isEmpty) continue;
      err
        ..writeln(
          _sentence(
            environment,
            'the server schema differs from the snapshot:',
          ),
        )
        ..writeAll([
          for (final change in schema) describeChange(change),
          for (final difference in function) '  ! $difference\n',
        ]);
      _tellGeneration(err, generation);
    }
    if (servers.any(
      (server) => server.changes.isNotEmpty || server.functions.isNotEmpty,
    )) {
      if (servers.any(
        (server) =>
            server.functions.isNotEmpty ||
            server.changes.any((change) => change.breaksClient),
      )) {
        err.writeln(
          '`!` marks what a client generated from the snapshot may not '
          'survive: a read that fails to decode, or a request the server '
          'refuses.',
        );
      }
      err.writeln(switch (spec.pullFrom) {
        null =>
          'Run `awgen sync` to regenerate the package, or '
              '`awgen deploy` when it is the function that differs.',
        final source =>
          'The snapshot is the schema of `$source`. Where it is `$source` '
              'that differs, `awgen sync` regenerates the packages; '
              'another environment has to catch up with it. '
              '`awgen indexes --env <name>` creates the indexes the queries '
              'need, `awgen deploy --env <name>` is for the function.',
      });
    }
    return _finish(servers);
  }

  /// Whether [snapshot] has every part of the schema the packages of [spec]
  /// name: without one of them nothing is pulled.
  bool _hasAll(ProjectSpec spec, Snapshot snapshot) =>
      spec.tableIds.every(
        (id) => snapshot.tables.any((table) => table.id == id),
      ) &&
      spec.bucketIds.every(
        (id) => snapshot.buckets.any((bucket) => bucket.id == id),
      ) &&
      spec.vectorCollections.every(
        (one) => snapshot.vectors.any(
          (known) => known.path == '${one.database}/${one.id}',
        ),
      );

  /// Compares the snapshot of [spec] with the file of the Appwrite CLI at
  /// [path].
  Future<int> _config(ProjectSpec spec, String path) async {
    final (:out, :err) = _sinks;
    if (!hasSchema(spec)) {
      out.writeln(
        'Nothing to compare with $path: the spec has no tables and no '
        'buckets.',
      );
      return _finish(const []);
    }
    final own = snapshotOf(spec);
    if (needsSnapshot(spec, own)) {
      throw GenerationException(
        'No schema snapshot at ${snapshotFile(spec).path}.',
      );
    }
    final snapshot = own ?? Snapshot(appwrite: spec.appwrite, tables: const []);
    final (:source, :pulled) = await fromConfig(spec, path);
    final why = source.whyMissing(
      tables: pulled.missingTables,
      vectors: const [],
    );
    final vectors = pulled.missingVectors;
    final hasFunction =
        functionProvidersOf(spec).isNotEmpty ||
        spec.functionPackages.any((function) => function.deploy != null);
    // The file never has a vector collection, so that says nothing.
    final found = (
      snapshot: Snapshot(
        appwrite: pulled.snapshot.appwrite,
        tables: pulled.snapshot.tables,
        buckets: pulled.snapshot.buckets,
        vectors: snapshot.vectors,
      ),
      warnings: pulled.warnings,
      missingTables: pulled.missingTables,
      missingBuckets: pulled.missingBuckets,
      missingVectors: const <String>[],
    );
    final generated = withPending(spec, snapshot);
    final uses = _usesOf(spec, generated);
    final changes = [
      for (final change in [
        ...diffSnapshots(
          comparableWith(found.snapshot, snapshot),
          found,
          generated: generated,
          uses: uses,
        ),
        ...diffPending(spec, snapshot, found.snapshot, uses: uses),
      ])
        change.describedAs(
          change.description.replaceAll('on the server', 'in the file'),
        ),
    ];
    final generation = changes.isEmpty
        ? const <(String, Problem)>[]
        : _generationWith(spec, generated: generated, found: found.snapshot);
    final outside = await outsideOf(spec, source);
    final servers = [
      CheckedServer(
        name: null,
        changes: changes,
        generation: generation,
        outside: outside,
      ),
    ];
    for (final (what, ids) in [
      ('tables', outside.tables),
      ('buckets', outside.buckets),
    ]) {
      if (ids.isEmpty) continue;
      out.writeln(
        'Also in $path, and not in the spec: $what ${ids.join(', ')}',
      );
    }
    if (changes.isEmpty) out.writeln('The snapshot matches $path');
    out.writeln(
      'Not checked, for that takes the server: ${[
        'which Appwrite it runs',
        'whether every row has a value in the required columns',
        if (vectors.isNotEmpty) 'the vector collections ${vectors.join(', ')}',
        if (spec.schema != null) 'the `schema` of the spec',
        if (spec.settings != null) 'its `settings`',
        if (hasFunction) 'the functions',
      ].join(', ')}.',
    );
    if (changes.isEmpty) return _finish(servers);
    final breaks = changes.any((change) => change.breaksClient);
    err
      ..writeln('$path differs from the snapshot:')
      ..writeAll([
        for (final change in changes) describeChange(change),
      ]);
    _tellGeneration(err, generation);
    if (breaks) {
      err.writeln(
        '`!` marks what a client generated from the snapshot may not survive '
        'once the server is what the file says.',
      );
    }
    err.writeln(
      why ??
          'Run `awgen sync --from-config $path` to regenerate the packages, '
              'or `appwrite pull tables` when it is the file that is behind.',
    );
    return _finish(servers);
  }

  /// What `apply` would change on the server of [environment].
  Future<List<SchemaStep>> _againstSchema(
    ProjectSpec spec,
    DeclaredSchema schema,
    ServerEnvironment environment,
    Snapshot? snapshot,
  ) async {
    final source = sourceFor(environment);
    final state = await stateFor(spec, schema, source);
    return planSchema(
      schema,
      state,
      databaseId: source.database,
      needs: needsAfter(spec, schema, state, snapshot),
      snapshot: snapshot,
    );
  }
}

final class _Generate extends _SpecCommand {
  _Generate(super.io) {
    addBuildFlag();
    addStrictFlag();
    argParser
      ..addMultiOption(
        'only',
        valueHelp: 'package',
        help:
            'Write and build only these packages, by the name of their '
            'directory. The others are left as they are.',
      )
      ..addFlag(
        'watch',
        negatable: false,
        help:
            'Stay, and generate again whenever the spec, its files or the '
            'snapshot change. Ctrl+C stops it.',
      )
      ..addFlag(
        'dry-run',
        negatable: false,
        help: 'List the files a run would change, and write nothing.',
      )
      ..addFlag(
        'check',
        negatable: false,
        help:
            'Like --dry-run, and fail when there are any: the packages are '
            'not what the spec and the snapshot give. For CI.',
      )
      ..addFlag(
        'diff',
        negatable: false,
        help:
            'With --dry-run or --check: print the changed lines too, as a '
            'diff.',
      );
  }

  @override
  String get name => 'generate';

  @override
  String get description =>
      'Write the packages described by the spec from the snapshot.';

  @override
  String get usageFooter =>
      '\n'
      '--dry-run and --check need neither the server nor a key. They compare\n'
      'what awgen writes itself, not the `*.mapper.dart` files of\n'
      'build_runner.';

  @override
  Future<int> run() async {
    final isCheck = argResults!.flag('check');
    final isWatch = argResults!.flag('watch');
    if (isCheck || argResults!.flag('dry-run')) {
      if (isWatch) {
        usageException('`--watch` writes: it goes without --dry-run, --check.');
      }
      return _preview(isCheck: isCheck);
    }
    if (argResults!.flag('diff')) {
      usageException('`--diff` goes with `--dry-run` or `--check`.');
    }
    return isWatch ? _watch() : generatePackages();
  }

  /// Generates, and again after every change, until there is no more to wait
  /// for.
  Future<int> _watch() async {
    var paths = {specPath};
    while (true) {
      // Before the run: what changes meanwhile is for the next one.
      var since = statesOf(paths);
      try {
        final read = {specPath};
        final spec = readProjectSpec(specPath, onRead: read.add);
        paths = {...read, snapshotFile(spec).path};
        since = {...statesOf(paths), ...since}
          ..removeWhere((path, _) => !paths.contains(path));
        await generatePackages();
      } on GenerationException catch (error) {
        io.err.writeln(renderProblems(error.problems));
      } on FileSystemException catch (error) {
        io.err.writeln('${error.message}: ${error.path}');
      }
      final root = p.dirname(specPath);
      String shown(Iterable<String> paths) =>
          [for (final path in paths) p.relative(path, from: root)].join(', ');
      io.out.writeln('Watching ${shown(paths)}. Ctrl+C stops.');
      final changed = await io.waitForChange(since);
      if (changed.isEmpty) return 0;
      io.out.writeln('\nChanged: ${shown(changed)}');
    }
  }

  /// Prints what a run would change. Returns the exit code.
  int _preview({required bool isCheck}) {
    final spec = readSpec();
    tellAheadOfSnapshot(spec);
    final root = p.dirname(p.absolute(specPath));
    final changes = {
      for (final MapEntry(key: output, value: package) in generateProject(
        specPath,
        onMissingIndexes: tellMissingIndexes,
      ).entries)
        p.posix.joinAll(p.split(p.relative(output, from: root))): changesOf(
          output,
          package.files,
          scaffold: package.scaffold,
          owned: package.owned,
        ),
    }..removeWhere((_, changes) => changes.isEmpty);
    final (file: editorFile, content: editorContent) = editorSchema(spec);
    final editorChange = !editorFile.existsSync()
        ? FileChangeKind.added
        : editorFile.readAsStringSync() != editorContent
        ? FileChangeKind.changed
        : null;
    if (changes.isEmpty && editorChange == null) {
      io.out.writeln('Nothing to change: the packages match the spec');
      return 0;
    }
    if (editorChange != null) {
      // Without a diff: the file is one long line.
      final line =
          '${editorChange.name.padRight(7)}  ${p.basename(editorFile.path)}';
      io.out.writeln(io.color ? editorChange.ink(line) : line);
    }
    for (final MapEntry(key: package, value: files) in changes.entries) {
      io.out.writeln(io.color ? Ink.bold(package) : package);
      for (final FileChange(:kind, :path) in files) {
        final line = '${kind.name.padRight(7)}  $path';
        io.out.writeln('  ${io.color ? kind.ink(line) : line}');
      }
    }
    if (argResults!.flag('diff')) {
      io.out.writeln();
      for (final MapEntry(key: package, value: files) in changes.entries) {
        for (final file in files) {
          io.out.write(file.diff(package, color: io.color));
        }
      }
    }
    if (!isCheck) return 0;
    io.err.writeln(
      'The files are not what this awgen makes of the spec and the '
      'snapshot. Run `awgen generate` and commit the result. A change made '
      'by hand in a generated file is lost then: make it in the spec.',
    );
    return exitDiffers;
  }
}

final class _Sync extends _SchemaCommand {
  _Sync(super.io) {
    addDataFlag();
    addConfigOption();
    addBuildFlag();
    addStrictFlag();
  }

  @override
  String get name => 'sync';

  @override
  String get description => 'pull, then generate.';

  @override
  Future<int> run() async {
    if (configPath(without: const ['data']) case final config?) {
      await pullSnapshot(config: config);
      return generatePackages();
    }
    final differs = await settleSchema(readSpec());
    await pullSnapshot();
    final code = await generatePackages(tellsSchema: false);
    return code == 0 && differs ? exitDiffers : code;
  }
}

final class _EditorSchema extends _SpecCommand {
  _EditorSchema(super.io) {
    argParser.addFlag(
      'print',
      negatable: false,
      help:
          'Print the schema of any spec instead, without the names of this '
          'project.',
    );
  }

  @override
  String get name => 'schema';

  @override
  String get description =>
      'Write the JSON schema an editor checks and completes the spec with.';

  @override
  String get usageFooter =>
      '\n'
      'The schema has the tables, the columns and the relationships of the\n'
      'snapshot. init, pull, sync and generate write it too; commit it. It\n'
      'needs neither the server nor a key.';

  @override
  int run() {
    if (argResults!.flag('print')) {
      io.out.write(baseSpecSchema());
      return 0;
    }
    final file = editorSchemaPath(specPath);
    if (!writeEditorSchema(readSpec(), tellsHow: true)) {
      io.out.writeln('$file is up to date');
    }
    return 0;
  }
}

final class _Deploy extends _SpecCommand {
  _Deploy(super.io) {
    addEnvOption(
      help:
          'The environment of the spec whose server the functions go to. '
          'Only for a spec with `environments`, which needs it.',
    );
    argParser
      ..addMultiOption(
        'function',
        abbr: 'f',
        valueHelp: 'id',
        help:
            'Deploy only this function: an id of the spec, or '
            '`${FunctionSpec.reservedFunctionId}` for the sign-in function. '
            'Repeat it for several.',
      )
      ..addMultiOption(
        'env-file',
        valueHelp: 'path',
        help:
            'A file of `KEY=value` lines with the values of the variables of '
            '`env`. The environment of the process wins over it.',
      )
      ..addFlag(
        'dry-run',
        negatable: false,
        help: 'Show what would change on the server, and change nothing.',
      )
      ..addFlag(
        'force',
        negatable: false,
        help: 'Upload the code even when it did not change.',
      )
      ..addMultiOption(
        'delete',
        valueHelp: 'id',
        help:
            'Delete this function from the server instead of deploying: one '
            '`awgen` deployed and the spec no longer has. Repeat it for '
            'several.',
      )
      ..addFlag(
        'yes',
        abbr: 'y',
        negatable: false,
        help: 'With --delete: do not ask.',
      );
  }

  @override
  String get name => 'deploy';

  @override
  String get description =>
      'Create or update the functions of the spec on the server.';

  @override
  String get usageFooter =>
      '\n'
      'Deploys every function of the spec with `package`, but those with\n'
      '`deploy: false`, and the sign-in function when a provider of the spec\n'
      'signs in through it. Writes to the server. Needs the functions.read\n'
      'and functions.write scopes; --dry-run needs functions.read alone.\n'
      '\n'
      'With a `schema` in the spec it stops when the server lacks a table or\n'
      'a bucket of it that a function uses: `awgen apply` goes first. To look\n'
      'it needs tables.read and buckets.read.\n'
      '\n'
      'A function that is gone from the spec stays on the server and is named\n'
      'after the run. --delete deletes it with its deployments, variables and\n'
      'executions. `awgen rollback` goes back to an earlier deployment.';

  @override
  Future<int> run() async {
    final spec = readProjectSpec(specPath);
    final environment = environmentOf(
      spec,
      io.environment,
      selected: argResults!.option('env'),
    );
    final dryRun = argResults!.flag('dry-run');
    final toDelete = argResults!.multiOption('delete');
    if (toDelete.isNotEmpty) {
      if (argResults!.multiOption('function').isNotEmpty ||
          argResults!.flag('force')) {
        usageException('`--delete` deploys nothing: run it on its own.');
      }
      return _delete(toDelete, spec, environment, dryRun: dryRun);
    }
    if (argResults!.flag('yes')) {
      usageException('`--yes` goes with `--delete`.');
    }
    final own = [
      for (final function in spec.functionPackages)
        if (function.deploy != null) function,
    ];
    final hasAuth = functionProvidersOf(spec).isNotEmpty;
    final known = [
      for (final function in own) function.id,
      if (hasAuth) FunctionSpec.reservedFunctionId,
    ];
    final asked = argResults!.multiOption('function');
    for (final id in asked) {
      if (known.contains(id)) continue;
      throw GenerationException(
        spec.functionPackages.any((function) => function.id == id)
            ? 'Function `$id` has `deploy: false`.'
            : 'There is no function `$id` to deploy. Known: '
                  '${known.isEmpty ? 'none' : known.join(', ')}.',
        hint: didYouMean(id, known),
      );
    }
    bool chosen(String id) => asked.isEmpty || asked.contains(id);
    final functions = [
      for (final function in own)
        if (chosen(function.id)) function,
    ];
    final withAuth = hasAuth && chosen(FunctionSpec.reservedFunctionId);
    if (functions.isEmpty && !withAuth) {
      io.out.writeln(
        'Nothing to deploy: the spec has no function with `package` to '
        'deploy, and no provider signs in through the sign-in function.',
      );
      return 0;
    }
    final declared = {
      for (final function in functions)
        for (final variable in function.env) variable.key,
    };
    final values = <String, String>{
      for (final path in argResults!.multiOption('env-file'))
        ...readEnvFile(path),
      for (final MapEntry(:key, :value) in io.environment.entries)
        if (declared.contains(key)) key: value,
    };
    final server = functionServerFor(environment);
    final root = p.dirname(p.absolute(specPath));
    // Everything that can fail before the server is written to fails first.
    await checkServerRuns(functions, server, withAuth: withAuth);
    await _checkServerHas(functions, spec, environment);
    final plans = [
      for (final function in functions)
        await planFunction(
          function,
          directory: p.join(root, function.package!.directory),
          values: values,
          database: environment.database,
          server: server,
          force: argResults!.flag('force'),
        ),
    ];
    if (dryRun) {
      final lines = [
        if (withAuth) ...await checkAuthFunction(spec, server),
        for (final plan in plans) ...plan.lines,
      ];
      io.out.writeln(
        _sentence(
          environment,
          lines.isEmpty
              ? 'nothing to change: the functions are as the spec says'
              : 'deploy would change:',
        ),
      );
      io.out.writeAll([for (final line in lines) '  $line\n']);
      if (asked.isEmpty) await _tellUndeclared(spec, server);
      return 0;
    }
    if (withAuth) {
      (await deployAuthFunction(spec, server)).forEach(io.out.writeln);
    }
    for (final plan in plans) {
      (await applyFunctionPlan(plan, server)).forEach(io.out.writeln);
      if (plan.function.deploy!.execute.isEmpty &&
          plan.existing == null &&
          plan.function.routes.isNotEmpty) {
        io.out.writeln(
          'Function `${plan.function.id}` has no `deploy.execute`: only API '
          'keys can execute it. Give it `execute: [users]` for signed-in '
          'users.',
        );
      }
    }
    if (asked.isEmpty) await _tellUndeclared(spec, server);
    return 0;
  }

  /// Fails when the server of [environment] does not have a table or a
  /// bucket one of [functions] uses and the `schema` of [spec] describes:
  /// the code may well be generated before they are made.
  ///
  /// A key that may not look stops only the run of what the snapshot does
  /// not have either.
  Future<void> _checkServerHas(
    List<FunctionSpec> functions,
    ProjectSpec spec,
    ServerEnvironment environment,
  ) async {
    final schema = spec.schema;
    if (schema == null) return;
    final access = environment.access(
      purpose: 'look for the tables and the buckets of the functions',
      scopes: 'tables.read and buckets.read',
    );
    final source = HttpSchemaSource(
      endpoint: access.endpoint,
      project: access.project,
      database: environment.database ?? '',
      apiKey: access.apiKey,
    );
    final pending = notAppliedYet(spec, snapshotOf(spec));
    final uses = <String, ({Set<String> functions, bool isTable, String id})>{};
    for (final function in functions) {
      for (final (id, isTable) in [
        // Without a database the plan of the function says so.
        if (environment.database != null)
          for (final table in function.uses)
            if (schema.table(table.id) != null) (table.id, true),
        for (final bucket in function.usedBuckets)
          if (schema.bucket(bucket.id) != null) (bucket.id, false),
      ]) {
        uses
            .putIfAbsent(
              'the ${isTable ? 'table' : 'bucket'} `$id`',
              () => (functions: {}, isTable: isTable, id: id),
            )
            .functions
            .add(function.id);
      }
    }
    final absent = <String>[];
    final unknown = <String>[];
    final scopes = <String>{};
    for (final MapEntry(key: what, value: use) in uses.entries) {
      final line =
          '$what, used by '
          '${use.functions.map((id) => '`$id`').join(', ')}';
      try {
        final found = use.isTable
            ? await source.table(use.id)
            : await source.bucket(use.id);
        if (found == null) absent.add(line);
      } on ServerRefusal catch (refusal) {
        if (refusal.type == 'database_not_found') {
          absent.add(line);
        } else if (!refusal.isMissingScope) {
          rethrow;
        } else {
          scopes.add(use.isTable ? 'tables.read' : 'buckets.read');
          if (pending.contains(what)) unknown.add(line);
        }
      }
    }
    final env = switch (environment.name) {
      final name? => ' --env $name',
      null => '',
    };
    if (absent.isNotEmpty) {
      throw GenerationException(
        '${_sentence(environment, 'the server does not have:')}\n'
        '${absent.map((line) => '  $line\n').join()}'
        'Run `awgen apply$env` first. Nothing was deployed.',
      );
    }
    final key =
        'the key in ${environment.keyVariable} has no '
        '${scopes.join(' and no ')} scope';
    if (unknown.isNotEmpty) {
      throw GenerationException(
        '${_sentence(environment, 'the schema snapshot does not have:')}\n'
        '${unknown.map((line) => '  $line\n').join()}'
        'Whether the server does cannot be told: $key. Nothing was deployed.',
      );
    }
    if (scopes.isNotEmpty) {
      io.err.writeln(
        'Warning: ${environment.label}not checked whether the server has what '
        'the functions use: $key.',
      );
    }
  }

  Future<void> _tellUndeclared(ProjectSpec spec, FunctionServer server) async {
    final gone = await undeclaredFunctions(spec, server);
    if (gone.isEmpty) return;
    io.out.writeln(
      'Deployed by `awgen` before, and not in this spec: ${gone.join(', ')}. '
      'If no other spec deploys it, `awgen deploy --delete <id>` deletes it.',
    );
  }

  Future<int> _delete(
    List<String> ids,
    ProjectSpec spec,
    ServerEnvironment environment, {
    required bool dryRun,
  }) async {
    final server = functionServerFor(environment);
    final functions = await functionsToDelete(ids, spec, server);
    io.out
      ..writeln(
        _sentence(
          environment,
          'to delete, with the deployments, variables and executions:',
        ),
      )
      ..writeAll([
        for (final function in functions)
          '  ${function[r'$id']} (${function['name']})\n',
      ]);
    if (dryRun) return 0;
    if (!argResults!.flag('yes')) {
      if (io.ask == null) {
        throw const GenerationException(
          'There is no terminal to ask in: pass `--yes` to delete. Nothing '
          'was deleted.',
        );
      }
      if (!await isAgreed('This cannot be undone. Delete? [y/N] ')) {
        io.out.writeln('Nothing was deleted.');
        return 0;
      }
    }
    for (final function in functions) {
      final id = '${function[r'$id']}';
      await server.deleteFunction(id);
      io.out.writeln('Deleted the function $id');
    }
    return 0;
  }
}

final class _Rollback extends _SpecCommand {
  _Rollback(super.io) {
    addEnvOption(
      help:
          'The environment of the spec whose server to change. Only for a '
          'spec with `environments`, which needs it.',
    );
    argParser
      ..addOption(
        'function',
        abbr: 'f',
        valueHelp: 'id',
        help:
            'The function, an id of the spec. Can be left out when the spec '
            'deploys one.',
      )
      ..addOption(
        'to',
        valueHelp: 'deployment',
        help:
            'The id of the deployment to run. The one built before the '
            'active one when left out.',
      )
      ..addFlag(
        'dry-run',
        negatable: false,
        help: 'List the deployments, and change nothing.',
      )
      ..addFlag(
        'yes',
        abbr: 'y',
        negatable: false,
        help: 'Do not ask.',
      );
  }

  @override
  String get name => 'rollback';

  @override
  String get description =>
      'Run an earlier deployment of a function of the spec again.';

  @override
  String get usageFooter =>
      '\n'
      'The deployment runs with the variables it was built with. The settings\n'
      'and the scopes stay as they are. The next `awgen deploy` uploads the\n'
      'code of the package again.\n'
      '\n'
      'Writes to the server. Needs the functions.read and functions.write\n'
      'scopes; --dry-run needs functions.read alone.';

  @override
  Future<int> run() async {
    final options = argResults!;
    final spec = readProjectSpec(specPath);
    final environment = environmentOf(
      spec,
      io.environment,
      selected: options.option('env'),
    );
    final known = [
      for (final function in spec.functionPackages)
        if (function.deploy != null) function.id,
      if (functionProvidersOf(spec).isNotEmpty) authFunctionId,
    ];
    final asked = options.option('function');
    if (asked == null ? known.length != 1 : !known.contains(asked)) {
      throw GenerationException(
        '${asked == null ? 'Say which function with `--function <id>`' : 'The '
                  'spec does not deploy a function `$asked`'}. Known: '
        '${known.isEmpty ? 'none' : known.join(', ')}.',
        hint: asked == null ? null : didYouMean(asked, known),
      );
    }
    final id = asked ?? known.single;
    final server = functionServerFor(environment);
    final ready = await readyDeployments(id, server);
    io.out
      ..writeln(_sentence(environment, 'deployments of $id:'))
      ..writeAll([
        for (final deployment in ready)
          '  ${deployment.id}  ${deployment.createdAt}'
              '${deployment.isActive ? '  active' : ''}\n',
      ]);
    final target = rollbackTarget(id, ready, wanted: options.option('to'));
    if (options.flag('dry-run')) {
      io.out.writeln('Would run ${target.id}');
      return 0;
    }
    if (!options.flag('yes')) {
      if (io.ask == null) {
        throw const GenerationException(
          'There is no terminal to ask in: pass `--yes` to change the '
          'server. Nothing was changed.',
        );
      }
      if (!await isAgreed('Run ${target.id}? [y/N] ')) {
        io.out.writeln('Nothing was changed.');
        return 0;
      }
    }
    await server.activateDeployment(id, target.id);
    io.out.writeln(
      'Function $id runs ${target.id}. The next `awgen deploy` uploads the '
      'code of the package again.',
    );
    return 0;
  }
}

final class _Indexes extends _SpecCommand {
  _Indexes(super.io) {
    addEnvOption(
      help:
          'The environment of the spec whose server gets the indexes. Only '
          'for a spec with `environments`, which needs it.',
    );
    argParser.addFlag(
      'yes',
      abbr: 'y',
      negatable: false,
      help: 'Create them without asking.',
    );
  }

  @override
  String get name => 'indexes';

  @override
  String get description =>
      'Create the indexes the queries of the spec need on the server.';

  @override
  String get usageFooter =>
      '\n'
      'Compares the named queries and the aggregates of the spec with the\n'
      'indexes of the server, shows what is missing, asks, and creates it.\n'
      'Never changes or deletes an index that was there before.\n'
      'With a `schema` in the spec it writes nothing: `awgen apply` creates\n'
      'the indexes, and this command says which query each one is for.\n'
      '\n'
      'Writes to the server. Needs the tables.read, columns.read and\n'
      'indexes.write scopes; tables.write does instead of the last one.';

  @override
  Future<int> run() async {
    final spec = readProjectSpec(specPath);
    final environment = environmentOf(
      spec,
      io.environment,
      selected: argResults!.option('env'),
    );
    if (spec.tableIds.isEmpty) {
      io.out.writeln('Nothing to create: the spec has no tables.');
      return 0;
    }
    final source = sourceFor(
      environment,
      purpose: 'create indexes on the server',
      scopes: 'tables.read, columns.read and indexes.write',
    );
    final pulled = await pull(spec, source);
    if (pulled.missingTables.isNotEmpty) {
      throw GenerationException(
        '${environment.label}the server does not have '
        '${pulled.missingTables.map((id) => 'the table `$id`').join(', ')}, '
        'which the spec names. Nothing was created.',
      );
    }
    final problems = Problems();
    final needs = [
      for (final package in spec.querySpecs)
        ...?problems.guard(() => indexNeedsOf(package, pulled.snapshot)),
    ];
    problems.throwIfAny();
    if (spec.schema case final schema?) {
      return _report(environment, source, pulled.snapshot, schema, needs);
    }
    final file = snapshotFile(spec);
    final missing = missingIndexes(
      needs,
      pulled.snapshot,
      model: file.existsSync()
          ? Snapshot.fromJson(file.readAsStringSync())
          : null,
    );
    if (missing.isEmpty) {
      io.out.writeln(
        _sentence(
          environment,
          'nothing to create: the server has an index for every query that can '
          'use one',
        ),
      );
      return 0;
    }

    final plan = await IndexPlan.of(missing, source);
    final broken = [
      for (final (:server, :index) in plan.broken)
        '${index.tableId}: ${server.schema}: the server has it as '
            '`${server.key}`, with the status `${server.status}`'
            '${server.error.isEmpty ? '' : ' (${server.error})'}. Delete it '
            'in the console and run the command again.',
    ];
    if (plan.building.isNotEmpty) {
      io.out
        ..writeln(_sentence(environment, 'being built already:'))
        ..writeAll([
          for (final (:index, server: _) in plan.building) '  $index\n',
        ]);
    }
    if (plan.create.isNotEmpty) {
      io.out
        ..writeln(_sentence(environment, 'missing on the server:'))
        ..writeAll([for (final (:index, key: _) in plan.create) '  $index\n']);
      if (!await _isAgreed(plan.create.length, environment)) {
        io.out.writeln('Nothing was created.');
        return 0;
      }
    }
    final List<String> failures;
    var built = 0;
    try {
      failures = await buildIndexes(
        plan,
        source,
        onBuilt: (tableId, key, index) {
          built++;
          io.out.writeln('Built $tableId.$key: $index');
        },
      );
    } on ServerRefusal catch (refusal) {
      if (!refusal.isMissingScope) rethrow;
      throw GenerationException(
        [
          'The key has neither the indexes.write nor the tables.write scope. '
              'Nothing was created.',
          'Give ${environment.keyVariable} another key, or create them in '
              'the console:',
          for (final tableId in {
            for (final (:index, key: _) in plan.create) index.tableId,
          })
            '  ${consoleIndexes(
              endpoint: source.endpoint,
              project: source.project,
              database: source.database,
              tableId: tableId,
            )}',
        ].join('\n'),
      );
    }
    for (final failure in [...broken, ...failures]) {
      io.err.writeln('Failed: $failure');
    }
    // The snapshot is of one server: the others have to catch up with it.
    if (built > 0 && environment.name == spec.pullFrom) {
      io.out.writeln('Next: run `awgen sync` to take them into the snapshot.');
    }
    return broken.isEmpty && failures.isEmpty ? 0 : exitFailed;
  }

  /// Says what each index of the server is for, and which ones are missing.
  Future<int> _report(
    ServerEnvironment environment,
    HttpSchemaSource source,
    Snapshot snapshot,
    DeclaredSchema schema,
    List<IndexNeed> needs,
  ) async {
    final wanted = wantedNeeds(schema, needs);
    io.out.writeln(_sentence(environment, 'the indexes and their queries:'));
    for (final table in snapshot.tables) {
      for (final index in indexesOf(await source.table(table.id) ?? const {})) {
        final queries = {
          for (final need in needs)
            if (need.tableId == table.id && need.isServedBy(index.schema))
              need.query,
        };
        final isDeclared =
            schema
                .table(table.id)
                ?.indexes
                .any((own) => isSameIndex(index, own.schema, own.lengths)) ??
            false;
        io.out.writeln(
          '  ${table.id}: ${index.schema} (${index.key})\n'
          '    ${queries.isNotEmpty
              ? 'for ${queries.join(', ')}'
              : isDeclared
              ? 'in the schema, for no query'
              : 'for no query'}',
        );
      }
    }
    final missing = missingIndexes(wanted, snapshot);
    if (missing.isNotEmpty) {
      io.out
        ..writeln(_sentence(environment, 'missing on the server:'))
        ..writeAll([for (final index in missing) '  $index\n'])
        ..writeln('Run `awgen apply` to create them.');
    }
    return 0;
  }

  Future<bool> _isAgreed(int count, ServerEnvironment environment) async {
    if (argResults!.flag('yes')) return true;
    final ask = io.ask;
    if (ask == null) {
      throw const GenerationException(
        'There is no terminal to ask in: pass `--yes` to create them. Nothing '
        'was created.',
      );
    }
    final where = switch (environment.name) {
      final name? => ' in `$name`',
      null => '',
    };
    final answer = await ask(
      'Create ${count == 1 ? 'it' : 'these $count'}$where? [y/N] ',
    );
    return const {'y', 'yes'}.contains(answer?.trim().toLowerCase());
  }
}

final class _Apply extends _SpecCommand {
  _Apply(super.io) {
    addEnvOption(
      help:
          'The environment of the spec whose server to change. Only for a '
          'spec with `environments`, which needs it.',
    );
    argParser
      ..addFlag(
        'dry-run',
        negatable: false,
        help: 'Show what would change on the server, and change nothing.',
      )
      ..addFlag(
        'allow-delete',
        negatable: false,
        help:
            'Also make the changes that lose data, an index or a setting: '
            'delete what the spec does not have, and narrow a column.',
      )
      ..addOption(
        'only',
        allowed: const ['schema', 'settings'],
        help: 'Look at this part of the spec alone.',
      )
      ..addFlag(
        'send-secrets',
        negatable: false,
        help:
            'Send every secret of the settings, to replace the ones the '
            'server has: it does not tell whether they differ.',
      )
      ..addFlag(
        'allow-breaking',
        negatable: false,
        help:
            'Do not ask about the changes marked `!`. Needed for them with '
            '--yes.',
      )
      ..addFlag(
        'yes',
        abbr: 'y',
        negatable: false,
        help: 'Change the server without asking.',
      );
  }

  @override
  String get name => 'apply';

  @override
  String get description =>
      'Make the databases, the buckets and the settings of the project what '
      'the spec says.';

  @override
  String get usageFooter =>
      '\n'
      'Compares the `schema` and the `settings` of the spec with the server,\n'
      'shows what is to change, asks, and changes it. Creates the indexes the\n'
      'queries of the spec need too.\n'
      '\n'
      'Never touches a table, a bucket or a vector collection the schema does\n'
      'not have, and never makes a column anew: what the server cannot change\n'
      'in place is told and left alone. A vector collection with another\n'
      '`dimension` is made anew, empty, only with --allow-delete.\n'
      '\n'
      'Secrets of the settings come from variables, are never shown, and are\n'
      'sent with another change of the same thing, or with --send-secrets.\n'
      '\n'
      '`!` marks what a client in use may not survive.\n'
      '\n'
      'Writes to the server. Needs the scopes databases, tables, columns and\n'
      'indexes, and buckets for a schema with them, each with .read and\n'
      '.write; rows.read to look for rows without a value. Vector collections\n'
      'need vectorsdb, vectorsdb.collections and vectorsdb.indexes. Each\n'
      'section of the settings needs its own, such as project or webhooks.';

  @override
  Future<int> run() async {
    final options = argResults!;
    final spec = readSpec();
    final only = options.option('only');
    final schema = only == 'settings' ? null : spec.schema;
    final settings = only == 'schema' ? null : spec.settings;
    if (schema == null && settings == null) {
      throw GenerationException(
        switch (only) {
          null =>
            'The spec has no `schema` and no `settings`, so there is nothing '
                'to apply. `awgen pull --schema` and `awgen pull --settings` '
                'write them from what the server has.',
          _ =>
            'The spec has no `$only`, so there is nothing to apply. `awgen '
                'pull --$only` writes it from what the server has.',
        },
      );
    }
    if (settings == null && options.flag('send-secrets')) {
      usageException('`--send-secrets` goes with `settings` in the spec.');
    }
    final environment = environmentOf(
      spec,
      io.environment,
      selected: options.option('env'),
    );
    final api = apiFor(
      environment,
      purpose: 'change the server',
      scopes: schema == null
          ? 'project.read, project.write and the ones of each section of the '
                'settings'
          : _scopesOf(schema),
    );
    lineOf(await api.version());
    final planned = schema == null
        ? null
        : await _planSchema(spec, schema, environment);
    final project = settings == null
        ? null
        : await planSettings(
            settings,
            api,
            environment: environment.name,
            variables: io.environment,
            sendSecrets: options.flag('send-secrets'),
            isLookOnly: options.flag('dry-run'),
          );
    final steps = <ServerStep>[...?planned?.steps, ...?project?.steps];
    project?.notes.forEach(io.out.writeln);
    if (steps.isEmpty) {
      io.out.writeln(
        _sentence(
          environment,
          'nothing to change: the server is what the spec says',
        ),
      );
      return 0;
    }
    final allowed = options.flag('allow-delete');
    final made = [
      for (final step in steps)
        if (step.hold == Hold.none || (allowed && step.hold == Hold.loses))
          step,
    ];
    final losing = [
      for (final step in steps)
        if (!allowed && step.hold == Hold.loses) step,
    ];
    final byHand = [
      for (final step in steps)
        if (step.hold == Hold.never) step,
    ];
    void tell(String title, List<ServerStep> steps) {
      if (steps.isEmpty) return;
      io.out
        ..writeln(title)
        ..writeAll([
          for (final step in steps)
            '  ${step.breaksClient && step.hold != Hold.never ? '!' : ' '} '
                '$step\n',
        ]);
    }

    tell(_sentence(environment, 'to change:'), made);
    tell('Only with `--allow-delete`, because something is lost:', [
      ...losing,
    ]);
    tell('Not done by `awgen apply`:', byHand);
    final breaking = made.where((step) => step.breaksClient).length;
    if (breaking > 0) {
      io.out.writeln(
        '`!` marks what a client in use may not survive.',
      );
    }
    // What is left for a person is not done, whatever else is.
    final code = byHand.isEmpty ? 0 : exitFailed;
    if (options.flag('dry-run')) return 0;
    if (made.isEmpty) {
      io.out.writeln('Nothing was changed.');
      return code;
    }
    final unset = {
      for (final step in made)
        if (step is SettingsStep) ...step.missing,
    };
    if (unset.isNotEmpty) {
      throw GenerationException(
        'These changes need secrets from variables that are not set: '
        '${unset.join(', ')}. Nothing was changed.',
      );
    }
    if (!await _isAgreed(made.length, breaking, environment)) {
      io.out.writeln('Nothing was changed.');
      return 0;
    }
    final List<String> failures;
    try {
      void tellDone(ServerStep step) => io.out.writeln('Done: $step');
      failures = [
        if (planned != null)
          ...await applySchema(
            made.whereType<SchemaStep>().toList(),
            planned.state,
            planned.source,
            onDone: tellDone,
          ),
        if (project != null)
          ...await applySettings(
            made.whereType<SettingsStep>().toList(),
            api,
            onDone: tellDone,
          ),
      ];
    } on ServerRefusal catch (refusal) {
      if (!refusal.isMissingScope) rethrow;
      throw GenerationException(
        '${refusal.message}\n'
        'The key in ${environment.keyVariable} lacks a scope. What is listed '
        'as done is done: give it the scope and run the command again.',
      );
    }
    for (final failure in failures) {
      io.err.writeln('Failed: $failure');
    }
    if (made.any((step) => step is SchemaStep) &&
        environment.name == spec.pullFrom) {
      try {
        await pullSnapshot();
        io.out.writeln('Next: run `awgen generate`.');
      } on GenerationException catch (error) {
        io.err.writeln(
          'Warning: the snapshot was not updated: ${error.message}',
        );
      }
    }
    return failures.isEmpty ? code : exitFailed;
  }

  static String _scopesOf(DeclaredSchema schema) => schema.vectors.isEmpty
      ? 'databases, tables, columns, indexes and buckets, read and write,'
      : 'databases, tables, columns, indexes, buckets, vectorsdb, '
            'vectorsdb.collections and vectorsdb.indexes, read and write,';

  Future<({HttpSchemaSource source, ServerState state, List<SchemaStep> steps})>
  _planSchema(
    ProjectSpec spec,
    DeclaredSchema schema,
    ServerEnvironment environment,
  ) async {
    final source = sourceFor(
      environment,
      purpose: 'change the server',
      scopes: _scopesOf(schema),
    );
    final snapshot = snapshotOf(spec);
    final state = await stateFor(spec, schema, source);
    final steps = await checkRows(
      planSchema(
        schema,
        state,
        databaseId: source.database,
        needs: needsAfter(spec, schema, state, snapshot),
        snapshot: snapshot,
      ),
      source,
    );
    return (source: source, state: state, steps: steps);
  }

  Future<bool> _isAgreed(
    int count,
    int breaking,
    ServerEnvironment environment,
  ) async {
    final isAsked = !argResults!.flag('yes');
    final isBreakingAsked = breaking > 0 && !argResults!.flag('allow-breaking');
    if (!isAsked) {
      if (!isBreakingAsked) return true;
      throw const GenerationException(
        'Some of the changes are marked `!`: a client in use may not '
        'survive them. Pass `--allow-breaking` with `--yes` '
        'to make them. Nothing was changed.',
      );
    }
    if (io.ask == null) {
      throw const GenerationException(
        'There is no terminal to ask in: pass `--yes` to change the server. '
        'Nothing was changed.',
      );
    }
    final where = switch (environment.name) {
      final name? => ' in `$name`',
      null => '',
    };
    if (!await isAgreed(
      'Make ${count == 1 ? 'this change' : 'these $count changes'}$where? '
      '[y/N] ',
    )) {
      return false;
    }
    return !isBreakingAsked ||
        await isAgreed(
          '$breaking of them may break the clients in use. Make '
          '${breaking == 1 ? 'it' : 'them'} anyway? [y/N] ',
        );
  }
}

final class _DoctorCommand extends _SpecCommand {
  _DoctorCommand(super.io) {
    addEnvOption(
      help:
          'The environment to ask. All of them when left out, for a spec '
          'with `environments`.',
    );
    argParser.addFlag(
      'offline',
      negatable: false,
      help: 'Ask no server.',
    );
  }

  @override
  String get name => 'doctor';

  @override
  String get description =>
      'Look at the spec, the tools, the packages and the key, and tell what '
      'is not in order.';

  @override
  String get usageFooter =>
      '\n'
      'Changes nothing, here and on the server, and never prints a key.\n'
      'Marks: ✓ in order, ✗ not in order, ! worth knowing, - not looked at\n'
      'or not needed. The exit code is 1 when there is a ✗.\n'
      '\n'
      'The scopes of a key are read from the list of keys when it has\n'
      'keys.read. Of another key the scopes to read are tried, and the ones\n'
      'to write cannot be told.';

  @override
  Future<int> run() async {
    final isFine =
        await Doctor(
          specPath: specPath,
          environment: io.environment,
          run: io.run,
          out: io.out,
          color: io.color,
        ).examine(
          selected: argResults!.option('env'),
          isOffline: argResults!.flag('offline'),
        );
    return isFine ? 0 : exitDiffers;
  }
}

final class _Audit extends Command<int> {
  _Audit(this.io) {
    argParser.addOption(
      'draft',
      valueHelp: 'path',
      help:
          'Also write a first spec, in YAML, with the tables, the buckets and '
          'the operations that were found. A file that is there is not '
          'touched.',
    );
  }

  final _Io io;

  @override
  String get name => 'audit';

  @override
  String get description =>
      'Find the calls of the Appwrite SDK in an application and tell which '
      'of them the generated clients cover.';

  @override
  String get invocation => 'awgen audit [directory]';

  @override
  String get usageFooter =>
      '\n'
      'Looks at every package in the directory, the current one when left\n'
      'out, except its tests and generated code. Needs no spec, no key and no\n'
      'server, but the packages have to be resolved by `pub get`.\n'
      '\n'
      'Marks: ✓ covered, ! covered with a caveat, ✗ not covered. The exit\n'
      'code is 1 when there is a ✗.';

  @override
  void printUsage() => io.out.writeln(usage);

  @override
  Future<int> run() async {
    final rest = argResults!.rest;
    if (rest.length > 1) usageException('Name one directory.');
    final draft = switch (argResults!.option('draft')) {
      final path? => File(path),
      null => null,
    };
    if (draft != null && p.extension(draft.path).toLowerCase() == '.json') {
      usageException(
        'The draft is YAML: what is left to decide is in its comments, and '
        'JSON has none. Name a `.yaml` file in `--draft`.',
      );
    }
    if (draft != null && draft.existsSync()) {
      throw GenerationException(
        '${draft.path} is there already, and a draft does not replace it. '
        'Name another file in `--draft`.',
      );
    }
    final found = await audit(rest.firstOrNull ?? '.');
    final report = AuditReport(found, color: io.color)..write(io.out);
    if (draft != null) {
      draft.writeAsStringSync(
        draftSpec(found, editorComment: editorSchemaComment(draft.path)),
      );
      io.out.writeln('Wrote ${draft.path}');
    }
    return report.isFine ? 0 : exitDiffers;
  }
}
