import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:yaml/yaml.dart';

/// One entry of a `where` list.
sealed class Condition {
  const Condition();

  /// Reads one entry of the `where` list of [at].
  factory Condition.fromYaml(Object? yaml, String at) {
    if (yaml is! YamlMap) return Comparison('$yaml');
    final key = yaml.keys.length == 1 ? '${yaml.keys.single}' : '';
    final nested = yaml[key];
    if ((key != 'or' && key != 'and') || nested is! YamlList) {
      throw GenerationException(
        '$at: a filter is `<column> <operator> <value>`, or a group: `or:` '
        'or `and:` with a list of filters under it.',
      );
    }
    if (nested.length < 2) {
      throw GenerationException(
        '$at: a group under `$key` needs at least two filters.',
      );
    }
    return ConditionGroup(
      isOr: key == 'or',
      conditions: [for (final item in nested) Condition.fromYaml(item, at)],
    );
  }
}

/// A filter on one column: `<column> <operator> <value>`.
final class Comparison extends Condition {
  /// Creates a [Comparison].
  const Comparison(this.expression);

  /// The filter as written in the spec.
  final String expression;
}

/// Filters joined by `or` or by `and`.
final class ConditionGroup extends Condition {
  /// Creates a [ConditionGroup].
  const ConditionGroup({required this.isOr, required this.conditions});

  /// Whether one matching filter is enough; otherwise all must match.
  final bool isOr;

  /// The filters of the group.
  final List<Condition> conditions;
}

/// A named query declared in the spec.
class QuerySpec {
  /// Creates a [QuerySpec].
  const QuerySpec({
    required this.name,
    required this.doc,
    required this.where,
    required this.orderBy,
    this.model,
    this.columns,
    this.relations = const {},
    this.byId = false,
  });

  /// The method name.
  final String name;

  /// The doc comment of the method.
  final String doc;

  /// Filters, all of which must hold.
  final List<Condition> where;

  /// Sort expressions.
  final List<String> orderBy;

  /// The name of the model of the query's own shape of a row, without the
  /// `Document` suffix. Null when the query returns the row model of the
  /// table.
  final String? model;

  /// The keys of the columns of the query's own shape, or null for every
  /// column.
  final List<String>? columns;

  /// How the query's own shape loads relationships, by column key.
  final Map<String, RelationLoad> relations;

  /// Whether the query reads one row by its id, in its own shape, instead of
  /// a page of rows.
  final bool byId;
}

/// An aggregate query declared in the spec: counts, sums and the like over
/// the rows of a table, optionally by group.
class AggregateSpec {
  /// Creates an [AggregateSpec].
  const AggregateSpec({
    required this.name,
    required this.doc,
    required this.model,
    required this.select,
    required this.where,
    required this.groupBy,
    required this.having,
    required this.orderBy,
  });

  /// The method name.
  final String name;

  /// The doc comment of the method.
  final String doc;

  /// The name of the class that holds one result.
  final String model;

  /// What to compute: the name of each result to its function, such as
  /// `averageAge` to `avg(age)`.
  final Map<String, String> select;

  /// Filters that pick the rows to compute over.
  final List<Condition> where;

  /// The keys of the columns to group the rows by.
  final List<String> groupBy;

  /// Conditions on the results that pick the groups to return.
  final List<String> having;

  /// Sort expressions over the results and the grouped columns.
  final List<String> orderBy;
}

/// How much of the related row a read loads through a relationship.
enum RelationLoadMode {
  /// Nothing: the model has no field for the relationship.
  none,

  /// The id of the related row only.
  id,

  /// The columns listed in the spec.
  columns,

  /// The whole related row.
  all,
}

/// The loading of one relationship, as declared in the spec.
class RelationLoad {
  /// Creates a [RelationLoad].
  const RelationLoad(this.mode, [this.columns = const []]);

  /// How much is loaded.
  final RelationLoadMode mode;

  /// The keys of the columns to load, for [RelationLoadMode.columns].
  final List<String> columns;
}

/// The row permissions the client gives to every row it creates.
///
/// Either one of the ready-made sets of the runtime package, named in the
/// spec, or a description of the spec's own: who reads, updates and deletes.
class PermissionPolicy {
  const PermissionPolicy._({
    required this.label,
    required this.parameters,
    required this.expression,
  });

  /// One of the ready-made sets, by its name.
  factory PermissionPolicy.preset(String table, String name) {
    const sets = {
      'private': ['ownerId'],
      'publicRead': ['ownerId'],
      'usersRead': ['ownerId'],
      'teamRead': ['ownerId', 'teamId'],
      'team': ['teamId'],
      'readOnly': <String>[],
    };
    final parameters = sets[name];
    if (parameters == null) {
      throw GenerationException(
        'Table `$table`: `permissions: $name` is not known. Known sets: '
        '${sets.keys.join(', ')}. For anything else describe the permissions '
        'as `read`, `update` and `delete` lists.',
      );
    }
    final arguments = parameters.map((p) => '$p: $p').join(', ');
    return PermissionPolicy._(
      label: name,
      parameters: parameters,
      expression: 'RowPermissions.$name($arguments)',
    );
  }

