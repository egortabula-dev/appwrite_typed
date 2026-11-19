import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// What a request to a server is made with.
typedef ServerAccess = ({String endpoint, String project, String apiKey});

/// A server a command talks to, with everything the spec and the variables
/// of the process say about it.
///
/// A spec with `environments` has one for each of them, described in the
/// spec in full. A spec that describes its server at the top has a single
/// one without a name, whose missing settings come from
/// `APPWRITE_ENDPOINT`, `APPWRITE_PROJECT` and `APPWRITE_DATABASE`.
final class ServerEnvironment {
  /// Creates a [ServerEnvironment].
  const ServerEnvironment({
    required this.name,
    required this.endpoint,
    required this.project,
    required this.database,
    required this.apiKey,
  });

  /// The variable the API key of the environment [name] is read from, or
  /// of the single server of a spec without `environments` for null.
  ///
  /// An environment has a variable of its own and no other: a key is a
  /// secret of one server, and is not sent to another because a variable
  /// was left unset.
  static String keyVariableOf(String? name) => switch (name) {
    final name? => 'APPWRITE_API_KEY_${name.toUpperCase()}',
    null => 'APPWRITE_API_KEY',
  };

  /// The name `environments` gives it, or null for the single server of a
  /// spec without `environments`.
  final String? name;

  /// The API endpoint, when it is known.
  final String? endpoint;

  /// The id of the project, when it is known.
  final String? project;

  /// The id of the database of the tables, when it is known.
  final String? database;

  /// The API key, when [keyVariable] holds it.
  final String? apiKey;

  /// The variable the API key is read from.
  String get keyVariable => keyVariableOf(name);

  /// How a message names this server: nothing for the single one.
  String get label => switch (name) {
    final name? => 'Environment `$name`: ',
    null => '',
  };

  /// What a request to this server is made with. Fails naming whatever is
  /// missing; [purpose] says what the request is for and [scopes] names
  /// the scopes the key has to have.
  ServerAccess access({required String purpose, required String scopes}) =>
      _access(purpose: purpose, scopes: scopes, needsDatabase: false);

  /// The same as [access], with the database the tables are read from.
  ({ServerAccess server, String database}) schemaAccess({
    required String purpose,
    required String scopes,
  }) => (
    server: _access(purpose: purpose, scopes: scopes, needsDatabase: true),
    // Checked by `_access`.
    database: database!,
  );

  ServerAccess _access({
    required String purpose,
    required String scopes,
    required bool needsDatabase,
  }) {
    // A named environment is described in the spec and nowhere else.
    String missing(String key, String variable) =>
        name == null ? '$key (or $variable)' : key;
    final endpoint = this.endpoint;
    final project = this.project;
    final lacking = [
      if (endpoint == null) missing('endpoint', 'APPWRITE_ENDPOINT'),
      if (project == null) missing('project', 'APPWRITE_PROJECT'),
      if (needsDatabase && database == null)
        missing('database', 'APPWRITE_DATABASE'),
    ];
    if (endpoint == null || project == null || lacking.isNotEmpty) {
      throw GenerationException(
        'To $purpose the spec needs: ${lacking.join(', ')}.',
      );
    }
    final apiKey = this.apiKey;
    if (apiKey == null) {
      throw GenerationException(
        'Set the $keyVariable environment variable to an API key with the '
        '$scopes scopes.',
      );
    }
    return (endpoint: endpoint, project: project, apiKey: apiKey);
  }
}

/// The servers of [spec], with what [variables] adds to each.
List<ServerEnvironment> environmentsOf(
  ProjectSpec spec,
  Map<String, String> variables,
) {
  // A variable that is set to nothing is one that is not set.
  String? set(String variable) => switch (variables[variable]) {
    final String value when value.isNotEmpty => value,
    _ => null,
  };
  return spec.environments.isEmpty
      ? [
          ServerEnvironment(
            name: null,
            endpoint: spec.endpoint ?? set('APPWRITE_ENDPOINT'),
            project: spec.project ?? set('APPWRITE_PROJECT'),
            database: spec.database ?? set('APPWRITE_DATABASE'),
            apiKey: set(ServerEnvironment.keyVariableOf(null)),
          ),
        ]
      : [
          for (final environment in spec.environments)
            ServerEnvironment(
              name: environment.name,
              endpoint: environment.endpoint,
              project: environment.project,
              database: environment.database,
              apiKey: set(ServerEnvironment.keyVariableOf(environment.name)),
            ),
        ];
}

/// The server the schema of [spec] is pulled from: the environment
/// `pullFrom` names, or the single server of a spec without
/// `environments`.
ServerEnvironment pullEnvironmentOf(
  ProjectSpec spec,
  Map<String, String> variables,
) => environmentsOf(
  spec,
  variables,
).firstWhere((environment) => environment.name == spec.pullFrom);

/// The one server of [spec] that `--env` chooses: [selected], or null when
/// the option was left out.
///
/// A spec without `environments` has one server and takes no `--env`. With
/// them the option is needed: a command that works on one server does not
/// pick it by itself.
ServerEnvironment environmentOf(
  ProjectSpec spec,
  Map<String, String> variables, {
  required String? selected,
}) {
  final known = environmentsOf(spec, variables);
  if (spec.environments.isEmpty) {
    _noEnvironments(selected);
    return known.single;
  }
  return switch (selected) {
    null => throw GenerationException(
      'The spec has several environments: say which one with '
      '`--env <name>`. Known: ${_listed(spec)}.',
    ),
    EnvironmentSpec.all => throw GenerationException(
      'This command works on one environment at a time: pass `--env` the '
      'name of one. Known: ${_listed(spec)}.',
    ),
    _ => _named(spec, known, selected),
  };
}

/// The servers of [spec] that `check` compares with the snapshot: the one
/// `--env` names in [selected], or every one when it is `all` or left out.
List<ServerEnvironment> checkedEnvironmentsOf(
  ProjectSpec spec,
  Map<String, String> variables, {
  required String? selected,
}) {
  final known = environmentsOf(spec, variables);
  if (spec.environments.isEmpty) {
    _noEnvironments(selected);
    return known;
  }
  return switch (selected) {
    null || EnvironmentSpec.all => known,
    _ => [_named(spec, known, selected)],
  };
}

void _noEnvironments(String? selected) {
  if (selected == null) return;
  throw GenerationException(
    'The spec has no `environments`, so there is no `$selected` to choose '
    'with `--env`.',
  );
}

String _listed(ProjectSpec spec) => [
  for (final environment in spec.environments) '`${environment.name}`',
].join(', ');

ServerEnvironment _named(
  ProjectSpec spec,
  List<ServerEnvironment> known,
  String selected,
) => known.firstWhere(
  (environment) => environment.name == selected,
  orElse: () => throw GenerationException(
    'The spec has no environment `$selected`. Known: ${_listed(spec)}.',
    hint: didYouMean(selected, [
      for (final environment in spec.environments) environment.name,
    ]),
  ),
);
