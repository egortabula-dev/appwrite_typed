# Functions

Cloud functions described in the spec: their routes, what each route takes and
answers, and how it refuses. From one description the generator writes the
typed client that calls the function (Flutter on `appwrite_typed`, or server on
`appwrite_typed_server`) and, with `package`, the package of the function
itself on `appwrite_functions_router`. Read this when you call a function from
the app, implement or test a function, give it tables or services through
`uses`, or deploy it with `awgen deploy`.

## Contents

- Describe a function in the spec
- Call a function from the app
- Handle the failures of a call
- Start a function without waiting (`async`)
- Read and watch executions
- Call a function from the server
- `FunctionExecutions`: a function by id, without a spec
- The package of the function: what is generated, what is yours
- Implement the routes
- Refuse from a route
- Environment variables
- Tables and services inside the function: `uses`
- Row events: `events`
- The account of the caller inside the function
- Test a function
- Client and function together, without a server
- Deploy: `awgen deploy`
- Not supported / limits
- See also

## Describe a function in the spec

A function has no schema on the server: the server does not know its paths,
inputs or answers. The spec says it, like OpenAPI. Nothing is pulled into the
snapshot for it. Bodies are `structs` of the spec.

```yaml
structs:
  ReportRequest:
    period: {type: enum, values: [day, week, month], required: true}
    email: string
  Report:
    id: string!
    total: double!
    lines: {list: ReportLine}
  ReportLine:
    title: string!
    amount: {type: double, default: 0}
  Quota:
    limit: int!
    used: int!
  ViewEvent:
    reportId: string!

functions:
  reports:                       # id of the function on the server
    name: Reports                # optional: class prefix, ReportsFunctionClient
    routes:                      # route name = method name
      createReport:
        doc: Builds a report for the period.
        method: POST             # default POST
        path: /reports           # default /
        input: ReportRequest
        output: Report
        headers:
          Idempotency-Key: $idempotencyKey     # required String parameter
        errors:                  # status of the function's answer -> variant
          429: {name: QuotaExceeded, body: Quota}
          422: InvalidPeriod
          503: Busy
      getReport:
        method: GET
        path: /reports/$reportId # path parameter = required String parameter
        output: Report
        headers:
          Accept-Language: $?language          # Option<String> parameter
        errors:
          404: NotFound
      deleteReport:
        method: DELETE
        path: /reports/$reportId
        errors:
          404: NotFound
      getTags:
        method: GET
        path: /tags
        output: {list: string}
      countView:
        path: /views
        input: ViewEvent
        async: true              # start and return the execution id
```

Route keys:

| Key | Meaning | Default |
|---|---|---|
| `method` | `GET`, `POST`, `PUT`, `PATCH`, `DELETE`, `OPTIONS`, `HEAD` | `POST` |
| `path` | path the function receives; a whole segment `$name` is a required `String` parameter; a last segment `$name?` can be left out: `Option<String>` on the client, `String?` in the function, both paths served | `/` |
| `input` | struct or `{list: ...}`, sent as JSON; method parameter `input`. Or `raw`: the client takes `String input` and `String contentType`, the function reads `request.form` / `request.text` / `request.bytes` | no input |
| `output` | struct or `{list: ...}` that a 2xx carries, `redirect`, or `{stream: T}` (an answer in parts, see "Answer in parts") | method returns `Unit`, body not read |
| `status` | status of success: 200-299 except 204 with a struct or list; 301, 302, 303, 307, 308 with `output: redirect`; a list (`[200, 201]`) with `output` lets the handler pick | 200; 302 for a redirect |
| `errors` | status (100-599, not 2xx) -> `Name` or `{name, body, doc}` | none |
| `query` | parameters of the query string, typed as in `env`; see "Query string" | none |
| `headers` | header name -> `$param` or `$?param` | none |
| `async` | start without waiting; see below | `false` |
| `doc` | doc comment of the method | "Calls `POST /reports` ..." |

### Query string

```yaml
listReports:
  method: GET
  path: /reports                                    # never `/reports?...`
  query:
    period: string!                                 # required String period
    after: string                                   # Option<String> after
    page-size: {type: int, default: 20, name: pageSize}   # int pageSize = 20
```

- Types `string`, `int`, `double`, `bool`; a mapping takes `type`, `required`,
  `default`, `name` (without it the key in lowerCamelCase). Values are encoded
  by the client; `None` is not sent, a default always is.
- The function gets them read: `required String period`, `String? after`,
  `required int pageSize`. A missing required one, or one that does not read,
  is 400 before the method, naming the parameter and never its value.
- One value per parameter: for a list use `POST` with `input`. No secrets in
  the query: the execution keeps its path.

### Answer in parts

`output: {stream: T}` (`T` a struct, `string`, `int`, `double` or `bool`; no
`status`, not with `async` or `HEAD`): for an assistant's answer, progress of
long work.

- Function: the route method returns `Stream<T>`; write it `async*`. Throw its
  `<Route>Error` before the first `yield`; an error after it breaks the answer
  off.
- Client: the method returns `Stream<Either<<Route>Exception, T>>` and emits no
  error. A `Left` is the last value; a stream that closes without one is
  whole. `<Route>DidNotFinish` also means the answer broke off midway.
  Cancelling closes the connection; `timeout` limits each wait for a part.
- It is called through the function's domain, since the executions API gives
  no parts. A client with such a route requires `domain`:

```dart
final reports = ReportsFunctionClient(
  functions: Functions(client),
  domain: FunctionDomain(
    Uri.parse('https://reports.example.com'),
    jwt: Some(currentJwt), // Future<Option<String>> Function(); cache the JWT
  ),
);
await for (final line in reports.followLines(reportId: id)) {
  line.match(showError, addLine);
}
```

- `execute` needs `any` or `guests`, which opens every route of the function
  to anybody, not only this one: guard the others, or give the stream a
  function of its own. On the domain
  `request.userId` is null, so `requireUser()` refuses everyone. The token of
  `jwt` arrives as `request.callerJwt`, unchecked; `caller` of
  `clients(request)` uses it, and its first call fails when the token is bad.
- At most 60 seconds. From a browser the function needs `cors`.
- Clients under `uses.functions` leave these routes out.
- Tests: `FakeFunctions(...).domain('reports')`.

Rules the generator enforces (it stops with a message otherwise):

- A path parameter is a whole segment: `/reports/$reportId`, not
  `/reports/r-$id`. Its value is percent-encoded (`a/b` -> `a%2Fb`). Two routes
  with the same method and the same path up to parameters are refused.
- `GET` and `HEAD` take no `input` (no body).
- Header values are strings. `x-appwrite-*` and `content-type` are not allowed:
  the first belong to Appwrite, the second the client sets itself when the
  route has `input`. Header names are case-insensitive, so `X-Locale` and
  `x-locale` are one header and cannot both be listed.
- An error name cannot be one of the names every route already has:
  `NoConnection`, `TimedOut`, `Unavailable`, `Forbidden`, `RateLimited`,
  `Rejected`, `ServerError`, `DidNotFinish`, `UnknownStatus`, `Malformed`,
  `Unexpected`.
- An `async` route has no `output` and no `status`: the server keeps no
  answer for it, only its status. So its `errors` are names without `body`,
  not 500, and are read by `get<Route>Outcome` after the run.
- `status: [200, 201]` (two or more, with `output` only, not redirect or
  `async`): the route method returns `WithStatus<T>`, e.g.
  `WithStatus(201, lead)`. A status not in the list is a handler error (500).
  The client accepts any 2xx and returns the body.
