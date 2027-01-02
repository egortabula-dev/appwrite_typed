# Errors and middleware

How a route refuses (`RouteError`), what the caller receives, what happens to
any other exception, and how code runs around handlers: middleware,
`onRequest` and `onResponse`, the guards `requireUser`, `requireSecret` and
`requireBasicAuth`, and `beforeSend` hooks for every answer (CORS). Read this
when a function must answer 4xx/5xx, protect routes, or add headers.

## Contents

- Refuse: throw a `RouteError`
- Define your own refusals
- What the caller receives
- 5xx refusals and unhandled exceptions
- Map failures of your services
- Another user's resource: 404 or 403
- Write a middleware
- `onRequest` and `onResponse`
- Order of middleware
- Guard: a signed-in caller, `requireUser`
- Guard: another backend, `requireSecret`
- Guard: a webhook of Appwrite, `requireBasicAuth`
- Hand values to the handler: `attributes`
- Every answer: `beforeSend`, CORS
- Not supported / limits
- See also

## Refuse: throw a `RouteError`

```dart
router.get('/orders/:orderId', (req) async {
  final order = await store.find(req.param('orderId'));
  if (order == null) throw const RouteError.notFound('No such order.');
  if (order.paid) throw const RouteError(409, type: 'order_paid', message: 'The order is paid.');
  return RouteResponse.json(order.toJson());
});
```

<!-- app-names: paid find toJson -->

| Constructor | Status | Default `type` |
|---|---|---|
| `RouteError.badRequest([message])` | 400 | `bad_request` |
| `RouteError.unauthorized([message])` | 401 | `unauthorized` |
| `RouteError.forbidden([message])` | 403 | `forbidden` |
| `RouteError.notFound([message])` | 404 | `not_found` |
| `RouteError(status, {type, message, body, headers})` | any 400-599 | by status, below |

There are no named constructors for 409, 422, 429 or 5xx: use
`RouteError(409, ...)`.

A `RouteError` can be thrown from a handler, a middleware, an `onRequest`
hook, or anything they call; the router catches it wherever it comes from.

## Define your own refusals

A subclass gives a refusal a name the code and the tests can share:

```dart
/// 404 for an order that does not exist.
final class OrderNotFound extends RouteError {
  OrderNotFound(String id)
    : super(404, type: 'order_not_found', message: 'No order $id.');
}

/// 400 naming every wrong field.
final class InvalidOrder extends RouteError {
  InvalidOrder(Map<String, String> fields)
    : super(400, body: {'type': 'invalid_order', 'fields': fields});
}
```

<!-- app-names: OrderNotFound InvalidOrder -->

- Make the constructor `const` when every argument is constant
  (`const ReportNotFound() : super(404, type: 'report_not_found')`); a
  message built from a parameter cannot be.
- Keep `type` stable and machine-readable (`snake_case`): clients switch on
  it. Put human text in `message`.

## What the caller receives

| `RouteError` | Status | Body | Headers |
|---|---|---|---|
| `RouteError(404)` | 404 | `{"type": "not_found", "message": "Not found"}` | |
| `RouteError(422, type: 'invalid_period')` | 422 | `{"type": "invalid_period", "message": "Unprocessable entity"}` | |
| `RouteError.notFound('No order o9.')` | 404 | `{"type": "not_found", "message": "No order o9."}` | |
| `RouteError(429, body: {'limit': 10}, headers: {'retry-after': '60'})` | 429 | `{"limit": 10}` | `retry-after: 60` |

- Without `body`, the body is `{"type": ..., "message": ...}`; a missing
  `type` or `message` is filled from the status by `RouteError.defaultType`
  and `RouteError.defaultMessage` (400 `bad_request`, 401 `unauthorized`,
  403 `forbidden`, 404 `not_found`, 405 `method_not_allowed`, 409 `conflict`,
  422 `unprocessable_entity`, 429 `too_many_requests`, 500 `internal_error`,
  503 `unavailable`, any other `error`).
