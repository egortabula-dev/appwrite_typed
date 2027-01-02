import 'dart:io';

import 'package:appwrite_typed_gen/src/delivery.dart';
import 'package:appwrite_typed_gen/src/emit/aggregates.dart';
import 'package:appwrite_typed_gen/src/emit/auth.dart';
import 'package:appwrite_typed_gen/src/emit/buckets.dart';
import 'package:appwrite_typed_gen/src/emit/client.dart';
import 'package:appwrite_typed_gen/src/emit/exceptions.dart';
import 'package:appwrite_typed_gen/src/emit/function_package.dart';
import 'package:appwrite_typed_gen/src/emit/functions.dart';
import 'package:appwrite_typed_gen/src/emit/messaging.dart';
import 'package:appwrite_typed_gen/src/emit/models.dart';
import 'package:appwrite_typed_gen/src/emit/project.dart';
import 'package:appwrite_typed_gen/src/emit/queries.dart';
import 'package:appwrite_typed_gen/src/emit/readme.dart';
import 'package:appwrite_typed_gen/src/emit/teams.dart';
import 'package:appwrite_typed_gen/src/emit/testing.dart';
import 'package:appwrite_typed_gen/src/emit/users.dart';
import 'package:appwrite_typed_gen/src/emit/vectors.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/indexes.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/observe.dart';
import 'package:appwrite_typed_gen/src/package_writer.dart';
import 'package:appwrite_typed_gen/src/pending.dart';
import 'package:appwrite_typed_gen/src/readme.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/schema_plan.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:appwrite_typed_gen/src/taken_names.dart';
import 'package:dart_style/dart_style.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:source_span/source_span.dart';
import 'package:yaml/yaml.dart';

/// The Appwrite release line this generator emits code for, as `major.minor`.
///
/// A spec names it, and `awgen` warns of a server of another line. The
/// generator version does not repeat it: it follows semver.
const appwriteServerVersion = '2.8';

/// The version of the generator, the one in its `pubspec.yaml`: a test keeps
/// the two the same. The cores the generated code runs on share it.
const generatorVersion = '3.4.0'; // x-release-please-version

/// The exact version of the Flutter SDK, `appwrite`, that generated Flutter
/// packages depend on.
const appwriteSdkVersion = '29.0.0';

/// The exact version of the server SDK, `dart_appwrite`, that generated
/// server packages depend on. A test keeps it the one `appwrite_typed_server`
/// depends on.
const dartAppwriteSdkVersion = '32.0.0';

/// Fails when [spec] is written for another Appwrite release line than the
/// one this generator emits code for.
void _checkLine(Spec spec) {
  if (spec.appwrite == appwriteServerVersion) return;
  throw GenerationException(
    'This generator emits code for Appwrite $appwriteServerVersion, but the '
    'spec targets Appwrite ${spec.appwrite}. Use the generator of the '
    '${spec.appwrite} line.',
    span: spec.appwriteSpan,
  );
}