- `output: redirect`: the route method in the function package returns `Uri`
  and the router answers `RouteResponse.redirect` with `status` (302 by
  default). The client method returns `TaskEither<..., Uri>`, read from the
  `location` header of the answer; a 3xx without it is `...UnknownStatus`.
  Use it for short links and payment or OAuth returns opened in a browser on
  the function's domain. `FunctionResponse.headers` (lower-case names) and
  `FunctionResponse.location` expose what the server kept of the answer's
  headers.
- With `package` (the function package), more rules apply: see "Refuse from a
  route" and "Implement the routes".

Bodies read like JSON columns: unknown keys are kept, `"42"` reads as 42 where
a number is expected. The server checks none of this: when the function and
the spec disagree, it shows only in answers (`...Malformed`, `...UnknownStatus`).
Roll out like an enum change: first the app build that understands the new
answer, then the function.

Who may run the function is its `execute` setting on the server (or
`deploy.execute`, see "Deploy"); the client does not check it.

## Call a function from the app

Generated for Flutter (`package:appwrite`): `ReportsFunctionClient` plus a
sealed failure family per route (`CreateReportException`,
`GetReportException`, ...). On the client side struct fields that are not
required are `Option`, enums are `EnumValue<...>`.

```dart
import 'package:appwrite/appwrite.dart';
import 'package:reports_client/reports_client.dart';

final reports = ReportsFunctionClient(
  functions: Functions(client),
  // observer: Some(myObserver),          // optional
  // timeout: const Some(Duration(seconds: 40)), // default defaultExecutionTimeout
);

final result = await reports
    .createReport(
      input: const ReportRequest(period: KnownValue(ReportRequestPeriod.week)),
      idempotencyKey: requestId,
    )
    .run(); // Either<CreateReportException, Report>

result.match(
  (failure) => switch (failure) {
    CreateReportQuotaExceeded(:final body) => showQuota(body.used, body.limit),
    CreateReportInvalidPeriod() => showPeriodError(),
    CreateReportNoConnection() => showOffline(),
    _ => showError(),
  },
  showReport,
);

// Path parameter is encoded; optional header is Option<String>.
await reports.getReport(reportId: id, language: const Some('ru')).run();

// Route without output: TaskEither<DeleteReportException, Unit>.
await reports.deleteReport(reportId: id).run();

// {list: string} output.
final tags = await reports.getTags().run(); // Either<GetTagsException, List<String>>
```

Signatures, from `examples/reports/reports_client`:

```dart
TaskEither<CreateReportException, Report> createReport({
  required ReportRequest input,
  required String idempotencyKey,
});
TaskEither<GetReportException, Report> getReport({
  required String reportId,
  Option<String> language = const Option.none(),
});
TaskEither<CountViewException, ExecutionId> countView({
  required ViewEvent input,
  Option<DateTime> at = const Option.none(),
});
```

Time: the server gives a synchronous execution 30 seconds and then answers
that it did not finish. The client waits `defaultExecutionTimeout` (40 s) so
that answer can arrive. Anything that may take longer belongs in an `async`
route. Function clients take no `retry`: a call may have side effects.

## Handle the failures of a call

A synchronous route's family has the spec's own variants (`CreateReport` +
error name, with `body` when the spec gives one) and these:

| Variant | When | What to do |
|---|---|---|
| `...Unavailable` | no such function, it is disabled, or it has no ready build (also during a deployment): `function_not_found`, `deployment_not_found`, `build_not_ready` | show "try later"; check deployment |
| `...Forbidden` | the user's role is not in `execute`, or a guest | the function's `execute` setting |
| `...DidNotFinish(executionId)` | the function threw, ran out of its `timeout`, exited or returned nothing; the server reports `failed`, 500, empty body | look at execution logs in the console; the client never gets them |
| `...UnknownStatus(statusCode, body)` | a status the spec does not name, including 5xx with a body, and the router's 404 `route_not_found` | the function and the spec disagree; `body` may hold personal data, do not log it |
| `...Malformed(failure)` | the answer body (output or error `body`) did not read as described; only on routes that read something | the function and the spec disagree |
| `...Rejected(message)` | the server refused the request before the function | `message` is `Option<String>` |
| `...TimedOut` | client limit, or the 30-second server limit (`function_synchronous_timeout`) | the function may have run |
| `...NoConnection`, `...RateLimited`, `...ServerError(statusCode)`, `...Unexpected(error, stackTrace)` | as for every operation | |

- Success is any 2xx. A failure is only what the spec lists; everything else is
  `...UnknownStatus`.
- A declared status of 500 and above works: the server marks such an execution
  `failed` but passes the function's status and body. The one exception is 500
  with an empty body: that is how the server describes a function that did not
  answer, so the client gives `...DidNotFinish`. Make a declared 5xx carry a
  body (`appwrite_functions_router` always puts `{"type":...,"message":...}`).
- The router's 404 for a path it has no route for (`{"type":"route_not_found"}`)
  is `...UnknownStatus` even if the route declares 404: the deployed function
  does not have the route (not deployed yet, or older). `FunctionResponse.routeNotFound`
  tells it apart.
- `toString` of a variant never contains the body.
- Variants implement the core's shared interfaces (`NoConnectionFailure`,
  `TimedOutFailure`, `ForbiddenFailure`, `RateLimitedFailure`,
  `ServerErrorFailure`, `MalformedFailure`, `UnexpectedFailure`), so generic
  handling works across tables, files and functions. See [errors.md](errors.md).

An `async` route's family has only the "before the function" variants:
`NoConnection`, `TimedOut`, `Unavailable`, `Forbidden`, `RateLimited`,
`Rejected`, `ServerError`, `Unexpected`.

## Start a function without waiting (`async`)

`async: true` returns `TaskEither<..., ExecutionId>` as soon as the server
queued the execution. The function's answer never comes back.

```dart
final started = await reports.countView(input: ViewEvent(reportId: id)).run();

// Run once at a time (sent in UTC; the execution is `scheduled` until then).
await reports
    .countView(
      input: ViewEvent(reportId: id),
      at: Some(DateTime.now().add(const Duration(hours: 1))),
    )
    .run();
```

`at` is rounded up to a whole minute (the server refuses seconds); sooner than
a minute from now is `<Route>Rejected`.

The server records an execution up to a second after the fact: right after
a call `getExecution` may give `GetExecutionNotFound`, and right after the
event of its end still `waiting`; read again a moment later.
Then read its state with `getExecution` or follow it with `watchExecution`.

With `errors` on the route (`422: NoReport`, names only), the client tells how
the run has ended, by the status the server keeps:

```dart
final outcome = await reports.getCountViewOutcome(executionId: id).run();
// Either<GetExecutionException, CountViewOutcome>; CountViewOutcome is
// AsyncOutcome<CountViewOutcomeException>:
//   AsyncPending(state) | AsyncSucceeded() | AsyncFailed(failure)
// failure: CountViewOutcomeNoReport, ...Busy, ...DidNotFinish(executionId)
//   (threw, out of time, or 500), ...UnknownStatus(statusCode)

// The same from an event of watchExecution or an execution of a list;
// None when it ran another route:
CountViewOutcomeException.outcomeOf(execution);
```

These refusals are a family of their own, apart from `CountViewException` of
the start. The router's 404 for a route it does not have looks like a 404 of
the spec here: deploy the function before the app.

## Read and watch executions