  /// A description of the spec's own: lists of roles by action.
  factory PermissionPolicy.custom(String table, YamlMap yaml) {
    final at = 'Table `$table`, `permissions`';
    const actions = {
      'read': ['read'],
      'update': ['update'],
      'delete': ['delete'],
      'write': ['update', 'delete'],
    };
    final parameters = <String>[];
    final grants = <String>[];
    for (final entry in yaml.entries) {
      final action = '${entry.key}';
      if (action == 'create') {
        throw GenerationException(
          '$at: a row cannot carry a `create` permission. Who may create '
          'rows is a permission of the table, set in the console.',
        );
      }
      final expanded = actions[action];
      if (expanded == null) {
        throw GenerationException(
          '$at: unknown action `$action`. Known actions: '
          '${actions.keys.join(', ')}.',
        );
      }
      final roles = entry.value;
      if (roles is! YamlList || roles.isEmpty) {
        throw GenerationException(
          '$at: `$action` must be a non-empty list of roles.',
        );
      }
      for (final role in roles) {
        if (role is! String) {
          throw GenerationException(
            '$at, `$action`: a role must be plain text such as '
            r'`user:$peerId`, without a space after the colon. '
            'YAML read `$role` as something else.',
          );
        }
        final expression = _role('$at, `$action`', role, parameters);
        for (final permission in expanded) {
          final grant = 'Permission.$permission($expression)';
          if (!grants.contains(grant)) grants.add(grant);
        }
      }
    }
    if (grants.isEmpty) {
      throw GenerationException('$at: the description grants nothing.');
    }
    return PermissionPolicy._(
      label: 'custom',
      parameters: parameters,
      expression: '[${grants.map((grant) => '$grant,').join()}]',
    );
  }

  /// The name of the ready-made set, or `custom`.
  final String label;

  /// The names of the values the caller must pass to a create or an upsert,
  /// in order: ids of users, teams and members the permissions depend on.
  final List<String> parameters;

  /// The Dart expression that builds the list of permissions from
  /// [parameters].
  final String expression;

  static const _reserved = {'payload', 'permissions', 'transactionId'};

  /// Turns one role of the spec into the `Role` expression of the SDK,
  /// collecting the parameters it mentions.
  static String _role(String at, String role, List<String> parameters) {
    GenerationException unknown() => GenerationException(
      '$at: cannot read the role `$role`. Known roles: any, guests, users, '
      'users/verified, users/unverified, owner, user:<id>, '
      'user:<id>/verified, team:<id>, team:<id>/<role>, member:<id>, '
      r'label:<name>. An id is a literal or a $parameter of the method.',
    );

    // A value is a literal, or `$name`: a parameter of the generated method.
    String value(String raw) {
      if (!raw.startsWith(r'$')) {
        if (!RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(raw)) throw unknown();
        return literal(raw);
      }
      final name = raw.substring(1);
      if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name)) {
        throw GenerationException(
          '$at: `$raw` is not a parameter name. Use lowerCamelCase, for '
          r'example $courierId.',
        );
      }
      if (_reserved.contains(name)) {
        throw GenerationException(
          '$at: the parameter `$raw` would clash with a parameter the method '
          'already has. Choose another name.',
        );
      }
      if (!parameters.contains(name)) parameters.add(name);
      return name;
    }

    String status(String raw) {
      if (raw != 'verified' && raw != 'unverified') throw unknown();
      return literal(raw);
    }

    final slash = role.indexOf('/');
    final head = slash < 0 ? role : role.substring(0, slash);
    final tail = slash < 0 ? null : role.substring(slash + 1);
    final colon = head.indexOf(':');
    final kind = colon < 0 ? head : head.substring(0, colon);
    final id = colon < 0 ? null : head.substring(colon + 1);
    if (id != null && id.isEmpty) throw unknown();
    return switch ((kind, id, tail)) {
      ('any', null, null) => 'Role.any()',
      ('guests', null, null) => 'Role.guests()',
      ('users', null, null) => 'Role.users()',
      ('users', null, final String s) => 'Role.users(${status(s)})',
      ('owner', null, null) => 'Role.user(${value(r'$ownerId')})',
      ('user', final String id, null) => 'Role.user(${value(id)})',
      ('user', final String id, final String s) =>
        'Role.user(${value(id)}, ${status(s)})',
      ('team', final String id, null) => 'Role.team(${value(id)})',
      ('team', final String id, final String teamRole) =>
        'Role.team(${value(id)}, ${value(teamRole)})',
      ('member', final String id, null) => 'Role.member(${value(id)})',
      ('label', final String name, null) => 'Role.label(${value(name)})',
      _ => throw unknown(),
    };
  }
}

/// What to generate for one table.
class TableSpec {
  /// Creates a [TableSpec].
  const TableSpec({
    required this.id,
    required this.model,
    required this.plural,
    required this.operations,
    required this.columns,
    required this.relations,
    required this.queries,
    this.permissions,
    this.aggregates = const [],
    this.files = const {},
  });

  /// The names of the operations a client can offer.
  static const allOperations = [
    'get',
    'list',
    'create',
    'update',
    'upsert',
    'increment',
    'decrement',
    'delete',
    'watch',
  ];

  /// The operations of a client whose spec does not list them.
  static const defaultOperations = [
    'get',
    'list',
    'create',
    'update',
    'delete',
  ];

  /// The table id on the server.
  final String id;

  /// The singular name classes are built from, such as `Order`.
  final String? model;

  /// The plural name, such as `Orders`.
  final String? plural;

  /// The operations the client offers, a subset of [allOperations].
  ///
  /// Empty when only the models are generated.
  final Set<String> operations;

  /// The keys of the columns this package works with, or null for all of
  /// them. The row model holds only these, the read methods ask the server
  /// only for these, and the write payloads set only these.
  final List<String>? columns;

  /// How relationships are loaded, by column key. A relationship that is not
  /// listed loads its default: the id for one related row, nothing for many.
  final Map<String, RelationLoad> relations;

