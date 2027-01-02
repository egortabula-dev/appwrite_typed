import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/preview.dart';
import 'package:appwrite_typed_gen/src/taken_names.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _report = '''
  Report:
    id: string!
    status: {type: enum, values: [draft, done], default: draft}
    note: string
    lines: {list: Line}
  Line:
    title: string!
''';

/// A spec with [functions] under `functions`, and the struct `Report` when a
/// route names it.
String _spec(String functions, {String structs = ''}) {
  final all = [if (functions.contains('Report')) _report, structs].join();
  return 'appwrite: "2.8"\n'
      'package: {name: calls_client}\n'
      '${all.isEmpty ? '' : 'structs:\n$all'}'
      'functions:\n$functions';
}

const _reports = r'''
  reports:
    package: {}
    routes:
      getReport:
        method: GET
        path: /reports/$reportId
        output: Report
        headers:
          Accept-Language: $?language
        errors:
          404: NotFound
''';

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
    directory = Directory.systemTemp.createTempSync('function_package_');
  });

  tearDown(() => directory.deleteSync(recursive: true));

  /// Writes [functions] as the spec in the temporary directory and returns
  /// its path.
  String specFile(String functions) {
    final file = File(p.join(directory.path, 'appwrite_typed.yaml'))
      ..writeAsStringSync(_spec(functions));
    return file.path;
  }

  /// The package of the function `reports` a run makes of [functions].
  GeneratedPackage functionPackage(String functions) =>
      generateProject(specFile(functions))[p.join(
        directory.path,
        'reports_function',
      )]!;

  group('the reports example', () {
    test('has the function package the generator emits', () {
      // Arrange
      final root = p.normalize(p.absolute('../../examples/reports'));
      final output = p.join(root, 'reports_function');

      // Act
      final package = generateProject(
        p.join(root, 'appwrite_typed.yaml'),
      )[output]!;

      // Assert
      expect(
        changesOf(
          output,
          package.files,
          scaffold: package.scaffold,
          owned: package.owned,
        ),
        isEmpty,
      );
      expect(package.files.keys, contains('lib/main.dart'));
      expect(package.scaffold.keys, {
        'lib/routes.dart',
        'pubspec.yaml',
        'analysis_options.yaml',
      });
    });
  });

  group('a function with `package`', () {
    test('gets a routes class with a method per route', () {
      // Act
      final files = functionPackage(_reports).files;

      // Assert
      final routes = _squashed(files['lib/src/generated/routes.dart']!);
      expect(routes, contains('abstractclassReportsRoutes{'));
      expect(
        routes,
        contains(
          'FutureOr<Report>getReport(RouteRequestrequest,{'
          'requiredStringreportId,String?language,});',
        ),
      );
      expect(routes, contains('voidconfigure(FunctionRouterrouter){}'));
    });

    test('gets a router that reads the path and the headers', () {
      // Act
      final router = _squashed(
        functionPackage(_reports).files['lib/src/generated/router.dart']!,
      );

      // Assert
      expect(router, contains('FunctionRouter(logRequests:false)'));
      expect(router, contains("..get('/reports/:reportId',(request)async{"));
      expect(router, contains("reportId:request.param('reportId')"));
      expect(router, contains("language:request.header('Accept-Language')"));
      expect(router, contains('returnRouteResponse.json(output.toMap());'));
      expect(router, isNot(contains('_read<T>')));
      expect(router, isNot(contains('_header(')));
    });

    test('needs no route when the server starts it', () {
      // Act
      final package = functionPackage('''
  reports:
    package: {}
    env: {REGION: string!}
    deploy: {schedule: "0 3 * * *", events: [users.*.create]}
