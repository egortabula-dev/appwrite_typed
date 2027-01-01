import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.8",
 "tables": [
  {"$id": "orders", "columns": [
    {"key": "title", "type": "varchar", "size": 255, "required": true},
    {"key": "total", "type": "integer", "required": true}
  ]},
  {"$id": "transactions", "columns": [
    {"key": "amount", "type": "integer", "required": true}
  ]},
  {"$id": "users", "columns": [
    {"key": "name", "type": "varchar", "size": 255, "required": true}
  ]},
  {"$id": "posts", "columns": [
    {"key": "title", "type": "varchar", "size": 255, "required": true},
    {"key": "user", "type": "relationship", "required": false, "relatedTable": "users", "relationType": "manyToOne", "twoWay": false, "side": "parent"}
  ]}
 ],
 "buckets": [
  {"$id": "images", "maximumFileSize": 0, "allowedFileExtensions": [],
   "fileSecurity": false, "transformations": true}
 ]}''';

/// A spec of one client package with the function `reports`, whose
/// settings are [function], and `database: [database]` when it is given.
String _spec(
  String function, {
  String? database = 'production',
  String structs = '',
}) =>
    '''
appwrite: "2.8"
${database == null ? '' : 'database: $database\n'}package: {name: reports_client}
${structs.isEmpty ? '' : 'structs:\n$structs'}functions:
  reports:
    package: {}
    routes:
      getTags:
        method: GET
        path: /tags
        output: {list: string}
$function''';

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (error) => error.toString(),
    'message',
    contains(fragment),
  ),
);

/// [source] without whitespace, so a check does not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('function_uses_');
    File(
      p.join(directory.path, 'schema.snapshot.json'),
    ).writeAsStringSync(_snapshot);
  });

  tearDown(() => directory.deleteSync(recursive: true));

  /// The path of the spec [source], written to the temporary directory.
  String specFile(String source) {
    final file = File(p.join(directory.path, 'appwrite_typed.yaml'))
      ..writeAsStringSync(source);
    return file.path;
  }

  /// The package of the function `reports` a run makes of [source].
  GeneratedPackage functionPackage(String source) =>
      generateProject(specFile(source))[p.join(
        directory.path,
        'reports_function',
      )]!;

  const orders =
      '    uses:\n'
      '      tables:\n'
      '        orders: [get, list, create]\n';

  group('`uses` of a function', () {
    test('puts server clients of its tables into the package of the '
        'function', () {
      // Act
      final files = functionPackage(_spec(orders)).files;

      // Assert
      expect(
        files.keys,
        containsAll([
          'lib/src/generated/clients/orders_client.dart',
          'lib/src/generated/clients/models/order_document.dart',
          'lib/src/generated/clients/exceptions/get_order_exception.dart',
          'lib/src/generated/clients.dart',
        ]),
      );
      final client = files['lib/src/generated/clients/orders_client.dart']!;
      expect(
        client,
        contains("import 'package:dart_appwrite/dart_appwrite.dart';"),
      );
      expect(
        client,
        contains("/src/generated/clients/models/models.dart';"),
      );
      expect(client, isNot(contains('deleteOrder')));
      expect(
        files['lib/reports_function.dart'],
        allOf(
          contains(
            "export 'package:appwrite_typed_server/appwrite_typed_server.dart';",
          ),
          contains("export 'src/generated/clients.dart';"),
          contains("export 'src/generated/clients/orders_client.dart';"),
          contains("export 'src/generated/clients/models/models.dart';"),
          isNot(contains('order_document.dart')),
        ),
      );
    });

    test('gives the routes the clients of each execution, which a test may '
        'give in their place', () {
      // Act
      final package = functionPackage(_spec(orders));

      // Assert
      final routes = _squashed(
        package.files['lib/src/generated/routes.dart']!,
      );
      expect(
        routes,
        contains(
          'ReportsRoutes({ReportsClientsFunction(RouteRequestrequest)?clients})'
          ':_clients=clients??ReportsClients.forExecution;',
        ),
      );
      expect(
        routes,
        contains(
          'ReportsClientsclients(RouteRequestrequest)=>request.attributes'
          ".putIfAbsent('ReportsClients',()=>_clients(request))"
          'asReportsClients;',
        ),
      );
      expect(
        package.scaffold['lib/routes.dart'],
        contains('ReportsRoutesImpl({super.clients});'),
      );
      final tables = _squashed(
        package.files['lib/src/generated/clients.dart']!,
      );
      expect(tables, contains("constreportsDatabaseId='production';"));
      expect(
        tables,
        allOf(
          contains(
            "databaseId:context.env.variable('APPWRITE_TYPED_DATABASE_ID')??"
            'reportsDatabaseId,',
          ),
          contains(
            'endpoint:context.env.apiEndpoint,project:context.env.projectId,'
            'apiKey:context.req.headers.apiKey,',
          ),
          contains(
            'observer:observer.alt(()=>logCalls?Some(LineObserver('
            'context.log,writeFailure:context.error)):constOption.none(),),',
          ),
          isNot(contains('Platform')),
        ),
      );
      expect(tables, contains('latefinalOrdersClientorders=OrdersClient('));
      expect(tables, contains('retry:_retry,'));
    });

    test('names the scopes its operations need, and no more', () {
      // Act
      final files = functionPackage(
        _spec(
          '    uses:\n'
          '      tables:\n'
          '        orders: [get, list]\n',
        ),
      ).files;

      // Assert
      expect(
        files['lib/src/generated/clients.dart'],
        contains('const reportsScopes = [ProjectKeyScopes.rowsRead];'),
      );
    });

    test('adds the server core to a new pubspec, and asks for it in one '
        'that is there', () {
      // Arrange
      final spec = specFile(_spec(orders));
      final output = p.join(directory.path, 'reports_function');

      // Act
      final pubspec = generateProject(
        spec,
      )[output]!.scaffold['pubspec.yaml']!;

      // Assert
      expect(pubspec, contains('appwrite_typed_server:'));
      expect(pubspec, contains('dart_appwrite: $dartAppwriteSdkVersion'));
      expect(pubspec, contains('fpdart:'));
      expect(pubspec, contains('sdk: ^3.8.0'));
      Directory(output).createSync();
      File(p.join(output, 'pubspec.yaml')).writeAsStringSync(
        pubspec.replaceFirst(
          RegExp(r'  appwrite_typed_server:\n    path: .*\n'),
          '',
        ),
      );
      expect(
        () => generateProject(spec),
        _fails('`appwrite_typed_server` is not a dependency'),
      );
    });

    test('takes the settings of a table of a server package', () {
      // Act
      final files = functionPackage(
        _spec(r'''
    uses:
      tables:
        orders:
          model: Purchase
          operations: [get, createRows, permissions]
          where: [total > 0]
          queries:
            getBigPurchases:
              where: [total >= $min]
