import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:source_span/source_span.dart';

export 'package:appwrite_typed_gen/src/spec_reader.dart' show SpecText;

/// One entry of a `where` list.
sealed class Condition {
  const Condition();

  /// Reads one entry of the `where` list of [at].
  factory Condition.read(SpecNode node, String at) {
    if (node is! SpecMap) return Comparison(node.name(), node.span);
    final entries = node.entries();
    final nested = entries.length == 1 ? entries.single.$2 : null;
    final key = entries.length == 1 ? entries.single.$1.value : '';
    if ((key != 'or' && key != 'and') || nested is! SpecList) {
      node.fail(
        '$at: a filter is `<column> <operator> <value>`, or a group: `or:` '
        'or `and:` with a list of filters under it.',
      );
    }
    final items = nested.items;
    if (items.length < 2) {
      nested.fail('$at: a group under `$key` needs at least two filters.');
    }
    return ConditionGroup(
      isOr: key == 'or',
      conditions: [for (final item in items) Condition.read(item, at)],
    );
  }
}

/// A filter on one column: `<column> <operator> <value>`.
final class Comparison extends Condition {
  /// Creates a [Comparison].
  const Comparison(this.expression, [this.span]);

  /// The filter as written in the spec.
  final String expression;

  /// Where the filter is in the spec file.
  final SourceSpan? span;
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
    this.span,
  });

  /// The method name.
  final String name;

  /// Where the query is declared in the spec file.
  final SourceSpan? span;

  /// The doc comment of the method.
  final String doc;

  /// Filters, all of which must hold.
  final List<Condition> where;

  /// Sort expressions.
  final List<SpecText> orderBy;

  /// The name of the model of the query's own shape of a row, without the
  /// `Document` suffix. Null when the query returns the row model of the
  /// table.
  final String? model;

  /// The keys of the columns of the query's own shape, or null for every
  /// column.
  final List<SpecText>? columns;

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
    this.span,
  });

  /// The method name.
  final String name;

  /// Where the aggregate is declared in the spec file.
  final SourceSpan? span;

  /// The doc comment of the method.
  final String doc;

  /// The name of the class that holds one result.
  final String model;

  /// What to compute: the name of each result to its function, such as
  /// `averageAge` to `avg(age)`.
  final Map<String, SpecText> select;

  /// Filters that pick the rows to compute over.
  final List<Condition> where;

  /// The keys of the columns to group the rows by.
  final List<SpecText> groupBy;

  /// Conditions on the results that pick the groups to return.
  final List<SpecText> having;

  /// Sort expressions over the results and the grouped columns.
  final List<SpecText> orderBy;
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
  const RelationLoad(this.mode, {this.columns = const [], this.span});

  /// How much is loaded.
  final RelationLoadMode mode;

  /// The keys of the columns to load, for [RelationLoadMode.columns].
  final List<SpecText> columns;

  /// Where the relationship is configured in the spec file.
  final SourceSpan? span;
}

/// The row permissions the client gives to every row it creates.
///
/// Either one of the ready-made sets of the runtime package, named in the
/// spec, or a description of the spec's own: who reads, updates and deletes.
class PermissionPolicy {
  /// One of the ready-made sets, by its name.
  factory PermissionPolicy.preset(String owner, SpecText name) {
    const sets = {
      'private': ['ownerId'],
      'publicRead': ['ownerId'],
      'usersRead': ['ownerId'],
      'teamRead': ['ownerId', 'teamId'],
      'team': ['teamId'],
      'readOnly': <String>[],
    };
    final parameters = sets[name.value];
    if (parameters == null) {
      throw GenerationException(
        '$owner: `permissions: $name` is not known. Known sets: '
        '${sets.keys.join(', ')}. For anything else describe the permissions '
        'as `read`, `update` and `delete` lists.',
        span: name.span,
        hint: didYouMean(name.value, sets.keys),
      );
    }
    final arguments = parameters.map((p) => '$p: $p').join(', ');
    return PermissionPolicy._(
      label: name.value,
      parameters: parameters,
      expression: 'RowPermissions.$name($arguments)',
    );
  }