/// Generates the package described by [spec] from [snapshot].
///
/// Returns the files of the package: path relative to the package root to
/// content. `pubspec.yaml` among them is what a new package starts with:
/// the generator writes it only when there is none.
Map<String, String> generate(Spec spec, Snapshot snapshot) {
  _checkLine(spec);
  final tables = resolve(spec, snapshot);
  final package = spec.packageName;
  final clients = tables.where((table) => table.spec.hasClient).toList();
  final dart = <String, String>{};
  // The names the runtime the package exports declares.
  final runtime = switch (spec.target) {
    Target.flutter => clientRuntimeNames,
    Target.server => serverRuntimeNames,
  };

  // Every query, aggregate and bucket is checked against the schema here,
  // each on its own, so one run reports all that do not fit it.
  final problems = Problems();
  final queries = {
    for (final table in clients)
      table: [
        for (final query in table.spec.queries)
          ?problems.guard(() => QueryIR(query, table)),
      ],
  };
  final filters = {
    for (final table in clients)
      if (table.spec.where.isNotEmpty)
        table: ?problems.guard(() => QueryIR.ofTable(table)),
  };
  final streams = {
    for (final table in clients)
      table: [
        for (final stream in table.spec.streams)
          ?problems.guard(() => QueryIR.ofStream(stream, table)),
      ],
  };
  final liveQueries = {
    for (final table in clients)
      table: [
        for (final query in table.spec.liveQueries)
          ?problems.guard(() => QueryIR.ofLive(query, table)),
      ],
  };
  final aggregates = {
    for (final table in clients)
      table: [
        for (final aggregate in table.spec.aggregates)
          ?problems.guard(() => AggregateIR(aggregate, table)),
      ],
  };
  final buckets = [
    for (final bucket in spec.buckets)
      ?problems.guard(
        () => BucketIR(
          spec: bucket,
          schema: snapshot.bucket(bucket.id, at: bucket.span),
        ),
      ),
  ];
  for (final table in clients) {
    for (final need in [
      for (final query in [...queries[table]!, ...liveQueries[table]!])
        ...needsOfQuery(query.spec, table),
      for (final aggregate in aggregates[table]!)
        ...needsOfAggregate(aggregate.spec, table),
    ]) {
      if (need.isRequired && !need.isMetBy(table.schema)) {
        problems.add(_withoutIndex(need, table));
      }
    }
  }
  problems.throwIfAny();

  for (final table in tables) {
    final models = 'lib/src/models/${table.file}';
    dart['${models}_id.dart'] = emitId(table);
    for (final view in [
      if (table.hasDocument) table.view,
      ...table.slices.values,
      if (table.eventView case final events? when events != table.view) events,
    ]) {
      dart['lib/src/models/${view.file}.dart'] = emitDocument(view, package);
      for (final projection in view.projections) {
        dart['lib/src/models/${projection.file}.dart'] = emitProjection(
          projection,
          package,
        );
      }
    }
    dart['${models}_fields.dart'] = emitFields(table, package);
    for (final column in table.enums) {
      dart['lib/src/models/${column.enumFile}.dart'] = column.ownEnum == null
          ? emitEnum(column)
          : emitOwnEnum(column);
    }
  }
  // A table without a client has them too, when its rows are created with a
  // row of another.
  for (final table in tables) {
    final models = 'lib/src/models/${table.file}';
    if ((table.hasCreatePayload && table.checksCreate) ||
        (table.hasUpdatePayload && table.checksUpdate)) {
      if (table.writeColumns.any((c) => c.name == 'invalidValues')) {
        throw GenerationException(
          'Table `${table.id}`: with `checkValues` the payloads have a member '
          '`invalidValues`, which a column of the table already is. Rename '
          'the column, or leave `checkValues` out.',
          span: table.spec.span,
        );
      }
    }
    if (table.hasCreatePayload) {
      dart['${models}_create_payload.dart'] = emitCreatePayload(table, package);
    }
    if (table.hasDraft) {
      final path = '${models}_draft.dart';
      if (dart.containsKey(path) || runtime.contains(table.draft)) {
        throw GenerationException(
          'Table `${table.id}`: the draft class `${table.draft}` would take '
          'the name of another class. Choose another `model` for the table, '
          'or rename the column whose enum is named so.',
          span: table.spec.span,
        );
      }
      // A parameter of the policy is a field of the draft, beside these.
      for (final parameter in table.spec.permissions?.parameters ?? const []) {
        if (const {
              'payload',
              'id',
              'permissions',
              'toRow',
            }.contains(parameter) ||
            objectMembers.contains(parameter)) {
          throw GenerationException(
            'Table `${table.id}`: the permissions name `\$$parameter`, and '
            'the draft of a row, `${table.draft}`, has a member of that name '
            'already. Name the value otherwise in `permissions`.',
            span: table.spec.span,
          );
        }
      }
      dart[path] = emitDraft(table, package);
    }
  }
  // The table each failure type was written for.
  final failureOwners = <String, TableIR>{};
  for (final table in clients) {
    final models = 'lib/src/models/${table.file}';
    final operations = Operation.of(table);
    // Every operation, named query and aggregate becomes a method of one
    // class, so their names must differ.
    final methods = <String>{'staged', 'operations'};
    for (final (name, span) in [
      for (final operation in operations) (operation.method(table), null),
      if (operations.contains(Operation.list)) ('getAll${table.plural}', null),
      if (table.watches) ...[
        if (table.spec.row == null) ('watch${table.plural}', null),
        ('watch${table.model}', null),
      ],
      for (final query in table.spec.queries) (query.name, query.span),
      for (final aggregate in table.spec.aggregates)
        (aggregate.name, aggregate.span),
      for (final stream in table.spec.streams) (stream.name, stream.span),
      if (table.isLive) ('live${table.plural}', null),
      for (final query in table.spec.liveQueries) (query.name, query.span),
    ]) {
      if (dartKeywords.contains(name) || objectMembers.contains(name)) {
        throw GenerationException(
          'Table `${table.id}`: `$name` is a word of Dart and cannot name a '
          'method. Rename the query, the aggregate or the stream in the spec.',
          span: span ?? table.spec.span,
        );
      }
      if (!methods.add(name)) {
        throw GenerationException(
          'Table `${table.id}`: two methods of the client would be named '
          '`$name`. Rename the query, the aggregate or the stream in the '
          'spec${span == null ? ', or set `plural` of the table: the methods '
                    'on one row and on many differ by it' : ''}.',
          span: span ?? table.spec.span,
        );
      }
    }
    if (table.hasUpdatePayload) {
      dart['${models}_update_payload.dart'] = emitUpdatePayload(table, package);
    }
    if (table.hasOperators) {
      final path = '${models}_operators.dart';
      final name = table.operatorsClass;
      if (dart.containsKey(path) || runtime.contains(name)) {
        throw GenerationException(
          'Table `${table.id}`: the operators class `$name` would take the '
          'name of another class. Choose another `model` for the table, or '
          'rename the column whose enum is named so.',
          span: table.spec.span,
        );
      }
      dart[path] = emitOperators(table, package);
    }
    for (final operation in Operation.withFailureTypes(table)) {
      final path = 'lib/src/exceptions/${operation.file(table)}.dart';
      if (dart.containsKey(path)) {
        final owner = failureOwners[path];
        final offersPermissions = [
          table,
          ?owner,
        ].any((t) => t.spec.operations.contains('permissions'));
        throw GenerationException(
          'Table `${table.id}`: the failure type '
          '`${operation.prefix(table)}Exception` would take the name of '
          '${owner == null ? 'another class' : 'one of table `${owner.id}`'}. '
          'Choose another `model` or `plural`'
          '${offersPermissions ? ', or leave `permissions` out of '
                    '`operations`' : ''}.',
          span: table.spec.span,
        );
      }
      failureOwners[path] = table;
      dart[path] = emitException(operation, table);
    }
    for (final aggregate in aggregates[table]!) {
      final spec = aggregate.spec;
      final path = 'lib/src/models/${snake(aggregate.model)}.dart';
      if (dart.containsKey(path)) {
        throw GenerationException(
          'Aggregate `${table.id}.${spec.name}`: the model '
          '`${aggregate.model}` has the name of another generated class. '
          'Choose another name.',
          span: spec.span,
        );
      }
      dart[path] = aggregate.emitModel(package);
    }
    dart['lib/src/${snake(table.client)}.dart'] = observe(
      _withRowDefault(
        table,
        emitClient(
          table,
          package,
          queries: queries[table]!,
          aggregates: aggregates[table]!,
          streams: streams[table]!,
          liveQueries: liveQueries[table]!,
          filter: filters[table],
          target: spec.target,
          database: spec.defaultDatabase,
        ),
      ),
      publicNamed: spec.target.isServer,
      clients: {
        table.client: ObservedTarget(
          kind: 'table',
          id: table.id,
          // A read of every row limits the time of each page itself.
          untimed: {
            for (final query in table.spec.queries)
              if (query.isAll) query.name,
            table.byValuesMethod,
          },
          reads: {
            for (final operation in const [
              Operation.get,
              Operation.list,
              Operation.aggregate,
              Operation.getPermissions,
            ])
              operation.prefix(table),
          },
        ),
        // The staged operations of the client: the same table, the
        // observer and the limit of the client itself.
        'Staged${table.client}': ObservedTarget(
          kind: 'table',
          id: table.id,
        ),
      },
      wired: {'Staged${table.client}'},
    );
  }
  for (final bucket in buckets) {
    final at = At('Bucket `${bucket.id}`', bucket.spec.span);
    final names = <String>{};
    for (final method in bucket.methods) {
      if (!names.add(method)) {
        throw GenerationException(
          '$at: two methods of the client would be named `$method`. Set '
          '`model` and `plural` of the bucket to different names.',
          span: at.span,
        );
      }
    }
    final files = {
      'lib/src/models/${bucket.file}_id.dart': bucket.emitId(),
      'lib/src/models/${bucket.file}_file.dart': bucket.emitFile(package),
      if (bucket.hasFolders)
        'lib/src/models/${bucket.file}_folder.dart': bucket.emitFolder(),
      'lib/src/${snake(bucket.client)}.dart': observe(
        bucket.emitClient(package),
        clients: {
          bucket.client: ObservedTarget(
            kind: 'bucket',
            id: bucket.id,
            // Sending and fetching the content of a file takes as long as
            // the file is large. The links (`viewUrl` and the like) request
            // nothing, so they take no limit.
            // An upload puts the limit itself: on running out of time it says
            // under which id it can go on.
            untimed: {
              if (bucket.has('upload')) 'upload${bucket.model}',
            },
            transfers: {
              for (final method in bucket.methods)
                if (RegExp(
                      '^(upload|download|view|preview)',
                    ).hasMatch(method) &&
                    !method.endsWith('Url'))
                  method,
            },
            reads: const {
              'GetFile',
              'GetFiles',
              'ReadFile',
              'GetFileToken',
              'ListFileTokens',
            },
          ),
        },
        publicNamed: spec.target.isServer,
      ),
    };
    for (final MapEntry(key: path, value: source) in files.entries) {
      if (dart.containsKey(path)) {
        throw GenerationException(
          '$at: its `${p.basename(path)}` has the name of a file generated '
          'for a table or another bucket. Set `model` and `plural` of the '
          'bucket to names nothing else uses.',
          span: at.span,
        );
      }
      dart[path] = source;
    }
  }
  if (spec.auth case final auth?) {
    for (final MapEntry(key: path, value: source) in AuthIR(
      auth,
      hasTeams: spec.teams != null,
    ).emit(package).entries) {
      if (dart.containsKey(path)) {
        throw GenerationException(
          '`auth`: its `${p.basename(path)}` has the name of a file '
          'generated for a table or a bucket. Rename the model of that table '
          'or bucket.',
        );
      }
      dart[path] = source;
    }
  }
  if (spec.users case final users?) {
    for (final MapEntry(key: path, value: source) in UsersIR(
      users,
    ).emit(package).entries) {
      if (dart.containsKey(path)) {
        throw GenerationException(
          '`users`: its `${p.basename(path)}` has the name of a file '
          'generated for a table. Rename the model of that table, or the '
          'preference.',
          span: users.span,
        );
      }
      dart[path] = source;
    }
  }
  if (spec.teams case final teams?) {
    for (final MapEntry(key: path, value: source) in TeamsIR(
      teams,
      server: spec.target.isServer,
      hasUsers: spec.users != null,
    ).emit(package).entries) {
      if (dart.containsKey(path)) {
        throw GenerationException(
          '`teams`: its `${p.basename(path)}` has the name of a file '
          'generated for a table, a bucket or the account. Rename the model '
          'of that table or bucket, or the preference.',
          span: teams.span,
        );
      }
      dart[path] = source;
    }
  }
  if (spec.messaging case final messaging?) {
    for (final MapEntry(key: path, value: source) in emitMessaging(
      messaging,
      package,
      server: spec.target.isServer,
      userId: spec.users == null ? 'String' : 'AuthUserId',
    ).entries) {
      if (dart.containsKey(path)) {
        throw GenerationException(
          '`messaging`: its `${p.basename(path)}` has the name of a file '
          'generated for a table or a bucket. Rename the model of that table '
          'or bucket.',
          span: messaging.span,
        );
      }
      dart[path] = source;
    }
  }
  final structIndex = resolveStructs(spec.structs);
  final vectors = [
    for (final collection in spec.vectors)
      VectorIR(
        spec: collection,
        schema: snapshot.vectorCollection(
          collection.database,
          collection.id,
          at: collection.span,
        ),
        metadata:
            structIndex[collection.metadata] ??
            (throw GenerationException(
              'Vector collection `${collection.id}`: `metadata` names '
              '`${collection.metadata}`, which is not in `structs`.',
              span: collection.span,
              hint: didYouMean(collection.metadata, structIndex.keys),
            )),
      ),
  ];
  for (final collection in vectors) {
    final path = 'lib/src/${collection.file}.dart';
    if (dart.containsKey(path)) {
      throw GenerationException(
        'Vector collection `${collection.id}`: its client would be written '
        'to `${collection.file}.dart`, which another client has. Rename '
        'one of them.',
        span: collection.spec.span,
      );
    }
    dart[path] = collection.emit(
      package,
      server: spec.target.isServer,
    );
  }
  // Every class of the package is declared at the start of a line of one of
  // its files: a struct and its enums cannot take the name of one, of the
  // mapper generated for one, or of what the package sees from outside.
  final declared = RegExp(
    '^(?:abstract |final |sealed |base )*'
    '(?:class|enum|mixin|extension type const|extension type|typedef) '
    r'(\w+)',
    multiLine: true,
  );
  // A class of a table, a bucket, the account or the teams cannot take the
  // name of one of the runtime package, nor of another of the package: the
  // barrel exports both, and neither would compile.
  final owners = <String, String>{
    for (final table in tables)
      for (final column in table.enums)
        if (column.ownEnum case final own?)
          own.type: 'lib/src/models/${column.enumFile}.dart',
  };
  for (final table in tables) {
    for (final column in table.enums) {
      final own = column.ownEnum;
      if (own == null || !{...libraryNames, ...runtime}.contains(own.type)) {
        continue;
      }
      throw GenerationException(
        'Table `${table.id}`, `enums`: the generated package already sees '
        'another `${own.type}`, which its runtime or a library it uses '
        'declares. Rename the enum in the application.',
        span: own.span,
      );
    }
  }
  for (final MapEntry(key: path, value: source) in dart.entries) {
    for (final match in declared.allMatches(source)) {
      final name = match[1]!;
      final other = owners[name];
      if (runtime.contains(name) || (other != null && other != path)) {
        final where = other == null
            ? 'the runtime package ${_runtimePackage(spec.target)} declares'
            : 'is declared in `${p.basename(other)}` too';
        throw GenerationException(
          '`${p.basename(path)}` would declare `$name`, which $where. Give '
          'the table or the bucket another `model`, or the preference another '
          'name.',
        );
      }
      owners[name] = path;
    }
  }
  final taken = {
    ...owners.keys,
    ...libraryNames,
    ...runtime,
    for (final source in dart.values)
      for (final match in declared.allMatches(source)) match[1]!,
  };
  // The routes of the functions come after the rest: their failures are
  // named by the routes, and a route can be renamed in the spec, where a
  // table or a bucket cannot.
  for (final function in spec.functions) {
    final at = 'Function `${function.id}`';
    for (final (name, what) in [
      (function.client, 'its client'),
      for (final route in function.routes)
        for (final name in familyNames(route))
          (name, 'a failure of route `${route.name}`'),
    ]) {
      if (!taken.add(name)) {
        final fix = what == 'its client'
            ? 'Give the function another `name`.'
            : 'Rename the route.';
        throw GenerationException(
          '$at: $what would be named `$name`, and the package already has '
          'it. $fix',
          span: function.span,
        );
      }
    }
    dart.addAll(
      emitFunction(function, package, server: spec.target.isServer),
    );
  }
  final structs = structsOf(
    tables,
    roots: [
      for (final collection in vectors) collection.metadata,
      for (final function in spec.functions)
        for (final value in function.values)
          if (value.struct case final name?) structIndex[name]!,
    ],
  );
  for (final struct in structs) {
    for (final name in [
      struct.name,
      for (final field in struct.fields)
        if (field.isEnum) field.enumName,
    ]) {
      final clash = [name, '${name}Mapper'].where(taken.contains).firstOrNull;
      if (clash == null) continue;
      throw GenerationException(
        name == struct.name
            ? 'Struct `$name`: the package already has `$clash`. Give the '
                  'struct another name.'
            : 'Struct `${struct.name}`: the enum of a field would be named '
                  '`$name`, and the package already has `$clash`. Rename '
                  'the struct, or give the field another `name`.',
        span: struct.spec.span,
      );
    }
    final files = {
      'lib/src/models/${struct.file}.dart': emitStruct(struct, package),
      for (final field in struct.fields)
        if (field.isEnum)
          'lib/src/models/${snake(field.enumName)}.dart': emitStructEnum(field),
    };
    dart.addAll(files);
  }
  // The application may see its own mapper of the enum beside this package.
  final hidden = {
    for (final table in tables)
      for (final column in table.enums)
        if (column.ownEnum case final own?)
          '${column.enumFile}.dart': own.mapper,
  };
  for (final folder in ['models', 'exceptions']) {
    final files =
        dart.keys
            .where((path) => p.dirname(path) == 'lib/src/$folder')
            .map(p.basename)
            .toList()
          ..sort();
    if (files.isEmpty) continue;
    dart['lib/src/$folder/$folder.dart'] = files
        .map(
          (file) => switch (hidden[file]) {
            final mapper? => "export '$file' hide $mapper;",
            null => "export '$file';",
          },
        )
        .join('\n');
  }
  dart['lib/$package.dart'] = [
    '/// ${spec.packageDescription}',
    'library;',
    '',
    "export '${_runtime(spec.target)}';",
    for (final path in [
      if (dart.containsKey('lib/src/exceptions/exceptions.dart'))
        'src/exceptions/exceptions.dart',
      if (dart.containsKey('lib/src/models/models.dart'))
        'src/models/models.dart',
      for (final table in clients) 'src/${snake(table.client)}.dart',
      for (final bucket in buckets) 'src/${snake(bucket.client)}.dart',
      for (final collection in vectors) 'src/${collection.file}.dart',
      if (spec.auth != null) 'src/auth_client.dart',
      if (spec.users != null) 'src/project_users_client.dart',
      if (spec.users != null) 'src/caller_account_client.dart',
      if (spec.teams != null && spec.target.isServer)
        'src/project_teams_client.dart'
      else if (spec.teams != null)
        'src/teams_client.dart',
      if (spec.messaging != null && spec.target.isServer)
        'src/project_messaging_client.dart'
      else if (spec.messaging != null)
        'src/messaging_client.dart',
      for (final function in spec.functions)
        'src/${snake(function.client)}.dart',
    ]..sort())
      "export '$path';",
  ].join('\n');

  if (emitProject(spec) case final project?) {
    dart['lib/project.dart'] = project;
  }

  if (spec.hasTesting) {
    dart['lib/testing.dart'] = emitTesting(
      emitted: dart.keys.toSet(),
      package: package,
      tables: tables,
      structs: structs,
      buckets: buckets,
      auth: switch (spec.auth) {
        null => null,
        final auth => AuthIR(auth, hasTeams: spec.teams != null),
      },
      teams: switch (spec.teams) {
        null => null,
        final teams => TeamsIR(teams),
      },
    );
  }

  // A server package is loaded by the older Dart runtimes of Appwrite.
  final formatter = DartFormatter(
    languageVersion: spec.target.isServer
        ? Version(3, 8, 0)
        : DartFormatter.latestLanguageVersion,
  );
  return {
    for (final MapEntry(key: path, value: source) in dart.entries)
      path: _generated(
        formatter,
        path,
        spec.target.isServer ? _onServer(source) : source,
      ),
    'analysis_options.yaml': spec.target.isServer
        ? _serverAnalysisOptions
        : _analysisOptions,
    'pubspec.yaml': spec.target.isServer
        ? _serverPubspec(spec)
        : _pubspec(spec),
  };
}