''');

      // Assert
      final routes = package.files['lib/src/generated/routes.dart']!;
      expect(
        routes,
        allOf(
          contains('FutureOr<void> onSchedule(RouteRequest request);'),
          contains('FutureOr<void> onEvent(RouteRequest request);'),
          contains('`users.*.create`'),
        ),
      );
      final router = _squashed(package.files['lib/src/generated/router.dart']!);
      expect(
        router,
        contains(
          '..onSchedule((request)async{'
          'routes.envOf(request);'
          'awaitroutes.onSchedule(request);'
          'returnconstRouteResponse.empty();})'
          "..onEvent('*',(request)async{",
        ),
      );
      // Middleware of `use` does not run for what the server starts.
      expect(router, isNot(contains('..use(')));
      expect(
        package.scaffold['lib/routes.dart'],
        allOf(
          contains("UnimplementedError('onSchedule')"),
          contains("UnimplementedError('onEvent')"),
        ),
      );
    });

    for (final (deploy, method, other) in [
      ('{interval: 30}', 'onSchedule', 'onEvent'),
      ('{events: [users.*.create]}', 'onEvent', 'onSchedule'),
    ]) {
      test('has only $method with `deploy: $deploy`', () {
        // Act
        final package = functionPackage(
          '  reports:\n    package: {}\n    deploy: $deploy\n',
        );

        // Assert
        final router = package.files['lib/src/generated/router.dart'];
        expect(router, contains('..$method('));
        expect(router, isNot(contains(other)));
      });
    }

    test('leaves the schedule of a function with routes to `configure`', () {
      // Act
      final package = functionPackage(
        '$_reports    deploy: {schedule: "0 3 * * *"}\n',
      );

      // Assert
      expect(
        package.files['lib/src/generated/router.dart'],
        isNot(contains('onSchedule')),
      );
      expect(
        package.files['lib/src/generated/routes.dart'],
        isNot(contains('onSchedule(RouteRequest')),
      );
    });

    for (final (name, function) in [
      ('nothing starts', '    package: {}\n'),
      ('no event starts', '    package: {}\n    deploy: {events: []}\n'),
      ('is not deployed', '    package: {}\n    deploy: false\n'),
      ('has no package', '    name: Reports\n'),
    ]) {
      test('refuses a function without routes that $name', () {
        expect(
          () => generateProject(specFile('  reports:\n$function')),
          _fails('needs `routes`'),
        );
      });
    }

    test('exports fpdart only with the clients that answer with it', () {
      expect(
        functionPackage(_reports).files['lib/reports_function.dart'],
        isNot(contains('fpdart')),
      );
    });

    test('serves a redirect: the route returns a Uri and answers with '
        'its status', () {
      // Act
      final files = functionPackage(r'''
  reports:
    package: {}
    routes:
      follow:
        method: GET
        path: /$alias/$code
        output: redirect
        status: 301
      open:
        method: GET
        path: /open
        output: redirect
''').files;

      // Assert
      final routes = _squashed(files['lib/src/generated/routes.dart']!);
      expect(
        routes,
        contains(
          'FutureOr<Uri>follow(RouteRequestrequest,{'
          'requiredStringalias,requiredStringcode,});',
        ),
      );
      expect(routes, contains('Answers301,aredirecttowhatitreturns.'));
      final router = _squashed(files['lib/src/generated/router.dart']!);
      expect(
        router,
        contains(
          'returnRouteResponse.redirect(location.toString(),status:301);',
        ),
      );
      expect(
        router,
        contains('returnRouteResponse.redirect(location.toString());'),
      );
    });

    test('serves an answer in parts: the route returns a Stream, and a '
        'browser may send its token', () {
      // Act
      final files = functionPackage('''
  reports:
    package: {}
    cors: {origins: ['*']}
    routes:
      follow:
        method: GET
        path: /follow
        output: {stream: Report}
        errors:
          404: NotFound
      count: {method: GET, path: /count, output: {stream: int}}
''').files;

      // Assert
      final routes = _squashed(files['lib/src/generated/routes.dart']!);
      expect(routes, contains('Stream<Report>follow(RouteRequestrequest);'));
      expect(
        files['lib/src/generated/routes.dart'],
        contains('Refuses by throwing [FollowError] before the first value.'),
      );
      final router = _squashed(files['lib/src/generated/router.dart']!);
      expect(
        router,
        contains('_parts(routes.follow(request),(item)=>item.toMap())'),
      );
      expect(router, contains('_parts(routes.count(request),(item)=>item)'));
      expect(
        router,
        contains("'access-control-allow-headers':'authorization,content-type'"),
      );
      expect(
        router,
        contains("'access-control-expose-headers':'x-appwrite-execution-id'"),
      );
    });

    test('serves a route with a last segment that can be left out on '
        'both paths, and a raw body unread', () {
      // Act
      final files = functionPackage(r'''
  reports:
    package: {}
    routes:
      intake:
        path: /v1/leads/$token?
        input: raw