'''),
      ).files;

      // Assert
      final client = files['lib/src/generated/clients/orders_client.dart']!;
      expect(client, contains('getBigPurchases('));
      expect(client, contains('createOrders('));
      expect(client, contains('setPurchasePermissions('));
      expect(
        files['lib/src/generated/clients.dart'],
        contains(
          'const reportsScopes = '
          '[ProjectKeyScopes.rowsRead, ProjectKeyScopes.rowsWrite];',
        ),
      );
    });

    for (final (what, function, message) in [
      (
        'a table without operations',
        '    uses:\n      tables:\n        orders: {model: Order}\n',
        '`uses.tables.orders` needs `operations`',
      ),
      (
        'an empty list of operations',
        '    uses:\n      tables:\n        orders: []\n',
        '`uses.tables.orders` lists no operation',
      ),
      (
        'an operation it does not know',
        '    uses:\n      tables:\n        orders: [get, remove]\n',
        'unknown operations remove',
      ),
      (
        'Realtime',
        '    uses:\n      tables:\n        orders: [get, watch]\n',
        'table `orders` cannot `watch` rows',
      ),
      (
        '`uses` without tables',
        '    uses: {}\n',
        '`uses` names nothing',
      ),
    ]) {
      test('refuses $what', () {
        expect(() => Spec.fromYaml(_spec(function)), _fails(message));
      });
    }

    test('takes a related table for its models alone', () {
      // Act
      final files = functionPackage(
        _spec(
          '    uses:\n      tables:\n'
          '        users: {client: false}\n'
          '        posts: [get]\n',
        ),
      ).files;

      // Assert
      expect(files, contains('lib/src/generated/clients/posts_client.dart'));
      expect(
        files,
        isNot(contains('lib/src/generated/clients/users_client.dart')),
      );
      expect(
        files['lib/src/generated/clients.dart'],
        allOf(contains('PostsClient posts'), isNot(contains('UsersClient'))),
      );
    });

    test('belongs to a function with its own package', () {
      expect(
        () => Spec.fromYaml(
          _spec(orders).replaceFirst('    package: {}\n', ''),
        ),
        _fails('`uses` describes the function itself'),
      );
    });

    test('refuses a table the snapshot does not have', () {
      expect(
        () => functionPackage(
          _spec('    uses:\n      tables:\n        payments: [get]\n'),
        ),
        _fails('payments'),
      );
    });

    test('refuses the operations on many rows of a table with a '
        'relationship', () {
      expect(
        () => functionPackage(
          _spec(
            '    uses:\n      tables:\n'
            '        users: {client: false}\n'
            '        posts: [get, deleteRows]\n',
          ),
        ),
        _fails('`deleteRows` cannot be offered'),
      );
    });

    test('refuses a table `transactions`, whose names the runtime has, and '
        'takes it with another `model`', () {
      const uses = '    uses:\n      tables:\n        transactions: [get]\n';
      expect(
        () => functionPackage(_spec(uses)),
        _fails('Give the table or the bucket another `model`'),
      );
      final package = functionPackage(
        _spec(
          '    uses:\n      tables:\n'
          '        transactions:\n'
          '          {operations: [get], model: Payment, plural: Payments}\n',
        ),
      );
      expect(
        package.files['lib/src/generated/clients.dart'],
        contains('PaymentsClient payments'),
      );
    });

    test('needs the database of the tables', () {
      expect(
        () => functionPackage(_spec(orders, database: null)),
        _fails('names no `database`'),
      );
    });

    test('refuses a model of a table named as a struct of the function', () {
      expect(
        () => functionPackage(
          _spec(
            orders,
            structs: '  OrderDocument:\n    name: string!\n',
          ).replaceFirst('{list: string}', 'OrderDocument'),
        ),
        _fails('or give the table or bucket of `uses` another `model`'),
      );
    });

    test('takes the name `clients` from the routes', () {
      expect(
        () => Spec.fromYaml(
          _spec(orders).replaceFirst('      getTags:', '      clients:'),
        ),
        _fails('every routes class of a function has `clients` already'),
      );
      expect(
        () => Spec.fromYaml(
          _spec('').replaceFirst('      getTags:', '      clients:'),
        ),
        returnsNormally,
      );
    });
  });

  group('`uses` with the rest of the spec', () {
    test('generates a struct of a `json` column with the tables', () {
      // Act
      final files = functionPackage(
        _spec(
          '    uses:\n      tables:\n'
          '        orders: {operations: [get], json: {title: Meta}}\n',
          structs: '  Meta:\n    note: string!\n',
        ),
      ).files;

      // Assert
      expect(files, contains('lib/src/generated/clients/models/meta.dart'));
      expect(files, isNot(contains('lib/src/generated/models/meta.dart')));
      expect(
        files['lib/src/generated/clients/models/order_document.dart'],
        contains(
          '/src/generated/clients/models/meta.dart',
        ),
      );
    });

    test('refuses a `json` column of a struct the spec does not have', () {
      expect(
        () => Spec.fromYaml(
          _spec(
            '    uses:\n      tables:\n'
            '        orders: {operations: [get], json: {title: Nope}}\n',
          ),
        ),
        _fails('There is no struct `Nope`'),
      );
    });

    test('refuses a struct used by a route and by a table', () {
      expect(
        () => functionPackage(
          _spec(
            '    uses:\n      tables:\n'
            '        orders: {operations: [get], json: {title: Meta}}\n',
            structs: '  Meta:\n    note: string!\n',
          ).replaceFirst('{list: string}', 'Meta'),
        ),
        _fails('struct `Meta` is used by a route and by a table of `uses`'),
      );
    });

    test('reports the indexes its named queries need', () {
      // Arrange
      final missing = <MissingIndex>[];

      // Act
      generateProject(
        specFile(
          _spec(r'''
    uses:
      tables:
        orders:
          operations: [get]
          queries:
            getByTitle:
              where: [title == $title]
