# Routing

`FunctionRouter` sends each execution of a function to a handler: HTTP calls
by method and path, schedules to `onSchedule`, events to the most specific
`onEvent`, emails to `onEmail`. Read this when you add or change routes,
path parameters, groups and API versions, or schedule, event and email
handlers, and for the full
`RouteRequest` and `RouteResponse` API. Refusals and middleware are in
errors-and-middleware.md.

## Contents

- Build a router
- Add a route
- Path patterns and parameters
- Which route matches
- 404, 405 and a malformed path
- Read the request in a handler: `RouteRequest`
- Read the body
- Answer: `RouteResponse`
- Group routes under a prefix
- Mount another router: API versions
- Handle the schedule: `onSchedule`
- Handle events: `onEvent` and event patterns
- Handle email: `onEmail`
- Any other trigger
- Log one line per execution
- Serve a context you built: `dispatch`
- Not supported / limits
- See also

## Build a router

<!-- app-names: OrderStore OrderNotFound InvalidOrder buildRouter Order find create purge toJson requestId -->
```dart
import 'package:appwrite_functions_router/appwrite_functions_router.dart';

FunctionRouter buildRouter({
  required String adminSecret,
  required OrderStore store,
}) {
  return FunctionRouter(logRequests: true)
    ..get('/health', (req) => const RouteResponse.json({'status': 'ok'}))
    ..get('/orders/:orderId', (req) async {
      final id = req.param('orderId');
      final order = await store.find(id);
      if (order == null) throw OrderNotFound(id);
      return RouteResponse.json(order.toJson());
    })
    ..onSchedule((req) async {
      final count = await store.purge();
      req.log('Purged $count orders');
      return const RouteResponse.empty();
    });
}
```

```dart
// lib/main.dart
final FunctionRouter _router = buildRouter(
  adminSecret: const AppwriteEnvironment().variable('ADMIN_SECRET') ?? '',
  store: InMemoryOrderStore(),
);

Future<dynamic> main(dynamic context) => _router.handle(context);
```

<!-- app-names: InMemoryOrderStore -->

- A top-level `final` is built on first use and then kept for the life of
  the process, so routes are compiled once. If building throws (a bad
  pattern, `requireSecret('')`), every execution fails with that error,
  which is what you want for a misconfigured function.
- Everything the router needs comes in as arguments, so tests build it with
  their own values. A handler that reads `Platform.environment` itself cannot
  be pointed at a test value.
- The router is changed only while it is built: register everything up
  front, not inside a handler.

## Add a route

```dart
router
  ..get('/orders', listOrders)
  ..post('/orders', createOrder, middleware: [requireUser()])
  ..put('/orders/:orderId', replaceOrder)
  ..patch('/orders/:orderId', updateOrder)
  ..delete('/orders/:orderId', deleteOrder)
  ..head('/orders/:orderId', orderExists)
  ..options('/orders', corsPreflight)
  ..add(HttpMethod.get, '/stats', stats);
```

<!-- app-names: listOrders createOrder replaceOrder updateOrder deleteOrder orderExists corsPreflight stats -->

- A handler is a `RouteHandler`:
  `FutureOr<RouteResponse> Function(RouteRequest req)`. Sync and async both
  work.
- `middleware:` wraps this route only, inside the router's own middleware.
- `get` does not answer `HEAD`, and `OPTIONS` is answered only by a route you
  add (CORS preflight: see errors-and-middleware.md).
- Adding a route whose method and shape equal another's throws
  `ArgumentError` when the router is built: `/orders/:id` and
  `/orders/:orderId` are the same shape.
- `router.routes` lists `(method: HttpMethod, pattern: String)` records,
  mounted routes included, in the order added. Handy in a test that pins the
  public surface.

## Path patterns and parameters

| Pattern | Matches | Params |
|---|---|---|
| `/` | `/` and the empty path | none |
| `/orders` | `/orders`, `/orders/` | none |
| `/orders/:orderId` | `/orders/o1`, `/orders/a%2Fb` | `orderId: 'o1'`, `orderId: 'a/b'` |
| `/orgs/:orgId/orders/:orderId` | `/orgs/x/orders/7` | both |