''').files;

      // Assert
      final routes = _squashed(files['lib/src/generated/routes.dart']!);
      expect(
        routes,
        contains('FutureOr<void>intake(RouteRequestrequest,{String?token});'),
      );
      final router = _squashed(files['lib/src/generated/router.dart']!);
      expect(router, contains("..post('/v1/leads',serveIntake)"));
      expect(router, contains("..post('/v1/leads/:token',serveIntake)"));
      expect(
        router,
        contains("awaitroutes.intake(request,token:request.params['token']);"),
      );
      expect(router, isNot(contains('_read')));
    });

    test('answers the preflight of a browser and adds CORS headers with '
        '`cors`', () {
      // Act
      final router = _squashed(
        functionPackage(r'''
  reports:
    package: {}
    cors:
      origins: [https://example.com, http://localhost:8080]
      headers: [X-Token]
    routes:
      getReport:
        method: GET
        path: /reports/$reportId
        output: Report
        headers:
          Accept-Language: $?language
      check:
        method: OPTIONS
        path: /check
''').files['lib/src/generated/router.dart']!,
      );

      // Assert
      expect(
        router,
        contains(
          '..beforeSend((request,response)=>'
          'response.withHeaders(_cors(request)))',
        ),
      );
      expect(router, contains("..options('/reports/:reportId',_preflight)"));
      expect(router, isNot(contains("..options('/check',_preflight)")));
      expect(
        router,
        contains(
          "const_corsOrigins={'https://example.com','http://localhost:8080'};",
        ),
      );
      expect(
        router,
        contains("'access-control-allow-methods':'GET,OPTIONS',"),
      );
      expect(
        router,
        contains(
          "'access-control-allow-headers':"
          "'accept-language,content-type,x-token',",
        ),
      );
      expect(router, contains("'vary':'origin',"));
    });

    test('answers any origin with `*`', () {
      // Act
      final router = functionPackage('''
  reports:
    package: {}
    cors: {origins: ['*']}
    routes:
      ping: {method: GET, path: /ping}
''').files['lib/src/generated/router.dart']!;

      // Assert
      expect(router, contains("'access-control-allow-origin': '*',"));
      expect(router, isNot(contains('_corsOrigins')));
    });

    for (final (name, cors, fragment) in [
      (
        'an origin with a path',
        '{origins: [https://example.com/app]}',
        '`https://example.com/app` is not an origin',
      ),
      ('`*` among origins', "{origins: ['*', https://a.com]}", 'listed alone'),
      ('no origins', '{headers: [x-a]}', 'needs `origins`'),
    ]) {
      test('refuses `cors` with $name', () {
        expect(
          () => functionPackage('''
  reports:
    package: {}
    cors: $cors
    routes:
      ping: {method: GET, path: /ping}
'''),
          _fails(fragment),
        );
      });
    }

    test('answers an object with the status of the spec', () {
      // Act
      final router = _squashed(
        functionPackage('''
  reports:
    package: {}
    routes:
      createReport:
        output: Report
        status: 201
''').files['lib/src/generated/router.dart']!,
      );

      // Assert
      expect(
        router,
        contains('returnRouteResponse.json(output.toMap(),status:201);'),
      );
    });

    test('lets the handler pick one of the statuses of a list', () {
      // Act
      final files = functionPackage('''
  reports:
    package: {}
    routes:
      createReport:
        output: Report
        status: [200, 201]
''').files;

      // Assert
      final routes = _squashed(files['lib/src/generated/routes.dart']!);
      expect(
        routes,
        contains(
          'FutureOr<WithStatus<Report>>createReport(RouteRequestrequest);',
        ),
      );
      expect(routes, contains('finalclassWithStatus<T>{'));
      final router = _squashed(files['lib/src/generated/router.dart']!);
      expect(router, contains('if(!const[200,201].contains(answer.status))'));
      expect(
        router,
        contains(
          'returnRouteResponse.json(output.toMap(),status:answer.status);',
        ),
      );
    });

    test('has no WithStatus when no route lists statuses', () {
      final routes = functionPackage(
        _reports,
      ).files['lib/src/generated/routes.dart']!;

      expect(routes, isNot(contains('WithStatus')));
    });

    for (final (name, route, fragment) in [
      (
        'no output',
        '{status: [200, 201]}',
        'answers 204 with no body, so it takes no `status`',
      ),
      (
        'a redirect',
        '{output: redirect, status: [301, 302]}',
        'a redirect answers with one status',
      ),
      ('one status', '{output: Report, status: [201]}', '`status: 201`'),
      ('204', '{output: Report, status: [200, 204]}', 'other than 204'),
      ('a status twice', '{output: Report, status: [201, 201]}', 'twice'),
    ]) {
      test('refuses a list of statuses with $name', () {
        expect(
          () => functionPackage('''
  reports:
    package: {}
    routes:
      createReport: $route
'''),
          _fails(fragment),
        );
      });
    }

    test('gets an error class for the refusals of a route', () {
      // Act
      final errors = _squashed(
        functionPackage(_reports).files['lib/src/generated/errors.dart']!,
      );

      // Assert
      expect(
        errors,
        contains(
          'constGetReportError.notFound([String?message]):super(404,'
          "type:'not_found',message:message);",
        ),
      );
    });

    test('gets models of its own, with no fpdart and no appwrite_typed', () {
      // Act
      final files = functionPackage(_reports).files;

      // Assert
      final report = files['lib/src/generated/models/report.dart']!;
      expect(report, isNot(contains('fpdart')));
      expect(report, isNot(contains('package:appwrite_typed/')));
      expect(
        _squashed(report),
        allOf(
          contains('@MappableClass(ignoreNull:true)'),
          contains('this.status=ReportStatus.draft,'),
          contains('finalString?note;'),
          contains('finalList<Line>lines;'),
        ),
      );
      expect(
        _squashed(files['lib/src/generated/models/report_status.dart']!),
        contains("@MappableValue('draft')draft,"),
      );
      expect(files.keys, isNot(contains(contains('quota'))));
    });

    test('has no errors and no env when the spec gives none', () {
      // Act
      final files = functionPackage('''
  reports:
    package: {}
    routes:
      ping: {method: GET}
''').files;

      // Assert
      expect(files.keys, isNot(contains('lib/src/generated/errors.dart')));
      expect(files.keys, isNot(contains('lib/src/generated/env.dart')));
      expect(files.keys, isNot(contains(contains('/models/'))));
      expect(
        _squashed(files['lib/src/generated/routes.dart']!),
        contains('FutureOr<void>ping(RouteRequestrequest);'),
      );
    });

    test('reads a body of each shape, and refuses one that does not read', () {
      // Act
      final router = _squashed(
        functionPackage('''
  reports:
    package: {}
    logRequests: true
    routes:
      one: {path: /one, input: Report, output: Report}
      many: {path: /many, input: {list: Report}, output: {list: Report}}
      tags: {path: /tags, input: {list: string}, output: {list: string}}
''').files['lib/src/generated/router.dart']!,
      );

      // Assert
      expect(router, contains('FunctionRouter(logRequests:true)'));
      expect(router, contains('_read(()=>Report.fromMap(request.jsonMap))'));
      expect(
        router,
        contains(
          '[for(finaliteminrequest.jsonList)Report.fromMap(_object(item)),]',
        ),
      );
      expect(
        router,
        contains(
          'MapperContainer.globals.fromValue<List<String>>(request.jsonList)',
        ),
      );
      expect(router, contains('[for(finaliteminoutput)item.toMap()]'));
      expect(router, contains('RouteResponse.json(output)'));
      expect(router, contains('onMapperExceptioncatch(error)'));
    });

    test('refuses a missing required header with 400', () {
      // Act
      final router = _squashed(
        functionPackage(r'''
  reports:
    package: {}
    routes:
      ping:
        method: GET
        headers: {Idempotency-Key: $key}
''').files['lib/src/generated/router.dart']!,
      );

      // Assert
      expect(router, contains("key:_header(request,'Idempotency-Key')"));
      expect(router, contains('RouteError.badRequest('));
    });

    test('reads the query into the types of its parameters', () {
      // Act
      final files = functionPackage('''
  reports:
    package: {}
    routes:
      list:
        method: GET
        query:
          period: string!
          limit: {type: int, default: 20}
          drafts: bool
''').files;

      // Assert
      expect(
        _squashed(files['lib/src/generated/routes.dart']!),
        contains('requiredStringperiod,requiredintlimit,bool?drafts,'),
      );
      final router = _squashed(files['lib/src/generated/router.dart']!);
      expect(router, contains("_queryNeed(query,'period',_queryString)"));
      expect(router, contains("_queryMaybe(query,'limit',_queryInt)??20"));
      expect(router, contains("_queryMaybe(query,'drafts',_queryBool)"));
      // Only the types it has.
      expect(router, isNot(contains('_queryDouble')));
    });

    test('has no parameter of the query named `request`', () {
      expect(
        () => functionPackage('''
  reports:
    package: {}
    routes:
      list: {method: GET, query: {request: string}}
'''),
        _fails(r'`$request` is what every method'),
      );
    });

    test('reads its environment, and checks it before every route', () {
      // Act
      final files = functionPackage('''
  reports:
    package: {}
    env:
      REPORTS_REGION: string!
      REPORTS_LIMIT: {type: int, default: 10}
      REPORTS_RATE: {type: double, default: 1}
      REPORTS_DRY_RUN: bool
    routes:
      ping: {method: GET}
''').files;

      // Assert
      final env = _squashed(files['lib/src/generated/env.dart']!);
      expect(
        env,
        allOf(
          contains(
            'constReportsEnv({requiredthis.reportsRegion,this.reportsLimit=10,'
            'this.reportsRate=1.0,this.reportsDryRun,});',
          ),
          contains("reportsRegion:_need(environment,'REPORTS_REGION',_string)"),
          contains("_maybe(environment,'REPORTS_LIMIT',_int)??10"),
          contains('finalbool?reportsDryRun;'),
          contains('bool_bool('),
        ),
      );
      expect(
        _squashed(files['lib/src/generated/routes.dart']!),
        allOf(
          contains(
            'ReportsEnvgetenv=>'
            '_env??=ReportsEnv.read(constAppwriteEnvironment());',
          ),
          contains(
            'ReportsEnvenvOf(RouteRequestrequest)=>'
            '_env??=ReportsEnv.read(request.context.env);',
          ),
        ),
      );
      expect(env, isNot(contains('Platform')));
      expect(
        _squashed(files['lib/src/generated/router.dart']!),
        contains('routes.envOf(request);returnnext(request);'),
      );
      expect(
        _squashed(
          functionPackage('''
  reports:
    package: {}
    env: {REPORTS_REGION: string!}
    routes:
      ping: {method: GET}
''').scaffold['lib/routes.dart']!,
        ),
        contains('ReportsRoutesImpl({super.env});'),
      );
    });

    test(
      'is created with a pubspec that takes the router from the checkout',
      () {
        // Act
        final pubspec = functionPackage(_reports).scaffold['pubspec.yaml']!;

        // Assert
        expect(pubspec, contains('name: reports_function\n'));
        expect(pubspec, contains('sdk: ^3.8.0'));
        expect(
          pubspec,
          contains(
            RegExp(
              r'  appwrite_functions_router:\n'
              '    path: .*/packages/appwrite_functions_router\n',
            ),
          ),
        );
        expect(pubspec, contains('dart_mappable: ^4.10.0'));
        expect(pubspec, isNot(contains('appwrite_typed:')));
      },
    );

    test(
      'is built with dart, not flutter, and owns only its generated code',
      () {
        // Act
        final package = functionPackage(_reports);

        // Assert
        expect(package.owned, ['lib/src/generated']);
        expect(package.build.first, ['dart', 'pub', 'get']);
      },
    );
  });

  group('a run on disk', () {
    test('keeps the files of the user and adds what a new route needs', () {
      // Arrange
      final spec = specFile(_reports);
      final output = p.join(directory.path, 'reports_function');
      generateToDisk(spec);
      final routes = File(p.join(output, 'lib', 'routes.dart'))
        ..writeAsStringSync('// mine\n');
      final pubspec = File(p.join(output, 'pubspec.yaml'));
      pubspec.writeAsStringSync(
        '${pubspec.readAsStringSync()}\n# mine\n',
      );
      final userTest = File(p.join(output, 'test', 'routes_test.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('// my test\n');
      final userLib = File(p.join(output, 'lib', 'src', 'mine.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('// mine\n');
      final stale = File(
        p.join(output, 'lib', 'src', 'generated', 'old.dart'),
      )..writeAsStringSync('// old\n');
      File(spec).writeAsStringSync(
        _spec('$_reports      ping: {method: GET, path: /ping}\n'),
      );

      // Act
      generateToDisk(spec);

      // Assert
      expect(routes.readAsStringSync(), '// mine\n');
      expect(pubspec.readAsStringSync(), endsWith('# mine\n'));
      expect(userTest.readAsStringSync(), '// my test\n');
      expect(userLib.readAsStringSync(), '// mine\n');
      expect(stale.existsSync(), isFalse);
      expect(
        File(
          p.join(output, 'lib', 'src', 'generated', 'routes.dart'),
        ).readAsStringSync(),
        contains('ping(RouteRequest request);'),
      );
    });

    test('keeps the models build_runner wrote for files '
        'that did not change', () {
      // Arrange
      final spec = specFile(_reports);
      final output = p.join(directory.path, 'reports_function');
      final package = generateToDisk(spec)[output]!.package;
      // What build_runner would write next to each model.
      final models = [
        for (final path in package.files.keys)
          if (package.files[path]!.contains(".mapper.dart';"))
            File(
              p.join(
                output,
                path.replaceFirst(RegExp(r'\.dart$'), '.mapper.dart'),
              ),
            )..writeAsStringSync('// built from $path\n'),
      ];
      final report = models.singleWhere(
        (file) => file.path.endsWith('report.mapper.dart'),
      );
      final line = models.singleWhere(
        (file) => file.path.endsWith('line.mapper.dart'),
      );
      // A new field of `Line` changes its file, and not the one of the
      // report, which only names it.
      File(spec).writeAsStringSync(
        _spec(_reports).replaceFirst(
          '    title: string!\n',
          '    title: string!\n    amount: int\n',
        ),
      );

      // Act
      generateToDisk(spec);

      // Assert
      expect(report.readAsStringSync(), contains('// built from'));
      expect(line.existsSync(), isFalse);
    });

    test('with `only`, writes only the packages it names', () {
      // Arrange
      final spec = specFile(_reports);

      // Act
      final written = generateToDisk(spec, only: {'reports_function'});

      // Assert
      expect(written.keys.map(p.basename), ['reports_function']);
      expect(
        Directory(p.join(directory.path, 'reports_client')).existsSync(),
        isFalse,
      );
      expect(
        () => generateToDisk(spec, only: {'nope'}),
        _fails('the spec has no package `nope`'),
      );
    });

    test('is previewed without the files of the user', () {
      // Arrange
      final spec = specFile(_reports);
      final output = p.join(directory.path, 'reports_function');
      generateToDisk(spec);
      File(p.join(output, 'lib', 'src', 'mine.dart')).writeAsStringSync('');
      File(
        p.join(output, 'lib', 'src', 'generated', 'old.dart'),
      ).writeAsStringSync('');
      File(p.join(output, 'lib', 'routes.dart')).deleteSync();

      // Act
      final package = generateProject(spec)[output]!;
      final changes = changesOf(
        output,
        package.files,
        scaffold: package.scaffold,
        owned: package.owned,
      );

      // Assert
      expect(
        [for (final change in changes) '${change.kind.name} ${change.path}'],
        ['added lib/routes.dart', 'removed lib/src/generated/old.dart'],
      );
    });

    for (final (what, edit, message) in [
      (
        'another name',
        (String pubspec) =>
            pubspec.replaceFirst('name: reports_function', 'name: other'),
        '`name` is `other`',
      ),
      (
        'no router',
        (String pubspec) => pubspec.replaceFirst(
          RegExp(r'  appwrite_functions_router:\n    path: .*\n'),
          '',
        ),
        '`appwrite_functions_router` is not a dependency',
      ),
      (
        'a router of another version',
        (String pubspec) => pubspec.replaceFirst(
          RegExp(r'appwrite_functions_router:\n    path: .*'),
          'appwrite_functions_router: ^0.1.0',
        ),
        '`appwrite_functions_router` is `^0.1.0`, and the code is written '
            'for `^0.5.0`',
      ),
      (
        'no builder of the models',
        (String pubspec) =>
            pubspec.replaceFirst(RegExp('  dart_mappable_builder: .*\n'), ''),
        '`dart_mappable_builder`, which builds the models, is not a dev '
            'dependency',
      ),
      (
        'no dart_mappable',
        (String pubspec) =>
            pubspec.replaceFirst(RegExp('  dart_mappable: .*\n'), ''),
        '`dart_mappable` is not a dependency',
      ),
    ]) {
      test('stops when the pubspec has $what', () {
        // Arrange
        final spec = specFile(_reports);
        generateToDisk(spec);
        final pubspec = File(
          p.join(directory.path, 'reports_function', 'pubspec.yaml'),
        );
        pubspec.writeAsStringSync(edit(pubspec.readAsStringSync()));

        // Act and assert
        expect(() => generateProject(spec), _fails(message));
      });
    }

    test('takes a pubspec with dependencies of the user', () {
      // Arrange
      final spec = specFile(_reports);
      generateToDisk(spec);
      final pubspec = File(
        p.join(directory.path, 'reports_function', 'pubspec.yaml'),
      );
      pubspec.writeAsStringSync(
        pubspec.readAsStringSync().replaceFirst(
          'dependencies:\n',
          'dependencies:\n  dart_appwrite: ^20.0.0\n',
        ),
      );

      // Act and assert
      expect(() => generateProject(spec), returnsNormally);
    });
  });

  group('the spec is refused', () {
    for (final (what, functions, message) in [
      (
        '`env` without `package`',
        '  reports:\n    env: {A: string}\n    routes: {ping: {method: GET}}\n',
        '`env` describes the function itself',
      ),
      (
        '`logRequests` without `package`',
        '  reports:\n    logRequests: true\n'
            '    routes: {ping: {method: GET}}\n',
        '`logRequests` describes the function itself',
      ),
      (
        '`logging`, which is `logRequests`',
        '  reports:\n    package: {}\n    logging: true\n'
            '    routes: {ping: {method: GET}}\n',
        'unknown key `logging`',
      ),
      (
        'a variable not in upper case',
        '  reports:\n    package: {}\n    env: {region: string}\n'
            '    routes: {ping: {method: GET}}\n',
        'is not the name of a variable',
      ),
      (
        'a variable of Appwrite',
        '  reports:\n    package: {}\n    env: {APPWRITE_KEY: string}\n'
            '    routes: {ping: {method: GET}}\n',
        'variables `APPWRITE_*` are set by Appwrite',
      ),
      (
        'a variable of an unknown type',
        '  reports:\n    package: {}\n    env: {A: strng}\n'
            '    routes: {ping: {method: GET}}\n',
        'unknown type `strng`',
      ),
      (
        'a required variable with a default',
        '  reports:\n    package: {}\n'
            '    env: {A: {type: int, required: true, default: 1}}\n'
            '    routes: {ping: {method: GET}}\n',
        '`required` and `default` exclude each other',
      ),
      (
        'a default of another type',
        '  reports:\n    package: {}\n    env: {A: {type: int, default: x}}\n'
            '    routes: {ping: {method: GET}}\n',
        'is not a value of the type `int`',
      ),
      (
        'a refusal the router cannot send',
        '  reports:\n    package: {}\n    routes:\n'
            '      ping: {method: GET, errors: {302: Moved}}\n',
        'answers a refusal with a status from 400 to 599',
      ),
      (
        'a refusal named as the 404 of the router',
        '  reports:\n    package: {}\n    routes:\n'
            '      ping: {method: GET, errors: {404: RouteNotFound}}\n',
        '`route_not_found` is how the router answers',
      ),
      (
        'a route named as a member of the routes class',
        '  reports:\n    package: {}\n    routes:\n'
            '      configure: {method: GET}\n',
        'every routes class of a function has `configure` already',
      ),
      (
        'a route named as the reader of the environment',
        '  reports:\n    package: {}\n    routes:\n'
            '      envOf: {method: GET}\n',
        'every routes class of a function has `envOf` already',
      ),
      (
        'a parameter named `request`',
        '  reports:\n    package: {}\n    routes:\n'
            r'      ping: {method: GET, path: /a/$request}'
            '\n',
        r'`$request` is what every method of the routes class takes',
      ),
      (
        'a path the router does not take',
        '  reports:\n    package: {}\n    routes:\n'
            '      ping: {method: GET, path: /a%20b}\n',
        'the router of the function does not take',
      ),
      (
        'two routes that differ by a slash at the end',
        '  reports:\n    package: {}\n    routes:\n'
            '      a: {method: GET, path: /a}\n'
            '      b: {method: GET, path: /a/}\n',
        'differ only by a slash at the end',
      ),
      (
        'a package written where the client is',
        '  reports:\n    package: {directory: calls_client}\n'
            '    routes: {ping: {method: GET}}\n',
        'Two packages are written to the same directory `calls_client`',
      ),
      (
        'a struct named as a class of the router',
        '  reports:\n    package: {}\n    routes:\n'
            '      ping: {method: GET, output: RouteError}\n',
        'next to `RouteError` of appwrite_functions_router',
      ),
    ]) {
      test('for $what', () {
        // Arrange
        final source = _spec(
          functions,
          structs: what.startsWith('a struct named')
              ? '  RouteError:\n    id: string!\n'
              : '',
        );
        final file = File(p.join(directory.path, 'appwrite_typed.yaml'))
          ..writeAsStringSync(source);

        // Act and assert
        expect(() => generateProject(file.path), _fails(message));
      });
    }

    for (final (what, source) in [
      ('`router` at the top', 'router: {path: router}\n'),
      ('`core` at the top', 'core: {path: core}\n'),
    ]) {
      test('for $what: the pubspec says where packages come from', () {
        // Act and assert
        expect(
          () => ProjectSpec.fromYaml('$source${_spec(_reports)}'),
          _fails('unknown key `${what.split('`')[1]}`'),
        );
      });
    }

    test('for `router` of a function package', () {
      // Act and assert
      expect(
        () => ProjectSpec.fromYaml(
          _spec('''
  reports:
    package: {router: {path: router}}
    routes: {ping: {method: GET}}
'''),
        ),
        _fails('unknown key `router`'),
      );
    });

    test('for one function given `package` in two clients', () {
      // Arrange
      const source = '''
appwrite: "2.8"
packages:
  a_client:
    functions:
      reports: {package: {}, routes: {ping: {method: GET}}}
  b_client:
    functions:
      reports: {package: {name: other_function}, routes: {ping: {method: GET}}}
''';

      // Act and assert
      expect(
        () => ProjectSpec.fromYaml(source),
        _fails('Function `reports` is given `package` twice'),
      );
    });

    test('and a client alone is not checked as a function', () {
      // Act and assert
      expect(
        () => ProjectSpec.fromYaml(
          _spec('''
  reports:
    routes:
      ping: {method: GET, errors: {302: Moved}}
'''),
        ),
        returnsNormally,
      );
    });
  });

  group('what the review found', () {
    test('quotes a description that YAML would read otherwise', () {
      // Act
      final package = functionPackage('''
  reports:
    package: {description: "Daily: totals # one"}
    routes: {ping: {method: GET}}
''');

      // Assert
      expect(
        package.scaffold['pubspec.yaml'],
        contains('description: "Daily: totals # one"\n'),
      );
    });

    test('imports only what it uses: no _need, no models it names not', () {
      // Act
      final package = functionPackage('''
  reports:
    package: {}
    env: {A: string, B: {type: int, default: 1}}
    routes:
      getTags: {method: GET, path: /tags, output: {list: string}}
      ping:
        method: GET
        errors: {429: {name: Quota, body: Report}}
''');

      // Assert
      final files = package.files;
      expect(files['lib/src/generated/env.dart'], isNot(contains('_need')));
      expect(
        files['lib/src/generated/router.dart'],
        isNot(contains('models.dart')),
      );
      expect(
        files['lib/src/generated/routes.dart'],
        isNot(contains('models.dart')),
      );
      expect(files['lib/src/generated/errors.dart'], contains('models.dart'));
    });

    test('writes a default with a line break as an escape', () {
      // Act
      final package = functionPackage(r'''
  reports:
    package: {}
    env: {A: {type: string, default: "a\nb"}}
    routes: {ping: {method: GET}}
''');

      // Assert
      expect(package.files['lib/src/generated/env.dart'], contains(r"'a\nb'"));
    });

    test('does not overwrite a main.dart it did not write', () {
      // Arrange
      final spec = specFile(_reports);
      final main =
          File(
              p.join(directory.path, 'reports_function', 'lib', 'main.dart'),
            )
            ..createSync(recursive: true)
            ..writeAsStringSync('// mine\n');

      // Act and assert
      expect(() => generateToDisk(spec), _fails('was not written by'));
      expect(main.readAsStringSync(), '// mine\n');
    });

    for (final source in [
      '\n    path: ../elsewhere',
      const [
        '',
        '    git:',
        '      path: packages/appwrite_functions_router',
        '      url: https://x.test/r.git',
      ].join('\n'),
      ' ^0.5.1',
    ]) {
      test('takes the router from wherever the pubspec says: $source', () {
        // Arrange
        final spec = specFile(_reports);
        generateToDisk(spec);
        final pubspec = File(
          p.join(directory.path, 'reports_function', 'pubspec.yaml'),
        );
        pubspec.writeAsStringSync(
          pubspec.readAsStringSync().replaceFirst(
            ' ^0.5.0',
            source,
          ),
        );

        // Act and assert
        expect(() => generateProject(spec), returnsNormally);
      });
    }

    test('takes a router of another version under dependency_overrides', () {
      // Arrange
      final spec = specFile(_reports);
      generateToDisk(spec);
      final pubspec = File(
        p.join(directory.path, 'reports_function', 'pubspec.yaml'),
      );
      pubspec.writeAsStringSync(
        '${pubspec.readAsStringSync().replaceFirst(' ^0.5.0', ' ^0.3.0')}'
        'dependency_overrides:\n'
        '  appwrite_functions_router:\n'
        '    path: ../router\n',
      );

      // Act and assert
      expect(() => generateProject(spec), returnsNormally);
    });

    test('stops with a message on dependencies that are not a map', () {
      // Arrange
      final spec = specFile(_reports);
      generateToDisk(spec);
      File(
        p.join(directory.path, 'reports_function', 'pubspec.yaml'),
      ).writeAsStringSync('name: reports_function\ndependencies: foo\n');

      // Act and assert
      expect(() => generateProject(spec), _fails('does not read as a'));
    });

    for (final name in ['main', 'routes']) {
      test('refuses the package name `$name`', () {
        // Act and assert
        expect(
          () => ProjectSpec.fromYaml(
            _spec('''
  reports:
    package: {name: $name}
    routes: {ping: {method: GET}}
'''),
          ),
          _fails('would put its library at `lib/$name.dart`'),
        );
      });
    }

    test('refuses a function package inside the client', () {
      // Act and assert
      expect(
        () => ProjectSpec.fromYaml(
          _spec('''
  reports:
    package: {directory: calls_client/lib/fn}
    routes: {ping: {method: GET}}
'''),
        ),
        _fails('is inside the package in `calls_client`'),
      );
    });
  });

  test('the names of the router are the ones its sources declare', () {
    // Arrange
    final declared = RegExp(
      '^(?:abstract |final |sealed |base |interface )*'
      r'(?:class|enum|mixin|extension type|extension|typedef) ([A-Z]\w*)',
      multiLine: true,
    );
    final sources = [
      for (final package in [
        'appwrite_functions_router',
        'appwrite_functions_context',
      ])
        for (final file in Directory(
          '../$package/lib/src',
        ).listSync(recursive: true).whereType<File>())
          if (!file.path.contains('${p.separator}testing${p.separator}')) file,
    ];

    // Act
    final names = {
      for (final file in sources)
        for (final match in declared.allMatches(file.readAsStringSync()))
          match[1]!,
    };

    // Assert
    expect(
      functionRuntimeNames.difference(const {
        'ID', 'Permission', 'Role', //
        'FutureOr', 'MappableClass', 'MappableEnum', 'MappableField', //
        'MappableValue', 'MapperContainer', 'MapperException', //
      }),
      names,
    );
  });
}