/// What is wrong with a query whose [need] no index of [table] meets.
Problem _withoutIndex(IndexNeed need, TableIR table) {
  final columns = need.ideal.columns.map((key) => '`$key`').join(' and ');
  final known = [
    for (final IndexSchema(:columns) in table.schema.uniqueIndexes)
      if (columns.length == 1)
        '`${columns.single}`'
      else
        '`[${columns.join(', ')}]`',
  ];
  final others = known.isEmpty
      ? 'The snapshot has no unique index of the table.'
      : 'Unique indexes of the table: ${known.join(', ')}.';
  return Problem(
    need.ideal.type == IndexSchema.unique
        ? 'Query `${need.query}`: no unique index of `${table.id}` is on '
              'exactly $columns, so more than one row may match. $others'
        : 'Query `${need.query}`: the server refuses a search in $columns of '
              '`${table.id}` without a fulltext index on that column alone.',
    span: need.span,
    hint:
        'Run `awgen indexes` to create the index on the server, then `awgen '
        'sync`.',
  );
}

/// What every file the generator owns starts with.
///
/// The code is formatted by the formatter of the generator. `dart format` of
/// another Dart SDK may break its lines differently, and a format check of
/// the project the package is in would fail on a file nobody may edit: so
/// the formatter is told to leave it, as build_runner does with the
/// `*.mapper.dart` files.
const _generatedHeader =
    '// Generated by appwrite_typed_gen for Appwrite $appwriteServerVersion.\n'
    '// Do not edit by hand: the next run overwrites this file.\n'
    '// dart format off\n';