Every function client has `getExecution` and `getExecutions`, with or without
`async` routes (synchronous calls are executions too).

```dart
final execution = await reports.getExecution(executionId: executionId).run();
// FunctionExecution: id, state (ExecutionState.waiting / processing /
// completed / failed / scheduled), createdAt, method (Option<ExecutionMethod>),
// path, statusCode (Option<int>, once answered), scheduledAt, took (Duration)

final page = await reports
    .getExecutions(
      where: [ExecutionFields.state.equal(ExecutionState.failed)],
      orderBy: [ExecutionFields.createdAt.desc],
      limit: 20,
    )
    .run(); // Either<GetExecutionsException, PartialList<FunctionExecution>>
// page.nextCursor -> cursorAfter of the next page (Option<ExecutionId>)
```

`getExecutions` parameters: `where`, `orderBy`, `limit` (25), `offset`,
`cursorAfter`, `cursorBefore` (`Option<ExecutionId>`), `countTotal` (true).

| `ExecutionFields` | Meaning | Server field |
|---|---|---|
| `id` | execution id | `$id` |
| `createdAt` | created | `$createdAt` |
| `state` | `ExecutionState` | `status` |
| `statusCode` | the function's status; 0 until it answers | `responseStatusCode` |
| `seconds` | run time in seconds | `duration` |
| `method` | request method, a string such as `POST` | `requestMethod` |
| `path` | request path | `requestPath` |

- On Flutter, a user sees only executions they started; someone else's or a
  missing one is `GetExecutionNotFound`.
- `GetExecutionException`: `NoConnection`, `TimedOut`, `NotFound`, `Forbidden`,
  `RateLimited`, `ServerError`, `Unexpected`.
- `GetExecutionsException`: `NoConnection`, `TimedOut`, `Forbidden`,
  `RateLimited`, `Rejected` (a filter the server refuses), `ServerError`,
  `Unexpected`.
- The server keeps no response body; only the status code.
- An execution that does not read lands in `page.failures`, it does not fail the page.

Watch (Flutter only, needs a `Realtime`):

```dart
final sub = reports
    .watchExecution(realtime: Realtime(client), executionId: id)
    .listen((result) => result.match(
          (failure) => showOffline(),            // WatchException, e.g. WatchNoConnection
          (event) => switch (event) {
            ExecutionCreated(:final execution) => showWaiting(execution),
            ExecutionUpdated(:final execution) => showState(execution),
            ExecutionDeleted(:final id) => forget(id),
            ExecutionEventsMissed() => reports.getExecution(executionId: id).run(),
          },
        ));
```

`watchExecutions({required Realtime realtime})` gives the events of all
executions of the function the user started. Events carry no response body.
After `WatchNoConnection` and reconnection the stream gives
`ExecutionEventsMissed`: read `getExecution` again, the function may have
finished meanwhile. The stream never emits an error; it opens on listen and
closes on cancel. Verified live on 2.8.0: an `async` execution arrives as
`ExecutionCreated` (`waiting`), then `ExecutionUpdated` with its end and status.

## Call a function from the server

`functions` in a package with `target: server` generates the same client with
the same route methods and failure families, on `dart_appwrite` with an API
key: a function or backend calling another function.

```yaml
packages:
  products_server:
    target: server
    functions: [pricing]       # by id; described once, below
functions:
  pricing:
    routes:
      getPrice:
        method: GET
        path: /prices/$sku
        output: Price
        errors:
          404: NotFound
      recalculate:
        path: /recalculate
        async: true
```

With `packages`, functions live at the top of the spec, next to them. A
package gets the client of each function it lists; several packages may list
one function, and its routes are written once. A function no package lists
(only a schedule or an event starts it) gets no client: do not create a
package to hold it. A function without `routes` cannot be listed. The older
form, a mapping of descriptions under the package, still reads; the same
function cannot be described in both places.

```dart
final server = AppwriteServer.connect(endpoint: e, project: p, apiKey: key);
final pricing = PricingFunctionClient(functions: Functions(server.client));

final price = await pricing.getPrice(sku: 'A-1').run();

// All users' executions, not only the caller's.
final failed = await pricing
    .getExecutions(where: [ExecutionFields.state.equal(ExecutionState.failed)])
    .run();
await pricing.deleteExecution(executionId: id).run();
```

Differences from the Flutter client:

- A key runs the function even when its `execute` is empty, and sees everyone's
  executions. Key scopes: `execution.read`, `execution.write`.
- `deleteExecution` (server only) removes the execution with its state, status
  and logs; a scheduled one (`at`) is removed before it runs, so the function
  never runs. One that is queued or running cannot be deleted until it ends
  (`DeleteExecutionRejected`). Missing function or execution -> `DeleteExecutionNotFound`. Family
  `DeleteExecutionException`: `NoConnection`, `TimedOut`, `NotFound`,
  `Rejected`, `Forbidden`, `RateLimited`, `ServerError`, `Unexpected`.
- No `watchExecutions` / `watchExecution`: `dart_appwrite` has no Realtime.
- `FunctionExecution.method` is the `ExecutionMethod` of the package's own SDK;
  `FunctionExecution` is a class of each package, the rest
  (`ExecutionId`, `ExecutionState`, `FunctionResponse`, `ExecutionFailure`,
  `GetExecutionException`, `GetExecutionsException`) is shared in the core.

## `FunctionExecutions`: a function by id, without a spec

Both `appwrite_typed` and `appwrite_typed_server` export `FunctionExecutions`,
which every generated function client stands on. Use it for a function you do
not describe in the spec.

```dart
final executions = FunctionExecutions(Functions(client), functionId: 'reports');

final response = await executions
    .call(method: ExecutionMethod.gET, path: '/tags')
    .run(); // Either<ExecutionFailure, FunctionResponse>

response.match(
  (failure) => log('$failure'),          // ExecutionNoConnection, ExecutionUnavailable, ...
  (answer) => switch (answer) {
    FunctionResponse(finished: false) => log('did not finish: ${answer.executionId}'),
    FunctionResponse(statusCode: >= 200 && < 300) => answer
        .decode((json) => (json! as List<dynamic>).cast<String>())
        .match((mapping) => log('$mapping'), showTags),
    FunctionResponse(:final statusCode) => log('refused with $statusCode'),
  },
);
```

| Method | Returns | Where |
|---|---|---|
| `call({method, path, body: Option<String>, headers})` | `TaskEither<ExecutionFailure, FunctionResponse>`: any status, `finished`, `statusCode`, `body`, `executionId`, `decode`, `routeNotFound` | both |
| `start({method, path, body, headers, at: Option<DateTime>})` | `TaskEither<ExecutionFailure, ExecutionId>` | both |
| `get(ExecutionId)` | `TaskEither<GetExecutionException, FunctionExecution>` | both |
| `list({where, orderBy, limit, offset, cursorAfter, cursorBefore, countTotal})` | `TaskEither<GetExecutionsException, PartialList<FunctionExecution>>` | both |
| `watch({required Realtime realtime, Option<ExecutionId> executionId})` | `Stream<ExecutionEventResult>` | Flutter only |
| `delete(ExecutionId)` | `TaskEither<DeleteExecutionException, Unit>` | server only |

`ExecutionFailure` variants: `ExecutionNoConnection`, `ExecutionTimedOut`,
`ExecutionUnavailable`, `ExecutionForbidden`, `ExecutionRateLimited`,
`ExecutionRejected(message)`, `ExecutionServerError(statusCode)`,
`ExecutionUnexpected(error, stackTrace)`. `body` is sent with
`content-type: application/json`. Note the SDK enum names: `ExecutionMethod.gET`,
`.pOST`, `.pUT`, `.pATCH`, `.dELETE`.