- With `body`, that value is sent as JSON instead, unchanged.
- `headers` are sent with the answer either way.
- `error.toResponse()` is exactly the `RouteResponse` the router sends;
  `error.responseBody` its body. Both are handy in tests.

The router's own refusals use the same shape: `route_not_found` (404),
`method_not_allowed` (405), `trigger_not_handled` (404), `bad_request` (400,
body not JSON or path not decodable), `unauthorized` / `forbidden` (guards),
`internal_error` (500).

## 5xx refusals and unhandled exceptions

| Thrown | Answer | Logged |
|---|---|---|
| `RouteError` 400-499 | its status and body | nothing |
| `RouteError` 500-599 | its status and body | `ctx.error`: `GET /x refused with RouteError(503, busy)` |
| `RouteError` outside 400-599 (asserted in debug only) | 500 `internal_error` | `ctx.error` with stack trace |
| any other exception or error | 500 `{"type": "internal_error", "message": "Internal error"}` | `ctx.error`: `Unhandled error in GET /orders/:orderId: <error>` and the stack trace |
| a `beforeSend` hook throws | 500 `internal_error`, seen by no hook | `ctx.error` with stack trace |

- Nothing about an unhandled exception reaches the caller: no message, no
  stack. The execution's errors in the console have it.
- An answer of 500 or above marks the execution `failed` in Appwrite, but
  its status and body still reach the caller. That is why a 5xx `RouteError`
  is logged: the failed execution then says why.
- Do not catch everything to turn it into a 400: a bug should be a 500 with a
  stack trace in the log, not a refusal the caller is blamed for.

## Map failures of your services

Translate the failures of the code you call into refusals at the route, and
let everything unexpected through as a 500:

<!-- app-names: OrderMissing OrderLocked cancel -->
```dart
router.delete('/orders/:orderId', (req) async {
  final id = req.param('orderId');
  try {
    await store.cancel(id);
  } on OrderMissing {
    throw OrderNotFound(id);
  } on OrderLocked catch (e) {
    throw RouteError(409, type: 'order_locked', message: e.reason);
  }
  return const RouteResponse.empty();
});
```

With `dart_appwrite`, an `AppwriteException` carries `code` (the HTTP status)
and `type` (`row_not_found`, `user_not_found`, ...): map the ones a route
expects, rethrow the rest; recipes.md, "Call Appwrite from the function",
has the client and an example.

## Another user's resource: 404 or 403

When a caller asks for an order, a file or a profile that exists but is not
theirs:

| Answer | When | Effect |
|---|---|---|
| 404 with the same body as a missing one | the default, and whenever ids could be guessed or their existence is private | the caller cannot tell "not yours" from "does not exist", so probing ids learns nothing |
| 403 | the product wants to say "this is not yours" (a shared link opened by the wrong account, an admin area), and knowing that the id exists harms nobody | the caller learns the resource exists |

- Use one refusal for both cases of the 404 (`OrderNotFound(id)`), so the
  bodies cannot differ by accident.