/// The file at [path] that the generator owns: [source], formatted and under
/// its header.
///
/// The formatter cannot break a long name or string, and a lint about such a
/// line in the project the package is in would be about a file nobody may
/// edit. The lint is silenced only in a file that has such a line. It lets
/// some of them be, such as one that ends with a path, and then the `ignore`
/// has nothing to ignore, which is a lint of its own: that one is silenced
/// with it.
String _generated(DartFormatter formatter, String path, String source) {
  final formatted = _format(formatter, path, source);
  return [
    _generatedHeader,
    if (formatted.split('\n').any(_isTooLong))
      '// ignore_for_file: lines_longer_than_80_chars, unnecessary_ignore\n',
    '\n',
    formatted,
  ].join();
}

/// Whether `lines_longer_than_80_chars` may be about [line]: it never is
/// about a directive.
bool _isTooLong(String line) => line.length > 80 && !_directive.hasMatch(line);

final _directive = RegExp('^(import|export|part) ');

String _format(DartFormatter formatter, String path, String source) {
  try {
    return formatter.format(source);
  } on FormatterException catch (error) {
    throw GenerationException(
      'The generator produced invalid Dart for $path. This is a bug in the '
      'generator.\n${error.message()}',
    );
  }
}

/// The package a generated package for [target] is built on.
String _runtimePackage(Target target) => switch (target) {
  Target.flutter => 'appwrite_typed',
  Target.server => 'appwrite_typed_server',
};

/// The library a generated package of [target] exports and builds on.
String _runtime(Target target) => switch (target) {
  Target.flutter => 'package:appwrite_typed/appwrite_typed.dart',
  Target.server => 'package:appwrite_typed_server/appwrite_typed_server.dart',
};

/// [source], written for the Flutter SDK, on the server SDK.
///
/// The classes of rows, queries, permissions and errors the generated code
/// uses have the same names and shapes in `appwrite` and `dart_appwrite`, so
/// only the libraries they come from change.
String _onServer(String source) => source
    .replaceAll(
      "'package:appwrite/appwrite.dart'",
      "'package:dart_appwrite/dart_appwrite.dart'",
    )
    .replaceAll(
      "'package:appwrite/models.dart'",
      "'package:dart_appwrite/models.dart'",
    )
    .replaceAll(
      "'package:appwrite/enums.dart'",
      "'package:dart_appwrite/enums.dart'",
    )
    .replaceAll(
      "'${_runtime(Target.flutter)}'",
      "'${_runtime(Target.server)}'",
    );