## The package of the function: what is generated, what is yours

`package` under a function makes the generator write the function itself, on
`appwrite_functions_router`. Client and function read one spec, so they only
drift apart when one of them is not regenerated.

```yaml
functions:
  reports:
    package:                     # {} takes all defaults
      description: The reports function.
    logRequests: true            # one log line per execution: `GET /tags → 200 in 3 ms`
    env:
      REPORTS_REGION: string!
      REPORTS_MAX_LINES: {type: int, default: 100}
    uses:
      tables:
        report_views: [create, list]
      users:
        labels: [reader]
    routes:
      ...                        # the same routes the client uses
```

| Key | Meaning | Default |
|---|---|---|
| `package.name` | package name | function id in snake_case + `_function`: `reports_function` |
| `package.directory` | folder, relative to the spec | the package name |
| `package.description` | `pubspec.yaml` description, written once | "The `reports` function." |
| `logRequests` | router logs a line per execution (route pattern, status, time; never the concrete path) | `false` |
| `cors` | `{origins: [https://example.com], headers: [x-key]}` or `{origins: ['*']}`: CORS headers on every answer, and a 204 to `OPTIONS` on every path of a route | no CORS |
| `env` | environment variables the function reads | none |
| `uses` | tables, buckets, users, messaging, teams, functions and the database schema the function reaches with its key | none |
| `deploy` | settings for `awgen deploy`, or `false` | see "Deploy" |

`env`, `logRequests`, `uses` and `deploy` need `package`.

Who owns which file (`examples/reports/reports_function`):

| File | Owner | What |
|---|---|---|
| `lib/src/generated/` | generator, rewritten whole | `routes.dart` (abstract `ReportsRoutes`), `router.dart` (`buildReportsRouter`), `models/`, `errors.dart` (`<Route>Error`), `env.dart` (`ReportsEnv`), `clients.dart` + `clients/` (with `uses`) |
| `lib/main.dart` | generator | entry point: `main(context) => buildReportsRouter(ReportsRoutesImpl()).handle(context)` |
| `lib/reports_function.dart` | generator | barrel: router, `appwrite_typed_server` (with `uses`), everything generated |
| `lib/routes.dart` | **yours**, created once | `ReportsRoutesImpl extends ReportsRoutes`: what each route does |
| `pubspec.yaml`, `analysis_options.yaml` | **yours**, created once | |
| `test/` and anything else | **yours** | never touched |

- `generate` always rewrites generator files and creates yours only if missing.
  `generate --check` compares only generator files; a missing file of yours
  shows as added.
- The generator checks your `pubspec.yaml` without rewriting it: the name,
  `appwrite_functions_router`, `dart_mappable` and the model builders (with
  `uses` also `appwrite_typed_server`, `dart_appwrite 32.0.0`, `fpdart`).
- Models are `dart_mappable` classes. `build_runner` runs during `generate` on
  the developer machine and `*.mapper.dart` files are committed: the server
  build needs only `dart pub get`.
- Dependencies: the router (and through it `appwrite_functions_context`) and
  `dart_mappable`; with `uses` also `appwrite_typed_server`, `dart_appwrite`,
  `fpdart`. Never `appwrite_typed` (Flutter). SDK floor Dart `^3.8`, as
  Appwrite's runtimes: do not use language features newer than 3.8 in
  `lib/routes.dart`.
- Function-side struct models differ from client ones: required fields are
  non-null, optional fields are nullable (`String? email`), enums are plain Dart
  enums (`ReportRequestPeriod period`), no `Option`, no unknown-key keeping.

## Implement the routes

Every route is an abstract method of `ReportsRoutes`; a route not implemented
in `lib/routes.dart` stops the package compiling. After changing routes in the
spec, regenerate, then add or fix the methods in `lib/routes.dart` by hand.

```dart
import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:reports_function/reports_function.dart';

class ReportsRoutesImpl extends ReportsRoutes {
  ReportsRoutesImpl({super.env, super.clients});

  @override
  void configure(FunctionRouter router) {
    // Called once after the routes are added: middleware, beforeSend,
    // onSchedule, onEvent.
    router.onSchedule((request) {
      request.log('Reports of ${envOf(request).reportsRegion} are up to date.');
      return const RouteResponse.empty();
    });
  }

  @override
  FutureOr<Report> getReport(
    RouteRequest request, {
    required String reportId,
    String? language,                 // $?language: optional header -> nullable
  }) {
    if (reportId == 'missing') throw const GetReportError.notFound();
    return Report(id: reportId, total: 0, lines: [ReportLine(title: language ?? 'en')]);
  }

  @override
  FutureOr<void> deleteReport(RouteRequest request, {required String reportId}) {}

  @override
  FutureOr<List<String>> getTags(RouteRequest request) =>
      ['daily', 'weekly', 'monthly'].take(env.reportsMaxLines).toList();

  @override
  FutureOr<void> countView(RouteRequest request, {required ViewEvent input}) {
    request.log('Viewed ${input.reportId}');
  }
  // ... every other route
}
```

- Parameters match the client's: path and query parameters, headers, `input`. The first
  argument is the router's `RouteRequest`: `context` (the
  `AppwriteContext`), `userId` (signed-in caller or null), `trigger`, `event`,
  `header(name)`, `param(name)`, `query`, `text`, `bytes`, `json`, `jsonMap`,
  `jsonList`, `attributes`, `log(...)`, `error(...)`.
- Return type: the output model, `List<...>` for list outputs, `Uri` for
  `output: redirect`, `Stream<T>` for `{stream: T}`, `void` for routes without output (answered 204) and for
  `async` routes.
- Log with `request.log` / `request.error`: lines stay with their execution
  even when the runtime runs several executions at once. Do not use `print`.
- The router answers 400 `{"type":"bad_request"}` before your method runs when
  the body does not read as `input` (missing required field, a missing list
  only when it is `{list: ..., required: true}`, wrong shape,
  unknown enum value, not JSON) or a required header is missing. Scalars are
  coerced by `dart_mappable`, not refused: `"7"` reads as 7 in an `int` field,
  `1.5` as 2, `5` as `"5"` in a string. Check strict types in the method if they
  matter.
- Router answers of its own: 400 `bad_request`, 404 `route_not_found`, 405
  `method_not_allowed` (with `Allow`), 500 `internal_error` (an exception in a
  method, a missing or bad variable). Any exception that is not a `RouteError`
  is logged with `context.error` and answered 500 with a body that tells nothing.
- Names: a route cannot be called `configure`, `env`, `envOf` (with `uses` also
  `clients`); a parameter cannot be called `request`. Paths the router reads
  differently from the client (empty segment, `%`, `*`, `:` at the start of a
  segment, two routes differing only by a trailing `/`) are refused.

Router tools for `configure` (from `appwrite_functions_router`):

```dart
router
  ..use(requireUser())                                      // 401 without a signed-in caller
  ..use(requireUser(allow: (req, userId) => admins.contains(userId))) // 403 otherwise
  ..use(requireSecret(                                      // header x-function-secret; 401/403
    const AppwriteEnvironment().variable('REPORTS_SECRET') ?? '', // empty throws ArgumentError
  ))
  ..use(onRequest((req) => null))                           // return a RouteResponse to answer early
  ..use(onResponse((req, response) => response.withHeaders({'x-a': 'b'})))
  ..beforeSend((req, response) => response.withHeaders({'x-frame-options': 'DENY'}))
  ..onSchedule((req) => const RouteResponse.empty())
  ..onEvent('users.*.create', (req) => const RouteResponse.empty());
```

