import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:appwrite_typed_gen/src/deploy.dart';
import 'package:appwrite_typed_gen/src/deploy/bundle.dart';
import 'package:appwrite_typed_gen/src/emit/function_package.dart'
    show databaseVariable;
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:crypto/crypto.dart';

/// The variable that holds the version of the code of a deployed function
/// and the id of the deployment it was built into.
const versionVariable = 'APPWRITE_TYPED_VERSION';

/// The variable that holds the fingerprints of the secret variables of a
/// function, which the server does not give back.
const secretsVariable = 'APPWRITE_TYPED_SECRETS';

/// What [versionVariable] holds while a deployment is being built: a build
/// that fails leaves it so, and the next run deploys again.
const pendingVersion = 'pending';

/// The settings of a function the server keeps, which the spec does not
/// describe: an update sends them back as they are.
const _keptSettings = [
  'installationId',
  'providerRepositoryId',
  'providerBranch',
  'providerSilentMode',
  'providerRootDirectory',
  'specification',
  'buildSpecification',
  'runtimeSpecification',
  'deploymentRetention',
];

/// The values of the variables written in the dotenv file at [path]:
/// `KEY=value` lines, `#` comments, and values in quotes.
Map<String, String> readEnvFile(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    throw GenerationException('There is no file $path.');
  }
  final values = <String, String>{};
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i].trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    if (line.startsWith('export ')) line = line.substring(7).trimLeft();
    final equals = line.indexOf('=');
    if (equals <= 0) {
      throw GenerationException(
        '$path, line ${i + 1}: a line is `KEY=value`.',
      );
    }
    final key = line.substring(0, equals).trim();
    var value = line.substring(equals + 1).trim();
    if (value.length >= 2 &&
        (value.startsWith('"') && value.endsWith('"') ||
            value.startsWith("'") && value.endsWith("'"))) {
      value = value.substring(1, value.length - 1);
    } else {
      value = value.replaceFirst(RegExp(r'\s+#.*$'), '');
    }
    values[key] = value;
  }
  return values;
}

/// One variable of a function as the spec wants it on the server.
typedef WantedVariable = ({String key, String value, bool secret});

/// What `awgen deploy` changes about one function of the spec, and how.
final class FunctionPlan {
  FunctionPlan._({
    required this.function,
    required this.lines,
    required this.existing,
    required this.settings,
    required this.changesSettings,
    required this.variables,
    required this.secrets,
    required this.redeploys,
    required this.version,
    required this.files,
    required this.storedVariables,
  });

  /// The function.
  final FunctionSpec function;

  /// What differs, one line each, without the value of any secret. Empty
  /// when the function is as the spec wants it.
  final List<String> lines;

  /// The function on the server, or null when there is none.
  final Map<String, dynamic>? existing;

  /// The settings the spec gives the function.
  final Map<String, dynamic> settings;

  /// Whether [settings] differ from those of [existing].
  final bool changesSettings;

  /// The variables to set.
  final List<WantedVariable> variables;

  /// What [secretsVariable] holds after the run, or null when it stays.
  final String? secrets;

  /// Whether the code is uploaded and built again.
  final bool redeploys;

  /// The version of the code and of the settings of its build.
  final String version;

  /// The files of the code.
  final Map<String, List<int>> files;

  /// The variables of [existing].
  final Map<String, FunctionVariable> storedVariables;

  /// Whether there is nothing to do.
  bool get isUpToDate => lines.isEmpty;
}

/// The settings of [function] as the server takes them. [database] is the
/// id of the database of the environment: the row events of `events` are
/// subscribed to in it.
Map<String, dynamic> functionSettings(
  FunctionSpec function, {
  String? database,
}) {
  final deploy = function.deploy!;
  return {
    'name': deploy.name ?? function.id,
    'runtime': deploy.runtime,
    'execute': [for (final role in deploy.execute) role.value],
    'events': [
      ...{
        ...deploy.events,
        if (database != null)
          for (final events in function.events)
            ...events.subscriptions(database),
      },
    ],
    'schedule': deploy.schedule ?? '',
    'interval': deploy.interval ?? 0,
    'timeout': deploy.timeout,
    'enabled': true,
    'logging': deploy.logging,
    'entrypoint': FunctionDeploySpec.entrypoint,
    'commands': deploy.commands,
    'scopes': [
      for (final scope in {...function.scopes, ...deploy.scopes}) scope.value,
    ],
    'description': ?deploy.description,
    'buildSpecification': ?deploy.buildSpecification,
    'runtimeSpecification': ?deploy.runSpecification,
    'deploymentRetention': ?deploy.deploymentRetention,
  };
}