/// The analysis of a server package: the lints of Dart, which run on its
/// floor, 3.8.
const _serverAnalysisOptions = '''
include: package:lints/recommended.yaml

analyzer:
  exclude:
    - "**/*.mapper.dart"
''';

/// The analysis of a Flutter package.
///
/// `flutter pub get` of Flutter 3.50 adds `build/**` to the `exclude` of a
/// package on Flutter when it is not there, and `generate --check` would
/// then find the file changed.
const _analysisOptions = '''
include: package:very_good_analysis/analysis_options.yaml

analyzer:
  exclude:
    - "**/*.mapper.dart"
    - "build/**"
''';

/// The versions of appwrite_typed the generated code is written for: the
/// version of this generator, up to the next major one.
const _coreLine = '^$generatorVersion';

/// The versions of the cores a package may depend on: [_coreLine], and its
/// prereleases too.
final _coreVersions = VersionConstraint.parse(
  '>=$generatorVersion-0 <${Version.parse(generatorVersion).nextBreaking}',
);

/// The version a generated package starts with. It is the user's from then
/// on.
const _packageVersion = '0.1.0';

/// The pubspec a Flutter package starts with.
///
/// The floor of `dart_mappable_builder` is low on purpose: from 4.9 it needs
/// `analyzer` 13, which `flutter_test` of Flutter 3.44 does not allow
/// together with `test`. Pub takes the newest one the app resolves with.
String _pubspec(Spec spec) =>
    '''
name: ${spec.packageName}
description: ${spec.packageDescription}
version: $_packageVersion
publish_to: none

environment:
  sdk: ^3.12.0
${spec.isWorkspaceMember ? '\nresolution: workspace\n' : ''}
dependencies:
  appwrite: $appwriteSdkVersion
  appwrite_typed: "$_coreLine"
  dart_mappable: ^4.10.0
  flutter:
    sdk: flutter
  fpdart: ^1.2.0

dev_dependencies:
  build_runner: ^2.15.1
  dart_mappable_builder: ^4.6.0
  flutter_test:
    sdk: flutter
  mocktail: ^1.0.5
  very_good_analysis: ^10.3.0
''';

/// The pubspec a server package starts with. The floors of the dev
/// dependencies let it resolve on Dart 3.8, the oldest runtime it runs on.
String _serverPubspec(Spec spec) =>
    '''
name: ${spec.packageName}
description: ${spec.packageDescription}
version: $_packageVersion
publish_to: none

# Appwrite's Dart runtimes are older than the SDK of Flutter.
environment:
  sdk: ^3.8.0
${spec.isWorkspaceMember ? '\nresolution: workspace\n' : ''}
dependencies:
  appwrite_typed_server: "$_coreLine"
  dart_appwrite: $dartAppwriteSdkVersion
  dart_mappable: ^4.10.0
  fpdart: ^1.2.0

dev_dependencies:
  build_runner: ^2.4.0
  dart_mappable_builder: ^4.6.0
  lints: ^6.0.0
  test: ^1.25.0
''';

/// Reads the spec file at [specPath]. What is wrong in it is reported with
/// the path and the line.
///
/// [onRead] is told the path of every file the spec is in.
ProjectSpec readProjectSpec(
  String specPath, {
  void Function(String path)? onRead,
}) => ProjectSpec.fromYaml(
  File(specPath).readAsStringSync(),
  sourceUrl: p.toUri(specPath),
  readFile: (path) {
    final file = File(p.join(p.dirname(specPath), path.value));
    onRead?.call(file.path);
    if (!file.existsSync()) {
      throw GenerationException(
        'There is no file ${file.path}.',
        span: path.span,
      );
    }
    return (source: file.readAsStringSync(), url: p.toUri(file.path));
  },
);

/// A package a run of the generator writes, by path relative to its root.
final class GeneratedPackage {
  /// A package of [files], and of [scaffold] files written when absent.
  const GeneratedPackage(
    this.files, {
    this.scaffold = const {},
    this.owned = const ['lib'],
    this.build = clientBuild,
  });

  /// How a client package is built: its models need `build_runner`.
  static const clientBuild = [
    ['flutter', 'pub', 'get'],
    ['dart', 'run', 'build_runner', 'build'],
  ];

  /// How the package of a function is built.
  static const functionBuild = [
    ['dart', 'pub', 'get'],
    ['dart', 'run', 'build_runner', 'build'],
  ];

  /// What every run writes, and `--check` compares.
  final Map<String, String> files;

  /// What a run writes only when it is not there, and leaves to the user
  /// after: `--check` does not compare it.
  final Map<String, String> scaffold;

  /// The directories that are the generator's alone: a file in one that
  /// [files] does not give is removed.
  final List<String> owned;

  /// The commands of `--build`, run in the package: the one that resolves
  /// the dependencies, and what builds the models.
  final List<List<String>> build;
}

/// Reads the spec at [specPath] and writes every package it describes to
/// disk.
///
/// [onMissingIndexes] is told which indexes the queries of the spec would be
/// faster with, when there are any. It is called before anything is written,
/// and stops the run when it throws.
///
/// Returns the packages by their directories. Only what differs is written,
/// see [writePackage]; [isAnew] is for all to be built again.
///
/// [only], when given, names the packages to write, by the name of their
/// directory; the others are left as they are.
Map<String, WrittenPackage> generateToDisk(
  String specPath, {
  void Function(List<MissingIndex> missing)? onMissingIndexes,
  bool isAnew = false,
  Set<String>? only,
}) {
  final generated = generateProject(
    specPath,
    onMissingIndexes: onMissingIndexes,
  );
  if (only != null) {
    final names = {for (final output in generated.keys) p.basename(output)};
    final unknown = only.difference(names);
    if (unknown.isNotEmpty) {
      String quoted(Iterable<String> names) =>
          (names.toList()..sort()).map((name) => '`$name`').join(', ');
      throw GenerationException(
        '`--only`: the spec has no package ${quoted(unknown)}. Its '
        'packages: ${quoted(names)}.',
      );
    }
    generated.removeWhere((output, _) => !only.contains(p.basename(output)));
  }
  return {
    for (final MapEntry(key: output, value: package) in generated.entries)
      output: writePackage(output, package, isAnew: isAnew),
  };
}