  /// The permissions the client gives to every row it creates, or null when
  /// the caller passes them with each call.
  final PermissionPolicy? permissions;

  /// The aggregate queries of the client.
  final List<AggregateSpec> aggregates;

  /// The columns that hold the id of a file, column key to bucket id.
  final Map<String, String> files;

  /// Whether a client is generated, or only the models.
  bool get hasClient =>
      operations.isNotEmpty || queries.isNotEmpty || aggregates.isNotEmpty;

  /// The named queries of the client.
  final List<QuerySpec> queries;
}

/// One preference of an account, declared under `auth.prefs`.
class PrefSpec {
  /// Creates a [PrefSpec].
  const PrefSpec({
    required this.name,
    required this.type,
    required this.values,
    required this.defaultValue,
  });

  /// Reads the preference [name] of the `auth` section.
  factory PrefSpec.fromYaml(String name, Object? yaml) {
    final at = '`auth.prefs.$name`';
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name)) {
      throw GenerationException(
        '$at: a preference is named in lowerCamelCase, for example '
        '`onboarded`.',
      );
    }
    final settings = switch (yaml) {
      final String type => {'type': type},
      final YamlMap map => {
        for (final entry in map.entries) '${entry.key}': entry.value,
      },
      _ => throw GenerationException(
        '$at must be a type or a mapping with `type`.',
      ),
    };
    final unknown = settings.keys.where(
      (key) => !const {'type', 'values', 'default'}.contains(key),
    );
    if (unknown.isNotEmpty) {
      throw GenerationException('$at: unknown keys ${unknown.join(', ')}.');
    }
    final type = '${settings['type']}';
    if (!types.contains(type)) {
      throw GenerationException(
        '$at: unknown type `$type`. Known types: ${types.join(', ')}.',
      );
    }
    final values = [
      for (final value in settings['values'] as YamlList? ?? YamlList())
        '$value',
    ];
    if ((type == 'enum') != values.isNotEmpty) {
      throw GenerationException(
        '$at: `values` lists the values of an `enum` and goes with no other '
        'type.',
      );
    }
    final defaultValue = settings['default'];
    final fits = switch (type) {
      _ when defaultValue == null => true,
      'string' => defaultValue is String,
      'int' => defaultValue is int,
      'double' => defaultValue is num,
      'bool' => defaultValue is bool,
      _ => values.contains('$defaultValue'),
    };
    if (!fits) {
      throw GenerationException(
        '$at: the default `$defaultValue` is not a value of the type '
        '`$type`.',
      );
    }
    return PrefSpec(
      name: name,
      type: type,
      values: values,
      defaultValue: defaultValue,
    );
  }

  /// The types a preference can have.
  static const types = ['string', 'int', 'double', 'bool', 'enum'];

  /// The key of the preference, which is also the name of its field.
  final String name;

  /// One of [types].
  final String type;

  /// The values of an `enum` preference.
  final List<String> values;

  /// The value of the preference for an account that has not set it, or null
  /// when there is none.
  final Object? defaultValue;
}

/// The `auth` section of a package: the client of the account of the user.
class AuthSpec {
  /// Creates an [AuthSpec].
  const AuthSpec({
    required this.methods,
    required this.labels,
    required this.prefs,
    this.features = const {},
    this.browserProviders = const [],
    this.nativeProviders = const [],
    this.functionProviders = const {},
  });