/// Plans the deployment of [function], whose package is in [directory],
/// against [server]: what would change, and nothing is written.
///
/// [values] are the values of the variables of `env` the run has. A
/// variable without one stays as it is on the server. A required one that
/// neither the function nor the project has there is an error with
/// [requireValues], and a line of the plan without it. [database] is the
/// id of the database of the environment, which a function with `uses`
/// reads its tables from. [force] uploads the code even when it did not
/// change.
Future<FunctionPlan> planFunction(
  FunctionSpec function, {
  required String directory,
  required Map<String, String> values,
  required String? database,
  required FunctionServer server,
  bool requireValues = true,
  bool force = false,
}) async {
  final id = function.id;
  final at = 'Function `$id`';
  final deploy = function.deploy;
  if (deploy == null) {
    throw GenerationException('$at is not deployed: `deploy: false`.');
  }
  final wanted = <WantedVariable>[];
  final missing = <String>[];
  for (final variable in function.env) {
    final value = values[variable.key];
    if (value == null) {
      if (variable.isRequired) missing.add(variable.key);
      continue;
    }
    final fits = switch (variable.type) {
      'int' => int.tryParse(value) != null,
      'double' => double.tryParse(value) != null,
      'bool' => value == 'true' || value == 'false',
      _ => true,
    };
    if (!fits) {
      throw GenerationException(
        '$at: the variable ${variable.key} is ${variable.type}, and its '
        'value is not one${variable.isSecret ? '' : ': `$value`'}.',
      );
    }
    wanted.add((key: variable.key, value: value, secret: variable.isSecret));
  }
  if (function.uses.isNotEmpty) {
    if (database == null) {
      throw GenerationException(
        '$at uses tables, and the environment names no database.',
      );
    }
    wanted.add((key: databaseVariable, value: database, secret: false));
  }
  final files = bundleFunction(directory, function: id);
  final version = bundleVersion(files, [
    deploy.runtime,
    FunctionDeploySpec.entrypoint,
    deploy.commands,
  ]);
  final settings = functionSettings(function, database: database);
  final existing = await server.function(id);
  final stored = existing == null
      ? const <String, FunctionVariable>{}
      : await server.variables(id);
  missing.removeWhere(stored.containsKey);
  // Asked only when it matters: the key may not be allowed to read them.
  final shared = missing.isEmpty
      ? const <String>{}
      : await server.projectVariables();
  if (shared != null) missing.removeWhere(shared.contains);
  final unread = shared == null
      ? ' (the variables of the project may have '
            '${missing.length == 1 ? 'it' : 'them'}: the API key needs the '
            'project.read scope to tell)'
      : '';
  if (requireValues && missing.isNotEmpty) {
    final it = missing.length == 1 ? 'it' : 'them';
    throw GenerationException(
      '$at needs ${missing.join(', ')}, and neither the run nor the server '
      'has a value for $it$unread. Give $it in the environment of the '
      'process or in a file of `--env-file`.',
    );
  }
  final lines = <String>[];
  var changesSettings = false;
  if (existing == null) {
    lines.add('function $id: missing, created');
  } else {
    for (final MapEntry(:key, value: want) in settings.entries) {
      final have = existing[key];
      final same = switch ((have, want)) {
        (final List<dynamic> have, final List<dynamic> want) =>
          have.toSet().containsAll(want) && want.toSet().containsAll(have),
        (null, '') || (null, 0) => true,
        _ => have == want,
      };
      if (same) continue;
      changesSettings = true;
      lines.add('function $id: $key ${_shown(have)} → ${_shown(want)}');
    }
  }
  for (final key in missing) {
    lines.add('function $id: variable $key is not set$unread');
  }
  final (:salt, :prints) = _readSecrets(stored[secretsVariable]?.value);
  final newPrints = {...prints};
  final changed = <WantedVariable>[];
  for (final variable in wanted) {
    final have = stored[variable.key];
    final String? line;
    if (variable.secret) {
      final print = _fingerprint(salt, variable.key, variable.value);
      newPrints[variable.key] = print;
      line = have == null
          ? 'variable ${variable.key}: set'
          : !have.secret || prints[variable.key] != print
          ? 'variable ${variable.key}: changed'
          : null;
    } else {
      line = have == null
          ? 'variable ${variable.key}: unset → ${variable.value}'
          : have.secret || have.value != variable.value
          ? 'variable ${variable.key}: '
                '${have.secret ? 'secret' : have.value} → ${variable.value}'
          : null;
    }
    if (line == null) continue;
    changed.add(variable);
    lines.add('function $id: $line');
  }
  final secrets = _writeSecrets(salt, newPrints);
  final deploymentId = '${existing?['deploymentId'] ?? ''}';
  final storedVersion = stored[versionVariable]?.value;
  final codeChanged = storedVersion != '$version:$deploymentId';
  if (existing != null && deploymentId.isEmpty) {
    lines.add('function $id: has no active deployment');
  } else if (existing != null && codeChanged) {
    final deployed = storedVersion?.split(':').first ?? 'unknown';
    lines.add(
      deployed == version
          ? 'function $id: runs another deployment than $version'
          : 'function $id: code $deployed → $version',
    );
  }
  final redeploys =
      force || existing == null || codeChanged || changed.isNotEmpty;
  if (force && lines.isEmpty) {
    lines.add('function $id: deployed again, as asked');
  }
  return FunctionPlan._(
    function: function,
    lines: lines,
    existing: existing,
    settings: settings,
    changesSettings: changesSettings,
    variables: changed,
    secrets: secrets == stored[secretsVariable]?.value ? null : secrets,
    redeploys: redeploys,
    version: version,
    files: files,
    storedVariables: stored,
  );
}

