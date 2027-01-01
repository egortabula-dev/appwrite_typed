import 'dart:convert';

import 'package:appwrite_typed_gen/src/deploy.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:appwrite_typed_gen/src/settings_kinds.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// What a command does with the server of a spec: the scopes its key needs.
typedef CommandRights = ({String command, Set<String> scopes});

/// The commands the spec [spec] has something for on the server of
/// [environment], each with the scopes it needs there.
List<CommandRights> rightsFor(ProjectSpec spec, String? environment) {
  final schema = spec.schema;
  final hasTables = spec.tableIds.isNotEmpty;
  final read = {
    if (hasTables) ...['tables.read', 'columns.read'],
    if (spec.bucketIds.isNotEmpty) 'buckets.read',
    if (spec.vectorCollections.isNotEmpty) 'vectorsdb.collections.read',
    if (schema != null) ...[
      if (schema.databaseName != null) 'databases.read',
      if (schema.tables.isNotEmpty) ...['tables.read', 'columns.read'],
      if (schema.buckets.isNotEmpty) 'buckets.read',
      if (schema.vectors.isNotEmpty) ...[
        'vectorsdb.read',
        'vectorsdb.collections.read',
      ],
    ],
  };
  final functions = [
    for (final package in spec.packages)
      for (final function in package.functions)
        if (function.deploy != null) function,
  ];
  final hasAuthFunction = functionProvidersOf(spec).isNotEmpty;
  final deploys = functions.isNotEmpty || hasAuthFunction;
  final sections = {
    for (final section in settingsSections)
      if (spec.settings?.has(section, environment) ?? false)
        scopeOfSection(section.name),
  };
  final written = {
    if (schema != null) ...[
      if (schema.tables.isNotEmpty || schema.databaseName != null) 'databases',
      if (schema.tables.isNotEmpty) ...['tables', 'columns', 'indexes'],
      if (schema.buckets.isNotEmpty) 'buckets',
      if (schema.vectors.isNotEmpty) ...[
        'vectorsdb',
        'vectorsdb.collections',
        'vectorsdb.indexes',
      ],
    ],
    ...sections,
  };
  return [
    if (read.isNotEmpty) (command: 'pull, sync', scopes: read),
    if (read.isNotEmpty || deploys || sections.isNotEmpty)
      (
        command: 'check',
        scopes: {
          ...read,
          if (deploys) 'functions.read',
          for (final section in sections) '$section.read',
        },
      ),
    if (written.isNotEmpty)
      (
        command: 'apply',
        scopes: {
          for (final name in written) ...['$name.read', '$name.write'],
        },
      ),
    if (hasTables && schema == null)
      (
        command: 'indexes',
        scopes: {'tables.read', 'columns.read', 'indexes.write'},
      ),
    if (deploys)
      (
        command: 'deploy',
        scopes: {
          'functions.read',
          'functions.write',
          // A key gives a function no scope it does not have itself.
          if (hasAuthFunction) ...authFunctionScopes,
          for (final function in functions) ...[
            for (final scope in function.scopes) scope.value,
            for (final scope in function.deploy!.scopes) scope.value,
          ],
        },
      ),
  ];
}

/// The scope of the section [name] of the settings, without `.read` and
/// `.write`.
String scopeOfSection(String name) => switch (name) {
  'auth.oauth2' => 'project.oauth2',
  'auth.policies' => 'project.policies',
  'auth.mockPhones' => 'mocks',
  'mail.templates' => 'templates',
  'domains' => 'rules',
  'videoProfiles' => 'project.videos.profiles',
  'messaging.providers' => 'providers',
  'messaging.topics' => 'topics',
  'keys' || 'webhooks' || 'teams' || 'monitors' => name,
  _ when name.startsWith('platforms.') => 'platforms',
  _ => 'project',
};

/// The scopes the server takes in place of [scope], with itself.
Set<String> _takenFor(String scope) => {
  scope,
  ...switch (scope.split('.')) {
    ['tables', final right] => {'collections.$right'},
    ['columns', final right] => {
      'attributes.$right',
      'tables.$right',
      'collections.$right',
    },
    ['indexes', final right] => {'tables.$right', 'collections.$right'},
    ['project', 'policies', final right] => {'policies.$right'},
    _ => const <String>{},
  },
};

/// What an API key may do on a server.
final class KeyRights {
  KeyRights._(this._api, this._database, this._scopes);

  /// Asks the server of [api], whose tables are in [database].
  ///
  /// The scopes of the key are in the list of the keys of the project, for
  /// a key that may read it. Of any other each scope to read is tried.
  static Future<KeyRights> of(AppwriteApi api, {String? database}) async {
    Set<String>? scopes;
    try {
      for (final key in await api.all('/project/keys', 'keys')) {
        if (key['secret'] != api.apiKey) continue;
        scopes = {...(key['scopes'] as List<dynamic>).cast<String>()};
      }
    } on ServerRefusal catch (refusal) {
      if (!refusal.isMissingScope) rethrow;
    }
    return KeyRights._(api, database, scopes);
  }

  final AppwriteApi _api;
  final String? _database;

  /// The scopes of the key, when it may read them.
  final Set<String>? _scopes;
  final _tried = <String, bool?>{};

  /// Whether the key has [scope], or null when that cannot be told without
  /// using it.
  Future<bool?> has(String scope) async {
    if (_scopes case final scopes?) {
      return _takenFor(scope).any(scopes.contains);
    }
    if (_tried.containsKey(scope)) return _tried[scope];
    return _tried[scope] = await _try(scope);
  }

  Future<bool?> _try(String scope) async {
    final path = _pathOf(scope);
    if (path == null) return null;
    try {
      await _api.get(
        path,
        queries: [
          if (path != '/project')
            jsonEncode({
              'method': 'limit',
              'values': [1],
            }),
        ],
      );
      return true;
    } on ServerRefusal catch (refusal) {
      // The scope is looked at first: whatever else is wrong, such as a
      // table that is not there, the key has it.
      return !refusal.isMissingScope;
    }
  }

  /// A list that needs [scope] to be read, or null when none is known. The
  /// server refuses a key without the scope before it looks for `awgen`,
  /// which need not be there.
  String? _pathOf(String scope) {
    final tables = '/tablesdb/${_database ?? 'awgen'}/tables';
    return switch (scope) {
      'databases.read' => '/tablesdb',
      'tables.read' => tables,
      'columns.read' => '$tables/awgen/columns',
      'indexes.read' => '$tables/awgen/indexes',
      'buckets.read' => '/storage/buckets',
      'functions.read' => '/functions',
      'vectorsdb.read' => '/vectorsdb',
      'vectorsdb.collections.read' => '/vectorsdb/awgen/collections',
      'vectorsdb.indexes.read' => '/vectorsdb/awgen/collections/awgen/indexes',
      'project.read' => '/project',
      'platforms.read' => '/project/platforms',
      'keys.read' => '/project/keys',
      'project.oauth2.read' => '/project/oauth2',
      'project.policies.read' => '/project/policies',
      'mocks.read' => '/project/mock-phones',
      'templates.read' => '/project/templates/email',
      'webhooks.read' => '/webhooks',
      'rules.read' => '/proxy/rules',
      'providers.read' => '/messaging/providers',
      'topics.read' => '/messaging/topics',
      'teams.read' => '/teams',
      'project.videos.profiles.read' => '/project/videos/profiles',
      'monitors.read' => '/monitors',
      _ => null,
    };
  }
}