  /// A description of the spec's own: lists of roles by action.
  factory PermissionPolicy.custom(String owner, SpecMap yaml) {
    final at = '$owner, `permissions`';
    const actions = {
      'read': ['read'],
      'update': ['update'],
      'delete': ['delete'],
      'write': ['update', 'delete'],
    };
    final parameters = <String>[];
    final grants = <String>[];
    for (final (action, roles) in yaml.entries()) {
      if (action.value == 'create') {
        throw GenerationException(
          '$at: a row cannot carry a `create` permission. Who may create '
          'rows is a permission of the table, set in the console.',
          span: action.span,
        );
      }
      final expanded = actions[action.value];
      if (expanded == null) {
        throw GenerationException(
          '$at: unknown action `$action`. Known actions: '
          '${actions.keys.join(', ')}.',
          span: action.span,
          hint: didYouMean(action.value, actions.keys),
        );
      }
      if (roles is! SpecList || roles.isEmpty) {
        roles.fail('$at: `$action` must be a non-empty list of roles.');
      }
      for (final role in roles.items) {
        if (role is! SpecScalar || role.value is! String) {
          role.fail(
            '$at, `$action`: a role must be plain text such as '
            r'`user:$peerId`, without a space after the colon. '
            'YAML read it as something else.',
          );
        }
        final expression = _role(
          At('$at, `$action`', role.span),
          role.text(),
          parameters,
        );
        for (final permission in expanded) {
          final grant = 'Permission.$permission($expression)';
          if (!grants.contains(grant)) grants.add(grant);
        }
      }
    }
    if (grants.isEmpty) {
      yaml.fail('$at: the description grants nothing.');
    }
    return PermissionPolicy._(
      label: 'custom',
      parameters: parameters,
      expression: '[${grants.map((grant) => '$grant,').join()}]',
    );
  }
  const PermissionPolicy._({
    required this.label,
    required this.parameters,
    required this.expression,
  });

  /// Reads `permissions` of the table or the bucket [owner]: the name of a
  /// ready-made set, or a description of the spec's own.
  static PermissionPolicy? read(String owner, SpecNode? node) => switch (node) {
    null => null,
    final SpecMap description => PermissionPolicy.custom(
      owner,
      description,
    ),
    final SpecScalar name => PermissionPolicy.preset(
      owner,
      name.located(),
    ),
    SpecList() => node.fail(
      '$owner: `permissions` is the name of a ready-made set, or `read`, '
      '`update` and `delete` lists of roles.',
    ),
  };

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
  static String _role(At at, String role, List<String> parameters) {
    GenerationException unknown() => GenerationException(
      '$at: cannot read the role `$role`. Known roles: any, guests, users, '
      'users/verified, users/unverified, owner, user:<id>, '
      'user:<id>/verified, team:<id>, team:<id>/<role>, member:<id>, '
      r'label:<name>. An id is a literal or a $parameter of the method.',
      span: at.span,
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
          span: at.span,
        );
      }
      if (_reserved.contains(name)) {
        throw GenerationException(
          '$at: the parameter `$raw` would clash with a parameter the method '
          'already has. Choose another name.',
          span: at.span,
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
    this.span,
  });

  /// Where the table is declared in the spec file.
  final SourceSpan? span;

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
  final List<SpecText>? columns;

  /// How relationships are loaded, by column key. A relationship that is not
  /// listed loads its default: the id for one related row, nothing for many.
  final Map<String, RelationLoad> relations;

  /// The permissions the client gives to every row it creates, or null when
  /// the caller passes them with each call.
  final PermissionPolicy? permissions;

  /// The aggregate queries of the client.
  final List<AggregateSpec> aggregates;