/// Makes [plan] so on [server]: creates or updates the function, sets its
/// variables, and uploads the code and waits until it is built and active.
///
/// A function that already runs keeps its settings until the new code is
/// built: they are changed right before that code is made active, so the old
/// code never runs for long with the scopes and events of the new one. What
/// the build itself needs is set before it: the variables, the runtime and
/// the specification of the build. When the deployment fails, the settings
/// and the variables whose former value is known are put back.
///
/// Returns what was done, one line per step. Fails with the log of the
/// build when the server could not build the code.
Future<List<String>> applyFunctionPlan(
  FunctionPlan plan,
  FunctionServer server, {
  Duration poll = const Duration(seconds: 2),
  Duration timeout = const Duration(minutes: 10),
}) async {
  final id = plan.function.id;
  if (plan.isUpToDate) return ['function $id: up to date'];
  final done = <String>[];
  final existing = plan.existing;
  final runs = '${existing?['deploymentId'] ?? ''}'.isNotEmpty;
  // The settings wait for the build only where there is code they would
  // change under.
  final waits = plan.changesSettings && plan.redeploys && runs;
  if (existing == null) {
    await server.createFunction({'functionId': id, ...plan.settings});
    done.add('Created the function $id');
  } else if (plan.changesSettings && !waits) {
    await server.updateFunction(id, {
      ..._kept(existing, _keptSettings),
      ...plan.settings,
    });
    done.add('Updated the settings of the function $id');
  }
  if (!plan.redeploys) return done;
  final stored = {...plan.storedVariables};
  Future<void> set(String key, String value, {bool secret = false}) async {
    final known = stored[key];
    await server.setVariable(
      id,
      key,
      value,
      variableId: known?.id,
      secret: secret,
    );
    // A new variable is given its id by the server.
    if (known == null) stored.addAll(await server.variables(id));
  }

  // A build that fails leaves the version so, and the next run deploys
  // again.
  await set(versionVariable, pendingVersion);
  final former = {
    if (existing != null)
      ..._kept(existing, [..._keptSettings, ...plan.settings.keys]),
  };
  var settingsChanged = false;
  final variablesChanged = <WantedVariable>[];
  String? deploymentId;
  try {
    final forBuild = {
      for (final key in _buildSettings)
        if (plan.settings[key] case final want? when want != former[key])
          key: want,
    };
    if (waits && forBuild.isNotEmpty) {
      settingsChanged = true;
      await server.updateFunction(id, {...former, ...forBuild});
    }
    for (final variable in plan.variables) {
      variablesChanged.add(variable);
      await set(variable.key, variable.value, secret: variable.secret);
      done.add('Set the variable ${variable.key}');
    }
    if (plan.secrets case final secrets?) await set(secretsVariable, secrets);
    final deadline = DateTime.now().add(timeout);
    deploymentId = await server.createDeployment(
      id,
      tarGz(plan.files),
      entrypoint: FunctionDeploySpec.entrypoint,
      commands: plan.function.deploy!.commands,
      activate: false,
    );
    await _untilBuilt(id, deploymentId, server, poll, deadline);
    if (waits) {
      settingsChanged = true;
      await server.updateFunction(id, {
        ..._kept(existing!, _keptSettings),
        ...plan.settings,
      });
      done.add('Updated the settings of the function $id');
    }
    await server.activateDeployment(id, deploymentId);
  } on Object catch (error, stackTrace) {
    final left = await _putBack(
      id,
      server,
      settings: runs && settingsChanged ? former : null,
      variables: [
        if (runs)
          for (final variable in variablesChanged)
            if (plan.storedVariables[variable.key] case final was?)
              (key: variable.key, was: was, secret: variable.secret),
      ],
      deploymentId: deploymentId,
    );
    if (error is! GenerationException || left.isEmpty) rethrow;
    Error.throwWithStackTrace(
      GenerationException('${error.message}\n${left.join('\n')}'),
      stackTrace,
    );
  }
  await set(versionVariable, '${plan.version}:$deploymentId');
  return done..add('Deployed the code ${plan.version} of $id');
}