'''),
        ),
        onMissingIndexes: missing.addAll,
      );

      // Assert
      expect(missing.map((index) => index.tableId), ['orders']);
    });

    test('keeps the place of each problem of its tables', () {
      // Act
      final error = (() {
        try {
          functionPackage(
            _spec('''
    uses:
      tables:
        orders:
          operations: [get]
          queries:
            getA: {where: [nope == 1]}
            getB: {where: [gone == 2]}
'''),
          );
        } on GenerationErrors catch (error) {
          return error;
        }
        return null;
      })();

      // Assert
      expect(error, isNotNull);
      expect(error!.problems, hasLength(2));
      for (final problem in error.problems) {
        expect(problem.message, startsWith('Function `reports`, `uses`: '));
        expect(problem.span, isNotNull);
      }
      expect(
        error.problems.map((problem) => problem.span!.start.line).toSet(),
        hasLength(2),
      );
    });

    test('refuses a struct named as the id type of a table', () {
      expect(
        () => functionPackage(
          _spec(
            orders,
            structs: '  OrderId:\n    name: string!\n',
          ).replaceFirst('{list: string}', 'OrderId'),
        ),
        _fails('or give the table or bucket of `uses` another `model`'),
      );
    });

    test('lets two functions use one table', () {
      // Arrange
      final spec =
          '${_spec(orders)}'
          '  audit:\n'
          '    package: {}\n'
          '    routes:\n'
          '      getCount:\n'
          '        method: GET\n'
          '        path: /count\n'
          '        output: {list: string}\n'
          '$orders';

      // Act
      final packages = generateProject(specFile(spec));

      // Assert
      for (final name in ['reports_function', 'audit_function']) {
        expect(
          packages[p.join(directory.path, name)]!.files,
          contains('lib/src/generated/clients/orders_client.dart'),
        );
      }
    });

    test('takes the database of the environment the schema is pulled '
        'from', () {
      // Act
      final files = functionPackage(
        _spec(orders, database: null).replaceFirst(
          'package: {name: reports_client}',
          'environments:\n'
              '  dev: {endpoint: https://dev.example.com/v1, project: demo, '
              'database: main}\n'
              'pullFrom: dev\n'
              'package: {name: reports_client}',
        ),
      ).files;

      // Assert
      expect(
        files['lib/src/generated/clients.dart'],
        contains("const reportsDatabaseId = 'main';"),
      );
    });
  });

  group('the scopes of an operation', () {
    test('are known for every operation of a table', () {
      expect(
        FunctionSpec.operationScopes.keys.toSet(),
        TableSpec.allOperations.toSet(),
      );
    });

    test('read or write rows, never the schema', () {
      for (final scopes in FunctionSpec.operationScopes.values) {
        expect(
          scopes.toSet().difference({KeyScope.rowsRead, KeyScope.rowsWrite}),
          isEmpty,
        );
      }
      expect(FunctionSpec.operationScopes['permissions'], [
        KeyScope.rowsRead,
        KeyScope.rowsWrite,
      ]);
      expect(FunctionSpec.operationScopes['operators'], isEmpty);
    });
  });

  group('`uses` of the services of the server', () {
    const services =
        '    uses:\n'
        '      buckets:\n'
        '        images: [upload, get, tokens]\n'
        '      users:\n'
        '        labels: [admin]\n'
        '      messaging:\n'
        '        topics: [news]\n'
        '      teams:\n'
        '        roles: [editor]\n';

    test('puts a client of each into the holder of the clients', () {
      // Act
      final files = functionPackage(_spec(services, database: null)).files;

      // Assert
      expect(
        files.keys,
        containsAll([
          'lib/src/generated/clients/images_client.dart',
          'lib/src/generated/clients/project_users_client.dart',
          'lib/src/generated/clients/project_messaging_client.dart',
          'lib/src/generated/clients/project_teams_client.dart',
        ]),
      );
      final clients = _squashed(files['lib/src/generated/clients.dart']!);
      expect(
        clients,
        allOf([
          contains(
            'ReportsClients({requiredStoragestorage,requiredTokenstokens,'
            'requiredUsersusers,requiredMessagingmessaging,'
            'requiredTeamsteams,',
          ),
          contains('storage:Storage(server.client),'),
          contains('users:Users(server.client),'),
          contains(
            'latefinalImagesClientimages=ImagesClient(storage:_storage,'
            'tokens:_tokens,',
          ),
          contains('transferTimeout:_transferTimeout,'),
          contains(
            'latefinalProjectUsersClientusers=ProjectUsersClient(users:_users,',
          ),
          contains('latefinalProjectMessagingClientmessaging='),
          contains('latefinalProjectTeamsClientteams='),
          // No table: no database and no transactions.
          isNot(contains('databaseId')),
          isNot(contains('TransactionsClient')),
        ]),
      );
      expect(
        files['lib/reports_function.dart'],
        contains("export 'src/generated/clients/project_users_client.dart';"),
      );
    });

    test('give the account of the user who called the function with the '
        'users', () {
      // Act
      final files = functionPackage(_spec(services, database: null)).files;

      // Assert
      expect(
        files.keys,
        contains('lib/src/generated/clients/caller_account_client.dart'),
      );
      final clients = _squashed(files['lib/src/generated/clients.dart']!);
      expect(
        clients,
        allOf([
          contains('Option<Account>callerAccount=constOption.none(),'),
          contains(
            'userJwt:Option.fromNullable(request.callerJwt),',
          ),
          contains('callerAccount:server.asUser.map(Account.new),'),
          contains(
            'latefinalOption<CallerAccountClient>caller=_callerAccount.map(',
          ),
        ]),
      );
    });

    test('name the scopes of the key from what is used', () {
      // Act
      final files = functionPackage(_spec(services, database: null)).files;

      // Assert
      expect(
        _squashed(files['lib/src/generated/clients.dart']!),
        contains(
          'constreportsScopes=[ProjectKeyScopes.usersRead,'
          'ProjectKeyScopes.usersWrite,ProjectKeyScopes.teamsRead,'
          'ProjectKeyScopes.teamsWrite,ProjectKeyScopes.filesRead,'
          'ProjectKeyScopes.filesWrite,ProjectKeyScopes.tokensRead,'
          'ProjectKeyScopes.tokensWrite,ProjectKeyScopes.topicsRead,'
          'ProjectKeyScopes.topicsWrite,ProjectKeyScopes.subscribersRead,'
          'ProjectKeyScopes.subscribersWrite,ProjectKeyScopes.messagesRead,'
          'ProjectKeyScopes.messagesWrite,];',
        ),
      );
    });

    test('a bucket that only reads needs only to read files', () {
      // Act
      final files = functionPackage(
        _spec('    uses:\n      buckets:\n        images: [get, download]\n'),
      ).files;

      // Assert
      expect(
        files['lib/src/generated/clients.dart'],
        contains('const reportsScopes = [ProjectKeyScopes.filesRead];'),
      );
      expect(
        files['lib/src/generated/clients.dart'],
        isNot(contains('Tokens')),
      );
    });

    test('a bucket that sends no content takes no limit for it', () {
      // Act
      final files = functionPackage(
        _spec('    uses:\n      buckets:\n        images: [get, update]\n'),
      ).files;

      // Assert: the links of the bucket request nothing, so nothing reads
      // the limit, and an unused field fails `dart analyze`.
      expect(
        files['lib/src/generated/clients/images_client.dart'],
        isNot(contains('transferTimeout')),
      );
      expect(
        files['lib/src/generated/clients.dart'],
        isNot(contains('transferTimeout')),
      );
    });

    test('users without labels type the label as Never', () {
      // Act
      final files = functionPackage(
        _spec('    uses:\n      users: {}\n', database: null),
      ).files;

      // Assert: inferred, the parameter of `labelOf` would be `Object?`,
      // which is no `String`.
      final users = _squashed(
        files['lib/src/generated/clients/project_users_client.dart']!,
      );
      expect(users, contains('labelOf:(Neverlabel)=>label,'));
      expect(users, contains('ProjectUsers<AuthUserId,Unit,Never>_users;'));
    });

    test('users and teams that only read get the scopes that read, and no '
        'method that changes', () {
      // Act
      final files = functionPackage(
        _spec(
          '    uses:\n'
          '      users: {readOnly: true}\n'
          '      teams: {readOnly: true}\n'
          '      messaging: {}\n',
          database: null,
        ),
      ).files;

      // Assert
      expect(
        _squashed(files['lib/src/generated/clients.dart']!),
        contains(
          'constreportsScopes=[ProjectKeyScopes.usersRead,'
          'ProjectKeyScopes.teamsRead,ProjectKeyScopes.messagesRead,'
          'ProjectKeyScopes.messagesWrite,];',
        ),
      );
      final users =
          files['lib/src/generated/clients/project_users_client.dart']!;
      expect(users, contains('getUserTargets('));
      expect(users, isNot(contains('createUser(')));
      expect(users, isNot(contains('deleteUser(')));
      expect(users, isNot(contains('enums.dart')));
      final teams =
          files['lib/src/generated/clients/project_teams_client.dart']!;
      expect(teams, contains('getMembers('));
      expect(teams, isNot(contains('addMember(')));
      expect(teams, isNot(contains('confirmMembership(')));
    });

    test('users ask for no scopes of targets: those are of Messaging', () {
      // Act
      final files = functionPackage(
        _spec('    uses:\n      users: {}\n', database: null),
      ).files;

      // Assert
      expect(
        _squashed(files['lib/src/generated/clients.dart']!),
        contains(
          'constreportsScopes=[ProjectKeyScopes.usersRead,'
          'ProjectKeyScopes.usersWrite];',
        ),
      );
    });

    test('the package exports fpdart and what permissions are built with', () {
      // Act
      final barrel = functionPackage(
        _spec(orders),
      ).files['lib/reports_function.dart']!;

      // Assert
      expect(
        barrel,
        contains(
          "export 'package:dart_appwrite/dart_appwrite.dart' "
          'show ID, Permission, Role;',
        ),
      );
      expect(
        _squashed(barrel),
        contains("export'package:fpdart/fpdart.dart'show"),
      );
      expect(_squashed(barrel), contains('TaskEither,'));
    });

    test('types the files of a table by a bucket of `uses`', () {
      // Act
      final files = functionPackage(
        _spec(
          '    uses:\n'
          '      tables:\n'
          '        orders:\n'
          '          operations: [get]\n'
          '          files: {title: images}\n'
          '      buckets:\n'
          '        images: [get]\n',
        ),
      ).files;

      // Assert
      expect(
        _squashed(
          files['lib/src/generated/clients/models/order_document.dart']!,
        ),
        contains('ImageIdtitle'),
      );
    });

    test('tables and services share one holder', () {
      // Act
      final files = functionPackage(
        _spec(
          '    uses:\n'
          '      tables:\n'
          '        orders: [get]\n'
          '      users: {}\n',
        ),
      ).files;

      // Assert
      final clients = _squashed(files['lib/src/generated/clients.dart']!);
      expect(clients, contains('requiredTablesDBtablesDB,requiredUsersusers,'));
      expect(clients, contains('requiredthis.databaseId,'));
      expect(clients, contains('latefinalTransactionsClienttransactions='));
      expect(clients, contains('latefinalProjectUsersClientusers='));
    });

    for (final (name, section, fragment) in [
      (
        'a bucket the snapshot has not',
        '    uses:\n      buckets:\n        covers: [get]\n',
        'covers',
      ),
      (
        'Realtime of a bucket',
        '    uses:\n      buckets:\n        images: [get, watch]\n',
        'bucket `images` cannot `watch` files',
      ),
      (
        'an unknown section',
        '    uses:\n      functions: {}\n',
        'functions',
      ),
      (
        'messaging with an empty list of topics',
        '    uses:\n      messaging: {topics: []}\n',
        'leave it out when there are none',
      ),
      (
        'a table whose client would be `users`',
        '    uses:\n      tables:\n        users: [get]\n      users: {}\n',
        'would be the field `users`',
      ),
    ]) {
      test('refuses $name', () {
        expect(() => functionPackage(_spec(section)), _fails(fragment));
      });
    }
  });

  group('`events` of a function', () {
    test('gives a method per event of a row, served under both names of '
        'the event, with the row as its model', () {
      // Act
      final package = functionPackage(
        _spec(
          '$orders'
          '    events:\n'
          '      orders: [create, delete]\n',
        ),
      );
      final files = package.files;

      // Assert
      final routes = _squashed(files['lib/src/generated/routes.dart']!);
      expect(
        routes,
        contains(
          'FutureOr<void>onOrderCreated(RouteRequestrequest,'
          'OrderDocumentrow);',
        ),
      );
      expect(routes, contains('FutureOr<void>onOrderDeleted('));
      final router = _squashed(files['lib/src/generated/router.dart']!);
      expect(
        router,
        contains(
          "..onEvent('tablesdb.*.tables.orders.rows.*.create',onOrderCreated",
        ),
      );
      expect(
        router,
        contains(
          "..onEvent('databases.*.collections.orders.documents.*.create',"
          'onOrderCreated',
        ),
      );
      expect(
        router,
        contains(
          "..onEvent('databases.*.tables.orders.rows.*.create',onOrderCreated",
        ),
      );
      expect(
        router,
        contains('_read(()=>OrderDocument.fromMap(request.jsonMap));'),
      );
      expect(
        router,
        contains('awaitroutes.onOrderCreated(request,row);'),
      );
      expect(package.scaffold['lib/routes.dart'], contains('onOrderDeleted('));
    });

    test('takes a row without its relationships, which an event does not '
        'carry', () {
      // Act
      final files = functionPackage(
        _spec(
          '    uses:\n'
          '      tables:\n'
          '        posts: [get]\n'
          '        users: [get]\n'
          '    events:\n'
          '      posts: [update]\n',
        ),
      ).files;

      // Assert
      expect(
        _squashed(files['lib/src/generated/routes.dart']!),
        contains('onPostUpdated(RouteRequestrequest,PostEventDocumentrow)'),
      );
      final client = files['lib/src/generated/clients/posts_client.dart']!;
      expect(client, isNot(contains('watch')));
    });

    test('needs no route', () {
      // Act
      final package = generateProject(
        specFile('''