- A pattern starts with `/` (`'orders'` and `''` throw `ArgumentError`).
  `:name` takes one whole non-empty segment; the name is a Dart identifier
  and appears once per pattern.
- A trailing slash is ignored on both sides, and so is a missing leading
  slash of the request path (`orders` reaches `/orders`). Paths are
  case-sensitive, and `/orders//` is not `/orders`.
- Parameters arrive percent-decoded: `/orders/a%2Fb` gives `'a/b'`, so a
  parameter may hold a `/`.
- A static segment is written decoded; `%`, `?`, `#` and `*` are refused in a
  pattern (`ArgumentError`). There are no wildcards, optional segments or
  regex constraints: validate a parameter in the handler and throw
  `RouteError.badRequest` or `notFound`.
- `req.param('orderId')` throws `StateError` for a name the matched route
  does not have: a bug in the code, answered 500 and logged.

## Which route matches

1. Split the path into decoded segments.
2. Take every route whose pattern has the same number of segments and
   matches each.
3. Order them by specificity: at the first segment where two differ, a static
   segment beats a parameter. `/orders/latest` beats `/orders/:orderId`;
   `/a/b/:y` beats `/a/:x/c` for `/a/b/c`.
4. The first of them with the request's method wins.

Adding a static route can therefore take paths from a parameter route that
used to answer them (`/orders/latest` stops reaching `/orders/:orderId`).

## 404, 405 and a malformed path

| Situation | Status | Body |
|---|---|---|
| No route has the path | 404 | `{"type": "route_not_found", "message": "The function has no route for this path."}` |
| Routes have the path, not the method | 405 + `allow: GET, POST` | `{"type": "method_not_allowed", "message": "The route does not take DELETE."}` |
| A method `HttpMethod` does not know (`PROPFIND`) | 405 | as above |
| A segment is not valid percent-encoding | 400 | `{"type": "bad_request", "message": "The path is not valid percent-encoding."}` |

An empty method is treated as `GET`. Middleware does not run for these
answers, `beforeSend` hooks do.

## Read the request in a handler: `RouteRequest`

| Member | Type | Notes |
|---|---|---|
| `param(name)` / `params` | `String` / `Map<String, String>` | decoded path parameters |
| `query` | `Map<String, String>` | query parameters, values as strings |
| `header(name)` | `String?` | any header, any case |
| `userId` | `String?` | `x-appwrite-user-id`; null when nobody signed in |
| `userJwt` | `String?` | `x-appwrite-user-jwt`, the caller's JWT for a server SDK; null when nobody signed in. A secret: never log it |
| `executionId` | `String?` | `x-appwrite-execution-id`; null for an email, which Appwrite sends without one |
| `trigger` | `AppwriteTrigger` | `http`, `schedule`, `event`, `email`, `unknown` |
| `event` | `String?` | `users.u1.create`; null unless an event |
| `method` | `HttpMethod` | |
| `path` | `String` | as it arrived, percent-encoded |
| `pattern` | `String?` | the route that matched, `/orders/:orderId`; null for schedule, event and email |
| `attributes` | `Map<String, Object?>` | values middleware hands to the handler |
| `log(message, [data])` / `error(message, [data])` | | write to this execution's log or errors |
| `context` | `AppwriteContext` | `env`, typed headers (`context.req.headers`), `logger`, raw `req` |

```dart
router.get('/orders', (req) async {
  final limit = int.tryParse(req.query['limit'] ?? '') ?? 20;
  if (limit < 1 || limit > 100) {
    throw const RouteError.badRequest('limit must be 1 to 100.');
  }
  final caller = req.userId; // null for a key, a schedule or a guest
  final language = req.header('Accept-Language');
  final executionId = req.context.req.headers.executionId;
  req.log('Listing orders', {'limit': limit, 'execution': executionId});
  return RouteResponse.json(await store.list(limit: limit, owner: caller, language: language));
});
```

<!-- app-names: list -->

`RouteRequest` has no `userJwt` getter: read
`req.context.req.headers.userJwt` (and never log it).

## Read the body