- Appwrite itself does the same: a row the caller's JWT may not read is a
  404 `row_not_found`, not a 403 (recipes.md, "Call Appwrite from the
  function").
- Keep 403 for a caller who is known but lacks a right on a route
  (`requireUser(allow: ...)`), where the route's existence is no secret.

## Write a middleware

```dart
typedef Middleware = RouteHandler Function(RouteHandler next);
```

A middleware takes the next handler and returns a handler. It can run code
before, after, or instead of `next`:

```dart
/// Adds `x-request-id` (the execution id) to every route's answer.
Middleware requestId() =>
    (next) => (req) async {
      final id = req.context.req.headers.executionId;
      req.attributes['requestId'] = id;
      final response = await next(req);
      return response.withHeaders({'x-request-id': id});
    };

router.use(requestId());
```

<!-- app-names: requestId -->

- Throw a `RouteError` to refuse; return a `RouteResponse` without calling
  `next` to answer instead of the handler.
- A refusal thrown by `next` passes through your `await next(req)` as an
  exception, so code after it does not run. To touch every answer, refusals
  included, use `beforeSend`.
- A middleware that throws while it is being composed (the outer function
  runs on the first request of each route) is a 500, logged.

## `onRequest` and `onResponse`

Two helpers cover most middleware:

```dart
router
  // Before the handler: return null to go on, a response to answer instead.
  ..use(onRequest((req) {
    if (req.header('x-maintenance') == 'on') {
      throw const RouteError(503, type: 'maintenance');
    }
    return null;
  }))
  // After the handler: change its answer. Refusals do not reach it.
  ..use(onResponse((req, res) => res.withHeaders({'cache-control': 'no-store'})));
```

## Order of middleware

- `router.use(m)` wraps every route of the router (added before or after the
  call) and every mounted route.
- `route(..., middleware: [a, b])` wraps that route only.
- Order, outermost first: the router's middleware in the order added, then a
  mounted router's or group's middleware, then the route's own list.
- Middleware does not run for 404, 405 or a malformed path, nor for
  `onSchedule` and `onEvent` (give those `middleware:`).

## Guard: a signed-in caller, `requireUser`

```dart
// 401 without a signed-in caller.
router.post('/orders', createOrder, middleware: [requireUser()]);

// 401 without a caller, 403 when allow says no.
router.group(
  '/admin',
  (admin) => admin
    ..use(requireUser(allow: (req, userId) => admins.contains(userId)))
    ..delete('/orders/:orderId', deleteOrder),
);
```

<!-- app-names: createOrder admins deleteOrder -->

- It reads `x-appwrite-user-id`. Appwrite sets it when a signed-in user calls
  the function through the SDK or the executions API, and the executions API
  refuses any caller-sent `x-appwrite-*` header, so it cannot be forged that
  way. A call through the function's own domain is not authenticated (Appwrite
  treats it as a guest, and drops the `x-appwrite-*` headers it sent).
  For callers on a domain, verify their JWT instead: recipes.md, "Know the
  caller".
- `allow` may be async: load a profile, check a team, then answer.
- 401 body: `{"type": "unauthorized", "message": "Sign in to call this route."}`;
  403: `{"type": "forbidden", "message": "This route is not allowed to you."}`.
- The function's `execute` permission decides who can call it at all;
  `requireUser` decides per route. Both are usually needed.

## Guard: another backend, `requireSecret`

For calls from a server that holds a shared secret:

```dart
FunctionRouter buildRouter({required String adminSecret}) =>
    FunctionRouter()
      ..group(
        '/admin',
        (admin) => admin
          ..use(requireSecret(adminSecret))           // header x-function-secret
          ..post('/purge', purge),
      );

// lib/main.dart
final FunctionRouter _router = buildRouter(
  adminSecret: const AppwriteEnvironment().variable('ADMIN_SECRET') ?? '',
);
```

<!-- app-names: purge buildRouter -->

- 401 when the header is missing or empty
  (`"Send the secret in x-function-secret."`), 403 when it is wrong
  (`"The secret is wrong."`). The comparison takes the same time wherever
  the values differ.
- `requireSecret(secret, header: 'x-internal-token')` reads another header.
  Do not pick an `x-appwrite-*` name: the executions API refuses calls that
  send one.
- **An empty secret throws `ArgumentError` when the guard is built.** An
  unset variable then fails every execution instead of admitting anyone who
  sends an empty header. Keep it that way: never default the secret to a
  constant, and tell the user to set the variable (as a secret variable) on
  the function.
- Never guard on `x-appwrite-key` (`headers.apiKey`): Appwrite sends a
  dynamic key to every execution, whoever called.

## Guard: a webhook of Appwrite, `requireBasicAuth`