  /// The columns that hold the id of a file, column key to bucket id. The
  /// place of the bucket id is the place of the entry.
  final Map<String, SpecText> files;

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
  factory PrefSpec.read(SpecText name, SpecNode node) {
    final at = '`auth.prefs.$name`';
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name.value)) {
      throw GenerationException(
        '$at: a preference is named in lowerCamelCase, for example '
        '`onboarded`.',
        span: name.span,
      );
    }
    final settings = switch (node) {
      SpecScalar(value: String()) => null,
      SpecMap() => node.map(at),
      _ => node.fail('$at must be a type or a mapping with `type`.'),
    };
    final typeNode = settings == null ? node : settings['type'];
    final type = typeNode?.name();
    if (type == null || !types.contains(type)) {
      (typeNode ?? node).fail(
        '$at: unknown type `$type`. Known types: ${types.join(', ')}.',
        hint: type == null ? null : didYouMean(type, types),
      );
    }
    final values = [
      for (final value in settings?['values']?.list().names() ?? <SpecText>[])
        value.value,
    ];
    if ((type == 'enum') != values.isNotEmpty) {
      node.fail(
        '$at: `values` lists the values of an `enum` and goes with no other '
        'type.',
      );
    }
    final defaultNode = settings?['default'];
    final defaultValue = switch (defaultNode) {
      null => null,
      SpecScalar(:final value) => value,
      _ => defaultNode.fail('$at: the default must be a single value.'),
    };
    final fits = switch (type) {
      _ when defaultValue == null => true,
      'string' => defaultValue is String,
      'int' => defaultValue is int,
      'double' => defaultValue is num,
      'bool' => defaultValue is bool,
      _ => values.contains('$defaultValue'),
    };
    if (!fits) {
      defaultNode!.fail(
        '$at: the default `$defaultValue` is not a value of the type '
        '`$type`.',
      );
    }
    settings?.close();
    return PrefSpec(
      name: name.value,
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
  factory AuthSpec.read(SpecMap yaml) {
    final listed = yaml['methods'];
    if (listed is! SpecList) {
      (listed ?? yaml).fail(
        '`auth` needs `methods`: the list of the ways to sign in. Known '
        'methods: ${allMethods.join(', ')}.',
      );
    }
    final methods = <String>{};
    final browserProviders = <String>[];
    // A provider the server takes by itself is written as its name; one that
    // goes through the deployed function, as a mapping with its settings.
    final nativeNames = <String>[];
    final functionProviders = <String, Map<String, String>>{};
    for (final entry in listed.items) {
      if (entry is! SpecMap) {
        methods.add(entry.name());
        continue;
      }
      final (method, settings) = _single(
        entry,
        '`auth.methods`: a method is its name, or its name with its '
        'settings under it, for example `- oauthBrowser: [google, apple]`.',
      );
      methods.add(method.value);
      final items = switch (settings) {
        SpecScalar(value: null) => const <SpecNode>[],
        _ when !allMethods.contains(method.value) => const <SpecNode>[],
        _ => settings.list().items,
      };
      switch (method.value) {
        case 'oauthBrowser':
          browserProviders.addAll([for (final item in items) item.name()]);
        case 'oauthNative':
          for (final item in items) {
            if (item is! SpecMap) {
              final name = item.name();
              nativeNames.add(name);
              if (allFunctionProviders.contains(name)) {
                functionProviders[name] = const {};
              }
              continue;
            }
            final (provider, described) = _single(
              item,
              '`auth.methods`, `oauthNative`: a provider is its name, or its '
              'name with its settings under it, for example '
              '`- yandex: {clientId: ...}`.',
            );
            nativeNames.add(provider.value);
            functionProviders[provider.value] = switch (described) {
              SpecMap() => {
                for (final (key, value) in described.entries())
                  key.value: value.name(),
              },
              _ => const {},
            };
          }
        case final other when allMethods.contains(other) && items.isNotEmpty:
          settings.fail('`auth.methods`: `$other` takes no settings.');
      }
    }
    final nativeProviders = [
      for (final name in nativeNames)
        if (allNativeProviders.contains(name)) name,
    ];
    final unknownMethods = methods.difference(allMethods.toSet());
    if (methods.isEmpty || unknownMethods.isNotEmpty) {
      listed.fail(
        '`auth.methods`: ${methods.isEmpty ? 'the list is empty' : 'unknown '
                  'methods ${unknownMethods.join(', ')}'}. Known methods: '
        '${allMethods.join(', ')}.',
        hint: unknownMethods.length == 1
            ? didYouMean(unknownMethods.single, allMethods)
            : null,
      );
    }
    if (methods.contains('oauthBrowser') && browserProviders.isEmpty) {
      listed.fail(
        '`auth.methods`: `oauthBrowser` needs the list of the providers, for '
        'example `- oauthBrowser: [google, apple]`.',
      );
    }
    final unknownProviders = browserProviders.toSet().difference(
      allOAuthProviders.toSet(),
    );
    if (unknownProviders.isNotEmpty ||
        browserProviders.toSet().length != browserProviders.length) {
      listed.fail(
        '`auth.methods`, `oauthBrowser`: '
        '${unknownProviders.isEmpty ? 'a provider is listed twice' : 'unknown '
                  'providers ${unknownProviders.join(', ')}'}. '
        'Known providers: '
        '${allOAuthProviders.join(', ')}.',
        hint: unknownProviders.length == 1
            ? didYouMean(unknownProviders.single, allOAuthProviders)
            : null,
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
      listed.fail(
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
        listed.fail(
          '`auth.methods`, `oauthNative`: `$name` takes no settings, write '
          'it as `- $name`.',
        );
      }
      if (settings.keys.toSet().difference({'clientId'}).isNotEmpty ||
          (settings['clientId'] ?? '').isEmpty) {
        listed.fail(
          '`auth.methods`, `oauthNative`: `$name` needs `clientId`, the id '
          'of the application at the provider, and nothing else: '
          '`- $name: {clientId: ...}`. The deployed function refuses the '
          'tokens issued for any other application.',
        );
      }
    }
    final labelsNode = yaml['labels']?.list();
    final labels = [
      for (final label in labelsNode?.names() ?? <SpecText>[]) label.value,
    ];
    if (labels.toSet().length != labels.length) {
      labelsNode!.fail('`auth.labels` lists a label twice.');
    }
    final featuresNode = yaml['features']?.list();
    final features = {
      for (final feature in featuresNode?.names() ?? <SpecText>[])
        feature.value,
    };
    final unknownFeatures = features.difference(allFeatures.toSet());
    if (unknownFeatures.isNotEmpty) {
      featuresNode!.fail(
        '`auth.features`: unknown features ${unknownFeatures.join(', ')}. '
        'Known features: ${allFeatures.join(', ')}.',
        hint: unknownFeatures.length == 1
            ? didYouMean(unknownFeatures.single, allFeatures)
            : null,
      );
    }
    final prefs = [
      for (final (name, node)
          in yaml['prefs']?.map().entries() ?? const <(SpecText, SpecNode)>[])
        ?yaml.problems.guard(() => PrefSpec.read(name, node)),
    ];
    yaml.close();
    return AuthSpec(
      methods: methods,
      browserProviders: browserProviders,
      nativeProviders: nativeProviders,
      functionProviders: functionProviders,
      features: features,
      labels: labels,
      prefs: prefs,
    );
  }

  /// The one entry of [node], a mapping written to give a name its settings.
  static (SpecText, SpecNode) _single(SpecMap node, String message) {
    final entries = node.entries();
    if (entries.length != 1) node.fail(message);
    return entries.single;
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
    this.span,
  });

  /// Reads the description of the bucket [id].
  factory BucketSpec.read(SpecText id, SpecMap yaml) {
    final at = 'Bucket `$id`';
    final operations = _operations(
      yaml,
      at,
      all: allOperations,
      byDefault: defaultOperations,
    );
    final permissions = yaml['permissions'];
    if (permissions != null && !operations.contains('upload')) {
      permissions.fail(
        '$at: `permissions` set the permissions of an uploaded file, but '
        'the client does not upload. Add `upload` to `operations` or remove '
        '`permissions`.',
      );
    }
    final bucket = BucketSpec(
      id: id.value,
      span: id.span,
      model: yaml['model']?.text(),
      plural: yaml['plural']?.text(),
      operations: operations,
      permissions: PermissionPolicy.read(at, permissions),
    );
    yaml.close();
    return bucket;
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

  /// Where the bucket is declared in the spec file.
  final SourceSpan? span;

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
  ///
  /// [sourceUrl] is the address of the file, which the problems found in it
  /// are reported with. Everything that is wrong with the spec itself is
  /// found in one go and thrown together.
  factory ProjectSpec.fromYaml(String source, {Uri? sourceUrl}) {
    final problems = Problems();
    final yaml = readSpec(source, sourceUrl: sourceUrl, problems: problems);
    final single = yaml.contains('package') || yaml.contains('tables');
    final many = yaml.contains('packages');
    if (single == many) {
      yaml.fail(
        'The spec needs either `package` with `tables`, for one package, or '
        '`packages`, for several. It cannot have both.',
      );
    }
    final appwriteNode = problems.guard(
      () => yaml.need('appwrite', 'The spec needs a `appwrite` value.'),
    );
    final appwrite = problems.guard(() => appwriteNode?.located());
    final endpoint = problems.guard(() => yaml['endpoint']?.text());
    final project = problems.guard(() => yaml['project']?.name());
    final database = problems.guard(() => yaml['database']?.name());
    final snapshot =
        problems.guard(() => yaml['snapshot']?.text()) ??
        'schema.snapshot.json';
    final sharedCore = problems.guard(() => _core(yaml));
    final sharedWorkspace = problems.guard(
      () => yaml['workspace']?.boolean(),
    );

    // The settings of a package and what it holds are one mapping when the
    // spec lists several packages, and two when it describes one: `package`
    // and the spec itself.
    Spec described(SpecText name, SpecMap settings, SpecMap holder) {
      final at = 'Package `$name`';
      if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name.value)) {
        throw GenerationException(
          '$at: the name of a package is lower case letters, digits and '
          'underscores, and starts with a letter.',
          span: name.span,
        );
      }
      final description = problems.guard(
        () => settings['description']?.text(),
      );
      final output = problems.guard(() => settings['output']?.text());
      final core = problems.guard(() => _core(settings));
      final isWorkspaceMember = problems.guard(
        () => settings['workspace']?.boolean(),
      );
      final tables = [
        for (final (id, node)
            in holder['tables']?.map().entries() ??
                const <(SpecText, SpecNode)>[])
          ?problems.guard(
            () => Spec._table(id, node.mapOrEmpty('Table `$id`')),
          ),
      ];
      final buckets = [
        for (final (id, node)
            in holder['buckets']?.map().entries() ??
                const <(SpecText, SpecNode)>[])
          ?problems.guard(
            () => BucketSpec.read(id, node.mapOrEmpty('Bucket `$id`')),
          ),
      ];
      final authNode = holder['auth']?.map('`auth`');
      final auth = authNode == null
          ? null
          : problems.guard(() => AuthSpec.read(authNode));
      if ((holder['tables']?.map().isEmpty ?? true) &&
          (holder['buckets']?.map().isEmpty ?? true) &&
          authNode == null) {
        throw GenerationException(
          '$at needs a `tables` mapping, a `buckets` mapping, an `auth` '
          'mapping, or several of them.',
          span: name.span,
        );
      }
      return Spec(
        auth: auth,
        appwrite: appwrite?.value ?? '',
        appwriteSpan: appwrite?.span,
        endpoint: endpoint,
        project: project,
        database: database,
        snapshot: snapshot,
        packageName: name.value,
        packageDescription: description ?? 'Generated Appwrite data client.',
        output: output ?? name.value,
        corePath: (core?.isSet ?? false) ? core?.path : sharedCore?.path,
        coreGit: (core?.isSet ?? false) ? core?.git : sharedCore?.git,
        isWorkspaceMember: isWorkspaceMember ?? sharedWorkspace ?? false,
        tables: tables,
        buckets: buckets,
        span: name.span,
      );
    }

    final packages = <Spec>[];
    if (single) {
      final package = problems.guard(() {
        final settings = yaml
            .need('package', 'The spec needs a `package` mapping.')
            .map('`package`');
        final name = settings
            .need('name', 'The spec needs a `name` value.')
            .located();
        final spec = described(name, settings, yaml);
        settings.close();
        return spec;
      });
      if (package != null) packages.add(package);
    } else {
      final listed = problems.guard(
        () => yaml
            .need('packages', 'The spec needs a `packages` mapping.')
            .map()
            .entries(),
      );
      for (final (name, node) in listed ?? const <(SpecText, SpecNode)>[]) {
        final package = problems.guard(() {
          final settings = node.mapOrEmpty('Package `$name`');
          final spec = described(name, settings, settings);
          settings.close();
          return spec;
        });
        if (package != null) packages.add(package);
      }
      if (listed != null && listed.isEmpty) {
        problems.add(
          Problem('The spec lists no packages.', span: yaml['packages']?.span),
        );
      }
    }
    yaml.close(
      // `tables`, `buckets` and `auth` describe the one package of the short
      // form; next to `packages` they would belong to no package.
      note: many
          ? ' With `packages`, `tables`, `buckets` and `auth` go under a '
                'package.'
          : '',
    );
    final outputs = <String>{};
    for (final package in packages) {
      if (!outputs.add(package.output)) {
        problems.add(
          Problem(
            'Two packages are written to the same directory '
            '`${package.output}`.',
            span: package.span,
          ),
        );
      }
    }
    problems.throwIfAny();
    return ProjectSpec(
      appwrite: appwrite!.value,
      endpoint: endpoint,
      project: project,
      database: database,
      snapshot: snapshot,
      packages: packages,
    );
  }

  /// Reads `core` of [holder]: where the runtime package is taken from.
  static ({bool isSet, String? path, CoreGit? git}) _core(SpecMap holder) {
    final core = holder['core']?.map();
    if (core == null) return (isSet: false, path: null, git: null);
    final path = core['path'];
    final git = core['git'];
    if (path != null && git != null) {
      core.fail('`core` takes either `path` or `git`, not both.');
    }
    final repository = switch (git) {
      null => null,
      SpecScalar() => CoreGit(url: git.text(), path: CoreGit.defaultPath),
      SpecMap() => () {
        final repository = CoreGit(
          url: git
              .need(
                'url',
                '`core.git` is the address of a repository, or a map with '
                    '`url` and optionally `ref` and `path`.',
              )
              .text(),
          ref: git['ref']?.name(),
          path: git['path']?.text() ?? CoreGit.defaultPath,
        );
        git.close();
        return repository;
      }(),
      SpecList() => git.fail(
        '`core.git` is the address of a repository, or a map with `url` and '
        'optionally `ref` and `path`.',
      ),
    };
    core.close();
    return (isSet: true, path: path?.text(), git: repository);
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
    this.appwriteSpan,
    this.span,
  });

  /// Parses a spec that describes exactly one package.
  factory Spec.fromYaml(String source, {Uri? sourceUrl}) {
    final packages = ProjectSpec.fromYaml(
      source,
      sourceUrl: sourceUrl,
    ).packages;
    if (packages.length != 1) {
      throw GenerationException(
        'The spec describes ${packages.length} packages, expected one.',
      );
    }
    return packages.single;
  }

  /// The Appwrite release line the package is generated for.
  final String appwrite;

  /// Where the release line is written in the spec file.
  final SourceSpan? appwriteSpan;

  /// Where the package is named in the spec file.
  final SourceSpan? span;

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

  static TableSpec _table(SpecText id, SpecMap yaml) {
    final at = 'Table `$id`';
    // Each setting of a table is read on its own: a mistake in one of them
    // does not hide the mistakes in the others, or in the queries.
    final problems = yaml.problems
      ..guard(() {
        final node = yaml['list'];
        final list = node?.name() ?? 'partial';
        if (list != 'partial') {
          node!.fail(
            '$at: `list: $list` is not supported yet, only `partial`.',
          );
        }
      });
    final queries = problems.guard(() => yaml['queries']?.map());
    final aggregates = problems.guard(() => yaml['aggregates']?.map());
    final hasClient = problems.guard(() => yaml['client']?.boolean()) ?? true;
    final operations = problems.guard(
      () => _operations(
        yaml,
        at,
        all: TableSpec.allOperations,
        byDefault: TableSpec.defaultOperations,
      ),
    );
    final permissions = yaml['permissions'];
    problems.guard(() {
      if (hasClient) return;
      if (permissions != null) {
        permissions.fail(
          '$at: `client: false` generates no write methods, so `permissions` '
          'has nothing to apply to.',
        );
      }
      if (aggregates != null) {
        aggregates.fail(
          '$at: `client: false` generates the models only, it cannot be '
          'combined with `aggregates`.',
        );
      }
      if (yaml.contains('operations') || !(queries?.isEmpty ?? true)) {
        yaml['client']!.fail(
          '$at: `client: false` generates the models only, it cannot be '
          'combined with `operations` or `queries`.',
        );
      }
    });
    final table = TableSpec(
      id: id.value,
      span: id.span,
      model: problems.guard<String?>(() => yaml['model']?.text()),
      plural: problems.guard<String?>(() => yaml['plural']?.text()),
      operations: hasClient ? operations ?? const {} : const {},
      permissions: problems.guard<PermissionPolicy?>(
        () => PermissionPolicy.read(at, permissions),
      ),
      columns: problems.guard<List<SpecText>?>(() => _columns(yaml)),
      files:
          problems.guard(
            () => switch (yaml['files']) {
              null => const <String, SpecText>{},
              final SpecMap files => {
                for (final (column, bucket) in files.entries())
                  column.value: SpecText(bucket.name(), column.span),
              },
              final other => other.fail(
                '$at: `files` must map column keys to bucket ids.',
              ),
            },
          ) ??
          const {},
      aggregates: [
        for (final (name, node)
            in aggregates?.entries() ?? const <(SpecText, SpecNode)>[])
          ?problems.guard(() => _aggregate(id.value, name, node)),
      ],
      relations: problems.guard(() => _relations(id.value, yaml)) ?? const {},
      queries: [
        for (final (name, node)
            in queries?.entries() ?? const <(SpecText, SpecNode)>[])
          ?problems.guard(() => _query(id.value, name, node)),
      ],
    );
    yaml.close();
    return table;
  }

  static AggregateSpec _aggregate(String table, SpecText name, SpecNode node) {
    final at = 'Aggregate `$table.$name`';
    final yaml = node.map(at);
    final modelNode = yaml['model'];
    final model = switch (modelNode) {
      SpecScalar(value: final String model)
          when RegExp(r'^[A-Z][A-Za-z0-9]*$').hasMatch(model) =>
        model,
      _ => (modelNode ?? yaml).fail(
        '$at needs a `model`: the name of the class that holds its result, '
        'in UpperCamelCase.',
      ),
    };
    final select = yaml['select'];
    if (select is! SpecMap || select.isEmpty) {
      (select ?? yaml).fail(
        '$at needs `select`: what to compute, such as `count: count(*)`.',
      );
    }
    final groupBy = _names(yaml, 'groupBy');
    final having = _names(yaml, 'having');
    final orderBy = _names(yaml, 'orderBy');
    if (groupBy.isEmpty && (having.isNotEmpty || orderBy.isNotEmpty)) {
      yaml.fail(
        '$at has `having` or `orderBy` but no `groupBy`. Without groups '
        'there is one result, with nothing to pick from or to sort.',
      );
    }
    final aggregate = AggregateSpec(
      name: name.value,
      span: name.span,
      doc: (yaml['doc']?.text() ?? '').trim(),
      model: model,
      select: {
        for (final (alias, expression) in select.entries())
          alias.value: SpecText(expression.name(), alias.span),
      },
      where: _where(yaml, at),
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
    );
    yaml.close();
    return aggregate;
  }

  static QuerySpec _query(String table, SpecText name, SpecNode node) {
    final at = 'Query `$table.$name`';
    final yaml = node.map(at);
    final model = yaml['model']?.text();
    final columns = _columns(yaml);
    final relations = _relations(table, yaml);
    final shaped = columns != null || yaml.contains('relations');
    if (shaped && model == null) {
      yaml.fail(
        '$at chooses `columns` or `relations` of its own, so it needs a '
        '`model`: the name of the class that holds them.',
      );
    }
    if (model != null && !shaped) {
      yaml['model']!.fail(
        '$at has a `model` but no `columns` or `relations` of its own. '
        'Without them it returns the row model of the table.',
      );
    }
    final byNode = yaml['by'];
    final byId = switch (byNode?.name()) {
      null => false,
      'id' => true,
      final other => byNode!.fail(
        '$at: `by: $other` is not known. The only value is `id`: read one '
        'row by its id.',
      ),
    };
    final where = _where(yaml, at);
    final orderBy = _names(yaml, 'orderBy');
    if (byId && (where.isNotEmpty || orderBy.isNotEmpty)) {
      byNode!.fail(
        '$at reads one row by its id, so it cannot have `where` or '
        '`orderBy`.',
      );
    }
    if (byId && model == null) {
      byNode!.fail(
        '$at reads one row by its id. Without a `model` of its own it would '
        'repeat the `get` operation of the client.',
      );
    }
    final query = QuerySpec(
      name: name.value,
      span: name.span,
      byId: byId,
      doc: (yaml['doc']?.text() ?? '').trim(),
      where: where,
      orderBy: orderBy,
      model: model,
      columns: columns,
      relations: relations,
    );
    yaml.close();
    return query;
  }

  static List<Condition> _where(SpecMap yaml, String at) => [
    for (final item in yaml['where']?.list().items ?? const <SpecNode>[])
      Condition.read(item, at),
  ];

  static List<SpecText>? _columns(SpecMap yaml) => switch (yaml['columns']) {
    null => null,
    final SpecList list when !list.isEmpty => list.names(),
    final other => other.fail(
      '${yaml.subject}: `columns` must be a non-empty list of column keys.',
    ),
  };

  static Map<String, RelationLoad> _relations(String table, SpecMap yaml) => {
    for (final (key, node)
        in yaml['relations']?.map().entries() ?? const <(SpecText, SpecNode)>[])
      key.value: switch (node) {
        SpecScalar(value: 'none') => RelationLoad(
          RelationLoadMode.none,
          span: key.span,
        ),
        SpecScalar(value: 'id') => RelationLoad(
          RelationLoadMode.id,
          span: key.span,
        ),
        SpecScalar(value: 'all') => RelationLoad(
          RelationLoadMode.all,
          span: key.span,
        ),
        final SpecList columns when !columns.isEmpty => RelationLoad(
          RelationLoadMode.columns,
          columns: columns.names(),
          span: key.span,
        ),
        _ => node.fail(
          'Relationship `$table.$key`: expected `none`, `id`, `all` or a list '
          'of column keys of the related table.',
        ),
      },
  };

  static List<SpecText> _names(SpecMap yaml, String key) =>
      yaml[key]?.list().names() ?? const [];
}

/// Reads `operations` of a table or a bucket named [at].
Set<String> _operations(
  SpecMap yaml,
  String at, {
  required List<String> all,
  required List<String> byDefault,
}) {
  final node = yaml['operations'];
  if (node == null) return byDefault.toSet();
  final operations = {for (final name in node.list().names()) name.value};
  final unknown = operations.difference(all.toSet());
  if (unknown.isNotEmpty) {
    node.fail(
      '$at: unknown operations ${unknown.join(', ')}. Known operations: '
      '${all.join(', ')}.',
      hint: unknown.length == 1 ? didYouMean(unknown.single, all) : null,
    );
  }
  return operations;
}

/// The runtime package taken from a git repository: `core.git` of the spec.
class CoreGit {
  /// Creates a [CoreGit].
  const CoreGit({required this.url, required this.path, this.ref});

  /// Where the runtime package lives in its own repository.
  static const defaultPath = 'packages/appwrite_typed';

  /// The address of the repository.
  final String url;

  /// The branch, tag or commit; the default branch when null.
  final String? ref;

  /// The directory of the package inside the repository.
  final String path;
}
