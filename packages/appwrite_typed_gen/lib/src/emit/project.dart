import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// `project.dart`: the constants of the server as the spec of [spec] names
/// it, or null when it names nothing, or a library of the package has the
/// name already.
///
/// It is made of the spec alone: neither `--env` nor a variable of the
/// environment the generator runs in changes it.
String? emitProject(Spec spec) {
  if (spec.isOfFunction || spec.packageName == 'project') return null;
  final body = spec.environments.isEmpty ? _project(spec) : _several(spec);
  if (body == null) return null;
  return '''
/// The Appwrite project of `${spec.packageName}`, as the spec names it.
///
/// A library of its own, so that its names do not meet those of the
/// application: import it where the SDK client is made.
library;

$body
''';
}

String? _project(Spec spec) {
  final constants = [
    if (spec.endpoint case final endpoint?)
      _constant('The address of the API.', 'endpoint', endpoint),
    if (spec.project case final project?)
      _constant('The id of the project.', 'projectId', project),
    if (spec.database case final database?)
      _constant(
        'The id of the database of the tables.',
        'databaseId',
        database,
      ),
  ];
  if (constants.isEmpty) return null;
  return '''
/// The server the spec describes.
abstract final class AppwriteProject {
  ${constants.join('\n\n')}
}''';
}

String _constant(String doc, String name, String value) =>
    '/// $doc\nstatic const $name = ${literal(value)};';

String _several(Spec spec) {
  // A package may have environments without a database when it has no tables.
  final databases = [
    for (final environment in spec.environments) environment.database,
  ];
  final hasDatabase = databases.any((database) => database != null);
  final isOptional = databases.any((database) => database == null);
  final names = <String>{};
  String constant(String name) {
    final plain = camel(name);
    final isFree =
        !dartKeywords.contains(plain) && !_enumMembers.contains(plain);
    // Names that differ on the server may not differ in Dart: `a_1`, `a1`.
    for (final result in [if (isFree) plain, '${plain}Server']) {
      if (names.add(result)) return result;
    }
    return '${plain}Server${names.length}';
  }

  final values = spec.environments.map((environment) {
    final EnvironmentSpec(:name, :endpoint, :project, :database) = environment;
    return '''
/// `$name`
${constant(name)}(
  endpoint: ${literal(endpoint)},
  projectId: ${literal(project)},
  ${database == null ? '' : 'databaseId: ${literal(database)},'}
)''';
  });
  return '''
/// The servers the spec lists under `environments`.
enum AppwriteServer {
  ${values.join(',\n\n')};

  const AppwriteServer({
    required this.endpoint,
    required this.projectId,
    ${!hasDatabase
      ? ''
      : isOptional
      ? 'this.databaseId,'
      : 'required this.databaseId,'}
  });

  /// The address of the API.
  final String endpoint;

  /// The id of the project.
  final String projectId;
  ${hasDatabase ? '\n/// The id of the database of the tables${isOptional ? ', when the spec names one' : ''}.\nfinal String${isOptional ? '?' : ''} databaseId;' : ''}
}''';
}

const _enumMembers = {
  'values',
  'index',
  'name',
  'endpoint',
  'projectId',
  'databaseId',
  'hashCode',
  'runtimeType',
  'toString',
  'noSuchMethod',
};