  /// Reads the `auth` section.
  factory AuthSpec.fromYaml(YamlMap yaml) {
    const known = {'methods', 'features', 'labels', 'prefs'};
    final unknown = yaml.keys.where((key) => !known.contains(key));
    if (unknown.isNotEmpty) {
      throw GenerationException('`auth`: unknown keys ${unknown.join(', ')}.');
    }
    final listed = yaml['methods'];
    final browserProviders = <String>[
      if (listed is YamlList)
        for (final entry in listed)
          if (entry case YamlMap(keys: Iterable(single: 'oauthBrowser')))
            for (final provider
                in entry['oauthBrowser'] as YamlList? ?? YamlList())
              '$provider',
    ];
    final nativeEntries = <Object?>[
      if (listed is YamlList)
        for (final entry in listed)
          if (entry case YamlMap(keys: Iterable(single: 'oauthNative')))
            ...entry['oauthNative'] as YamlList? ?? YamlList(),
    ];
    // A provider the server takes by itself is written as its name; one that
    // goes through the deployed function, as a mapping with its settings.
    final nativeNames = [
      for (final entry in nativeEntries)
        switch (entry) {
          YamlMap(keys: Iterable(length: 1, first: final name)) => '$name',
          _ => '$entry',
        },
    ];
    final nativeProviders = [
      for (final name in nativeNames)
        if (allNativeProviders.contains(name)) name,
    ];
    final functionProviders = {
      for (final entry in nativeEntries)
        if (entry case YamlMap(keys: Iterable(length: 1, first: final name)))
          '$name': switch (entry[name]) {
            final YamlMap settings => {
              for (final MapEntry(:key, :value) in settings.entries)
                '$key': '$value',
            },
            _ => const <String, String>{},
          }
        else if (allFunctionProviders.contains('$entry'))
          '$entry': const <String, String>{},
    };
    final methods = switch (listed) {
      final YamlList list => {
        for (final entry in list)
          switch (entry) {
            YamlMap(keys: Iterable(length: 1, first: final key)) => '$key',
            _ => '$entry',
          },
      },
      _ => throw GenerationException(
        '`auth` needs `methods`: the list of the ways to sign in. Known '
        'methods: ${allMethods.join(', ')}.',
      ),
    };
    final unknownMethods = methods.difference(allMethods.toSet());
    if (methods.isEmpty || unknownMethods.isNotEmpty) {
      throw GenerationException(
        '`auth.methods`: ${methods.isEmpty ? 'the list is empty' : 'unknown '
                  'methods ${unknownMethods.join(', ')}'}. Known methods: '
        '${allMethods.join(', ')}.',
      );
    }
    if (methods.contains('oauthBrowser') && browserProviders.isEmpty) {
      throw const GenerationException(
        '`auth.methods`: `oauthBrowser` needs the list of the providers, for '
        'example `- oauthBrowser: [google, apple]`.',
      );
    }
    final unknownProviders = browserProviders.toSet().difference(
      allOAuthProviders.toSet(),
    );
    if (unknownProviders.isNotEmpty ||
        browserProviders.toSet().length != browserProviders.length) {
      throw GenerationException(
        '`auth.methods`, `oauthBrowser`: '
        '${unknownProviders.isEmpty ? 'a provider is listed twice' : 'unknown '
                  'providers ${unknownProviders.join(', ')}'}. '
        'Known providers: '
        '${allOAuthProviders.join(', ')}.',
      );
    }
    final unknownNative = nativeNames.toSet().difference({
      ...allNativeProviders,
      ...allFunctionProviders,
    });
    if (methods.contains('oauthNative') &&
        (nativeNames.isEmpty ||
            unknownNative.isNotEmpty ||
            nativeNames.toSet().length != nativeNames.length)) {
      throw GenerationException(
        '`auth.methods`, `oauthNative`: ${nativeNames.isEmpty
            ? 'the list of the providers is missing'
            : unknownNative.isEmpty
            ? 'a provider is listed twice'
            : 'unknown providers ${unknownNative.join(', ')}'}. The server '
        'takes the tokens of ${allNativeProviders.join(' and ')} by itself, '
        'and the deployed function those of '
        '${allFunctionProviders.join(', ')}, for example '
        '`- oauthNative: [google, apple, {yandex: {clientId: ...}}]`. For '
        'any other provider use `customToken`.',
      );
    }
    for (final MapEntry(key: name, value: settings)
        in functionProviders.entries) {
      if (allNativeProviders.contains(name)) {
        throw GenerationException(
          '`auth.methods`, `oauthNative`: `$name` takes no settings, write '
          'it as `- $name`.',
        );
      }
      if (settings.keys.toSet().difference({'clientId'}).isNotEmpty ||
          (settings['clientId'] ?? '').isEmpty) {
        throw GenerationException(
          '`auth.methods`, `oauthNative`: `$name` needs `clientId`, the id '
          'of the application at the provider, and nothing else: '
          '`- $name: {clientId: ...}`. The deployed function refuses the '
          'tokens issued for any other application.',
        );
      }
    }
    final labels = [
      for (final label in yaml['labels'] as YamlList? ?? YamlList()) '$label',
    ];
    if (labels.toSet().length != labels.length) {
      throw const GenerationException('`auth.labels` lists a label twice.');
    }
    final features = {
      for (final feature in yaml['features'] as YamlList? ?? YamlList())
        '$feature',
    };
    final unknownFeatures = features.difference(allFeatures.toSet());
    if (unknownFeatures.isNotEmpty) {
      throw GenerationException(
        '`auth.features`: unknown features ${unknownFeatures.join(', ')}. '
        'Known features: ${allFeatures.join(', ')}.',
      );
    }
    return AuthSpec(
      methods: methods,
      browserProviders: browserProviders,
      nativeProviders: nativeProviders,
      functionProviders: functionProviders,
      features: features,
      labels: labels,
      prefs: [
        for (final entry in (yaml['prefs'] as YamlMap? ?? YamlMap()).entries)
          PrefSpec.fromYaml('${entry.key}', entry.value),
      ],
    );
  }

  /// The ways to sign in a client can offer.
  static const allMethods = [
    'emailPassword',
    'emailOtp',
    'phoneOtp',
    'magicUrl',
    'anonymous',
    'oauthBrowser',
    'oauthNative',
    'customToken',
  ];

  /// The providers whose ID tokens the server takes.
  static const allNativeProviders = ['google', 'apple'];

  /// The providers whose tokens the deployed function takes: the server
  /// does not know them, so the function asks the provider itself.
  static const allFunctionProviders = ['yandex'];

  /// The OAuth providers of the client SDK, by the name the server gives
  /// them. Checked against the SDK by a test of the runtime package.
  static const allOAuthProviders = [
    'amazon',
    'apple',
    'appwrite',
    'auth0',
    'authentik',
    'autodesk',
    'bitbucket',
    'bitly',
    'box',
    'cloudflare',
    'dailymotion',
    'discord',
    'disqus',
    'dropbox',
    'etsy',
    'facebook',
    'figma',
    'fusionauth',
    'github',
    'gitlab',
    'google',
    'huggingface',
    'kakao',
    'keycloak',
    'kick',
    'linkedin',
    'microsoft',
    'naver',
    'notion',
    'oidc',
    'okta',
    'paypal',
    'paypalSandbox',
    'podio',
    'resend',
    'salesforce',
    'slack',
    'spotify',
    'stripe',
    'tiktok',
    'tradeshift',
    'tradeshiftBox',
    'twitch',
    'vipps',
    'vippsSandbox',
    'webflow',
    'wordpress',
    'x',
    'yahoo',
    'yammer',
    'yandex',
    'zoho',
    'zoom',
  ];

  /// What a client can offer besides signing in.
  static const allFeatures = [
    'emailVerification',
    'phoneVerification',
    'passwordRecovery',
    'mfa',
    'identities',
    'jwt',
    'push',
    'memberships',
  ];

  /// The ways to sign in the client offers.
  final Set<String> methods;

  /// The OAuth providers the client signs in through in the browser, when
  /// `oauthBrowser` is one of the [methods].
  final List<String> browserProviders;

  /// The providers whose ID tokens the server takes by itself, when
  /// `oauthNative` is one of the [methods].
  final List<String> nativeProviders;

  /// The providers that sign in through the deployed function, with their
  /// settings: the name of the provider to `clientId`.
  final Map<String, Map<String, String>> functionProviders;

  /// What the client offers besides signing in, a subset of [allFeatures].
  final Set<String> features;

  /// The labels of an account the application knows about.
  final List<String> labels;

  /// The preferences of an account.
  final List<PrefSpec> prefs;
}

