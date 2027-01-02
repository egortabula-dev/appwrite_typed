import 'dart:io';

import 'package:appwrite_typed_gen/src/delivery.dart';
import 'package:appwrite_typed_gen/src/editor_schema.dart';
import 'package:appwrite_typed_gen/src/environment.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/ir.dart' show checkLineOfSnapshot;
import 'package:appwrite_typed_gen/src/key_rights.dart';
import 'package:appwrite_typed_gen/src/package_builder.dart';
import 'package:appwrite_typed_gen/src/package_writer.dart';
import 'package:appwrite_typed_gen/src/pending.dart';
import 'package:appwrite_typed_gen/src/preview.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:appwrite_typed_gen/src/toolchain.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:yaml/yaml.dart';

/// Looks at everything awgen works with and tells what is not in order. It
/// changes nothing.
final class Doctor {
  /// A [Doctor] of the spec at [specPath], which prints to [out].
  Doctor({
    required this.specPath,
    required this.environment,
    required this.run,
    required this.out,
    required this.color,
  });

  /// The path of the spec.
  final String specPath;

  /// The variables of the process.
  final Map<String, String> environment;

  /// Runs Flutter, Dart and git.
  final RunCommand run;

  /// Where the report goes.
  final StringSink out;

  /// Whether [out] may be in color.
  final bool color;

  var _isFine = true;

  String get _root => p.dirname(p.absolute(specPath));

  void _heading(String text) =>
      out.writeln('\n${color ? Ink.bold(text) : text}');

  void _line(String mark, Ink? ink, String text) => out.writeln(
    '  ${color && ink != null ? ink(mark) : mark} '
    '${text.trimRight().replaceAll('\n', '\n    ')}',
  );

  void _good(String text) => _line('✓', Ink.green, text);

  void _note(String text) => _line('!', Ink.yellow, text);

  void _skip(String text) => _line('-', null, text);

  void _bad(String text) {
    _isFine = false;
    _line('✗', Ink.red, text);
  }

  void _problems(GenerationException error) {
    for (final problem in error.problems) {
      _bad(renderProblems([problem]));
    }
  }

  /// Prints the report. [selected] is the environment to ask alone; with
  /// [isOffline] no server is asked. Returns whether everything is in order.
  Future<bool> examine({String? selected, bool isOffline = false}) async {
    out.writeln(
      [
        'awgen $generatorVersion, Appwrite $appwriteServerVersion',
        if (checkoutOfAwgen() case final packages?)
          ', from ${p.dirname(packages)}',
      ].join(),
    );
    final spec = _spec();
    if (spec == null) return false;
    // A wrong `--env` is a wrong command line, not something to report.
    final servers = checkedEnvironmentsOf(
      spec,
      environment,
      selected: selected,
    );
    await _tools(spec);
    final hasSnapshot = await _snapshot(spec);
    _packages(hasSnapshot: hasSnapshot);
    for (final server in servers) {
      await _server(spec, server, isOffline: isOffline);
    }
    return _isFine;
  }

  ProjectSpec? _spec() {
    _heading('Spec');
    final name = p.basename(specPath);
    final file = File(specPath);
    if (!file.existsSync()) {
      _bad('there is no $specPath: run `awgen init`, or give `--spec`');
      return null;
    }
    final ProjectSpec spec;
    try {
      spec = readProjectSpec(specPath);
    } on GenerationException catch (error) {
      _problems(error);
      return null;
    }
    _good('$name reads');
    for (final note in spec.notes) {
      _note(renderProblems([note]));
    }
    switch (spec.awgen) {
      case final allowed?:
        _good('awgen: $allowed allows $generatorVersion');
      case null:
        _skip(
          'no `awgen`: any version may run. `awgen: ^$generatorVersion` '
          'keeps everybody on this one',
        );
    }
    if (!namesEditorSchema(file.readAsStringSync())) {
      _note(
        'no hints in the editor: put `${editorSchemaComment(specPath)}` on '
        'the first line',
      );
    }
    return spec;
  }

  void _editorSchema(ProjectSpec spec, Snapshot? snapshot) {
    final file = File(editorSchemaPath(specPath));
    final name = p.basename(file.path);
    if (!file.existsSync()) {
      _bad('no $name, the schema for the editor: run `awgen schema`');
    } else if (file.readAsStringSync() != editorSchemaOf(spec, snapshot)) {
      _bad('$name is not of this spec and snapshot: run `awgen schema`');
    } else {
      _good('$name is up to date');
    }
  }

  /// The directories of the packages of [spec], and whether each is for
  /// Flutter.
  Map<String, bool> _outputs(ProjectSpec spec) => {
    for (final package in spec.packages) ...{
      p.normalize(p.join(_root, package.directory)): !package.target.isServer,
      for (final function in package.functions)
        if (function.package case final served?)
          p.normalize(p.join(_root, served.directory)): false,
    },
  };