appwrite: "2.8"
database: production
package: {name: reports_client}
functions:
  reports:
    package: {}
    uses:
      tables:
        orders: [get]
    events:
      orders: [update]
'''),
      );

      // Assert
      final function = package[p.join(directory.path, 'reports_function')]!;
      expect(
        function.files['lib/src/generated/router.dart'],
        contains('onOrderUpdated'),
      );
      final client = package[p.join(directory.path, 'reports_client')]!
          .files['lib/src/reports_function_client.dart']!;
      expect(client, isNot(contains('exceptions.dart')));
    });

    test('subscribes the deployed function to the events in its database', () {
      // Act
      final settings = functionSettings(
        ProjectSpec.fromYaml(
          _spec(
            '$orders'
            '    events:\n'
            '      orders: [create, update]\n'
            '    deploy:\n'
            '      events: [users.*.create]\n',
          ),
        ).functionPackages.single,
        database: 'production',
      );

      // Assert
      expect(settings['events'], [
        'users.*.create',
        'databases.production.tables.orders.rows.*.create',
        'databases.production.tables.orders.rows.*.update',
      ]);
    });

    for (final (name, section, fragment) in [
      (
        'a table that `uses` does not list',
        '    events:\n      orders: [create]\n',
        'which `uses.tables` does not list with an operation',
      ),
      (
        'an event a row does not have',
        '$orders    events:\n      orders: [upsert]\n',
        '`upsert` is not an event of a row',
      ),
      (
        'an event listed twice',
        '$orders    events:\n      orders: [create, create]\n',
        'lists `create` twice',
      ),
      (
        'no event',
        '$orders    events:\n      orders: []\n',
        'lists no event',
      ),
    ]) {
      test('refuses $name', () {
        expect(() => functionPackage(_spec(section)), _fails(fragment));
      });
    }

    test('refuses a route named as the method of an event', () {
      expect(
        () => functionPackage(
          _spec('$orders    events:\n      orders: [create]\n').replaceFirst(
            'getTags:',
            'onOrderCreated:',
          ),
        ),
        _fails('would be the method `onOrderCreated`'),
      );
    });
  });

  group('`uses.functions`', () {
    /// The function `reports`, whose route `purge` takes the struct
    /// `PurgeInput`, calling [called].
    String calling(String called, {String others = ''}) =>
        '''