/// Generates every package the spec at [specPath] describes, and writes
/// nothing.
///
/// Returns the packages by their directories: the clients, and the package
/// of each function the spec gives `package`. [onMissingIndexes] is called
/// as in [generateToDisk].
Map<String, GeneratedPackage> generateProject(
  String specPath, {
  void Function(List<MissingIndex> missing)? onMissingIndexes,
}) {
  final root = p.dirname(p.absolute(specPath));
  final project = readProjectSpec(specPath);
  final checkout = checkoutOfAwgen();
  final snapshotFile = File(p.join(root, project.snapshot));
  final pulled = snapshotFile.existsSync()
      ? Snapshot.fromJson(snapshotFile.readAsStringSync())
      : null;
  // A spec with no tables and no buckets, such as one with `auth` alone,
  // reads nothing from the schema, so it needs no snapshot. Neither does one
  // whose own `schema` has everything it names.
  if (needsSnapshot(project, pulled)) {
    throw GenerationException(
      'No schema snapshot at ${snapshotFile.path}. Pull the schema first.',
    );
  }
  final snapshot = withPending(project, pulled);
  // The release line is one for the whole spec: it is checked once, not
  // again for every package.
  _checkLine(project.packages.first);
  checkLineOfSnapshot(project.packages.first, snapshot);
  // Generate everything before writing anything: a mistake in one package
  // must not leave the others half updated. The packages do not depend on
  // each other, so the mistakes of all of them are reported together.
  final problems = Problems();
  final generated = <String, GeneratedPackage?>{
    for (final spec in project.packages)
      p.normalize(p.join(root, spec.directory)): problems.guard(() {
        final output = p.normalize(p.join(root, spec.directory));
        final files = generate(spec, snapshot);
        final enumPackages = ownEnumPackages(spec.tables)
          ..remove(spec.packageName);
        final pubspec = withDependencies(
          files.remove('pubspec.yaml')!,
          enumPackages,
        );
        final line = _coreVersions;
        _checkPubspec(
          'Package `${spec.packageName}`',
          File(p.join(output, 'pubspec.yaml')),
          name: spec.packageName,
          dependencies: switch (spec.target) {
            Target.flutter => {
              'appwrite': Version.parse(appwriteSdkVersion),
              'appwrite_typed': line,
              'dart_mappable': null,
              'flutter': null,
              'fpdart': null,
              for (final name in enumPackages) name: null,
            },
            Target.server => {
              'appwrite_typed_server': line,
              'dart_appwrite': Version.parse(dartAppwriteSdkVersion),
              'dart_mappable': null,
              'fpdart': null,
              for (final name in enumPackages) name: null,
            },
          },
          workspace: spec.isWorkspaceMember,
          span: spec.span,
        );
        return GeneratedPackage(
          {
            ...files,
            ...readmeFor(
              output,
              spec.packageName,
              emitReadme(
                files,
                description: spec.packageDescription,
                sources: _sourcesOf(project, specPath, output),
                notes: _notesOn(spec, snapshot),
              ),
            ),
          },
          scaffold: {
            'pubspec.yaml': isOnPubDev
                ? pubspec
                : deliver(pubspec, output: output, checkout: checkout),
          },
          build: spec.target.isServer
              ? GeneratedPackage.functionBuild
              : GeneratedPackage.clientBuild,
        );
      }),
    for (final (spec, function) in project.functionOwners)
      if (function.package case final served?)
        p.normalize(p.join(root, served.directory)): problems.guard(
          () => _functionPackage(
            spec,
            function,
            functions: _servedFunctions(project),
            root: root,
            output: p.normalize(p.join(root, served.directory)),
            snapshot: snapshot,
            database: project.generatedDatabase,
            checkout: checkout,
            sources: _sourcesOf(
              project,
              specPath,
              p.normalize(p.join(root, served.directory)),
            ),
          ),
        ),
  };
  problems.throwIfAny();
  final missing = missingIndexes(
    wantedNeeds(project.schema, [
      for (final spec in project.querySpecs) ...indexNeedsOf(spec, snapshot),
    ]),
    snapshot,
  );
  if (missing.isNotEmpty) onMissingIndexes?.call(missing);
  return generated.map((output, package) => MapEntry(output, package!));
}

/// What the README of the package at [output] says it is generated from.
///
/// The version of the generator is not there: every update of it would
/// change the README of every package, and nothing else of it.
String _sourcesOf(ProjectSpec project, String specPath, String output) {
  String link(String path) {
    final to = p.posix.joinAll(
      p.split(p.relative(p.absolute(path), from: output)),
    );
    return '[`${p.basename(path)}`](<$to>)';
  }

  final snapshot = p.join(p.dirname(specPath), project.snapshot);
  // Named before it is there too: packages of tables that are not applied
  // yet are the same after `awgen apply` and `awgen pull`.
  final hasSchema =
      project.tableIds.isNotEmpty ||
      project.bucketIds.isNotEmpty ||
      project.vectorCollections.isNotEmpty;
  final schema = hasSchema
      ? ' and the snapshot of the schema ${link(snapshot)}'
      : '';
  return 'Generated by `awgen` for Appwrite $appwriteServerVersion from the '
      'spec ${link(specPath)}$schema. To change the package, change the spec '
      'and run `awgen generate`.';
}

/// What [spec] tells of its clients that their code does not.
ReadmeNotes _notesOn(
  Spec spec,
  Snapshot snapshot, {
  Iterable<FunctionSpec>? functions,
}) => ReadmeNotes(
  tables: resolve(spec, snapshot),
  buckets: [
    for (final bucket in spec.buckets)
      BucketIR(
        spec: bucket,
        schema: snapshot.bucket(bucket.id, at: bucket.span),
      ),
  ],
  functions: functions ?? spec.functions,
);

/// The package of [function] of [spec], to be written to [output]. [root]
/// is the directory of the spec. [sources] is what its README says it is
/// made of.
GeneratedPackage _functionPackage(
  Spec spec,
  FunctionSpec function, {
  required Map<String, FunctionSpec> functions,
  required String root,
  required String output,
  required Snapshot snapshot,
  required String? database,
  required String? checkout,
  required String sources,
}) {
  final served = function.package!;
  final clients = function.hasClients
      ? _usedClients(spec, function, snapshot, database, functions)
      : null;
  final enumPackages = ownEnumPackages(function.uses)..remove(served.name);
  final emitted = emitFunctionPackage(
    function,
    resolveStructs(spec.structs),
    clients: clients,
  );
  _checkPubspec(
    'Function `${function.id}`',
    File(p.join(output, 'pubspec.yaml')),
    name: served.name,
    dependencies: {
      'appwrite_functions_router': VersionConstraint.parse(routerConstraint),
      'dart_mappable': null,
      if (clients != null) ...{
        'appwrite_typed_server': _coreVersions,
        'dart_appwrite': Version.parse(dartAppwriteSdkVersion),
        'fpdart': null,
        for (final name in enumPackages) name: null,
      },
    },
    span: served.span,
  );
  // A file the generator writes outside its own directory is overwritten
  // only when the generator wrote it before.
  for (final path in emitted.files.keys) {
    if (p.isWithin(functionGeneratedDir, path)) continue;
    final file = File(p.join(output, path));
    if (file.existsSync() &&
        !file.readAsStringSync().startsWith(
          '// Generated by appwrite_typed_gen',
        )) {
      throw GenerationException(
        'Function `${function.id}`: ${file.path} was not written by the '
        'generator, and the package of the function writes it. Move it, or '
        'give the package another `directory`.',
        span: function.package!.span,
      );
    }
  }
  final formatter = DartFormatter(languageVersion: Version(3, 8, 0));
  return GeneratedPackage(
    {
      for (final MapEntry(key: path, value: source) in emitted.files.entries)
        path: _generated(formatter, path, source),
      // Formatted, and with the header, as the files of a server package.
      ...?clients?.files,
      ...readmeFor(
        output,
        served.name,
        emitFunctionReadme(
          function,
          {
            for (final MapEntry(key: path, value: source) in {
              ...emitted.files,
              ...?clients?.files,
            }.entries)
              if (p.posix.split(path).contains('models') ||
                  p.posix.split(path).contains('clients'))
                path: source,
          },
          sources: sources,
          notes: _notesOn(
            Spec.ofUses(spec, function, database ?? ''),
            snapshot,
            functions: [
              for (final id in function.usedFunctions) functions[id.value]!,
            ],
          ),
        ),
      ),
    },
    scaffold: {
      for (final MapEntry(key: path, value: source) in emitted.scaffold.entries)
        path: path.endsWith('.dart')
            ? _format(formatter, path, source)
            : path == 'pubspec.yaml' && !isOnPubDev
            ? deliver(
                withDependencies(source, enumPackages),
                output: output,
                checkout: checkout,
              )
            : path == 'pubspec.yaml'
            ? withDependencies(source, enumPackages)
            : source,
    },
    owned: const [functionGeneratedDir],
    build: GeneratedPackage.functionBuild,
  );
}