| Getter | Gives | Refuses with |
|---|---|---|
| `json` | `Object?`: the decoded body, null when there is no body | 400 `bad_request`, "The request body is not valid JSON." |
| `jsonMap` | `Map<String, dynamic>` | 400 when the body is not a JSON object (no body included) |
| `jsonList` | `List<dynamic>` | 400 when the body is not a JSON array |
| `text` | `String` | never; empty when there is no body or it is not UTF-8 |
| `bytes` | `Uint8List` | never |

- The body is decoded whatever the `content-type` says, and only once per
  request.
- These getters throw `RouteError`, so a handler that reads `req.jsonMap`
  first answers 400 without any code of its own. Check each field after:

```dart
router.post('/orders', (req) async {
  final body = req.jsonMap;
  final item = body['item'];
  final quantity = body['quantity'];
  final wrong = <String, String>{
    if (item is! String || item.isEmpty) 'item': 'a non-empty string',
    if (quantity is! int || quantity < 1) 'quantity': 'an int above 0',
  };
  if (wrong.isNotEmpty) throw InvalidOrder(wrong); // a RouteError subclass
  final order = await store.create(item: item as String, quantity: quantity as int);
  return RouteResponse.json(order.toJson(), status: 201);
});
```

## Answer: `RouteResponse`

| Constructor | Status | Body sent as |
|---|---|---|
| `RouteResponse.json(value, {status = 200, headers})` | 200 | `jsonEncode(value)`: map, list, scalar, null |
| `RouteResponse.text(body, {status = 200, headers})` | 200 | text |
| `RouteResponse.bytes(bytes, {status = 200, headers})` | 200 | raw; set `content-type` in `headers` |
| `RouteResponse.empty({headers})` | 204 | nothing |
| `RouteResponse.redirect(location, {status = 302, headers})` | 302 | nothing; `location` header |
| `RouteResponse.stream(parts, {status = 200, headers})` | 200 | a `Stream<List<int>>`, each part as it comes |
| `RouteResponse.events(events, {status = 200, headers})` | 200 | a `Stream<ServerEvent>` as `text/event-stream` |

- A streamed answer reaches the caller in parts only on the function's domain;
  see recipes.md, "Answer in parts".
- A `RouteResponse` is a value with `type` (`RouteResponseType`), `status`,
  `body` and `headers`, so a test or a middleware can read it before it is
  sent.
- `response.withHeaders({...})` returns a copy with headers added; a name
  given replaces the same name in any case.
- A JSON body that `jsonEncode` cannot encode (a `DateTime`, your own class
  without `toJson`) is an unhandled error: 500 and an error line. Convert
  first (`order.toJson()`, `date.toIso8601String()`).
- The status is not checked: you can send `RouteResponse.json(..., status:
  404)`, but prefer throwing a `RouteError` for refusals so every refusal has
  the same body shape and goes through the same logging.

## Group routes under a prefix

```dart
router.group(
  '/admin',
  (admin) => admin
    ..use(requireSecret(adminSecret))
    ..post('/purge', purge)
    ..delete('/orders/:orderId', deleteOrder),
);
```

<!-- app-names: purge -->

The group's `use` wraps only its routes, inside the outer router's
middleware. A group cannot have `onSchedule`, `onEvent` or `beforeSend`.

## Mount another router: API versions

```dart
final v1 = FunctionRouter()..get('/orders/:id', getOrderV1);
final v2 = FunctionRouter()..get('/orders/:id', getOrderV2);

final router = FunctionRouter()
  ..mount('/v1', v1)
  ..mount('/v2', v2);
```

<!-- app-names: getOrderV1 getOrderV2 -->

- `mount(prefix, router)` copies the routes as they are now, each wrapped in
  that router's middleware. The mounted router is frozen: changing it later
  throws `StateError`, so build it completely first.
- A prefix may have parameters (`/orgs/:orgId`), but not the same name as a
  parameter of a mounted route. `''` or `/` mounts the routes unprefixed.
- A router with `onSchedule`, `onEvent` or `beforeSend` cannot be mounted
  (`ArgumentError`): those belong to the function.
- When a mounted route collides with an existing one, nothing is added and
  the child stays open.
- Middleware added to the outer router with `use` wraps mounted routes too.

## Handle the schedule: `onSchedule`

```dart
router.onSchedule((req) async {
  final count = await store.purge();
  req.log('Purged $count orders');
  return const RouteResponse.empty();
}, middleware: [/* only for the schedule */]);
```

