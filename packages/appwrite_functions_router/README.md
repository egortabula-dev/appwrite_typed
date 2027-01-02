# appwrite_functions_router

[![style: lints][lints_badge]][lints_link]
[![Dart][dart_badge]][dart_link]
[![License: MIT][license_badge]][license_link]

> One Appwrite function, many routes.

A router for Appwrite cloud functions written in Dart: routes by method and
path with parameters, typed refusals, middleware, guards, handlers for
schedules and events, groups and mounted routers. It is built on
[`appwrite_functions_context`](../appwrite_functions_context) and depends on
nothing else.

> Not affiliated with or endorsed by Appwrite.

## Contents

- [Installation](#installation)
- [Quick start](#quick-start)
- [Routes](#routes)
- [Request](#request)
- [Response](#response)
- [Errors](#errors)
- [Middleware](#middleware)
- [Every answer: beforeSend](#every-answer-beforesend)
- [Guards](#guards)
- [Groups, mounting and API versions](#groups-mounting-and-api-versions)
- [Schedules, events and email](#schedules-events-and-email)
- [Logging](#logging)
- [Testing](#testing)
- [On the server](#on-the-server)

## Installation

```yaml
dependencies:
  appwrite_functions_router:
    git:
      url: https://github.com/egortabula-dev/appwrite_typed.git
      path: packages/appwrite_functions_router
```

Requires Dart 3.8 or newer, which covers every Appwrite runtime from
`dart-3.8` up. The package exports `appwrite_functions_context`, so a function
imports one library.

## Quick start

```dart
import 'package:appwrite_functions_router/appwrite_functions_router.dart';

final router = FunctionRouter(logRequests: true)
  ..get('/reports/:reportId', (req) async {
    final report = await store.find(req.param('reportId'));
    if (report == null) throw const RouteError.notFound('No such report.');
    return RouteResponse.json(report.toJson());
  })
  ..post('/reports', (req) async {
    final report = await store.create(req.jsonMap, by: req.userId);
    return RouteResponse.json(report.toJson(), status: 201);
  }, middleware: [requireUser()])
  ..delete('/reports/:reportId', (req) async {
    await store.delete(req.param('reportId'));
    return const RouteResponse.empty();
  })
  ..onSchedule((req) async {
    await store.purgeOld();
    return const RouteResponse.empty();
  });

Future<dynamic> main(dynamic context) => router.handle(context);
```

A handler takes a `RouteRequest` and returns a `RouteResponse`. It does not
touch `ctx.res`: the router sends the answer. That keeps the answer a value,
which middleware can change and a test can read.

## Routes

`get`, `post`, `put`, `patch`, `delete`, `head` and `options` add a route;
`add(method, path, handler)` takes the method as a value.

- A path parameter is written `:name` and takes one whole segment:
  `/reports/:reportId`.
- Paths are case-sensitive; a trailing slash is ignored, and an empty path is
  `/`.
- Parameters are percent-decoded, so `/reports/a%2Fb` gives
  `reportId == 'a/b'`.
- When several patterns match a path, a static segment wins over a
  parameter: `/reports/latest` is chosen over `/reports/:reportId`.
- A static segment is written as it is decoded: `%`, `?`, `#` and `*` are
  refused in a pattern.
- Adding a route that matches the same paths with the same method as another
  throws `ArgumentError`, as does an invalid pattern.
- `router.routes` lists the routes, mounted ones included.

When no route has the path, the router answers 404 with
`{"type": "route_not_found", ...}`. When routes have the path but not the
method, it answers 405 with an `Allow` header. GET does not answer HEAD, and
OPTIONS is not answered unless you add it.

## Request

| Member | Description |
|--------|-------------|
| `param(name)` / `params` | Path parameters, decoded. `param` throws `StateError` for a name the route does not have |
| `json` | The body decoded as JSON, null when there is no body. 400 when it is not JSON |
| `jsonMap` / `jsonList` | The body as an object or an array; 400 for another shape |
| `text` / `bytes` | The body as UTF-8 text, empty when it is not UTF-8; the bytes as they came |
| `form` | The fields of an `application/x-www-form-urlencoded` body (`+` is a space, a repeated name keeps its last value); 400 when it does not decode |
| `header(name)` | Any header, whatever its case |
| `query` | Query parameters; of a repeated key, the last value |
| `userId` / `userJwt` | The signed-in caller and their JWT, from `x-appwrite-user-id` and `x-appwrite-user-jwt`. The JWT is a secret: never log it |
| `executionId` | This execution's id; null for an email, which Appwrite sends without one |
| `trigger` / `event` | What started the execution |
| `method` / `path` / `pattern` | The method, the path as it arrived, the pattern that matched |
| `attributes` | Values middleware hands on to the handler |
| `log(message, [data])` / `error(message, [data])` | Write to the log or the errors of this execution, the same as `context.log` and `context.error` |
| `context` | The `AppwriteContext`: `env`, typed headers, the logger |

A `content-type` header is not required for `json`: the body is decoded
whatever the header says.

## Response

| Constructor | Sends |
|-------------|-------|
| `RouteResponse.json(value, {status, headers})` | Any value `jsonEncode` takes, a list or a scalar included |
| `RouteResponse.text(body, {status, headers})` | Plain text |
| `RouteResponse.bytes(bytes, {status, headers})` | Raw bytes; set the `content-type` yourself |
| `RouteResponse.empty({headers})` | 204 with no body |
| `RouteResponse.redirect(location, {status, headers})` | 302 by default |
| `RouteResponse.stream(parts, {status, headers})` | A `Stream<List<int>>`, each part as it comes |
| `RouteResponse.events(events, {status, headers})` | A `Stream<ServerEvent>` as `text/event-stream` |

`response.withHeaders({...})` returns the answer with headers added or
replaced.

### Answer in parts

```dart
router.get('/lines', (req) => RouteResponse.events(lines(req)));

Stream<ServerEvent> lines(RouteRequest req) async* {
  if (req.callerJwt == null) throw const RouteError.unauthorized();
  yield ServerEvent('first');
  yield ServerEvent('second');
}
```

- The router waits for the first part before it answers, so a `RouteError`
  thrown before it is an ordinary refusal. An error after it breaks the
  answer off and is logged: end with an event of your own when the caller has
  to tell a whole answer from a broken one.
- Parts reach a caller as they come only on the domain of the function, for
  60 seconds at most; the executions API gives the whole body at the end.
- Nobody is signed in on the domain. `req.callerJwt` is the caller's token:
  the one Appwrite gives the function, or the one sent in `authorization:
  Bearer`. It is not checked: ask Appwrite whose it is before trusting it.

## Errors

A handler refuses by throwing a `RouteError`:

```dart
final class ReportNotFound extends RouteError {
  const ReportNotFound(String id)
    : super(404, type: 'report_not_found', message: 'No report $id');
}

throw const RouteError(429, body: {'limit': 10}, headers: {'retry-after': '60'});
```

- With a `body`, the body is sent as it is, encoded as JSON.
- Without one, the router sends `{"type": ..., "message": ...}`; when `type`
  or `message` is left out, it picks one by the status.
- `RouteError.badRequest`, `unauthorized`, `forbidden` and `notFound` are the
  common ones.
- The status must be from 400 to 599. Debug builds assert it; elsewhere a
  status out of that range is logged and answered with a 500.

Any other exception is logged with `ctx.error`, its stack trace included,
and answered 500 with `{"type": "internal_error", "message": "Internal
error"}`. Nothing about the exception reaches the caller.

In a function generated by `appwrite_typed_gen`, the clients of its `uses`
write their failed calls to the errors of the execution too. To keep an
expected one, such as deleting what is already gone, in the log, give them a
`LineObserver` with `isExpected`: see «Лог вызовов» under
[«Таблицы и службы внутри функции: `uses`»](../appwrite_typed/README.md#таблицы-и-службы-внутри-функции-uses)
in the README of `appwrite_typed`.

## Middleware

A middleware wraps a handler:

```dart
typedef Middleware = RouteHandler Function(RouteHandler next);
```

`router.use(middleware)` wraps every route of the router, those added before
and after the call alike. A route takes its own list too:
`get(path, handler, middleware: [...])`. The router's middleware runs first,
in the order it was added, then the route's.

Two helpers cover most needs:

```dart
router
  // Before the handler: return a response to answer instead of it.
  ..use(onRequest((req) {
    req.attributes['startedAt'] = DateTime.now();
    return null;
  }))
  // After the handler: change its answer.
  ..use(onResponse((req, res) => res.withHeaders({'cache-control': 'no-store'})));
```

A `RouteError` thrown inside is not an answer yet, so `onResponse` does not
see it. Middleware does not run for a path no route has, nor for schedules
and events, which take their own. For what every answer needs, refusals
included, use [`beforeSend`](#every-answer-beforesend).

## Every answer: beforeSend

`router.beforeSend(hook)` runs on every answer just before it is sent: the
answers of routes, schedules and events, refusals, 404, 405 and 500. Headers
that every answer needs go there, such as CORS for a function called from a
browser on its own domain:

```dart
router
  ..beforeSend((req, response) => response.withHeaders({
        'access-control-allow-origin': 'https://app.example.com',
      }))
  ..options('/reports', (req) => const RouteResponse.empty(headers: {
        'access-control-allow-methods': 'GET, POST',
        'access-control-allow-headers': 'content-type',
      }));
```

A hook may also give another answer, in place of the router's own refusals
too. A function with its own format of errors needs no more than this:

```dart
router.beforeSend(
  (req, response) => switch (response.body) {
    {'type': 'bad_request', 'message': final String message} =>
      RouteResponse.json(
        {'code': 'invalid_input', 'details': message},
        status: response.status,
        headers: response.headers,
      ),
    _ => response,
  },
);
```

Hooks run in the order they were added. When one throws, the exception is
logged and the answer is a 500 that no hook sees. `RouteError.toResponse()`
gives the answer a refusal is sent as.

## Guards

```dart
// 401 without a signed-in caller; 403 when allow says no.
router.use(requireUser(allow: (req, userId) => admins.contains(userId)));

// For calls from another backend: 401 without the header, 403 when it is wrong.
router.use(requireSecret(Platform.environment['REPORTS_SECRET'] ?? ''));

// For a webhook of Appwrite with its username and password set: 401 otherwise.
router.post('/webhooks/appwrite', onWebhook, middleware: [
  requireBasicAuth(
    username: 'appwrite',
    password: Platform.environment['WEBHOOK_PASSWORD'] ?? '',
  ),
]);
```

`requireSecret` throws for an empty secret, so an unset variable makes every
execution fail instead of letting through anyone who sends an empty header.
It reads `x-function-secret` unless told otherwise. There is no guard on
`x-appwrite-key`: Appwrite sends that key to every execution, whoever called
it.

`requireBasicAuth` is how a function tells a webhook of Appwrite from a
forged call. There is no check of `x-appwrite-webhook-signature-256`, because
a function never gets it: Appwrite drops every `x-appwrite-*` header sent to
the domain of a function, its own webhooks' included. A function of the same
project needs no webhook: subscribe it to the event and take it in
`onEvent`.

## Groups, mounting and API versions

```dart
router.group('/admin', (admin) => admin
  ..use(requireUser(allow: isAdmin))
  ..delete('/reports/:reportId', deleteReport));
```

`mount(prefix, router)` adds the routes of another router under a prefix,
each wrapped in that router's middleware. That is how versions of an API
live side by side in one function:

```dart
final v1 = FunctionRouter()..get('/reports/:id', getReportV1);
final v2 = FunctionRouter()..get('/reports/:id', getReportV2);

final router = FunctionRouter()
  ..mount('/v1', v1)
  ..mount('/v2', v2);
```

A prefix may have parameters, such as `/orgs/:orgId`. The routes are taken at
the time of mounting, so a mounted router cannot change afterwards: adding to
it throws `StateError`. A mounted router has no schedule or event handlers;
those belong to the function, as do `beforeSend` hooks. A prefix of `''`
or `/` mounts the routes as they are. When a route collides, `mount` throws
and adds nothing.

## Schedules, events and email

```dart
router
  ..onSchedule((req) async {
    await store.purgeOld();
    return const RouteResponse.empty();
  })
  ..onEvent('tablesdb.*.tables.orders.rows.*.create', (req) async {
    final row = req.jsonMap; // the row the event is about
    await notify(row[r'$id'] as String);
    return const RouteResponse.empty();
  })
  ..onEmail((req) async {
    // multipart/form-data: a part `email` with the email as JSON, then a
    // part per attachment.
    await inbox.save(req.bytes, req.header('content-type'));
    return const RouteResponse.empty();
  });
```

A scheduled execution goes to `onSchedule`. An event goes to an `onEvent`
whose pattern matches it:

- `*` stands for any one part of the event name.
- A pattern matches the events it is the beginning of, as the events a
  function subscribes to do: `users.*` matches `users.u1.create`, and
  `users.*.update` matches `users.u1.update.email`. So the subscription can
  be copied into `onEvent` as it is.
- When several patterns match, the most specific wins: the longest, then
  the one with fewer `*`, then the first added.
- Take event names from Appwrite's list: a row event is
  `tablesdb.<database>.tables.<table>.rows.<row>.<action>`.

An email goes to `onEmail`. Appwrite Cloud sends one when an email arrives
at an address of a function whose email trigger is on
([email triggers](https://appwrite.io/docs/products/functions/email)), with
`x-appwrite-email-id`, `x-appwrite-email-recipient` and
`x-appwrite-email-domain`, read through `req.context.req.headers`. Anyone
who knows the address can send one, whatever the function's execute access,
so treat it as untrusted input.

Appwrite sends schedules, events and email as `POST /`, but the router never
routes them by path: a handler written for callers would get a row or an
email as its body. A schedule, an event or an email the router has no
handler for, and an execution started by a trigger it does not know, is
answered 404 with `{"type": "trigger_not_handled"}` and logged with
`ctx.error`, so a typo in a pattern shows in the execution's errors.

## Logging

A handler logs through its request:

```dart
router.get('/reports/:reportId', (request) {
  request.log('Opening report', {'reportId': request.param('reportId')});
  ...
});
```

`request.log` and `request.error` go to the execution the request belongs
to, even when the runtime serves several executions at once.

`FunctionRouter(logRequests: true)` logs one line per execution:

```
GET /reports/:reportId → 200 in 12 ms
GET (no route) → 404 in 0 ms
event tablesdb.*.tables.orders.rows.*.create → 204 in 31 ms
```

It logs the pattern and never the path, so ids and other personal data in
paths stay out of the logs. Unhandled exceptions are always logged, with
`ctx.error`.

## Testing

`FunctionTester` from `appwrite_functions_context` runs a function the way
Appwrite does, through the real context, with no server. The router exports
it from its own `testing.dart`, so the function needs no other dependency:

```dart
import 'package:appwrite_functions_router/testing.dart';
import 'package:test/test.dart';

void main() {
  final tester = FunctionTester(router.handle);

  test('creates a report', () async {
    final response = await tester.post(
      '/reports',
      json: {'period': 'week'},
      userId: 'u1',
    );

    expect(response.status, 201);
    expect(response.json, containsPair('period', 'week'));
    expect(response.logs, isNotEmpty);
  });

  test('purges on schedule', () async {
    expect((await tester.schedule()).status, 204);
  });
}
```

`tester.event('users.u1.create', payload: {...})` runs an event, and
`tester.email({...}, attachments: {...})` an email.

A function that builds its context itself calls `router.dispatch(ctx)`
instead of `router.handle(context)`.

## On the server

Checked on Appwrite 2.8.0 with the `dart-3.11` runtime, by the live test in
`test/live`. It deploys a function built on the router, calls it through the
executions API and through a domain of its own, starts events with a
temporary user and a temporary database, and deletes them all. Run it with `APPWRITE_API_KEY` set; `APPWRITE_ENDPOINT` and
`APPWRITE_PROJECT` choose another server.

- The path reaches the function percent-encoded, as the caller sent it, so
  `/items/a%2Fb` gives the parameter `a/b`.
- Headers, the query, a JSON body, 201, 204, a list body, 404, 405 with
  `Allow`, a redirect, and a 4xx with its body and headers arrive as sent.
- An answer of 500 or above marks the execution `failed`, but its status and
  body still reach the caller. A `RouteError` of 500 or above is therefore
  logged with `ctx.error`, so the failed execution says why.
- The executions API refuses a call that sends any `x-appwrite-*` header
  (400 `general_argument_invalid`), so a caller cannot pass for a schedule,
  an event or another user that way; `onSchedule`, `onEvent` and
  `requireUser` rely on it.
- A call through the function's own domain is a guest's, and the function
  needs `any` in `execute`. Appwrite drops every `x-appwrite-*` header the
  caller sent: a forged `x-appwrite-user-id` does not arrive, and a token in
  `x-appwrite-user-jwt` does not either, so send it in `authorization`.
- On the domain, a redirect, a refusal with its headers and an encoded path
  arrive as through the API; the preflight of a browser reaches the function,
  and the CORS headers are the function's alone.
- On the domain a stream arrives in parts as the function gives them; one
  that refuses before its first part arrives as the refusal, and one that
  fails after it breaks off. Through the API the whole body arrives at the end.
- A webhook of Appwrite sent to the domain arrives with its username and
  password, and without `x-appwrite-webhook-signature-256` and the other
  `x-appwrite-webhook-*` headers; one with a wrong password is refused.
- A function subscribed to `users.*` gets `users.<id>.create` and
  `users.<id>.update.name`, and `onEvent('users.*')` takes the second.
- A function subscribed to `tablesdb.*.tables.*.rows.*.create` gets
  `tablesdb.<database>.tables.<table>.rows.<row>.create` when a row is
  created.
- `executionId` is the id of the execution the API returns.
- Email was not checked: email triggers are on Appwrite Cloud only, and the
  test server is self-hosted. `onEmail` follows Appwrite's documentation.
- A schedule and an event arrive as `POST /` with `x-appwrite-trigger` and,
  for an event, `x-appwrite-event`; they reach `onSchedule` and `onEvent`.

<!-- Badge references -->
[lints_badge]: https://img.shields.io/badge/style-lints-40C4FF.svg
[lints_link]: https://pub.dev/packages/lints
[dart_badge]: https://img.shields.io/badge/Dart-%3E%3D3.8-0175C2?logo=dart
[dart_link]: https://dart.dev
[license_badge]: https://img.shields.io/badge/license-MIT-blue.svg
[license_link]: https://opensource.org/licenses/MIT