/// A storage bucket declared in the spec.
class BucketSpec {
  /// Creates a [BucketSpec].
  const BucketSpec({
    required this.id,
    required this.model,
    required this.plural,
    required this.operations,
    this.permissions,
  });

  /// Reads the description of the bucket [id].
  factory BucketSpec.fromYaml(String id, YamlMap yaml) {
    final at = 'Bucket `$id`';
    const known = {'model', 'plural', 'operations', 'permissions'};
    final unknown = yaml.keys.where((key) => !known.contains(key));
    if (unknown.isNotEmpty) {
      throw GenerationException('$at: unknown keys ${unknown.join(', ')}.');
    }
    final operations = switch (yaml['operations']) {
      null => defaultOperations.toSet(),
      final YamlList list => list.map((e) => '$e').toSet(),
      _ => throw GenerationException('$at: `operations` must be a list.'),
    };
    final unknownOperations = operations.difference(allOperations.toSet());
    if (unknownOperations.isNotEmpty) {
      throw GenerationException(
        '$at: unknown operations ${unknownOperations.join(', ')}. Known '
        'operations: ${allOperations.join(', ')}.',
      );
    }
    final permissions = yaml['permissions'];
    if (permissions != null && !operations.contains('upload')) {
      throw GenerationException(
        '$at: `permissions` set the permissions of an uploaded file, but '
        'the client does not upload. Add `upload` to `operations` or remove '
        '`permissions`.',
      );
    }
    return BucketSpec(
      id: id,
      model: yaml['model'] as String?,
      plural: yaml['plural'] as String?,
      operations: operations,
      permissions: switch (permissions) {
        null => null,
        final YamlMap description => PermissionPolicy.custom(id, description),
        final Object name => PermissionPolicy.preset(id, '$name'),
      },
    );
  }

  /// The names of the operations a bucket client can offer.
  static const allOperations = [
    'upload',
    'get',
    'list',
    'update',
    'delete',
    'download',
    'view',
    'preview',
    'watch',
  ];

  /// The operations of a client whose spec does not list them.
  static const defaultOperations = [
    'upload',
    'get',
    'list',
    'delete',
    'download',
  ];

  /// The bucket id.
  final String id;

  /// The singular name of a file, from [model] or from the bucket id.
  String get modelName => model ?? pascal(singular(id));

  /// The name of the type of a file id, such as `PostImageId`.
  String get idType => '${modelName}Id';

  /// The stem of the file that declares [idType], such as `post_image_id`.
  String get idFile => '${snake(modelName)}_id';

  /// The singular name of a file of the bucket, such as `PostImage`.
  final String? model;

  /// The plural name, such as `PostImages`.
  final String? plural;

  /// The operations the client offers, a subset of [allOperations].
  final Set<String> operations;

  /// The permissions the client gives to every file it uploads, or null
  /// when the caller passes them with each call.
  final PermissionPolicy? permissions;
}

/// The spec file of a project: the server it talks to and the packages to
/// generate.
///
/// The file has one of two shapes. A single package is described by the
/// `package` and `tables` keys at the top. Several packages are described
/// under `packages`, by package name, each with its own `tables`.
class ProjectSpec {
  /// Creates a [ProjectSpec].
  const ProjectSpec({
    required this.appwrite,
    required this.endpoint,
    required this.project,
    required this.database,
    required this.snapshot,
    required this.packages,
  });

