// The messages are long sentences split over lines.
// ignore_for_file: no_adjacent_strings_in_list

import 'dart:io';

import 'package:appwrite_typed_gen/src/deploy.dart';
import 'package:appwrite_typed_gen/src/deploy/functions.dart';
import 'package:appwrite_typed_gen/src/environment.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/index_builder.dart';
import 'package:appwrite_typed_gen/src/indexes.dart';
import 'package:appwrite_typed_gen/src/init.dart';
import 'package:appwrite_typed_gen/src/preview.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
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
/// ask: no command waits for an answer then.
Future<int> runAwgen(
  List<String> arguments, {
  required StringSink out,
  required StringSink err,
  Map<String, String> environment = const {},
  bool color = false,
  bool colorOut = false,
  Ask? ask,
}) async {
  final runner = _Runner(_Io(out, err, environment, ask, color: colorOut));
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
    this.ask, {
    required this.color,
  });

  final StringSink out;
  final StringSink err;
  final Map<String, String> environment;
  final Ask? ask;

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
    addCommand(_Indexes(_io));
    addCommand(_Deploy(_io));
  }

  final _Io _io;

  @override
  String get usageFooter =>
      '\n'
      'init, pull, check, sync, indexes and deploy read the API key from\n'
      'APPWRITE_API_KEY; init asks for it when it is not set.\n'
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
      'snapshot, or generate --check one between the packages and the spec; '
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
        'Nothing to pull: the spec has no tables, no buckets and no vector '
        'collections, so it needs no snapshot.',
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
      for (final path in pulled.missingVectors) 'the vector collection `$path`',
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

  /// Warns about the indexes the queries lack, or fails with `--strict`.
  void tellMissingIndexes(List<MissingIndex> missing) {
    final text =
        'the snapshot has no index for some queries, so the server looks '
        'through the whole table for them:\n'
        '${missing.map((index) => '  $index\n').join()}'
        'Run `awgen indexes` to create them, then `awgen sync`.';
    if (argResults!.flag('strict')) {
      throw GenerationException(
        'With `--strict`: $text\nNothing was generated.',
      );
    }
    io.err.writeln('Warning: $text');
  }

  /// Writes the packages and, with `--build`, builds each. Returns the exit
  /// code.
  Future<int> generatePackages() async {
    final build = argResults!.flag('build');
    final only = argResults!.options.contains('only')
        ? argResults!.multiOption('only')
        : const <String>[];
    for (final MapEntry(key: output, value: package) in generateToDisk(
      specPath,
      onMissingIndexes: tellMissingIndexes,
      keepModels: !build,
      only: only.isEmpty ? null : only.toSet(),
    ).entries) {
      io.out.writeln('Generated $output');
      if (!build) continue;
      for (final command in package.build) {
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
          if (command.contains('pub')) {
            io.err.writeln(
              'If pub cannot find appwrite_typed, appwrite_typed_server or '
              'appwrite_functions_router, they are not on pub.dev yet: in '
              '$output/pubspec.yaml take them by `path:` or `git:`, then run '
              '`awgen generate` again. The generator does not rewrite that '
              'file.',
            );
          }
          return result.exitCode;
        }
      }
    }
    return 0;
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

    final checkout = await findCheckout();
    final content = FirstSpec(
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
      schemaPath: checkout == null ? null : _relative(checkout.schema, root),
    ).toYaml();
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
      'pubspec.yaml of each package once, taking appwrite_typed from '
      'pub.dev; until it is there, take it by `path:` or `git:`. `pull`, '
      '`check` and `sync` read the key from APPWRITE_API_KEY.',
    );
    return 0;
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

  /// [path] as the spec in [root] writes it: relative to it, unless the two
  /// have nothing in common but the root of the disk.
  static String _relative(String path, String root) {
    final relative = p.split(p.relative(path, from: root));
    final ups = relative.takeWhile((part) => part == '..').length;
    return p.posix.joinAll(
      ups > 0 && ups == p.split(root).length - 1 ? p.split(path) : relative,
    );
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
    final hasAuth = functionProvidersOf(spec).isNotEmpty;
    final deployed = [
      for (final function in spec.functionPackages)
        if (function.deploy != null) function,
    ];
    final hasFunction = hasAuth || deployed.isNotEmpty;
    if (!hasSchema(spec) && !hasFunction) {
      io.out.writeln(
        'Nothing to check: the spec has no tables, no buckets, no function '
        'to deploy and no provider that signs in through the function.',
      );
      return 0;
    }
    // Values only the process has: a secret left out of CI is not checked.
    final values = {
      for (final function in deployed)
        for (final variable in function.env)
          variable.key: ?io.environment[variable.key],
    };
    final root = p.dirname(p.absolute(specPath));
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
        function = [
          if (hasAuth)
            ...await checkAuthFunction(spec, functionServerFor(environment)),
          for (final own in deployed)
            ...(await planFunction(
              own,
              directory: p.join(root, own.package!.directory),
              values: values,
              database: environment.database,
              server: functionServerFor(environment),
              requireValues: false,
            )).lines,
        ];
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
      if (hasSchema(spec)) {
        final outside = await outsideOf(spec, sourceFor(environment));
        for (final (what, ids) in [
          ('tables', outside.tables),
          ('buckets', outside.buckets),
        ]) {
          if (ids.isEmpty) continue;
          io.out.writeln(
            _sentence(
              environment,
              '$what of the server that are not in the spec: '
              '${ids.join(', ')}',
            ),
          );
        }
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
              '`awgen indexes --env <name>` creates the indexes the queries '
              'need, `awgen deploy --env <name>` is for the function.',
      });
    }
    if (failed) return exitFailed;
    return (argResults!.flag('breaking') ? breaks : differs) ? exitDiffers : 0;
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
    if (isCheck || argResults!.flag('dry-run')) {
      return _preview(isCheck: isCheck);
    }
    if (argResults!.flag('diff')) {
      usageException('`--diff` goes with `--dry-run` or `--check`.');
    }
    return generatePackages();
  }

  /// Prints what a run would change. Returns the exit code.
  int _preview({required bool isCheck}) {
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
    if (changes.isEmpty) {
      io.out.writeln('Nothing to change: the packages match the spec');
      return 0;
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
      'The packages are not what this awgen makes of the spec and the '
      'snapshot. Run `awgen generate` and commit the result. A change made '
      'by hand in a generated file is lost then: make it in the spec.',
    );
    return exitDiffers;
  }
}

final class _Sync extends _SpecCommand {
  _Sync(super.io) {
    addDataFlag();
    addBuildFlag();
    addStrictFlag();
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
      'and functions.write scopes; --dry-run needs functions.read alone.';

  @override
  Future<int> run() async {
    final spec = readProjectSpec(specPath);
    final environment = environmentOf(
      spec,
      io.environment,
      selected: argResults!.option('env'),
    );
    final dryRun = argResults!.flag('dry-run');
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
      return 0;
    }
    if (withAuth) {
      (await deployAuthFunction(spec, server)).forEach(io.out.writeln);
    }
    for (final plan in plans) {
      (await applyFunctionPlan(plan, server)).forEach(io.out.writeln);
      if (plan.function.deploy!.execute.isEmpty && plan.existing == null) {
        io.out.writeln(
          'Function `${plan.function.id}` has no `deploy.execute`: only API '
          'keys can execute it. Give it `execute: [users]` for signed-in '
          'users.',
        );
      }
    }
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