  Future<void> _tools(ProjectSpec spec) async {
    _heading('Tools');
    // The packages of one toolchain are told of once.
    final found = <String, Toolchain>{};
    final forFlutter = <String>{};
    final told = <String>{};
    for (final MapEntry(key: output, value: isFlutter) in _outputs(
      spec,
    ).entries) {
      try {
        final tools = Toolchain.of(output, environment);
        found[tools.origin] = tools;
        if (isFlutter) forFlutter.add(tools.origin);
      } on GenerationException catch (error) {
        if (told.add(error.message)) _problems(error);
      }
    }
    for (final tools in found.values) {
      final needsFlutter = forFlutter.contains(tools.origin);
      if (needsFlutter) await _tool(tools, 'flutter', null);
      await _tool(tools, 'dart', Version(3, needsFlutter ? 12 : 8, 0));
    }
  }

  /// Runs [name] of [tools] for its version, which is to be [floor] or
  /// newer.
  Future<void> _tool(Toolchain tools, String name, Version? floor) async {
    final title = '${name[0].toUpperCase()}${name.substring(1)}';
    final command = tools([name, '--version']);
    final ProcessResult result;
    try {
      result = await run(command, _root);
    } on ProcessException catch (error) {
      _bad('cannot run `${command.first}`: ${error.message}');
      return;
    }
    final found = RegExp(
      '$title (?:SDK version: )?'
      r'(\d+\.\d+\.\d+\S*)',
    ).firstMatch('${result.stdout}\n${result.stderr}');
    if (result.exitCode != 0 || found == null) {
      _bad('`${command.join(' ')}` did not tell its version');
      return;
    }
    final text = '$title ${found[1]} from ${tools.origin}';
    if (floor != null && Version.parse(found[1]!) < floor) {
      _bad('$text: the packages need $floor or newer');
    } else {
      _good(text);
    }
  }

  /// Whether the packages can be generated as far as the snapshot goes.
  Future<bool> _snapshot(ProjectSpec spec) async {
    _heading('Snapshot');
    final needed =
        spec.tableIds.isNotEmpty ||
        spec.bucketIds.isNotEmpty ||
        spec.vectorCollections.isNotEmpty;
    final file = File(p.join(_root, spec.snapshot));
    void tellPending(Snapshot? snapshot) {
      final pending = notAppliedYet(spec, snapshot);
      if (pending.isEmpty) return;
      _note(
        'generated from the `schema`, not in the snapshot: '
        '${pending.join(', ')}. `awgen apply` makes what the server lacks',
      );
    }

    if (!file.existsSync()) {
      if (needsSnapshot(spec, null)) {
        _bad('no ${spec.snapshot}: run `awgen pull`');
      } else if (needed) {
        _skip('no ${spec.snapshot} yet');
        tellPending(null);
        _editorSchema(spec, null);
        return true;
      } else {
        _skip('none, and the spec needs none');
        _editorSchema(spec, null);
      }
      return !needed;
    }
    final Snapshot snapshot;
    try {
      snapshot = Snapshot.fromJson(file.readAsStringSync());
      checkLineOfSnapshot(spec.packages.first, snapshot);
    } on GenerationException catch (error) {
      _problems(error);
      return false;
    }
    _good(
      '${spec.snapshot}, Appwrite ${snapshot.appwrite}, last changed '
      '${await _age(file)}',
    );
    tellPending(snapshot);
    _editorSchema(spec, snapshot);
    return true;
  }

  /// When [file] was last changed: by git, which a fresh clone does not
  /// make new, or by the disk.
  Future<String> _age(File file) async {
    Future<String?> git(List<String> arguments) async {
      try {
        final result = await run([
          'git',
          ...arguments,
          '--',
          file.path,
        ], _root);
        return result.exitCode == 0 ? '${result.stdout}'.trim() : null;
      } on ProcessException {
        return null;
      }
    }

    var changed = file.lastModifiedSync();
    if (await git(const ['status', '--porcelain']) == '') {
      final seconds = int.tryParse(
        await git(const ['log', '-1', '--format=%ct']) ?? '',
      );
      if (seconds != null) {
        changed = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
      }
    }
    return switch (DateTime.now().difference(changed).inDays) {
      <= 0 => 'today',
      1 => 'yesterday',
      final days => '$days days ago',
    };
  }