  /// Parses the YAML spec file.
  factory ProjectSpec.fromYaml(String source) {
    final yaml = loadYaml(source);
    if (yaml is! YamlMap) {
      throw const GenerationException('The spec must be a YAML mapping.');
    }
    final single = yaml.containsKey('package') || yaml.containsKey('tables');
    final many = yaml.containsKey('packages');
    if (single == many) {
      throw const GenerationException(
        'The spec needs either `package` with `tables`, for one package, or '
        '`packages`, for several. It cannot have both.',
      );
    }
    Spec._known(
      yaml,
      'The spec',
      {
        'appwrite', 'endpoint', 'project', 'database', 'snapshot', 'core',
        'workspace', 'package', 'packages', //
        // These describe the one package of the short form; next to
        // `packages` they would belong to no package.
        if (!many) ...{'tables', 'buckets', 'auth'},
      },
      hint: many
          ? ' With `packages`, `tables`, `buckets` and `auth` go under a '
                'package.'
          : '',
    );
    final appwrite = Spec._string(yaml, 'appwrite');
    final endpoint = yaml['endpoint'] as String?;
    final project = yaml['project'] as String?;
    final database = yaml['database'] as String?;
    final snapshot = yaml['snapshot'] as String? ?? 'schema.snapshot.json';
    final sharedCore = yaml['core'] as YamlMap?;
    final sharedWorkspace = yaml['workspace'] as bool? ?? false;

    Spec package(
      String name,
      YamlMap settings,
      YamlMap tables,
      YamlMap buckets,
      YamlMap? auth,
    ) => Spec(
      auth: auth == null ? null : AuthSpec.fromYaml(auth),
      appwrite: appwrite,
      endpoint: endpoint,
      project: project,
      database: database,
      snapshot: snapshot,
      packageName: name,
      packageDescription:
          settings['description'] as String? ??
          'Generated Appwrite data client.',
      output: settings['output'] as String? ?? name,
      corePath:
          ((settings['core'] as YamlMap?) ?? sharedCore)?['path'] as String?,
      coreGit: CoreGit.fromYaml((settings['core'] as YamlMap?) ?? sharedCore),
      isWorkspaceMember: settings['workspace'] as bool? ?? sharedWorkspace,
      tables: [
        for (final entry in tables.entries)
          Spec._table(
            entry.key as String,
            entry.value as YamlMap? ?? YamlMap(),
          ),
      ],
      buckets: [
        for (final entry in buckets.entries)
          BucketSpec.fromYaml(
            entry.key as String,
            entry.value as YamlMap? ?? YamlMap(),
          ),
      ],
    );

    YamlMap part(YamlMap of, String key, String at) => switch (of[key]) {
      null => YamlMap(),
      final YamlMap map => map,
      _ => throw GenerationException('$at: `$key` must be a mapping.'),
    };
    Spec described(String name, YamlMap settings, YamlMap holder) {
      if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name)) {
        throw GenerationException(
          'Package `$name`: the name of a package is lower case letters, '
          'digits and underscores, and starts with a letter.',
        );
      }
      Spec._known(settings, 'Package `$name`', {
        'description', 'output', 'core', 'workspace', //
        if (single) 'name' else ...{'tables', 'buckets', 'auth'},
      });
      final tables = part(holder, 'tables', 'Package `$name`');
      final buckets = part(holder, 'buckets', 'Package `$name`');
      final auth = switch (holder['auth']) {
        null => null,
        final YamlMap map => map,
        _ => throw GenerationException(
          'Package `$name`: `auth` must be a mapping.',
        ),
      };
      if (tables.isEmpty && buckets.isEmpty && auth == null) {
        throw GenerationException(
          'Package `$name` needs a `tables` mapping, a `buckets` mapping, '
          'an `auth` mapping, or several of them.',
        );
      }
      return package(name, settings, tables, buckets, auth);
    }

    final packages = [
      if (single)
        described(
          Spec._string(Spec._map(yaml, 'package'), 'name'),
          Spec._map(yaml, 'package'),
          yaml,
        )
      else
        for (final entry in Spec._map(yaml, 'packages').entries)
          described(
            entry.key as String,
            entry.value as YamlMap? ?? YamlMap(),
            entry.value as YamlMap? ?? YamlMap(),
          ),
    ];
    if (packages.isEmpty) {
      throw const GenerationException('The spec lists no packages.');
    }
    final outputs = <String>{};
    for (final package in packages) {
      if (!outputs.add(package.output)) {
        throw GenerationException(
          'Two packages are written to the same directory '
          '`${package.output}`.',
        );
      }
    }
    return ProjectSpec(
      appwrite: appwrite,
      endpoint: endpoint,
      project: project,
      database: database,
      snapshot: snapshot,
      packages: packages,
    );
  }

  /// The Appwrite release line the packages are generated for.
  final String appwrite;

  /// The API endpoint of the server the schema is pulled from.
  final String? endpoint;

  /// The id of the project the schema is pulled from.
  final String? project;

  /// The id of the database the tables belong to.
  final String? database;

  /// The path of the schema snapshot, relative to the spec. One snapshot
  /// holds the tables of every package.
  final String snapshot;

  /// The packages to generate.
  final List<Spec> packages;

  /// The ids of the tables of every package, each once, in order of first
  /// mention.
  List<String> get tableIds => {
    for (final package in packages)
      for (final table in package.tables) table.id,
  }.toList();

  /// The ids of the buckets of every package, each once, in order of first
  /// mention.
  List<String> get bucketIds => {
    for (final package in packages)
      for (final bucket in package.buckets) bucket.id,
  }.toList();
}

/// The declarative description of one generated package.
class Spec {
  /// Creates a [Spec].
  const Spec({
    required this.appwrite,
    required this.endpoint,
    required this.project,
    required this.database,
    required this.snapshot,
    required this.packageName,
    required this.packageDescription,
    required this.output,
    required this.corePath,
    required this.tables,
    this.coreGit,
    this.isWorkspaceMember = false,
    this.buckets = const [],
    this.auth,
  });

  /// Parses a spec that describes exactly one package.
  factory Spec.fromYaml(String source) {
    final packages = ProjectSpec.fromYaml(source).packages;
    if (packages.length != 1) {
      throw GenerationException(
        'The spec describes ${packages.length} packages, expected one.',
      );
    }
    return packages.single;
  }

  /// The Appwrite release line the package is generated for.
  final String appwrite;

  /// The API endpoint of the server the schema is pulled from.
  final String? endpoint;

  /// The id of the project the schema is pulled from.
  final String? project;

  /// The id of the database the tables belong to.
  final String? database;

  /// The path of the schema snapshot, relative to the spec.
  final String snapshot;

  /// The name of the generated package.
  final String packageName;

  /// The description of the generated package.
  final String packageDescription;

  /// The directory of the generated package, relative to the spec.
  final String output;