- One handler per router; a second `onSchedule` throws `StateError`.
- The cron itself (`0 3 * * *`) or the interval is a setting of the function
  on the server, not code; see deploy.md.
- The router's `use` middleware does not run for schedules: a
  `requireUser()` on the router does not block them, and a timing middleware
  does not time them. Pass `middleware:` here.
- A schedule with no `onSchedule` is answered 404 `trigger_not_handled` and
  logged with `ctx.error`.
- **Keep what the schedule works on in a table, not in memory.** Each
  execution may run in another process (a cold start, another instance, a
  new deployment), so a list or map in a top-level variable that routes
  filled is empty, or a different one, when the schedule runs. An in-memory
  store is fine in tests; in production, routes write rows and the schedule
  queries them (rows older than a day, jobs still `pending`).

## Handle events: `onEvent` and event patterns

```dart
router
  ..onEvent('users.*.create', (req) async {
    final user = req.jsonMap; // the user the event is about
    req.log('Welcome ${user[r'$id']}');
    return const RouteResponse.empty();
  })
  ..onEvent('tablesdb.*.tables.orders.rows.*.create', (req) async {
    final row = req.jsonMap;
    await notifier.orderCreated(row[r'$id'] as String);
    return const RouteResponse.empty();
  });
```

<!-- app-names: notifier orderCreated -->

- The event name is split on dots; `*` stands for any one part.
- Take event names from the function's settings or from Appwrite's list
  (`https://appwrite.io/docs/apis/events`), not from memory: that page names
  row events `tablesdb.<db>.tables.<table>.rows.<row>.<action>` and says the
  `databases.` prefix was replaced. When unsure what a server sends, log
  `req.event` in one execution.
- A pattern matches every event it is the beginning of, the way the events a
  function subscribes to work: `users.*` matches `users.u1.create` and
  `users.u1.update.name`; `users.*.update` matches `users.u1.update.email`.
  So the subscription can be copied into `onEvent` as it is.
- When several patterns match, the most specific wins: the longest, then the
  one with fewer `*`, then the first added.
- `req.event` is the full event name; `req.jsonMap` the resource (user, row,
  file, membership) as Appwrite sent it, with `$id` and the other `$` fields.
- **A delete event carries the deleted resource**, as it was before the
  delete: `users.*.delete` a User object, `tablesdb.*.tables.*.rows.*.delete`
  a Row object, `buckets.*.files.*.delete` a File object (the events table of
  `https://appwrite.io/docs/products/functions/execute`, "Events"). Read the
  id from the body (`req.jsonMap[r'$id']`) or from the event name; the
  resource no longer exists on the server, so do not fetch it again (a 404).
  The packages' live test did not cover a delete event: when the handler
  depends on a field beyond `$id`, log the body keys of one real execution
  on the user's server and check.
- An event no pattern matches is answered 404 `trigger_not_handled` and
  logged with `ctx.error` ("No onEvent handler matches the event."), so a
  typo in a pattern shows in the execution's errors.
- `EventPattern.parse` throws `ArgumentError` for an empty part (`users..create`).
- The subscription itself is a setting of the function; see deploy.md.
- The router's `use` middleware does not run for events; pass `middleware:`.
- Nobody receives the answer of a schedule or an event: it only marks the
  execution `completed` or, for 500 and above, `failed`. Answer
  `RouteResponse.empty()` and let failures throw.
- A handler may run twice, and one that changes what it listens to starts
  itself again; see recipes.md, "Handlers that are safe to run twice".

## Handle email: `onEmail`

On Appwrite Cloud, a function whose email trigger is on runs when an email
arrives at its built-in address (`<anything>@<FUNCTION_ID>-<PROJECT_ID>.appwrite.email`)
or a custom domain connected to it
(`https://appwrite.io/docs/products/functions/email`).

<!-- app-names: inbox save -->
```dart
router.onEmail((req) async {
  final headers = req.context.req.headers;
  req.log('Email ${headers.emailId} to ${headers.emailRecipient}');
  // multipart/form-data: a part `email` with the email as JSON, then one
  // part per attachment, named by the attachment's id.
  await inbox.save(req.bytes, req.header('content-type'));
  return const RouteResponse.empty();
}, middleware: [/* only for email */]);
```