Triggers are separate from routes: a schedule execution goes only to
`onSchedule`, an event only to the most specific matching `onEvent`; neither
is ever matched against a route's path, so a route never runs for them.
Without a handler the router answers 404 `trigger_not_handled` and logs it.

### A function only the server starts

Leave `routes` out of a function with `package` whose `deploy` has `schedule`,
`interval` or `events`. Do not invent a route for it (awgen up to 3.1.0 asked
for one):

```yaml
functions:
  nightly-cleanup:
    package: {}
    deploy: {schedule: "0 3 * * *"}
  create-profile:
    package: {}
    deploy: {events: [users.*.create]}
```

The routes class then has the abstract `FutureOr<void> onSchedule(RouteRequest
request)` and/or `FutureOr<void> onEvent(RouteRequest request)`: implement them
in `lib/routes.dart`, and do not add a schedule in `configure` as well (a
second one throws `StateError`). `onEvent` takes every event of `deploy.events`:
`request.event` is its name, `request.jsonMap` what it carries. For rows use
`events` of the function instead, which gives the row as its model.

Once the function gets a route or row `events`, these two methods are gone:
move them to `configure` as `router.onSchedule(...)` and
`router.onEvent(pattern, ...)`, or the runs are answered 404.

`x-appwrite-key` comes with every execution whoever called it, so it cannot
tell a backend from a user: use `requireSecret` for backend-only routes.
`RouteResponse` constructors: `.json(body, status:, headers:)`, `.text`,
`.bytes`, `.empty()` (204), `.redirect(location)`, `.stream(parts)`,
`.events(events)`.

## Refuse from a route

A route with `errors` gets `<Route>Error extends RouteError` with a named
constructor per status (lowerCamelCase of the error name). Throw it.

```dart
throw CreateReportError.quotaExceeded(const Quota(limit: 10, used: 10)); // body sent as is
throw const CreateReportError.invalidPeriod('A daily report is not sent by email.');
throw const GetReportError.notFound();
```

- With `body` the constructor takes the model and sends it as is; without
  `body` it takes an optional message and sends
  `{"type":"not_found","message":...}`. The client reads both as its variant.