  /// The path of the runtime package, relative to the spec, when it is used
  /// from a local checkout.
  final String? corePath;

  /// The git repository of the runtime package, when it is used from one.
  final CoreGit? coreGit;

  /// Whether the package is a member of a pub workspace: its manifest then
  /// says `resolution: workspace`.
  final bool isWorkspaceMember;

  /// The tables to generate code for.
  final List<TableSpec> tables;

  /// The storage buckets to generate clients for.
  final List<BucketSpec> buckets;

  /// The client of the account of the user, when the package has one.
  final AuthSpec? auth;

  static TableSpec _table(String id, YamlMap yaml) {
    const known = {
      'model',
      'plural',
      'client',
      'operations',
      'columns',
      'relations',
      'permissions',
      'aggregates',
      'files',
      'list',
      'queries',
    };
    final unknown = yaml.keys.where((key) => !known.contains(key));
    if (unknown.isNotEmpty) {
      throw GenerationException(
        'Table `$id`: unknown keys ${unknown.join(', ')}.',
      );
    }
    final list = yaml['list'] as String? ?? 'partial';
    if (list != 'partial') {
      throw GenerationException(
        'Table `$id`: `list: $list` is not supported yet, only `partial`.',
      );
    }
    final queries = yaml['queries'] as YamlMap? ?? YamlMap();
    final hasClient = yaml['client'] as bool? ?? true;
    final operations = switch (yaml['operations']) {
      null => TableSpec.defaultOperations.toSet(),
      final YamlList list => list.map((e) => '$e').toSet(),
      _ => throw GenerationException(
        'Table `$id`: `operations` must be a list.',
      ),
    };
    final unknownOperations = operations.difference(
      TableSpec.allOperations.toSet(),
    );
    if (unknownOperations.isNotEmpty) {
      throw GenerationException(
        'Table `$id`: unknown operations ${unknownOperations.join(', ')}. '
        'Known operations: ${TableSpec.allOperations.join(', ')}.',
      );
    }
    if (!hasClient && yaml['permissions'] != null) {
      throw GenerationException(
        'Table `$id`: `client: false` generates no write methods, so '
        '`permissions` has nothing to apply to.',
      );
    }
    if (!hasClient && yaml['aggregates'] != null) {
      throw GenerationException(
        'Table `$id`: `client: false` generates the models only, it cannot '
        'be combined with `aggregates`.',
      );
    }
    if (!hasClient && (yaml['operations'] != null || queries.isNotEmpty)) {
      throw GenerationException(
        'Table `$id`: `client: false` generates the models only, it cannot '
        'be combined with `operations` or `queries`.',
      );
    }
    return TableSpec(
      id: id,
      model: yaml['model'] as String?,
      plural: yaml['plural'] as String?,
      operations: hasClient ? operations : const {},
      permissions: switch (yaml['permissions']) {
        null => null,
        final YamlMap description => PermissionPolicy.custom(id, description),
        final Object name => PermissionPolicy.preset(id, '$name'),
      },
      columns: _columns('Table `$id`', yaml),
      files: switch (yaml['files']) {
        null => const {},
        final YamlMap files => {
          for (final entry in files.entries) '${entry.key}': '${entry.value}',
        },
        _ => throw GenerationException(
          'Table `$id`: `files` must map column keys to bucket ids.',
        ),
      },
      aggregates: [
        for (final entry
            in (yaml['aggregates'] as YamlMap? ?? YamlMap()).entries)
          _aggregate(id, entry.key as String, entry.value),
      ],
      relations: _relations(id, yaml),
      queries: [
        for (final entry in queries.entries)
          _query(id, entry.key as String, entry.value),
      ],
    );
  }

  static AggregateSpec _aggregate(String table, String name, Object? yaml) {
    final at = 'Aggregate `$table.$name`';
    if (yaml is! YamlMap) {
      throw GenerationException('$at must be a mapping.');
    }
    const known = {
      'doc',
      'model',
      'select',
      'where',
      'groupBy',
      'having',
      'orderBy',
    };
    final unknown = yaml.keys.where((key) => !known.contains(key));
    if (unknown.isNotEmpty) {
      throw GenerationException('$at: unknown keys ${unknown.join(', ')}.');
    }
    final model = yaml['model'];
    if (model is! String || !RegExp(r'^[A-Z][A-Za-z0-9]*$').hasMatch(model)) {
      throw GenerationException(
        '$at needs a `model`: the name of the class that holds its result, '
        'in UpperCamelCase.',
      );
    }
    final select = yaml['select'];
    if (select is! YamlMap || select.isEmpty) {
      throw GenerationException(
        '$at needs `select`: what to compute, such as `count: count(*)`.',
      );
    }
    final groupBy = _strings(yaml, 'groupBy');
    if (groupBy.isEmpty &&
        (yaml['having'] != null || yaml['orderBy'] != null)) {
      throw GenerationException(
        '$at has `having` or `orderBy` but no `groupBy`. Without groups '
        'there is one result, with nothing to pick from or to sort.',
      );
    }
    return AggregateSpec(
      name: name,
      doc: (yaml['doc'] as String? ?? '').trim(),
      model: model,
      select: {
        for (final entry in select.entries) '${entry.key}': '${entry.value}',
      },
      where: [
        for (final item in yaml['where'] as YamlList? ?? YamlList())
          Condition.fromYaml(item, at),
      ],
      groupBy: groupBy,
      having: _strings(yaml, 'having'),
      orderBy: _strings(yaml, 'orderBy'),
    );
  }