/// The functions of [project] by id, for `uses.functions`: the one that has
/// a package where a function is described more than once.
Map<String, FunctionSpec> _servedFunctions(ProjectSpec project) {
  final functions = <String, FunctionSpec>{};
  for (final function in project.allFunctions) {
    final other = functions[function.id];
    if (other == null || (other.package == null && function.package != null)) {
      functions[function.id] = function;
    }
  }
  return functions;
}

/// The clients of what [function] of [spec] uses, as a package with
/// `target: server` has them, moved under `lib/src/generated/clients` of the
/// package of the function. [database] is the id the clients of the tables
/// default to. [functions] are the functions of the project by id, which
/// `uses.functions` names.
UsedClients _usedClients(
  Spec spec,
  FunctionSpec function,
  Snapshot snapshot,
  String? database,
  Map<String, FunctionSpec> functions,
) {
  final at = 'Function `${function.id}`';
  if (database == null && function.usesDatabase) {
    throw GenerationException(
      function.uses.isNotEmpty
          ? '$at uses tables, and the spec names no `database`: the clients '
                'need the id of the database of the tables.'
          : '$at uses the schema of a database, and the spec names no '
                '`database`: the client needs its id.',
      span: function.span,
    );
  }
  final package = function.package!.name;
  final called = [
    for (final id in function.usedFunctions)
      functions[id.value] ??
          (throw GenerationException(
            '$at, `uses.functions`: the spec describes no function `$id`. '
            'Describe its routes under `functions`.',
            span: id.span ?? function.span,
          )),
  ];
  final tables = Spec.ofUses(spec, function, database ?? '');
  final ofTables = reachableStructs([
    for (final table in function.uses)
      for (final json in table.json.values) ?json.struct,
  ], spec.structs);
  for (final other in called) {
    for (final value in other.values) {
      final name = value.struct;
      if (name == null) continue;
      if (!spec.structs.any((struct) => struct.name == name)) {
        throw GenerationException(
          '$at, `uses.functions`: function `${other.id}` takes or answers '
          'struct `$name`, which the spec of the package does not describe.',
          span: function.span,
        );
      }
    }
    final ofCalled = reachableStructs([
      for (final value in other.values) ?value.struct,
    ], spec.structs);
    for (final name in ofCalled.intersection(ofTables)) {
      throw GenerationException(
        '$at: struct `$name` is used by a route of function `${other.id}` '
        'and by a table of `uses`, which the function would take in two '
        'forms. Describe the column with a struct of its own.',
        span: function.span,
      );
    }
  }
  final List<TableIR> resolved;
  final Map<String, String> generated;
  try {
    resolved = resolve(tables, snapshot);
    generated = generate(tables, snapshot);
  } on GenerationException catch (error) {
    final problems = [
      for (final problem in error.problems)
        Problem(
          '$at, `uses`: ${problem.message}',
          span: problem.span ?? function.span,
          hint: problem.hint,
        ),
    ];
    throw problems.length == 1
        ? GenerationException(
            problems.single.message,
            span: problems.single.span,
            hint: problems.single.hint,
          )
        : GenerationErrors(problems);
  }
  const from = 'lib/src/';
  const to = '$functionGeneratedDir/clients/';
  final files = {
    for (final MapEntry(key: path, value: source) in generated.entries)
      if (path.startsWith(from))
        '$to${path.substring(from.length)}': source.replaceAll(
          "'package:$package/src/",
          "'package:$package/src/generated/clients/",
        ),
  };
  // The clients of the functions it calls take their structs from the
  // models of the function itself, where its own routes find them: a
  // function that calls itself sends what it reads.
  final formatter = DartFormatter(languageVersion: Version(3, 8, 0));
  for (final other in called) {
    for (final MapEntry(key: path, value: source) in emitFunction(
      other,
      package,
      server: true,
      streams: false,
    ).entries) {
      final moved = '$to${path.substring(from.length)}';
      if (files.containsKey(moved)) {
        throw GenerationException(
          '$at: the client of function `${other.id}` would write '
          '${moved.substring('lib/'.length)}, which another client of '
          '`uses` writes. Rename the route, or give the function another '
          '`name`.',
          span: function.span,
        );
      }
      files[moved] = _generated(
        formatter,
        moved,
        _onServer(source)
            .replaceAll(
              "'package:$package/src/models/",
              "'package:$package/src/generated/models/",
            )
            .replaceAll(
              "'package:$package/src/exceptions/",
              "'package:$package/src/generated/clients/exceptions/",
            ),
      );
    }
  }
  if (called.isNotEmpty) {
    const exceptions = '${to}exceptions/';
    const barrel = '${exceptions}exceptions.dart';
    files[barrel] = _generated(
      formatter,
      barrel,
      ([
        for (final path in files.keys)
          if (path.startsWith(exceptions) &&
              path != barrel &&
              !path.substring(exceptions.length).contains('/'))
            path.substring(exceptions.length),
      ]..sort()).map((file) => "export '$file';").join('\n'),
    );
  }
  UsedClient client(
    String what,
    String field,
    String name,
    List<String> services, {
    bool timeout = true,
  }) {
    final path = '$to${snake(name)}.dart';
    final source = files[path]!;
    return (
      what: what,
      field: field,
      client: name,
      path: path,
      services: services,
      retries: RegExp(r'Option<RetryPolicy>\s+retry').hasMatch(source),
      transfers: RegExp(r'Option<Duration>\s+transferTimeout').hasMatch(source),
      timeout: timeout,
    );
  }

  return UsedClients(
    files: files,
    clients: [
      for (final table in resolved)
        if (table.spec.hasClient)
          client('the table `${table.id}`', camel(table.plural), table.client, [
            'tablesDB',
          ]),
      for (final bucket in function.usedBuckets)
        () {
          final ir = BucketIR(
            spec: bucket,
            schema: snapshot.bucket(bucket.id, at: bucket.span),
          );
          return client(
            'the bucket `${bucket.id}`',
            camel(ir.plural),
            ir.client,
            [
              'storage',
              if (bucket.operations.contains('tokens')) 'tokens',
            ],
          );
        }(),
      if (function.usedUsers != null)
        client('the users of the project', 'users', 'ProjectUsersClient', [
          'users',
        ]),
      if (function.usedMessaging != null)
        client(
          'the messages, topics and subscribers of the project',
          'messaging',
          'ProjectMessagingClient',
          ['messaging'],
        ),
      if (function.usedTeams != null)
        client('the teams of the project', 'teams', 'ProjectTeamsClient', [
          'teams',
        ]),
      // An execution waits as long as the function may run, not as long as
      // a call of the other clients.
      for (final other in called)
        client(
          other.id == function.id
              ? 'the function itself, `${other.id}`'
              : 'the function `${other.id}`',
          other.id == function.id ? 'self' : camel(other.name),
          other.client,
          ['functions'],
          timeout: false,
        ),
      if (function.usesVideos)
        (
          what: 'the videos of the project',
          field: 'videos',
          client: 'VideosClient',
          path: null,
          services: const ['videos'],
          retries: true,
          transfers: false,
          timeout: true,
        ),
      if (function.usesSchema)
        (
          what: 'the schema of the database',
          field: 'schema',
          client: 'DatabaseSchemaClient',
          path: null,
          services: const ['tablesDB'],
          retries: false,
          transfers: false,
          timeout: true,
        ),
    ],
    database: function.usesDatabase ? database : null,
    functions: called,
    eventRows: {
      for (final table in resolved)
        if (function.events.any((events) => events.table == table.id))
          table.id: (model: table.model, row: table.eventView!.name),
    },
    dependencies:
        '  appwrite_typed_server: "$_coreLine"\n'
        '  dart_appwrite: $dartAppwriteSdkVersion\n'
        '  fpdart: ^1.2.0\n',
  );
}