/// The settings a build is made with, which the server reads from the
/// function and not from the deployment.
const _buildSettings = ['runtime', 'buildSpecification'];

/// The [keys] of [function] that have a value, as an update sends them.
Map<String, dynamic> _kept(
  Map<String, dynamic> function,
  Iterable<String> keys,
) => {for (final key in keys) key: ?function[key]};

/// Waits until the deployment [deploymentId] of [id] is built.
Future<void> _untilBuilt(
  String id,
  String deploymentId,
  FunctionServer server,
  Duration poll,
  DateTime deadline,
) async {
  while (true) {
    final deployment = await server.deployment(id, deploymentId);
    final status = '${deployment['status']}';
    if (status == 'ready') return;
    if (status == 'failed' || status == 'canceled') {
      throw GenerationException(
        'Function `$id`: the server could not build the code '
        '(deployment $deploymentId, $status):\n'
        '${deployment['buildLogs'] ?? deployment['logs'] ?? ''}',
      );
    }
    if (DateTime.now().isAfter(deadline)) {
      throw GenerationException(
        'Function `$id`: the code is still being built, its status is '
        '$status. The deployment $deploymentId is not made active.',
      );
    }
    await Future<void>.delayed(poll);
  }
}

/// Gives the function [id] back the [settings] and the [variables] it had
/// before a deployment that failed, and returns what stays changed.
Future<List<String>> _putBack(
  String id,
  FunctionServer server, {
  required Map<String, dynamic>? settings,
  required List<({String key, FunctionVariable was, bool secret})> variables,
  required String? deploymentId,
}) async {
  if (settings == null && variables.isEmpty) return const [];
  final left = <String>[];
  try {
    // An activation whose answer was lost: the new code runs already, and
    // the former settings are not its own.
    if (deploymentId != null &&
        (await server.function(id))?['deploymentId'] == deploymentId) {
      return const [];
    }
    if (settings != null) await server.updateFunction(id, settings);
  } on GenerationException catch (error) {
    final what = 'The former settings of the function `$id`';
    return ['$what could not be put back: ${error.message}'];
  }
  for (final (:key, :was, :secret) in variables) {
    // The server gives back no value of a secret.
    if (was.secret || secret) {
      left.add('The secret variable $key keeps its new value.');
      continue;
    }
    try {
      await server.setVariable(id, key, was.value, variableId: was.id);
    } on GenerationException catch (error) {
      left.add('The variable $key keeps its new value: ${error.message}');
    }
  }
  return left;
}

/// [value] as a line of the plan shows it.
String _shown(Object? value) => switch (value) {
  null || '' => 'unset',
  final List<dynamic> list when list.isEmpty => '[]',
  final List<dynamic> list => list.join(', '),
  _ => '$value',
};

/// The salt and the fingerprints [secretsVariable] holds: `salt;KEY=print`.
({String salt, Map<String, String> prints}) _readSecrets(String? stored) {
  final parts = stored?.split(';') ?? const [];
  if (parts.isEmpty || parts.first.isEmpty) {
    final random = Random.secure();
    return (
      salt: base64Url.encode(List.generate(12, (_) => random.nextInt(256))),
      prints: const {},
    );
  }
  return (
    salt: parts.first,
    prints: {
      for (final part in parts.skip(1))
        if (part.indexOf('=') case final equals when equals > 0)
          part.substring(0, equals): part.substring(equals + 1),
    },
  );
}

String _writeSecrets(String salt, Map<String, String> prints) => [
  salt,
  for (final key in prints.keys.toList()..sort()) '$key=${prints[key]}',
].join(';');

/// A short salted hash of the secret [value] of [key]: enough to tell
/// that it changed, too short to stand for it.
String _fingerprint(String salt, String key, String value) => sha256
    .convert(utf8.encode('$salt\u0000$key\u0000$value'))
    .toString()
    .substring(0, 8);