```dart
router.post(
  '/webhooks/appwrite',
  onWebhook,
  middleware: [
    requireBasicAuth(username: 'appwrite', password: webhookPassword),
  ],
);
```

<!-- app-names: onWebhook webhookPassword -->

- It checks `authorization: Basic ...`, which Appwrite sends when the webhook
  has a username and a password (`authUsername` and `authPassword` in the
  API). 401 with `www-authenticate` when it is missing or wrong.
- **Do not write a check of `x-appwrite-webhook-signature-256`** in a
  function: Appwrite drops every `x-appwrite-*` header sent to the domain of
  a function, so the signature, its timestamp and the delivery id never
  arrive (checked on 2.8.0), and every webhook would be refused.
- An empty username or password, or a username with a colon, throws
  `ArgumentError` when the guard is built, as `requireSecret('')` does.
- When to use a webhook at all: recipes.md, "Take a webhook of Appwrite".
- The secret lives only in the function's variables and the caller's
  configuration. Do not log it, put it in a test fixture that is committed
  with a real value, or echo it in a command.

## Hand values to the handler: `attributes`

```dart
router
  ..use(onRequest((req) async {
    final userId = req.userId;
    if (userId == null) throw const RouteError.unauthorized();
    req.attributes['profile'] = await profiles.load(userId);
    return null;
  }))
  ..get('/me', (req) {
    final profile = req.attributes['profile']! as Profile;
    return RouteResponse.json(profile.toJson());
  });
```

<!-- app-names: profiles load Profile -->

`attributes` is a fresh `Map<String, Object?>` per request; cast on read.

## Every answer: `beforeSend`, CORS

`router.beforeSend(hook)` runs on every answer just before it is sent:
routes, schedules, events, refusals, 404, 405 and 500.

```dart
const allowedOrigin = 'https://app.example.com';

router
  ..beforeSend((req, response) => response.withHeaders({
        'access-control-allow-origin': allowedOrigin,
        'vary': 'origin',
      }))
  ..options('/orders', (req) => const RouteResponse.empty(headers: {
        'access-control-allow-methods': 'GET, POST',
        'access-control-allow-headers': 'content-type, x-function-secret',
      }));
```

A hook may also replace the answer, those of the router itself included (400
`bad_request`, 404, 405, 500). This is how a function keeps its own error
format without parsing the body by hand (`input: raw`):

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

With a client generated from a spec, describe the new shape there too: 400 in
`errors` of the route with that struct as `body`.

- A hook is a `ResponseHook`: `FutureOr<RouteResponse> Function(RouteRequest
  req, RouteResponse response)`. Hooks run in the order added.
- A hook that throws turns the answer into a 500 that no hook sees, and is
  logged.
- CORS matters only when a browser calls the function's domain directly; the
  Appwrite SDKs call through the Appwrite API and need none.
- The example answers the preflight of one path. A hook that answers it for
  every path and checks the origin against a list is in recipes.md, "Answer
  browsers: CORS".
- Only the router that handles the function has hooks; a mounted router
  cannot.

## Not supported / limits

- No built-in rate limiting, CORS, request ids, auth by JWT verification,
  body signature check or body schema validation: write a middleware (a
  few lines each, as above and in recipes.md).
- No guard on `x-appwrite-key` by design.
- `onResponse` and code after `await next(req)` do not see refusals; use
  `beforeSend`.
- The status range of `RouteError` is checked by an `assert` only; out of
  range is a logged 500 in production.
- No error body localisation; `message` is whatever you pass.

## See also

- routing.md: routes, groups, `onSchedule`, `onEvent`.
- context.md: headers read by the guards; `ctx.res` error builders of
  functions without the router.
- recipes.md: verified callers, CORS for every path, webhook signatures,
  deadlines.
- testing.md: asserting refusals and logs.
- deploy.md: `execute` permissions and secret variables.
- Package README «Errors», «Middleware», «Guards», «Every answer: beforeSend»:
  `packages/appwrite_functions_router/README.md`.