/// The packages with the enums of the application the columns of [tables]
/// are read as: the generated package depends on them.
Set<String> ownEnumPackages(Iterable<TableSpec> tables) => {
  for (final table in tables)
    for (final own in table.enums.values) own.package,
};

/// [pubspec] with [packages] under `dependencies`, in their order. Where a
/// package comes from only the user knows, so it is any version of it: they
/// write a `path:` in its place, or keep it in a pub workspace.
String withDependencies(String pubspec, Iterable<String> packages) {
  final lines = pubspec.split('\n');
  for (final name in packages) {
    if (lines.any((line) => line.startsWith('  $name:'))) continue;
    final start = lines.indexOf('dependencies:') + 1;
    var at = start;
    while (at < lines.length &&
        lines[at].startsWith('  ') &&
        (lines[at].startsWith('   ') ||
            lines[at].trimLeft().startsWith('#') ||
            lines[at].trim().compareTo(name) < 0)) {
      at++;
    }
    lines.insert(at, '  $name: any');
  }
  return lines.join('\n');
}

/// Fails when [manifest] of a package, which is the user's once it is
/// created, no longer fits what the generated code needs: its [name], the
/// [dependencies] the code imports and the builders of its models. Where a
/// dependency is taken from is the user's to choose; when it is taken from
/// pub.dev, its constraint must allow a version the code is written for.
void _checkPubspec(
  String what,
  File manifest, {
  required String name,
  required Map<String, VersionConstraint?> dependencies,
  bool workspace = false,
  SourceSpan? span,
}) {
  if (!manifest.existsSync()) return;
  final YamlMap have;
  final YamlMap direct;
  final YamlMap dev;
  final Set<Object?> overridden;
  try {
    have = loadYaml(manifest.readAsStringSync()) as YamlMap;
    direct = have['dependencies'] as YamlMap? ?? YamlMap();
    dev = have['dev_dependencies'] as YamlMap? ?? YamlMap();
    final local = File(p.join(manifest.parent.path, 'pubspec_overrides.yaml'));
    overridden = {
      ...?(have['dependency_overrides'] as YamlMap?)?.keys,
      if (local.existsSync())
        ...?((loadYaml(local.readAsStringSync())
                    as YamlMap?)?['dependency_overrides']
                as YamlMap?)
            ?.keys,
    };
  } on Object {
    throw GenerationException(
      '$what: ${manifest.path} does not read as a pubspec.',
      span: span,
    );
  }
  bool allows(Object? written, VersionConstraint wanted) {
    if (written is! String) return true;
    try {
      return !VersionConstraint.parse(written).intersect(wanted).isEmpty;
    } on FormatException {
      return true;
    }
  }

  // In a workspace the root pubspec may override a dependency, and this
  // one does not show it: its versions are left to pub.
  final isMember = have['resolution'] == 'workspace';
  final wrong = <String>[];
  if (have['name'] != name) {
    wrong.add(
      have['name'] == null
          ? 'it has no `name`, and the code imports `package:$name/`'
          : '`name` is `${have['name']}`, and the code imports '
                '`package:$name/`',
    );
  }
  if (workspace != isMember) {
    wrong.add(
      workspace
          ? 'the spec says the package is a member of a workspace, and it '
                'has no `resolution: workspace`'
          : 'it has `resolution: workspace`, and the spec does not say '
                '`workspace: true`',
    );
  }
  for (final MapEntry(key: dependency, value: wanted) in dependencies.entries) {
    if (!direct.containsKey(dependency)) {
      wrong.add('`$dependency` is not a dependency');
    } else if (wanted != null &&
        !isMember &&
        !overridden.contains(dependency) &&
        !allows(direct[dependency], wanted)) {
      wrong.add(
        '`$dependency` is `${direct[dependency]}`, and the code is written '
        'for `$wanted`',
      );
    }
  }
  for (final builder in const ['build_runner', 'dart_mappable_builder']) {
    if (!dev.containsKey(builder) && !direct.containsKey(builder)) {
      wrong.add('`$builder`, which builds the models, is not a dev dependency');
    }
  }
  if (wrong.isEmpty) return;
  throw GenerationException(
    '$what: ${manifest.path} does not fit the generated code: '
    '${wrong.join('; ')}. The generator writes pubspec.yaml only when there '
    'is none; change it, or delete it to have it written again.',
    span: span,
  );
}

/// [source], the client of [table], with the id of the one row of the table
/// (`row`) as the default of every id it takes: `getAppSettings()` reads
/// that row.
String _withRowDefault(TableIR table, String source) {
  final row = table.spec.row;
  if (row == null) return source;
  final type = table.idType;
  final name = '${camel(table.model)}Id';
  final value = 'const $type(${literal(row)})';
  return source
      .replaceAll(
        RegExp('required\\s+$type\\s+$name\\b'),
        '$type $name = $value',
      )
      .replaceAll(
        RegExp('Option<$type>\\s+$name\\s*=\\s*const\\s+Option\\.none\\(\\)'),
        'Option<$type> $name = const Some($type(${literal(row)}))',
      );
}