- Appwrite sends it as `POST /` with `x-appwrite-trigger: email`; the
  router gives it to `onEmail`, never to `post('/')`.
- Headers: `emailId` (`x-appwrite-email-id`, the delivery id, also the `id`
  of the email JSON), `emailRecipient` (the function's first address in the
  delivery) and `emailDomain`. There is no `x-appwrite-execution-id`
  (`req.executionId` is null), no client IP and no geography.
- The email JSON has `id`, `envelope` (`from`, `to`: the function's
  addresses), `from`, `to`, `cc`, `replyTo`, `subject`, `messageId`, `date`,
  `text`, `html`, `headers`, `attachments` (`id`, `name`, `contentType`,
  `contentId`, `disposition`, `size`), `transport`, `receivedAt` and `spam`
  (`score`, `verdict`: `ham`, `unsure` or `spam`; null when not scored).
- The packages do not parse multipart: split `req.bytes` at the boundary of
  the `content-type` header yourself, byte-safe (Appwrite's own Dart sample
  decodes with `latin1`).
- **Anyone who knows the address can send an email**: the function's
  execute access does not apply, and `userId` is null. Treat the body as
  untrusted input; `requireUser` on the router does not run for email.
- An email may arrive more than once (a new `id` each time): deduplicate on
  `messageId`, which can be empty. Answer within 60 seconds, or the mail
  server sends it again.
- Answering an error still accepts the email (the execution is `failed`, the
  sender gets no bounce). Nobody reads the answer: return
  `RouteResponse.empty()`.
- One `onEmail` per router; a second throws `StateError`. Without one, an
  email is answered 404 `trigger_not_handled` and logged with `ctx.error`
  ("The function has no onEmail handler.").
- Email triggers exist on Appwrite Cloud only; the packages' live test runs
  on a self-hosted server and did not cover them.

## Any other trigger

A value of `x-appwrite-trigger` the packages do not know is
`AppwriteTrigger.unknown` (`headers.triggerName` keeps the value). The router
answers it 404 `trigger_not_handled` and logs
`The router does not know the trigger "<name>".`; it never routes it by path.

## Log one line per execution

`FunctionRouter(logRequests: true)` writes one line per execution after the
answer:

```text
GET /orders/:orderId → 200 in 12 ms
GET (no route) → 404 in 0 ms
DELETE /orders → 405 in 0 ms
schedule → 204 in 31 ms
event users.*.create → 204 in 5 ms
```

It logs the pattern, never the concrete path, so ids and other personal data
in paths stay out of the logs.

## Serve a context you built: `dispatch`

`router.handle(context)` is `AppwriteContext.handle(context, router.dispatch)`.
A function that must do something with the context before routing calls
`dispatch` itself:

```dart
Future<dynamic> main(dynamic context) =>
    AppwriteContext.handle(context, (ctx) {
      ctx.log('Runtime ${ctx.env.runtimeName}');
      return router.dispatch(ctx);
    });
```

Prefer middleware or `beforeSend` when they can do the same.

## Not supported / limits

- No wildcard, optional or regex path segments; no catch-all route. Validate
  in the handler.
- No automatic `HEAD` for `GET`, no automatic `OPTIONS`/CORS preflight: add
  the routes.
- Query parameters are not part of matching; a repeated key gives one value.
- Router `use` middleware does not run for 404/405, schedules, events or
  email.
- A mounted router cannot handle schedules, events or email or have
  `beforeSend`.
- No multipart parsing for an email: read `req.bytes`.
- A trigger other than `http`, `schedule`, `event` and `email` cannot be
  handled: it is always answered 404 `trigger_not_handled`.
- The body of a request is read whole: no streaming of an upload.

## See also

- errors-and-middleware.md: `RouteError`, middleware, guards, `beforeSend`.
- context.md: `req.context`, headers, variables, logging.
- recipes.md: checked bodies, calling Appwrite, CORS, webhooks, timeouts,
  handlers safe to run twice.
- testing.md: `FunctionTester.schedule()`, `.event(...)` and `.email(...)`.
- deploy.md: setting the cron and the event subscriptions on the server.
- Package README: `packages/appwrite_functions_router/README.md`.