  static QuerySpec _query(String table, String name, Object? yaml) {
    final at = 'Query `$table.$name`';
    if (yaml is! YamlMap) {
      throw GenerationException('$at must be a mapping.');
    }
    const known = {
      'doc',
      'by',
      'where',
      'orderBy',
      'model',
      'columns',
      'relations',
    };
    final unknown = yaml.keys.where((key) => !known.contains(key));
    if (unknown.isNotEmpty) {
      throw GenerationException('$at: unknown keys ${unknown.join(', ')}.');
    }
    final model = yaml['model'] as String?;
    final shaped = yaml['columns'] != null || yaml['relations'] != null;
    if (shaped && model == null) {
      throw GenerationException(
        '$at chooses `columns` or `relations` of its own, so it needs a '
        '`model`: the name of the class that holds them.',
      );
    }
    if (model != null && !shaped) {
      throw GenerationException(
        '$at has a `model` but no `columns` or `relations` of its own. '
        'Without them it returns the row model of the table.',
      );
    }
    final byId = switch (yaml['by']) {
      null => false,
      'id' => true,
      final other => throw GenerationException(
        '$at: `by: $other` is not known. The only value is `id`: read one '
        'row by its id.',
      ),
    };
    if (byId && (yaml['where'] != null || yaml['orderBy'] != null)) {
      throw GenerationException(
        '$at reads one row by its id, so it cannot have `where` or '
        '`orderBy`.',
      );
    }
    if (byId && model == null) {
      throw GenerationException(
        '$at reads one row by its id. Without a `model` of its own it would '
        'repeat the `get` operation of the client.',
      );
    }
    return QuerySpec(
      name: name,
      byId: byId,
      doc: (yaml['doc'] as String? ?? '').trim(),
      where: [
        for (final item in yaml['where'] as YamlList? ?? YamlList())
          Condition.fromYaml(item, at),
      ],
      orderBy: _strings(yaml, 'orderBy'),
      model: model,
      columns: _columns(at, yaml),
      relations: _relations(table, yaml),
    );
  }

  static List<String>? _columns(String at, YamlMap yaml) =>
      switch (yaml['columns']) {
        null => null,
        final YamlList list when list.isNotEmpty =>
          list.map((column) => '$column').toList(),
        _ => throw GenerationException(
          '$at: `columns` must be a non-empty list of column keys.',
        ),
      };

  static Map<String, RelationLoad> _relations(String table, YamlMap yaml) => {
    for (final entry in (yaml['relations'] as YamlMap? ?? YamlMap()).entries)
      entry.key as String: _relationLoad(
        table,
        entry.key as String,
        entry.value,
      ),
  };

  static RelationLoad _relationLoad(String table, String key, Object? yaml) =>
      switch (yaml) {
        'none' => const RelationLoad(RelationLoadMode.none),
        'id' => const RelationLoad(RelationLoadMode.id),
        'all' => const RelationLoad(RelationLoadMode.all),
        final YamlList columns when columns.isNotEmpty => RelationLoad(
          RelationLoadMode.columns,
          columns.map((column) => '$column').toList(),
        ),
        _ => throw GenerationException(
          'Relationship `$table.$key`: expected `none`, `id`, `all` or a list '
          'of column keys of the related table.',
        ),
      };

  static YamlMap _map(YamlMap yaml, String key) => switch (yaml[key]) {
    final YamlMap map => map,
    _ => throw GenerationException('The spec needs a `$key` mapping.'),
  };

  /// Fails when [yaml] has a key that is not in [keys]: a misspelled key
  /// would otherwise be left out without a word.
  static void _known(
    YamlMap yaml,
    String at,
    Set<String> keys, {
    String hint = '',
  }) {
    final unknown = yaml.keys.where((key) => !keys.contains(key)).toList();
    if (unknown.isEmpty) return;
    throw GenerationException(
      '$at: unknown key${unknown.length == 1 ? '' : 's'} '
      '${unknown.map((key) => '`$key`').join(', ')}. Known keys: '
      '${(keys.toList()..sort()).join(', ')}.$hint',
    );
  }

  static String _string(YamlMap yaml, String key) => switch (yaml[key]) {
    final String value => value,
    final num value => '$value',
    _ => throw GenerationException('The spec needs a `$key` value.'),
  };

  static List<String> _strings(YamlMap yaml, String key) =>
      (yaml[key] as YamlList? ?? YamlList()).map((e) => '$e').toList();
}

/// The runtime package taken from a git repository: `core.git` of the spec.
class CoreGit {
  /// Creates a [CoreGit].
  const CoreGit({required this.url, required this.path, this.ref});

  /// Reads `core`, or returns null when it names no repository.
  static CoreGit? fromYaml(YamlMap? core) {
    final git = core?['git'];
    if (git == null) return null;
    if (core!['path'] != null) {
      throw const GenerationException(
        '`core` takes either `path` or `git`, not both.',
      );
    }
    return switch (git) {
      final String url => CoreGit(url: url, path: defaultPath),
      YamlMap(nodes: _) when git['url'] is String => CoreGit(
        url: git['url'] as String,
        ref: git['ref'] as String?,
        path: git['path'] as String? ?? defaultPath,
      ),
      _ => throw const GenerationException(
        '`core.git` is the address of a repository, or a map with `url` and '
        'optionally `ref` and `path`.',
      ),
    };
  }

  /// Where the runtime package lives in its own repository.
  static const defaultPath = 'packages/appwrite_typed';

  /// The address of the repository.
  final String url;

  /// The branch, tag or commit; the default branch when null.
  final String? ref;

  /// The directory of the package inside the repository.
  final String path;
}