appwrite: "2.8"
package: {name: reports_client}
structs:
  PurgeInput:
    tenantId: string!
functions:
  reports:
    package: {}
    uses:
      functions: [$called]
    routes:
      purge:
        path: /
        input: PurgeInput
        async: true
$others''';

    test('gives the function a typed client of itself, which starts its own '
        'routes', () {
      // Act
      final files = functionPackage(calling('reports')).files;

      // Assert
      expect(
        files.keys,
        containsAll([
          'lib/src/generated/clients/reports_function_client.dart',
          'lib/src/generated/clients/exceptions/purge_exception.dart',
          'lib/src/generated/clients/exceptions/exceptions.dart',
          'lib/src/generated/models/purge_input.dart',
        ]),
      );
      // One struct for the route and the client: what the function reads
      // is what it sends.
      expect(
        files.keys.where((path) => path.endsWith('/purge_input.dart')),
        hasLength(1),
      );
      final client =
          files['lib/src/generated/clients/reports_function_client.dart']!;
      expect(
        client,
        allOf([
          contains("import 'package:dart_appwrite/dart_appwrite.dart';"),
          contains(
            "import 'package:reports_function/src/generated/models/models.dart';",
          ),
          contains(
            'import '
            "'package:reports_function/src/generated/clients/exceptions/exceptions.dart';",
          ),
          isNot(contains("'package:appwrite/")),
        ]),
      );
      final clients = _squashed(files['lib/src/generated/clients.dart']!);
      expect(
        clients,
        allOf([
          contains('ReportsClients({requiredFunctionsfunctions,'),
          contains('functions:Functions(server.client),'),
          // An execution keeps the time limit of an execution.
          contains(
            'latefinalReportsFunctionClientself=ReportsFunctionClient('
            'functions:_functions,observer:_observer,);',
          ),
          contains(
            'constreportsScopes=[ProjectKeyScopes.executionsRead,'
            'ProjectKeyScopes.executionsWrite,];',
          ),
          isNot(contains('databaseId')),
        ]),
      );
      expect(
        files['lib/reports_function.dart'],
        allOf(
          contains(
            "export 'src/generated/clients/reports_function_client.dart';",
          ),
          contains(
            "export 'src/generated/clients/exceptions/exceptions.dart';",
          ),
        ),
      );
    });

    test('gives a client of another function of the spec, by its name', () {
      // Act
      final files = functionPackage(
        calling(
          'notifications',
          others:
              '  notifications:\n'
              '    routes:\n'
              '      notify:\n'
              '        path: /\n'
              '        input: PurgeInput\n',
        ),
      ).files;

      // Assert
      expect(
        files.keys,
        contains(
          'lib/src/generated/clients/notifications_function_client.dart',
        ),
      );
      expect(
        _squashed(files['lib/src/generated/clients.dart']!),
        contains(
          'latefinalNotificationsFunctionClientnotifications='
          'NotificationsFunctionClient(',
        ),
      );
    });

    test('refuses a function the spec does not describe', () {
      expect(
        () => functionPackage(calling('mailer')),
        _fails('`uses.functions`: the spec describes no function `mailer`'),
      );
    });

    test('refuses a function named twice', () {
      expect(
        () => functionPackage(calling('reports, reports')),
        _fails('`uses.functions` names `reports` twice'),
      );
    });
  });

  group('`uses.schema`', () {
    test('gives the function the schema of its database, with the scopes '
        'it reads and deletes with', () {
      // Act
      final files = functionPackage(
        _spec('    uses:\n      schema: {}\n'),
      ).files;

      // Assert
      final clients = _squashed(files['lib/src/generated/clients.dart']!);
      expect(
        clients,
        allOf([
          contains('ReportsClients({requiredTablesDBtablesDB,'),
          contains(
            'latefinalDatabaseSchemaClientschema=DatabaseSchemaClient('
            'tablesDB:_tablesDB,databaseId:databaseId,observer:_observer,'
            'timeout:_timeout,);',
          ),
          contains(
            "context.env.variable('APPWRITE_TYPED_DATABASE_ID')??"
            'reportsDatabaseId',
          ),
          contains(
            'constreportsScopes=[ProjectKeyScopes.tablesRead,'
            'ProjectKeyScopes.rowsRead,ProjectKeyScopes.rowsWrite,];',
          ),
        ]),
      );
    });

    test('needs the database', () {
      expect(
        () => functionPackage(
          _spec('    uses:\n      schema: {}\n', database: null),
        ),
        _fails('uses the schema of a database, and the spec names no '),
      );
    });

    test('takes no settings', () {
      expect(
        () => functionPackage(
          _spec('    uses:\n      schema: {readOnly: true}\n'),
        ),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.toString(),
            'message',
            contains('`uses.schema` takes no settings'),
          ),
        ),
      );
    });
  });

  group('`uses.videos`', () {
    test('gives the function the videos of the project, with the scopes '
        'of videos', () {
      // Act
      final files = functionPackage(
        _spec('    uses:\n      videos: {}\n', database: null),
      ).files;

      // Assert
      final clients = _squashed(files['lib/src/generated/clients.dart']!);
      expect(
        clients,
        allOf([
          contains('ReportsClients({requiredVideosvideos,'),
          contains(
            'latefinalVideosClientvideos=VideosClient(videos:_videos,'
            'observer:_observer,timeout:_timeout,retry:_retry,);',
          ),
          contains(
            'constreportsScopes=[ProjectKeyScopes.videosRead,'
            'ProjectKeyScopes.videosWrite,];',
          ),
        ]),
      );
    });

    test('takes no settings', () {
      expect(
        () => functionPackage(
          _spec('    uses:\n      videos: {readOnly: true}\n'),
        ),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.toString(),
            'message',
            contains('`uses.videos` takes no settings'),
          ),
        ),
      );
    });
  });
}
