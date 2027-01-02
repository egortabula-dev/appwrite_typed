import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _empty = Snapshot(appwrite: '2.8', tables: []);

const _structs = '''
structs:
  Report:
    id: {type: string, required: true}
  Quota:
    used: {type: int, required: true}
''';

/// The spec of a package with [functions] under `functions`, and the
/// structs above.
String _spec(String functions, {String structs = ''}) =>
    'appwrite: "2.8"\npackage: {name: calls_client}\n$structs'
    'functions:\n$functions';

Map<String, String> _generate(String functions, {String structs = ''}) =>
    generate(Spec.fromYaml(_spec(functions, structs: structs)), _empty);

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (error) => error.message,
    'message',
    contains(fragment),
  ),
);

/// [source] without whitespace, so a check does not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

void main() {
  group('a function', () {
    test('gets a client named by its id, with a method per route', () {
      final files = _generate(r'''
  report-builder:
    routes:
      getReport:
        method: GET
        path: /reports/$reportId
        output: Report
''', structs: _structs.replaceAll(RegExp(r'  Quota:\n.*\n'), ''));

      final client = _squashed(
        files['lib/src/report_builder_function_client.dart']!,
      );
      expect(client, contains('classReportBuilderFunctionClient{'));
      expect(
        client,
        contains(
          'TaskEither<GetReportException,Report>getReport({'
          'requiredStringreportId,})',
        ),
      );
      expect(
        client,
        contains(r"path:'/reports/${Uri.encodeComponent(reportId)}'"),
      );
      expect(client, contains("functionId:'report-builder'"));
      expect(
        files['lib/calls_client.dart'],
        allOf(
          contains("export 'src/report_builder_function_client.dart';"),
          contains("export 'src/exceptions/exceptions.dart';"),
          contains("export 'src/models/models.dart';"),
        ),
      );
    });

    test('takes the name of its client from `name`', () {
      final files = _generate('''
  r1:
    name: Reports
    routes:
      ping: {method: GET}
''');

      expect(files, contains('lib/src/reports_function_client.dart'));
    });

    test('limits its calls to 40 seconds by default and observes them as '
        'calls of the function', () {
      final client = _squashed(
        _generate('''
  reports:
    routes:
      ping: {method: GET}
''')['lib/src/reports_function_client.dart']!,
      );

      expect(
        client,
        contains('this._timeout=constSome(defaultExecutionTimeout)'),
      );
      expect(client, contains('.timedOut(_timeout,PingTimedOut.new)'));
      expect(client, contains('targetKind:CallTargetKind.function'));
      expect(client, contains("target:'reports'"));
    });

    test('a route with no output answers with unit and reads nothing', () {
      final files = _generate('''
  reports:
    routes:
      ping: {method: GET}
''');

      expect(
        _squashed(files['lib/src/reports_function_client.dart']!),
        contains('TaskEither<PingException,Unit>ping()'),
      );
      final family = files['lib/src/exceptions/ping_exception.dart']!;
      expect(family, contains('const Right(unit)'));
      expect(family, isNot(contains('PingMalformed')));
    });

    test('a refusal of the spec is a variant of the route, with its body', () {
      final family = _squashed(
        _generate('''
  reports:
    routes:
      createReport:
        output: Report
        errors:
          429: {name: QuotaExceeded, body: Quota, doc: Out of reports.}
          404: Missing
''', structs: _structs)['lib/src/exceptions/create_report_exception.dart']!,
      );

      expect(
        family,
        contains(
          'finalclassCreateReportQuotaExceededextendsCreateReportException{',
        ),
      );
      expect(family, contains('finalQuotabody;'));
      expect(family, contains('///Outofreports.'));
      expect(
        family,
        contains(
          'FunctionResponse(statusCode:404)=>constLeft(CreateReportMissing())',
        ),
      );
      expect(family, contains('CreateReportMalformed'));
    });

    test('the 404 of the router for a missing route is no refusal of the '
        'spec, and is checked after an execution that did not finish', () {
      final family = _squashed(
        _generate('''
  reports:
    routes:
      createReport:
        errors:
          404: Missing
''')['lib/src/exceptions/create_report_exception.dart']!,
      );

      const guard =
          'FunctionResponse(routeNotFound:true)=>Left('
          'CreateReportUnknownStatus(response.statusCode,response.body),),';
      expect(family, contains(guard));
      expect(
        family.indexOf('FunctionResponse(finished:false)'),
        lessThan(family.indexOf(guard)),
      );
      expect(
        family.indexOf(guard),
        lessThan(family.indexOf('FunctionResponse(statusCode:404)')),
      );
    });

    test('a route without a 404 in the spec leaves it to the unknown '
        'status', () {
      final family = _generate('''
  reports:
    routes:
      createReport:
        errors:
          409: Taken
''')['lib/src/exceptions/create_report_exception.dart']!;

      expect(family, isNot(contains('routeNotFound')));
    });

    test('an async route returns the id of the execution and the client '
        'reads executions', () {
      final files = _generate('''
  reports:
    routes:
      countView:
        input: {list: string}
        async: true
''');

      final client = _squashed(files['lib/src/reports_function_client.dart']!);
      expect(
        client,
        contains(
          'TaskEither<CountViewException,ExecutionId>countView({'
          'requiredList<String>input,Option<DateTime>at=constOption.none(),})',
        ),
      );
      expect(client, contains('body:Some(jsonEncode(input))'));
      expect(client, contains('getExecution('));
      final family = files['lib/src/exceptions/count_view_exception.dart']!;
      expect(family, isNot(contains('fromResponse')));
      expect(family, isNot(contains('CountViewDidNotFinish')));
    });

    test('an async route with errors tells how a run has ended', () {
      final files = _generate(r'''
  reports:
    routes:
      countView:
        method: PUT
        path: /views/$id
        async: true
        errors: {404: NoReport}
''');

      final client = _squashed(files['lib/src/reports_function_client.dart']!);
      expect(
        client,
        contains(
          'TaskEither<GetExecutionException,CountViewOutcome>'
          'getCountViewOutcome({requiredExecutionIdexecutionId,})',
        ),
      );
      final family = files['lib/src/exceptions/count_view_exception.dart']!;
      // The refusals of a run are not those of its start.
      expect(family, isNot(contains('class CountViewNoReport')));
      expect(family, contains('final class CountViewOutcomeNoReport'));
      expect(family, contains('implements NotFoundFailure'));
      expect(family, contains('final class CountViewOutcomeDidNotFinish'));
      expect(family, contains('final class CountViewOutcomeUnknownStatus'));
      expect(
        family,
        contains(r"isPathOfRoute(execution.path, r'/views/$id')"),
      );
      expect(family, contains("method.value == 'PUT'"));
    });

    test('every client reads the executions of its function', () {
      final client = _squashed(
        _generate('''
  reports:
    routes:
      ping: {method: GET}
''')['lib/src/reports_function_client.dart']!,
      );

      expect(
        client,
        contains(
          'TaskEither<GetExecutionException,FunctionExecution>getExecution(',
        ),
      );
      expect(
        client,
        contains(
          'TaskEither<GetExecutionsException,PartialList<FunctionExecution>>'
          'getExecutions(',
        ),
      );
      expect(client, contains('.timedOut(_timeout,GetExecutionsTimedOut.new)'));
    });

    test('a header is a parameter of the method; an optional one is sent '
        'only when given', () {
      final client = _squashed(
        _generate(r'''
  reports:
    routes:
      ping:
        headers:
          Idempotency-Key: $idempotencyKey
          Accept-Language: $?language
''')['lib/src/reports_function_client.dart']!,
      );

      expect(
        client,
        contains(
          'ping({requiredStringidempotencyKey,'
          'Option<String>language=constOption.none(),})',
        ),
      );
      expect(
        client,
        contains(
          "headers:{'Idempotency-Key':idempotencyKey,"
          "if(languagecaseSome(:finalvalue))'Accept-Language':value,}",
        ),
      );
    });

    test('a parameter of the query is one of the method, with its type', () {
      final client = _squashed(
        _generate(r'''
  reports:
    routes:
      list:
        method: GET
        path: /reports/$kind
        query:
          period: string!
          after: string
          page-size: {type: int, default: 20}
          ratio: {type: double, required: true, name: share}
          drafts: bool
''')['lib/src/reports_function_client.dart']!,
      );

      expect(
        client,
        contains(
          'list({requiredStringkind,requiredStringperiod,'
          'Option<String>after=constOption.none(),intpageSize=20,'
          'requireddoubleshare,Option<bool>drafts=constOption.none(),})',
        ),
      );
      expect(
        client,
        contains(
          r"path:pathWithQuery('/reports/${Uri.encodeComponent(kind)}',{"
          "'period':period,if(aftercaseSome(:finalvalue))'after':value,"
          r"'page-size':'$pageSize','ratio':'$share',"
          r"if(draftscaseSome(:finalvalue))'drafts':'$value',})",
        ),
      );
    });

    for (final (what, query, message) in [
      ('no parameter', '{}', '`query` names no parameter'),
      ('a key that needs encoding', '{"a b": int}', 'letters, digits'),
      ('an unknown type', '{after: date}', 'unknown type `date`'),
      ('a default of another type', '{n: {type: int, default: a}}', 'default'),
      ('a word of Dart', '{class: string}', 'would be named `class`'),
      ('the name of the body', '{input: string}', 'the method already has'),
      ('a parameter of the path', '{id: string}', 'the method already has'),
    ]) {
      test('`query` with $what is refused', () {
        expect(
          () => _generate('''
  reports:
    routes:
      read:
        path: /reports/\$id
        query: $query
'''),
          throwsA(
            isA<GenerationException>().having(
              (error) => '$error',
              'message',
              contains(message),
            ),
          ),
        );
      });
    }

    test('a query written into the path is sent to `query`', () {
      expect(
        () => _generate('''
  reports:
    routes:
      read: {path: /reports?limit=1}
'''),
        throwsA(
          isA<GenerationException>().having(
            (error) => '$error',
            'message',
            contains('`query: {limit: int}`'),
          ),
        ),
      );
    });

    test('a struct only a function names is generated', () {
      final files = _generate(
        '''
  reports:
    routes:
      getReport: {method: GET, output: Report}
''',
        structs: '''
structs:
  Report:
    id: {type: string, required: true}
''',
      );

      expect(files, contains('lib/src/models/report.dart'));
    });

    test('with a last segment that can be left out takes it as an '
        'Option', () {
      final files = _generate(r'''
  leads:
    routes:
      intake:
        path: /v1/leads/$token?
        input: raw
''');

      final client = _squashed(files['lib/src/leads_function_client.dart']!);
      expect(
        client,
        contains(
          'intake({Option<String>token=constOption.none(),'
          'requiredStringinput,requiredStringcontentType,})',
        ),
      );
      expect(
        client,
        contains(
          r"path:'/v1/leads${switch(token){Some(:finalvalue)=>"
          r"'/${Uri.encodeComponent(value)}',None()=>'',}}',",
        ),
      );
      expect(client, contains('body:Some(input),'));
      expect(client, contains("headers:{'content-type':contentType}"));
      expect(client, isNot(contains('jsonEncode')));
    });

    test('with a redirect returns where it sends the caller', () {
      final files = _generate(r'''
  links:
    routes:
      follow:
        method: GET
        path: /$alias
        output: redirect
''');

      final client = _squashed(files['lib/src/links_function_client.dart']!);
      expect(
        client,
        contains(
          'TaskEither<FollowException,Uri>follow({requiredStringalias})',
        ),
      );
      final family = _squashed(
        files['lib/src/exceptions/follow_exception.dart']!,
      );
      expect(
        family,
        contains(
          'FunctionResponse(statusCode:>=300&&<400,:finallocation?)=>'
          'Right(location),',
        ),
      );
      expect(family, isNot(contains('>=200&&<300')));
    });
  });

  group('a route that answers in parts', () {
    const stream = r'''
  chat:
    routes:
      ask:
        path: /chats/$chatId
        input: Quota
        output: {stream: Report}
        errors:
          429: Busy
''';

    test('is called through the domain and returns a stream', () {
      final files = _generate(stream, structs: _structs);

      final client = _squashed(files['lib/src/chat_function_client.dart']!);
      expect(client, contains('requiredthis._domain,'));
      expect(
        client,
        contains(
          'Stream<Either<AskException,Report>>ask({'
          'requiredStringchatId,requiredQuotainput,})=>_domain.call(',
        ),
      );
      expect(client, contains("method:'POST',"));
      expect(client, contains('timeout:_timeout,).map(AskException.fromPart)'));
      final family = _squashed(
        files['lib/src/exceptions/ask_exception.dart']!,
      );
      expect(
        family,
        contains('staticEither<AskException,Report>fromPart('),
      );
      expect(
        family,
        contains('Left(AskUnknownStatus('),
      );
    });

    test('is called so on the server too, in Dart 3.8', () {
      final files = generate(
        Spec.fromYaml('''
appwrite: "2.8"
package: {name: chat_server, target: server}
functions:
  chat:
    routes:
      ask: {method: GET, output: {stream: string}}
'''),
        _empty,
      );

      final client = _squashed(files['lib/src/chat_function_client.dart']!);
      expect(client, contains('requiredFunctionDomaindomain,'));
      expect(client, contains('_domain=domain,'));
    });

    test('can give plain values', () {
      final files = _generate('''
  chat:
    routes:
      ask: {method: GET, output: {stream: string}}
''');

      expect(
        _squashed(files['lib/src/chat_function_client.dart']!),
        contains('Stream<Either<AskException,String>>ask()'),
      );
    });

    test('leaves a client without one as it was', () {
      final files = _generate('''
  chat:
    routes:
      ask: {method: GET, output: Report}
''', structs: _structs.replaceAll(RegExp(r'  Quota:\n.*\n'), ''));

      expect(
        files['lib/src/chat_function_client.dart'],
        isNot(contains('FunctionDomain')),
      );
    });

    for (final (route, problem) in [
      ('{output: {stream: text}}', 'a stream gives string, int, double, bool'),
      (
        '{output: {stream: string}, status: 201}',
        'an answer in parts is always 200',
      ),
      ('{method: HEAD, output: {stream: string}}', 'has no body to send'),
      (
        '{async: true, output: {stream: string}}',
        'so it has no `output`',
      ),
      (
        '{output: {stream: string, list: string}}',
        '`output` is a `list` or a `stream`',
      ),
    ]) {
      test('is refused as $route', () {
        expect(
          () => _generate('  chat:\n    routes:\n      ask: $route\n'),
          _fails(problem),
        );
      });
    }
  });

  test('a function goes into the package of a table, as a client of its '
      'own next to the client of the table', () {
    final project = ProjectSpec.fromYaml('''
appwrite: "2.8"
packages:
  chat_client:
    tables:
      messages: {}
    functions:
      chat:
        routes:
          getChat: {method: GET}
          deleteChat: {method: DELETE}
''');

    final files = generate(
      project.packages.single,
      Snapshot.fromJson(r'''
{"appwrite": "2.8", "databaseId": "main", "tables": [{"$id": "messages",
 "columns": [{"key": "text", "type": "varchar", "size": 64,
 "required": true}]}]}
'''),
    );

    expect(
      files['lib/chat_client.dart'],
      allOf(
        contains("export 'src/messages_client.dart';"),
        contains("export 'src/chat_function_client.dart';"),
      ),
    );
    expect(files, contains('lib/src/exceptions/get_chat_exception.dart'));
    expect(files, contains('lib/src/exceptions/get_message_exception.dart'));
  });

  group('the spec of a function is refused', () {
    for (final (header, fragment) in [
      ('X-Appwrite-User-Id', 'headers `x-appwrite-*` belong to Appwrite'),
      ('Content-Type', 'the client sets `content-type` itself'),
      ('Bad Header', 'is not the name of a header of HTTP'),
    ]) {
      test('when a route sends the header `$header`', () {
        expect(
          () => _generate('''
  reports:
    routes:
      ping:
        headers:
          $header: \$value
'''),
          _fails(fragment),
        );
      });
    }

    for (final (value, fragment) in [
      ('{name: language, required: false}', r'or `$?language` for one'),
      (r'$Language', 'in lowerCamelCase'),
      (r'$class', '`class` is a word of Dart'),
    ]) {
      test('when the value of a header is `$value`', () {
        expect(
          () => _generate('''
  reports:
    routes:
      ping:
        headers:
          Accept-Language: $value
'''),
          _fails(fragment),
        );
      });
    }

    test(r'when the parameter of a header has no `$`, with what to write', () {
      expect(
        () => _generate('''
  reports:
    routes:
      ping:
        headers:
          Accept-Language: language
'''),
        throwsA(
          isA<GenerationException>().having(
            (e) => e.problems.single.hint,
            'hint',
            r'Write `$language`.',
          ),
        ),
      );
    });

    test('when a header is listed twice, in another case', () {
      expect(
        () => _generate(r'''
  reports:
    routes:
      ping:
        headers:
          X-Locale: $locale
          x-locale: $other
'''),
        _fails('the header `x-locale` is listed twice'),
      );
    });

    test('when a header takes the name of another parameter', () {
      expect(
        () => _generate(r'''
  reports:
    routes:
      getReport:
        method: GET
        path: /reports/$id
        headers:
          X-Id: $id
'''),
        _fails('would be the parameter `id`, which the method already has'),
      );
    });

    test('when a route takes the name of a method every client has', () {
      expect(
        () => _generate('''
  reports:
    routes:
      getExecutions: {method: GET}
'''),
        _fails('every client of a function has `getExecutions` already'),
      );
    });

    test('when a route names a struct there is not', () {
      expect(
        () => _generate('''
  reports:
    routes:
      getReport: {method: GET, output: Raport}
'''),
        _fails('There is no struct `Raport`'),
      );
    });

    test('when a GET route takes input', () {
      expect(
        () => _generate('''
  reports:
    routes:
      getReport: {method: GET, input: Report}
'''),
        _fails('a `GET` request carries no body'),
      );
    });

    for (final (what, routes, message) in [
      (
        'a refusal of an async route has a body',
        'countView: {async: true, '
            'errors: {404: {name: No, body: {list: int}}}}',
        'the refusal has no `body`',
      ),
      (
        'an async route names 500',
        'countView: {async: true, errors: {500: Broken}}',
        'cannot be told from one that threw',
      ),
      (
        'a route takes the name of the outcome of another',
        'countView: {async: true, errors: {404: No}}\n'
            '      getCountViewOutcome: {path: /outcome}',
        'which is a route too',
      ),
    ]) {
      test('when $what', () {
        expect(
          () => _generate('  reports:\n    routes:\n      $routes\n'),
          _fails(message),
        );
      });
    }

    test('when an async route has output', () {
      expect(
        () => _generate('''
  reports:
    routes:
      countView: {async: true, output: Report}
'''),
        _fails('an `async` route returns before the function answers'),
      );
    });

    test('when a refusal takes the name of a variant every route has', () {
      expect(
        () => _generate('''
  reports:
    routes:
      createReport:
        errors:
          403: Forbidden
'''),
        _fails('`Forbidden` is a failure every route has already'),
      );
    });

    test('when a refusal is a success status', () {
      expect(
        () => _generate('''
  reports:
    routes:
      createReport:
        errors:
          201: Created
'''),
        _fails('`201` is not a status of a refusal'),
      );
    });

    test('when a segment in the middle can be left out', () {
      expect(
        () => _generate(r'''
  leads:
    routes:
      intake: {path: /v1/$token?/leads}
'''),
        _fails('only the last segment of the path can be left out'),
      );
    });

    test('when a GET route takes a raw body', () {
      expect(
        () => _generate('''
  leads:
    routes:
      intake: {method: GET, input: raw}
'''),
        _fails('a `GET` request carries no body'),
      );
    });

    test('when a raw body meets a parameter named as its content type', () {
      expect(
        () => _generate(r'''
  leads:
    routes:
      intake: {path: /leads/$contentType, input: raw}
'''),
        _fails(r'`$contentType` is a name the method already takes'),
      );
    });

    test('when two routes share a path once the last segment is left '
        'out', () {
      expect(
        () => _generate(r'''
  leads:
    routes:
      intake: {path: /v1/leads/$token?}
      create: {path: /v1/leads}
'''),
        _fails('are both `POST /v1/leads`'),
      );
    });

    test('when a redirect has a status that is not one', () {
      expect(
        () => _generate('''
  links:
    routes:
      follow: {method: GET, output: redirect, status: 200}
'''),
        _fails('a redirect answers with 301, 302, 303, 307, 308'),
      );
    });

    test('when a status goes with no output, or is not a success', () {
      expect(
        () => _generate('''
  reports:
    routes:
      deleteReport: {method: DELETE, status: 202}
'''),
        _fails('a route with no `output` answers 204'),
      );
      expect(
        () => _generate('''
  reports:
    routes:
      createReport: {output: Report, status: 302}
''', structs: _structs),
        _fails('an `output` goes with a status of success'),
      );
    });

    test('when an async route has a redirect', () {
      expect(
        () => _generate('''
  links:
    routes:
      follow: {async: true, output: redirect}
'''),
        _fails('so it has no `output` and no `status`'),
      );
    });

    test('when two statuses get one name', () {
      expect(
        () => _generate('''
  reports:
    routes:
      createReport:
        errors:
          404: Missing
          410: Missing
'''),
        _fails('two statuses are named `Missing`'),
      );
    });

    test('when two routes are one call', () {
      expect(
        () => _generate(r'''
  reports:
    routes:
      getReport: {method: GET, path: /reports/$id}
      readReport: {method: GET, path: /reports/$reportId}
'''),
        _fails('are both `GET /reports/{}`'),
      );
    });

    test('when a parameter of the path is not a whole segment', () {
      expect(
        () => _generate(r'''
  reports:
    routes:
      getReport: {method: GET, path: /reports/r-$id}
'''),
        _fails('is not a parameter of the path'),
      );
    });

    test('when a parameter of the path takes a name the method has', () {
      expect(
        () => _generate(r'''
  reports:
    routes:
      getReport: {method: POST, path: /reports/$input}
'''),
        _fails('is a name the method already takes'),
      );
    });

    test('when two functions give a failure one name', () {
      expect(
        () => _generate('''
  reports:
    routes:
      ping: {method: GET}
  other:
    routes:
      ping: {method: GET}
'''),
        _fails('a failure of route `ping` would be named `PingException`'),
      );
    });

    test('when the failure of a route takes the name of one of a table', () {
      expect(
        () => generate(
          Spec.fromYaml(
            'appwrite: "2.8"\npackage: {name: calls_client}\n'
            'tables:\n  posts: {}\n'
            'functions:\n  posts:\n    routes:\n'
            '      getPost: {method: GET}\n',
          ),
          Snapshot.fromJson(r'''
{"appwrite": "2.8", "databaseId": "main", "tables": [{"$id": "posts",
 "columns": [{"key": "title", "type": "varchar", "size": 64,
 "required": true}]}]}
'''),
        ),
        _fails('would be named `GetPostException`'),
      );
    });

    test('when a method is not one of HTTP', () {
      expect(
        () => _generate('''
  reports:
    routes:
      ping: {method: get}
'''),
        _fails('unknown method `get`'),
      );
    });
  });
}