  void _packages({required bool hasSnapshot}) {
    _heading('Packages');
    if (!hasSnapshot) {
      _skip('not looked at without a snapshot');
      return;
    }
    final Map<String, GeneratedPackage> packages;
    try {
      packages = generateProject(specPath);
    } on GenerationException catch (error) {
      _problems(error);
      return;
    }
    for (final MapEntry(key: output, value: package) in packages.entries) {
      final name = p.posix.joinAll(p.split(p.relative(output, from: _root)));
      if (!File(p.join(output, 'pubspec.yaml')).existsSync()) {
        _bad('$name: not generated yet: run `awgen generate`');
        continue;
      }
      final changes = changesOf(
        output,
        package.files,
        scaffold: package.scaffold,
        owned: package.owned,
      ).length;
      final mappers = missingMappers(output, package).length;
      final wrong = [
        if (changes > 0)
          [
            '$changes file${changes == 1 ? ' differs' : 's differ'}',
            'from the spec',
          ].join(' '),
        if (mappers > 0) '$mappers `.mapper.dart` not built',
      ];
      if (wrong.isNotEmpty) {
        _bad('$name: ${wrong.join(', ')}: run `awgen generate`');
      }
      _sdkOf(name, output, isFine: wrong.isEmpty);
    }
  }

  /// Tells whether the package [name] at [output] is resolved with the SDK
  /// its code is written for.
  void _sdkOf(String name, String output, {required bool isFine}) {
    final pubspec = loadYaml(
      File(p.join(output, 'pubspec.yaml')).readAsStringSync(),
    );
    final direct = (pubspec as YamlMap)['dependencies'] as YamlMap?;
    final sdk = {
      'appwrite': appwriteSdkVersion,
      'dart_appwrite': dartAppwriteSdkVersion,
    }.entries.where((sdk) => direct?.containsKey(sdk.key) ?? false).firstOrNull;
    if (sdk == null) {
      if (isFine) _good('$name: as the spec says');
      return;
    }
    final lock = File(p.join(workspaceOf(output) ?? output, 'pubspec.lock'));
    if (!lock.existsSync()) {
      _note(
        '$name: ${isFine ? 'as the spec says, but ' : ''}no pubspec.lock to '
        'look up the version of `${sdk.key}` in',
      );
      return;
    }
    final have = switch (loadYaml(lock.readAsStringSync())) {
      {'packages': final YamlMap packages} => switch (packages[sdk.key]) {
        {'version': final String version} => version,
        _ => null,
      },
      _ => null,
    };
    if (have != sdk.value) {
      _bad(
        '$name: `${sdk.key}` is ${have ?? 'not in pubspec.lock'}, and the '
        'code is written for ${sdk.value}',
      );
    } else if (isFine) {
      _good('$name: as the spec says, ${sdk.key} $have');
    }
  }

  Future<void> _server(
    ProjectSpec spec,
    ServerEnvironment server, {
    required bool isOffline,
  }) async {
    _heading(['Server', ?server.name].join(' '));
    final rights = rightsFor(spec, server.name);
    final endpoint = server.endpoint;
    if (endpoint == null) {
      const text =
          'the spec names no `endpoint`, and APPWRITE_ENDPOINT is '
          'not set';
      rights.isEmpty ? _skip(text) : _note(text);
      return;
    }
    if (isOffline) {
      _skip('$endpoint: not asked, `--offline`');
      return;
    }
    final api = AppwriteApi(
      endpoint: endpoint,
      project: server.project,
      apiKey: server.apiKey,
    );
    try {
      final version = await api.version();
      lineOf(version);
      _good('$endpoint runs Appwrite $version');
      if (server.project == null) {
        _note('no `project`, so the key is not tried');
        return;
      }
      if (server.apiKey == null) {
        _note('${server.keyVariable} is not set, so the key is not tried');
        return;
      }
      try {
        await api.get('/project');
      } on ServerRefusal catch (refusal) {
        if (!refusal.isMissingScope) rethrow;
      }
      _good('the key in ${server.keyVariable} is accepted');
      final key = await KeyRights.of(api, database: server.database);
      for (final (:command, :scopes) in rights) {
        await _command(key, command, scopes);
      }
    } on GenerationException catch (error) {
      _problems(error);
    }
  }

  Future<void> _command(
    KeyRights key,
    String command,
    Set<String> scopes,
  ) async {
    final lacking = <String>[];
    final unknown = <String>[];
    for (final scope in scopes) {
      switch (await key.has(scope)) {
        case false:
          lacking.add(scope);
        case null:
          unknown.add(scope);
        case true:
          break;
      }
    }
    if (lacking.isNotEmpty) {
      _bad('$command: the key lacks ${lacking.join(', ')}');
    }
    if (unknown.isNotEmpty) {
      _note(
        '$command: cannot tell whether the key has ${unknown.join(', ')}: '
        'with `keys.read` it could look',
      );
    }
    if (lacking.isEmpty && unknown.isEmpty) {
      _good('$command: the key has the scopes');
    }
  }
}