- A refusal status must be 400 or above (for the function package), and the
  name cannot be `RouteNotFound` (that is the router's own answer).
- If a route declares 400, 405 or 500, the client reads the router's own answer
  with that status as that refusal (or `...Malformed` if the refusal has a
  `body`). Distinguish by `type` in the body, or do not declare these statuses.
- `RouteError(status, type:, message:, body:, headers:)`,
  `RouteError.badRequest`, `.unauthorized`, `.forbidden`, `.notFound` are there
  for routes without generated errors; the client sees undeclared statuses as
  `...UnknownStatus`. When the app must react to a refusal (sign in again,
  show "not found"), declare it in `errors` instead.
- Middleware answers (`requireUser` 401, `requireSecret` 401/403) are
  router answers too: a route that wants them typed in the app declares
  those statuses.

## Environment variables

```yaml
env:
  REPORTS_REGION: string!                       # required String
  REPORTS_NOTE: string                          # String?
  REPORTS_MAX_LINES: {type: int, default: 100}  # int, 100 when unset
  REPORTS_SMTP_PASSWORD: {type: string, secret: true}
```

Types: `string`, `int`, `double`, `bool`. Keys are upper snake case and cannot
start with `APPWRITE_`. The field is the key in lowerCamelCase
(`reportsMaxLines`) unless `name` is given.

- Read in routes as `env.reportsRegion` or `envOf(request).reportsRegion`
  (`ReportsEnv`). The router reads them once, before the first route, from the
  execution's environment (`request.context.env`), not from
  `Platform.environment` directly.
- An empty string is "not set". A required variable that is missing or does not
  parse fails every route with 500; the variable name (never the value) goes to
  the execution log.
- Appwrite's own `APPWRITE_*` variables: `request.context.env.apiEndpoint`,
  `.projectId`, `.functionId`, ...; an unlisted variable:
  `request.context.env.variable('KEY')`.
- Tests pass values directly: `ReportsRoutesImpl(env: const ReportsEnv(reportsRegion: 'eu'))`.

## Tables and services inside the function: `uses`

`uses` lists what the function reaches with the key of its execution. The
generator puts server clients (the same as a `target: server` package, see
server.md) into the package, only for what is listed.

| `uses` section | Field of `ReportsClients` | Key scopes |
|---|---|---|
| `tables` | one per table (`report_views` -> `reportViews`), plus `transactions` | `rows.read` / `rows.write` by operation |
| `buckets` | one per bucket (`images` -> `images`, the bucket's plural) | `files.read` / `files.write`; `tokens` -> `tokens.read`, `tokens.write` |
| `users` | `users`: `ProjectUsersClient`; and `caller` | `users.read`; without `readOnly` also `users.write` (targets of a user too) |
| `messaging` | `messaging`: `ProjectMessagingClient` | `messages.*`; with `topics` also `topics.*`, `subscribers.*` |
| `teams` | `teams`: `ProjectTeamsClient` | `teams.read`; without `readOnly` also `teams.write` |
| `functions` | one per function by camel-case name (`notification-dispatcher` -> `notificationDispatcher`); the function itself -> `self` | `execution.read`, `execution.write` |
| `schema` | `schema`: `DatabaseSchemaClient` (server.md) over the clients' database | `tables.read`, `rows.read`, `rows.write` |
| `videos` | `videos`: `VideosClient` (videos.md), with `createRendition` | `videos.read`, `videos.write` |

- `users: {readOnly: true}` and `teams: {readOnly: true}` generate clients
  with the reading methods only, and the key asks for the read scopes only.
- `messaging: {}` with no `topics`: the client sends emails, SMS and pushes
  to users and targets; it has no topic methods and no `topics` parameter.
- `functions: [id, ...]`: ids of functions the spec describes (any package),
  the function itself included. Each gets the `target: server` function
  client (route methods, `async: true`, executions). A function that queues
  its next portion calls `clients(request).self.<route>(input: ...)` instead
  of building path and JSON by hand. Route structs are the function's own
  models (`lib/src/generated/models/`), so what it sends itself is what it
  reads. The client keeps `defaultExecutionTimeout`, not the holder's
  `timeout`.
- `schema: {}`: `DatabaseSchemaClient` for tables known only at run time
  (`listTables`, `listRowsWhere`, `deleteRowsWhere`), in the database of the
  clients (`APPWRITE_TYPED_DATABASE_ID` or `database`). Needs `database`.
  Takes no settings.
- `videos: {}`: `VideosClient` of the project (videos.md): videos from bucket
  files, renditions, captions. Takes no settings.
- The package's export file re-exports the fpdart types the generated code
  answers with (`Option`, `Some`, `None`, `Either`, `TaskEither`, `Unit`,
  `unit`, ...), the fpdart extensions (`getOrElse` on `Option`,
  `traverseOption` on lists...) and, with `uses`, `ID`, `Permission` and `Role` of
  `dart_appwrite`: a file of the function needs no import of its own for
  them.

```yaml
database: production             # needed with tables
functions:
  reports:
    package: {}
    uses:
      tables:
        report_views: [create, list]          # short: operations only
        orders:                               # full: settings of a server table
          operations: [get, updateRows, permissions]
          where: [status != 'archived']
          queries:
            getOrdersOfUser:
              where: [user_id == $userId]
        users: {client: false}                # related table: models only
      buckets:
        images: [get, download]               # read only: files.read
      users:
        labels: [reader]
      messaging:
        topics: [news]
      teams:
        roles: [editor]
```

```dart
@override
Future<ViewCount> getViews(RouteRequest request, {required String reportId}) async {
  final page = (await clients(request).reportViews
          .getReportViews(where: [ReportViewFields.reportId.equal(reportId)], limit: 1)
          .run())
      .getOrElse((failure) => throw failure);   // unexpected failure -> 500, logged
  return ViewCount(
    count: page.total.getOrElse(() => throw StateError('no total')),
  );
}

@override
Future<void> grantReader(RouteRequest request, {required String userId}) async {
  (await clients(request).users
          .updateLabels(AuthUserId(userId), (labels) => {...labels, AuthLabel.reader})
          .run())
      .getOrElse((failure) => switch (failure) {
            UpdateProjectUserNotFound() => throw const GrantReaderError.unknownUser(),
            _ => throw failure,
          });
}
```

- A table value is a list of operations, or the same settings as a table of a
  server package (`operations`, `columns`, `model`, `plural`, `where`,
  `queries`, `aggregates`, `relations`, `json`, `convert`, `enums`,
  `permissions`).
  `operations` are required and non-empty because the key scopes come from them;
  nothing is taken by default. Exception: `client: false` (models only).
  `watch`, `streams` and `files` are refused (no Realtime in a function).
- A bucket value is a list of operations or bucket settings with required
  `operations`; no `watch`.
- `users`, `messaging`, `teams` take the same keys as in a `target: server`
  package (labels and prefs; topics and push kinds; roles and prefs).
- Tables in `uses` need the snapshot and `database`; buckets need the snapshot.
  Named queries and aggregates are checked against indexes as for packages
  (`generate` reports missing indexes, `--strict` stops, `awgen indexes` creates them).
- Structs in a table's `json` are generated beside its models under
  `lib/src/generated/clients/models/`, in server form (`Option` fields). The same
  struct cannot be both in a table's `json` and in a route (routes use the
  nullable form): give the column its own struct.
- `clients(request)` makes `ReportsClients` once per execution (cached in
  `request.attributes`) with the key Appwrite puts in `x-appwrite-key`. That
  key lives one execution, so never keep clients between executions. Endpoint
  and project come from `request.context.env`. With no key, endpoint or project
  (not running in Appwrite) `clients` throws `ServerSetupFailure`
  (`MissingKey`, `MissingEndpoint`, `MissingProject`) and the router answers 500.
- Database: the variable `APPWRITE_TYPED_DATABASE_ID` of the execution, else the
  spec's `database` (constant `reportsDatabaseId`). One build works against
  another environment's database.
- Every client call is logged to the execution log by a `LineObserver`, failures
  to its errors: `✓ ReportViewsClient.getReportViews(table report_views) 41 ms`.
  Own observer or no log:
  `ReportsRoutesImpl(clients: (request) => ReportsClients.forExecution(request, observer: Some(myObserver)))`,
  or `logCalls: false`.
- An expected failure (a delete of what is gone) kept out of the execution's
  errors: `isExpected` of `LineObserver` gets the call and the typed failure;
  on `true` the line goes to the log. Never search the text of a line.

  ```dart
  ReportsClients.forExecution(
    request,
    observer: Some(
      LineObserver(
        request.context.log,
        writeFailure: request.context.error,
        isExpected: (call, failure) =>
            failure is NotFoundFailure && call.method.startsWith('delete'),
      ),
    ),
  )
  ```

- Scopes: constant `reportsScopes` (`List<ProjectKeyScopes>` of `dart_appwrite`),
  derived from `uses`. Tables: reads (`get`, `list`, named queries, aggregates) ->
  `rows.read`; writes (`create`, `update`, `upsert`, counters, `delete`, bulk) ->
  `rows.write`; `permissions` -> both; `operators` -> nothing extra. Buckets:
  `get`, `list`, `download`, `view`, `preview` -> `files.read`; `upload`, `update`,
  `delete` -> `files.write`. Users, messaging and teams get full read and write.
  Appwrite scopes are project-wide, not per table. `awgen deploy` sets them.
- Naming: table and bucket models and function structs are exported from one
  barrel; a clash stops the generator (rename the struct or set `model`). A
  table or bucket field cannot be `users`, `messaging`, `teams`,
  `transactions`, `databaseId`, `schema`, `videos`, `self` or the field of a used
  function.
- The `ReportsClients` constructor takes only the SDK services its clients
  need (`tablesDB`, `storage`, `tokens`, `users`, `messaging`, `teams`,
  `functions`, `videos`) and `databaseId` only with tables or `schema`; plus
  `callerAccount`, `observer`, `timeout`, `retry`. Tests fake those services;
  no hand-made `AppwriteServer.forExecution` or SDK holder is needed.

## Row events: `events`

<!-- app-names: LinkClickDocument onLinkClickCreated -->

```yaml
functions:
  link-click-counter:
    package: {}
    uses:
      tables:
        link_clicks: [get]       # the table of an event must be in uses.tables
        links: [get, increment]
    events:
      link_clicks: [create]      # create, update, delete
```

- No `routes` needed when `events` is set, or when only the server starts the
  function: see [A function only the server starts](#a-function-only-the-server-starts).
- Each event is an abstract method of the routes class:
  `FutureOr<void> onLinkClickCreated(RouteRequest request, LinkClickDocument row)`
  (`on` + row model + `Created` / `Updated` / `Deleted`). With relationships
  the row model is `...EventDocument`, without them: events carry none.
- The event name follows the database type, not the API used: a TablesDB
  database gives `tablesdb.<db>.tables.<t>.rows.<row>.<event>`, a legacy one
  (Databases API, or made before Appwrite 1.8)
  `databases.<db>.collections.<t>.documents.<row>.<event>`. The router
  registers both and `databases.*.tables.<t>.rows.*.<event>`. Do not loop
  over prefixes in `configure`. A body that does not decode is 400.
- `awgen deploy` subscribes with `databases.<database>.tables.<t>.rows.*.<event>`,
  which events of both database types carry. `tablesdb.*` never fires for a
  legacy database (checked live).
- An event handler refuses like a route: `throw RouteError(422, ...)` is
  answered 422; any other exception is 500. Nobody reads the answer of an
  event: the status shows in the execution log.
- `lib/routes.dart` is never rewritten: add the override of a new event by
  hand.

## The account of the caller inside the function

With `uses.users`, `ReportsClients` also has
`caller: Option<CallerAccountClient>`: the account of the signed-in user who
called the function, acting with their rights through the JWT in
`x-appwrite-user-jwt`. `None` when a guest or a key called it. Schedule and
event executions never reach a route at all: the router sends them to
`onSchedule` / `onEvent` (or answers 404 `trigger_not_handled` when there is
no handler), so a route never sees them.

`Some` only says a JWT came with the request, not that it still works: a JWT
that expired or whose session was ended still gives a `caller`, and its
`get()` fails with `GetCallerNotSignedIn`. Map that to "not signed in" too,
or the route answers 500 to a user who only needs to sign in again.

Declare the refusal in the spec rather than throwing
`RouteError.unauthorized()`: a status in the route's `errors` reaches the app
as a typed variant (`GetMeNotSignedIn`), while a status the spec does not
name arrives as `GetMeUnknownStatus(statusCode, body)`, which the app can
only treat as "something else".

```yaml
routes:
  getMe:
    method: GET
    path: /me
    output: Me
    errors:
      401: NotSignedIn      # route: GetMeError.notSignedIn(); app: GetMeNotSignedIn
```

<!-- app-names: GetMeError GetMeNotSignedIn GetMeUnknownStatus getMe notSignedIn -->
```dart
@override
Future<Me> getMe(RouteRequest request) async {
  final caller = clients(request).caller.match(
    () => throw const GetMeError.notSignedIn(),
    (caller) => caller,
  );
  final user = (await caller.get().run()).getOrElse(
    (failure) => switch (failure) {
      // The JWT came but no longer works: expired, or its session ended.
      GetCallerNotSignedIn() ||
      GetCallerBlocked() ||
      GetCallerMfaRequired() => throw const GetMeError.notSignedIn(),
      GetCallerNoConnection() ||
      GetCallerTimedOut() ||
      GetCallerNotFound() ||
      GetCallerForbidden() ||
      GetCallerRateLimited() ||
      GetCallerServerError() ||
      GetCallerMalformed() ||
      GetCallerUnexpected() => throw failure, // logged, answered 500
    },
  );
  return Me(id: user.id.value, name: user.name.getOrElse(() => ''));
}
```

How `CallerAccountClient` classifies what the server answers
(`caller_account.dart` of `appwrite_typed_server`): `general_unauthorized_scope`,
`user_unauthorized`, `user_jwt_invalid`, `user_session_not_found_current` →
`NotSignedIn`; `user_blocked` → `Blocked`; `user_more_factors_required` →
`MfaRequired`; other 401 or 403 → `Forbidden`; 429 → `RateLimited`; a status
of 500 or above other than 501, with an answer → `ServerError(statusCode)`.
Everything else is `Unexpected`: 501, other 4xx (400, 404 of an unknown
type), and errors without a status (other than a lost connection, which is
`NoConnection`).

See [server.md](server.md) for every `CallerAccountClient` method and failure. Tables and
buckets acting as the caller are not generated: only with the function key.
Build them by hand if needed:
`ReportViewsClient(tablesDB: TablesDB(userClient), databaseId: ...)` with the
`Client` from `AppwriteServer.asUser`.

## Test a function

No server: `FunctionTester` from `package:appwrite_functions_router/testing.dart`
runs the entry point the way Appwrite does and returns `TestResponse`
(`status`, `headers`, `bytes`, `text`, `json`, `logs`, `errors`).

```dart
import 'package:appwrite_functions_router/testing.dart';
import 'package:reports_function/reports_function.dart';
import 'package:reports_function/routes.dart';
import 'package:test/test.dart';

FunctionTester _tester() => FunctionTester(
  buildReportsRouter(
    ReportsRoutesImpl(
      env: const ReportsEnv(reportsRegion: 'eu'),
      clients: (_) => ReportsClients(
        tablesDB: _FakeTablesDB(),     // implements sdk.TablesDB
        users: _FakeUsers(),           // implements sdk.Users
        databaseId: 'test',
      ),
    ),
  ).handle,
);

test('refuses with a declared status and its body', () async {
  final response = await _tester().post(
    '/reports',
    json: {'period': 'week'},
    headers: {'Idempotency-Key': 'over-quota'},
  );
  expect(response.status, 429);
  expect(response.json, {'limit': 10, 'used': 10});
});
```

A signed-in caller in a test: `caller` comes from the `callerAccount:
Option<Account>` of the generated `ReportsClients` constructor, not from the
request. Pass a fake `Account` (from `dart_appwrite`) there, and send
`userId:` / `userJwt:` with the request so the route sees what Appwrite would
send. Tying the fake to the header keeps guests guests:

<!-- app-names: getMe -->
```dart
final class _FakeAccount implements sdk.Account {
  _FakeAccount({this.failure});

  final sdk.AppwriteException? failure;

  @override
  Future<models.User> get() async {
    if (failure case final error?) throw error;
    return models.User.fromMap({
      r'$id': 'u1',
      r'$createdAt': '2026-12-08T10:00:00.000+00:00',
      r'$updatedAt': '2026-12-08T10:00:00.000+00:00',
      'registration': '2026-12-08T10:00:00.000+00:00',
      'name': 'Ann',
      'labels': <String>[],
    });
  }

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

FunctionTester _tester(_FakeAccount account) => FunctionTester(
  buildReportsRouter(
    ReportsRoutesImpl(
      env: const ReportsEnv(reportsRegion: 'eu'),
      clients: (request) => ReportsClients(
        tablesDB: _FakeTablesDB(),
        users: _FakeUsers(),
        databaseId: 'test',
        // A caller only when the request carries a JWT, as on the server.
        callerAccount: Option.fromNullable(
          request.context.req.headers.userJwt,
        ).map((_) => account),
      ),
    ),
  ).handle,
);

test('an expired JWT is 401, not 500', () async {
  final response = await _tester(
    _FakeAccount(failure: sdk.AppwriteException('expired', 401, 'user_jwt_invalid')),
  ).get('/me', userId: 'u1', userJwt: 'old');
  expect(response.status, 401);
});
```

`models` is `package:dart_appwrite/models.dart`; a guest is the same request
without `userJwt`.

- Requests: `get`, `post`, `put`, `patch`, `delete` (path, `json`/`text`/`bytes`,
  `headers`, `query`, `userId`, `userJwt`), `request(HttpMethod, ...)`,
  `send('PROPFIND', ...)`, `schedule()`, `event('users.u1.create', payload: ...)`.
  Path is as it arrives, percent-encoded: `/reports/a%2Fb`.
- `environment:` is what `request.context.env` reads; without it, the process
  environment. Prefer passing `env:` to `ReportsRoutesImpl`.
- Fake SDK services: implement `TablesDB`, `Users`, ... from `dart_appwrite`
  with only the methods the routes call and
  `noSuchMethod(...) => throw UnimplementedError(...)` for the rest; throw
  `AppwriteException(message, code, type)` to exercise failures. See
  `examples/reports/reports_function/test/routes_test.dart`.
- Without `clients:` and without the Appwrite environment, any route that
  calls `clients(request)` answers 500 and `response.errors` mentions
  `MissingEndpoint`.

## Client and function together, without a server

`FakeFunctions` from `package:appwrite_typed/testing.dart` is a `Functions`
that runs functions in the test process. Combined with `FunctionTester` it runs
the real generated client against the real generated function
(`examples/reports/reports_e2e/lib/src/in_process.dart`):

```dart
final functions = FakeFunctions({
  'reports': (call) async {
    final response = await FunctionTester(
      buildReportsRouter(ReportsRoutesImpl(env: env, clients: fakeClients)).handle,
    ).send(call.method.value, call.path, text: call.body, headers: call.headers);
    return FakeFunctionAnswer(
      response.status,
      body: response.text,
      headers: response.headers,
    );
  },
});
final reports = ReportsFunctionClient(functions: functions);
```

`FakeFunctions` keeps executions like the server: 5xx is a `failed` execution
with status and body; a throwing handler is `failed` with 500 and empty body
(`...DidNotFinish`); an unknown id is 404 `function_not_found`
(`...Unavailable`); an `x-appwrite-*` header is 400; an async run is `waiting`,
with `scheduledAt` it is `scheduled` and does not run. `functions.calls` lists
`FakeFunctionCall`s (`functionId`, `method`, `path`, `headers`, `body`,
`isAsync`). It is Flutter-side only (`appwrite_typed`). See [testing.md](testing.md).

## Deploy: `awgen deploy`

`awgen deploy` uploads every function of the spec that has `package`: creates
it or updates its settings, sets variables, uploads code and waits for the
build. `deploy: false` excludes a function deployed another way.

```yaml
functions:
  reports:
    package: {}
    env:
      REPORTS_REGION: string!
      REPORTS_SMTP_PASSWORD: {type: string, secret: true}
    deploy:                      # all optional
      name: Reports              # default: the id
      runtime: dart-3.11         # Dart 3.8 or newer; default dart-3.11
      timeout: 15                # seconds; default 15
      execute: [users]           # who may call; default nobody but API keys
      schedule: "0 3 * * *"      # CRON; or `interval: 30`, minutes between runs
      specification: s-1vcpu-512mb   # or {build: .., run: ..}; the server's own without it
      deploymentRetention: 30    # days to keep inactive deployments, 0 for ever
      events: [users.*.create]
      logging: true              # default true
      scopes: [users.read]       # key scopes beyond those `uses` needs
      commands: dart pub get     # build command; default dart pub get
```

```bash
awgen deploy [--env <name>] [--function <id>] [--env-file <path>] [--dry-run] [--force]
```

- Without `--function`, all functions with `package` (minus `deploy: false`),
  and the sign-in function if the spec needs it; `--function` repeats.
  `appwrite-typed-auth` is reserved for the sign-in function.
- Entry point is always `lib/main.dart`. Key scopes = derived from `uses` +
  `deploy.scopes`. Settings the spec does not give (git connection,
  `specification`) are left as they are. Without `execute`, only API keys may
  call the function; deploy warns about it.
- `execute` roles are checked in the spec: `any`, `guests`, `users`,
  `users/verified`, `users/unverified`, `user:<id>`, `user:<id>/verified`,
  `team:<id>`, `team:<id>/<role>`, `member:<id>`, `label:<label>`. `scopes` are
  server names (`users.read`, `files.write`) from `ProjectKeyScopes` of
  `dart_appwrite` 32.0.0. Unknown ones are refused with a file position.
- Variable values are not in the spec: they come from the process environment
  and `--env-file` files (`KEY=value`; the process wins). A variable
  with no value is left as it is on the server; a required one that the
  function and the variables of the project do not have either is an error
  before anything is written; `default` is not sent (the generated
  `Env` applies it). Server variables not in the spec are untouched. With
  `uses`, deploy sets `APPWRITE_TYPED_DATABASE_ID` to the environment's database.
- `secret: true` variables are stored as Appwrite secrets and never printed
  (only "set"/"changed"). To detect changes, `APPWRITE_TYPED_SECRETS` keeps a
  salt and an 8-character hash per secret: give secrets long random values.
- Code: the package as it is, without `test/`, `build/`, dot-files
  (`.dart_tool`, `.env`) and `pubspec_overrides.yaml`; `pubspec.lock` is
  uploaded if present (commit it). Max 5 MB.
- `path:` dependencies outside the function folder are refused (the server
  builds only what is uploaded). Until the packages are on pub.dev, take them
  from `git:` and keep `path:` for your machine in `pubspec_overrides.yaml`:

```yaml
dependencies:
  appwrite_functions_router:
    git:
      url: https://github.com/egortabula-dev/appwrite_typed
      path: packages/appwrite_functions_router
      ref: <commit>
```

- Redeploy happens when files, runtime, build command or variables changed
  (Appwrite applies variables only with a new deployment), when someone else's
  deployment is active, or with `--force`; otherwise
  `function reports: up to date`. The version (hash) and deployment id live in
  `APPWRITE_TYPED_VERSION`. Scopes and other settings change without a new
  deployment when the code is the same.
- Order: build first, settings after. The old code keeps its scopes, events
  and schedule while the new code is built; they change right before the new
  code is made active. Only what the build needs is set before it: variables,
  `runtime`, `specification.build`. The server reads variables on every
  start, so the old code may see new values during the build.
- A failed build exits with the build log: the old code runs on with its old
  settings and plain variables (a changed secret keeps its new value, and the
  error names it). `pending` stays in `APPWRITE_TYPED_VERSION`, so the next
  run builds again.
- `--dry-run` prints what would change and writes nothing; it needs only
  `functions.read`. Writing needs `functions.read` and `functions.write`,
  and since Appwrite 2.8 every scope the function is given (`uses`,
  `deploy.scopes`): a key cannot grant a scope it does not hold.
- Private package registry: `commands: dart pub token add https://pub.example.com --env-var PUB_TOKEN && dart pub get`
  and `PUB_TOKEN: {type: string, secret: true}` in `env`. No `build_runner` on
  the server: models are generated and committed.

Verified live (Appwrite 2.8.0, dart-3.11): deploy of `examples/reports`, calls
of every route kind through the generated client, scopes derived from `uses`,
redeploy "up to date", `--dry-run`, a changed variable rebuilding the code. The
400 before the method and the router's 404 were checked in process only.

## Not supported / limits

- A parameter of the query with several values (`?tag=a&tag=b`): not
  supported. Put the list in the body.
- Headers shared by all calls of a client (app version and the like): not
  supported; declare the header on each route.
- Response headers are not read by the generated client.
- API versions of a function (FRL-629): not supported.
- `check` does not verify that the function exists or its `execute` rights;
  the call shows it (`...Unavailable`, `...Forbidden`).
- Synchronous calls are capped at 30 seconds by the server: use `async` and
  `getExecution` / `watchExecution` for long work.
- The response body of an `async` execution is never available; its status is
  (`get<Route>Outcome`).
- Execution logs are not available to the Flutter client; read them in the
  console (`...DidNotFinish` carries the execution id).
- `ExecutionFields` has no `trigger` or `deploymentId`, although the server can
  filter by them (`FunctionExecutions.list` takes the same fields): filter the
  page in Dart instead.
- No execution events on the server (`dart_appwrite` has no Realtime).
- Inside a function: table and bucket clients act only with the function key,
  not as the caller (build them by hand over `server.asUser`); no `watch`,
  `streams`, `files` in `uses`.
- A declared 500 with an empty body cannot be told from a crashed function.
- Do not edit `lib/src/generated/` or `lib/main.dart`; change the spec and
  regenerate.

## See also

- [spec.md](spec.md): structs, `functions`, `packages`, `target`.
- [cli.md](cli.md): `generate`, `--check`, `deploy`, `indexes`.
- [server.md](server.md): `AppwriteServer`, `ProjectUsersClient`, `CallerAccountClient`,
  server table, bucket, messaging and teams clients used through `uses`.
- [tables.md](tables.md), [storage.md](storage.md), [messaging.md](messaging.md), [teams.md](teams.md): what the clients in `uses` do.
- [realtime.md](realtime.md): `Realtime` for `watchExecution`.
- [errors.md](errors.md): shared failure interfaces.
- [testing.md](testing.md): `FakeFunctions` and fakes of SDK services.
- README sections «Функции: вызов с клиента», «Функции: пакет самой функции»,
  «Таблицы и службы внутри функции: `uses`», «Выкатка функции: `awgen deploy`»,
  «Функции на сервере: клиент функции с ключом».

<!-- app-names: CreateReport -->
