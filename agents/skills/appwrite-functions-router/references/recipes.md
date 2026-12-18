# Recipes for production functions

Things a real function needs that the router leaves to you: a checked body,
a caller you can trust, calls to Appwrite, CORS, webhooks, deadlines,
handlers that are safe to run twice, and logs without secrets. Read this when
a function goes beyond routes and refusals. Every snippet compiles on Dart
3.8 against the packages; names such as `Fields` and `requireSignature` are
code you copy into the function, not API of the packages.

Platform facts are quoted from Appwrite's documentation, with the page named
(`https://appwrite.io/docs/...`). The documentation describes the newest
Appwrite; when a fact decides a design, check it on the user's server.

## Contents

- Validate a JSON body
- Call Appwrite from the function
- Know the caller
- Guests and users in one function
- Answer browsers: CORS
- Take a webhook with a signature
- Take a webhook of Appwrite
- Answer in parts
- Long work and timeouts
- Handlers that are safe to run twice
- Log without secrets
- Not supported / limits
- See also

## Validate a JSON body

`req.jsonMap` refuses a body that is not a JSON object. For the fields, a
small reader collects every problem and refuses once, so the caller fixes the
request in one round:

<!-- app-names: Fields string integer check -->
```dart
/// Reads the fields of a JSON object and collects what is wrong with them.
final class Fields {
  Fields(this._body);

  final Map<String, dynamic> _body;
  final Map<String, String> _wrong = {};

  /// A non-empty string of at most [max] characters.
  String string(String key, {int max = 1000}) {
    final value = _body[key];
    if (value is String && value.isNotEmpty && value.length <= max) {
      return value;
    }
    _wrong[key] = 'a non-empty string of at most $max characters';
    return '';
  }

  /// An int from [min] to [max].
  int integer(String key, {int min = 0, int max = 1 << 31}) {
    final value = _body[key];
    if (value is int && value >= min && value <= max) return value;
    _wrong[key] = 'an int from $min to $max';
    return min;
  }

  /// Refuses with 400 naming every wrong field; call it after the reads.
  void check() {
    if (_wrong.isNotEmpty) {
      throw RouteError(400, body: {'type': 'invalid_body', 'fields': _wrong});
    }
  }
}

router.post('/orders', (req) async {
  final fields = Fields(req.jsonMap);
  final item = fields.string('item', max: 80);
  final quantity = fields.integer('quantity', min: 1, max: 99);
  fields.check(); // nothing below runs with a wrong field
  final order = await store.create(item: item, quantity: quantity);
  return RouteResponse.json(order.toJson(), status: 201);
});
```

<!-- app-names: store create toJson -->

- Bound every string and number: the body is the caller's.
- JSON numbers: `1` decodes as `int`, `1.0` as `double`. Accept `num` and
  convert when a client may send either.
- Add a reader per type the function needs (`bool`, an enum by name, an ISO
  date with `DateTime.tryParse`). Keep it in the function; the packages have
  no schema validation.

## Call Appwrite from the function

Add `dart_appwrite` to the function's `dependencies`, in the version that
matches the server's Appwrite (the SDK's README states which). Appwrite gives
every execution an API key in `x-appwrite-key`, with the scopes set on the
function ("Ephemeral API key", `docs/products/functions/develop`):

<!-- app-names: adminClient callerClient adminTables TablesOf FakeTables -->
```dart
import 'package:appwrite_functions_router/appwrite_functions_router.dart';
import 'package:dart_appwrite/dart_appwrite.dart';

/// A client that acts as the function, with the key of this execution.
Client adminClient(RouteRequest req) {
  final ctx = req.context;
  return Client()
      .setEndpoint(ctx.env.apiEndpoint)
      .setProject(ctx.env.projectId)
      .setKey(ctx.req.headers.apiKey);
}

/// A client that acts as the caller, with their permissions; 401 without
/// a token. On the function's domain the token comes in `authorization`:
/// Appwrite drops every `x-appwrite-*` header the caller sends there.
Client callerClient(RouteRequest req) {
  final ctx = req.context;
  final jwt = req.callerJwt;
  if (jwt == null) throw const RouteError.unauthorized();
  return Client()
      .setEndpoint(ctx.env.apiEndpoint)
      .setProject(ctx.env.projectId)
      .setJWT(jwt);
}

/// Gives a route the tables of the project.
typedef TablesOf = TablesDB Function(RouteRequest req);

/// The tables, with the key of this execution; built once per execution.
TablesDB adminTables(RouteRequest req) =>
    req.attributes.putIfAbsent('tables', () => TablesDB(adminClient(req)))!
        as TablesDB;
```

- **Build the client per execution, never in a top-level variable.** The key
  and the JWT belong to one execution; a client kept between executions calls
  with a dead key, or with another caller's token.
- **Hand the router a factory** (`buildRouter(tables: adminTables)`), so a
  test passes `(_) => FakeTables()`; see testing.md, "Fake what the function
  calls".
- **Key or JWT.** The key acts as the function and ignores row permissions;
  what it may do is the function's `scopes` (deploy.md). The JWT acts as the
  caller and sees only what they may see: prefer it for reads and writes of
  the caller's own data. A schedule and an event have no caller and no JWT.
- **Map the failures a route expects, rethrow the rest**, so anything
  unexpected is a logged 500:

<!-- app-names: tables orderOf -->
```dart
router.get('/orders/:orderId', (req) async {
  final id = req.param('orderId');
  try {
    final row = await tables(req).getRow(
      databaseId: 'main',
      tableId: 'orders',
      rowId: id,
    );
    return RouteResponse.json(orderOf(row.data));
  } on AppwriteException catch (e) {
    if (e.code == 404) throw RouteError.notFound('No order $id.');
    rethrow;
  }
});
```

### Read as the caller, or with the key and an owner check

A read with the caller's JWT answers for their permissions. Map both ways it
can fail, so neither becomes a 500:

<!-- app-names: callerRow ownOrder -->
```dart
import 'package:dart_appwrite/models.dart' show Row;

/// Reads a row with the caller's token: 401 when Appwrite refuses the token,
/// 404 when the row does not exist or the caller may not read it.
Future<Row> callerRow(RouteRequest req, String tableId, String rowId) async {
  try {
    return await TablesDB(
      callerClient(req),
    ).getRow(databaseId: 'main', tableId: tableId, rowId: rowId);
  } on AppwriteException catch (e) {
    // user_jwt_invalid: the token expired or is not a token of this project.
    if (e.code == 401) {
      throw const RouteError.unauthorized('The session is not valid.');
    }
    if (e.code == 404) throw RouteError.notFound('No row $rowId.');
    rethrow;
  }
}
```

- An expired or forged JWT is an `AppwriteException` with `code` 401 and
  `type` `user_jwt_invalid` ("Response codes", `docs/apis/response-codes`).
  Map on `code == 401` rather than the type, so other 401 types (a blocked
  user, `user_blocked`) are refused the same way. Unmapped, it would be a
  500 and the app would not know to make a new token.
- **The 404 for someone else's row comes only from row security.** Appwrite
  answers a row the caller may not read with 404 `row_not_found` when the
  table has row security on and each row carries its own read permission
  (`read("user:<id>")`). With row security off, the table's permissions
  decide: if all users may read the table, the JWT reads every row,
  others' included, and the route must check the owner itself.

When the table has no per-user permissions, or the route must read rows the
caller may not, read with the key and check the owner in code:

```dart
/// Reads an order with the execution's key and hands it only to its owner.
Future<Row> ownOrder(TablesDB tables, String orderId, String userId) async {
  final Row row;
  try {
    row = await tables.getRow(
      databaseId: 'main',
      tableId: 'orders',
      rowId: orderId,
    );
  } on AppwriteException catch (e) {
    if (e.code == 404) throw RouteError.notFound('No order $orderId.');
    rethrow;
  }
  // The same 404 as a missing row: a stranger learns nothing.
  if (row.data['ownerId'] != userId) {
    throw RouteError.notFound('No order $orderId.');
  }
  return row;
}
```

- `userId` must be one you trust: from `requireUser()` on a call through the
  SDK, or the id Appwrite returned for a verified JWT (`requireAccount`,
  next section). Why 404 and not 403: errors-and-middleware.md, "Another
  user's resource: 404 or 403".

- A call that reports success and changes nothing: see `apiEndpoint` in
  context.md (an `http://` endpoint behind a redirecting proxy).
- Inside a function package appwrite_typed generated, use `clients(request)`
  instead of these helpers; see with-appwrite-typed.md.

## Know the caller

| The call comes through | Trust | Guard |
|---|---|---|
| An Appwrite SDK or the executions API, from a signed-in user | `req.userId`: Appwrite sets it, and the executions API refuses caller-sent `x-appwrite-*` headers | `requireUser()` |
| The function's own domain (a browser, `curl`) | nothing yet: Appwrite treats the caller as a guest ("Permissions", `docs/products/functions/execute`). The caller may send a JWT in `authorization: Bearer <token>` | verify the token, below |
| Another backend | a shared secret | `requireSecret(secret)` |
| A third-party service | its signature of the body | "Take a webhook with a signature" |
| A webhook of Appwrite | its username and password | `requireBasicAuth(...)`, "Take a webhook of Appwrite" |
| A schedule or an event | Appwrite started it; there is no caller | none; `req.userId` is null |

On a domain call Appwrite drops every `x-appwrite-*` header the caller sent
and sets its own (checked on 2.8.0): a forged `x-appwrite-user-id` does not
arrive, and neither does a real `x-appwrite-user-jwt`. `req.userId` is always
null there. Ask Appwrite whose token is in `authorization`, and use the id it
returns:

<!-- app-names: AccountOf accountOfCaller requireAccount callerClient -->
```dart
import 'package:dart_appwrite/models.dart' show User;

/// Reads the account a token belongs to; throws [AppwriteException] with
/// 401 when the token is not valid.
typedef AccountOf = Future<User> Function(RouteRequest req);

/// Asks Appwrite whose token the request carries.
Future<User> accountOfCaller(RouteRequest req) =>
    Account(callerClient(req)).get();

/// Lets through only a caller whose token Appwrite accepts, and hands the
/// account to the handler as `req.attributes['user']`.
Middleware requireAccount({AccountOf accountOf = accountOfCaller}) =>
    onRequest((req) async {
      try {
        req.attributes['user'] = await accountOf(req);
      } on AppwriteException catch (e) {
        if (e.code == 401) {
          throw const RouteError.unauthorized('The session is not valid.');
        }
        rethrow;
      }
      return null;
    });

router.get('/me', (req) {
  final user = req.attributes['user']! as User;
  return RouteResponse.json({'id': user.$id});
}, middleware: [requireAccount()]);
```

- The app gets the token from its Appwrite SDK (`account.createJWT()`) and
  sends it as `authorization: Bearer <token>`; a JWT is short-lived, so the
  app makes a new one when a call answers 401.
- This costs one request to Appwrite per call. Through the SDK or the
  executions API, `requireUser()` costs none.
- Tests pass `accountOf:` a function that returns a `User` or throws
  `AppwriteException('', 401)`; no server is involved.

## Guests and users in one function

`execute` is set per function, not per route. A function that takes a
webhook needs `any` (the provider cannot sign in), and then every route of
it can be called by anyone through the function's domain. There Appwrite
does not authenticate the caller: `requireUser()` answers 401 to everybody,
signed in or not. Guard each route by what proves the caller:

<!-- app-names: buildShop ownOrder -->
```dart
/// A function with `execute: any`: a signed webhook for the provider and
/// routes for users whose token Appwrite checks.
FunctionRouter buildShop({
  required String webhookSecret,
  required TablesOf tables,
  AccountOf accountOf = accountOfCaller,
}) => FunctionRouter()
  // A guest: the provider proves itself with its signature of the body.
  ..post(
    '/webhooks/payments',
    (req) => const RouteResponse.empty(),
    middleware: [requireSignature(webhookSecret)],
  )
  // A user: Appwrite says whose token it is; x-appwrite-user-id is not read.
  ..group(
    '/me',
    (me) => me
      ..use(requireAccount(accountOf: accountOf))
      ..get('/orders/:orderId', (req) async {
        final user = req.attributes['user']! as User;
        final row = await ownOrder(tables(req), req.param('orderId'), user.$id);
        return RouteResponse.json(row.data);
      }),
  );
```

- Read the caller from `req.attributes['user']` (set by `requireAccount`),
  not from `req.userId`, which is null on the domain.
- On the domain the app sends `authorization: Bearer <token>` from
  `account.createJWT()`. Through the SDK it sends nothing: Appwrite gives the
  function the caller's JWT, and `callerClient` takes that one first.
- The alternative is two functions: the webhook with `execute: any`, the
  user routes with `execute: users` and `requireUser()`. Choose it when the
  extra JWT request per call matters.
- Tests pass `accountOf: (_) async => User.fromMap({r'$id': 'u1'})`; see
  testing.md, "A fake `TablesDB`".

## Answer browsers: CORS

Only a browser calling the function's domain from another origin needs CORS.
The Appwrite SDKs call through the Appwrite API and need none.

The router has no wildcard route, so answer the preflight in a `beforeSend`
hook: an `OPTIONS` request to a path that has routes is a 405 whose `allow`
header already lists the methods of that path.

<!-- app-names: allowOrigins -->
```dart
/// Answers browsers of [origins]: adds the CORS headers to every answer and
/// answers the preflight of every path that has a route.
void allowOrigins(
  FunctionRouter router,
  Set<String> origins, {
  String headers = 'content-type, authorization',
}) {
  router.beforeSend((req, response) {
    final origin = req.header('origin');
    if (origin == null || !origins.contains(origin)) return response;
    final allow = {'access-control-allow-origin': origin, 'vary': 'origin'};
    final preflight =
        req.method == HttpMethod.options &&
        req.header('access-control-request-method') != null;
    // The router answered 405 with the methods the path does take.
    if (preflight && response.status == 405) {
      return RouteResponse.empty(
        headers: {
          ...allow,
          'access-control-allow-methods': response.headers['allow'] ?? '',
          'access-control-allow-headers': headers,
          'access-control-max-age': '600',
        },
      );
    }
    return response.withHeaders(allow);
  });
}

// In buildRouter, on the router that handles the function:
allowOrigins(router, {'https://app.example.com'});
```

- List the origins; do not answer `*` on a function that reads a token.
- Name in `headers` every request header the browser sends beyond the simple
  ones (`x-function-secret`).
- The hook also covers refusals, 404 and 500, which `onResponse` would miss.
  Middleware and guards do not run for the preflight, which is right: a
  preflight carries no credentials.
- An explicit `router.options(path, ...)` route still wins for its path.
- Checked on the domain of a function on Appwrite 2.8.0: the preflight
  reaches the function, and the answer arrives with these headers alone.

## Take a webhook with a signature

A payment provider or a bot platform calls the function's domain; it cannot
sign in, so `execute` is `any` and the route checks the provider's signature
of the body. Add `crypto` to `dependencies` (Dart has no HMAC of its own).

<!-- app-names: requireSignature _same tables webhookSecret -->
```dart
import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Lets through only a request whose [header] holds `sha256=<hex>`, the
/// HMAC-SHA256 of the body as it arrived, keyed with [secret].
Middleware requireSignature(
  String secret, {
  String header = 'x-hub-signature-256',
}) {
  if (secret.isEmpty) {
    throw ArgumentError.value(secret, 'secret', 'must not be empty');
  }
  final hmac = Hmac(sha256, utf8.encode(secret));
  return onRequest((req) {
    final sent = req.header(header);
    if (sent == null || sent.isEmpty) {
      throw RouteError.unauthorized('Sign the body in $header.');
    }
    final expected = 'sha256=${hmac.convert(req.bytes)}';
    if (!_same(utf8.encode(sent), utf8.encode(expected))) {
      throw const RouteError.forbidden('The signature is wrong.');
    }
    return null;
  });
}

/// Compares in time that does not depend on where the two differ.
bool _same(List<int> a, List<int> b) {
  var diff = a.length ^ b.length;
  for (var i = 0; i < b.length; i++) {
    diff |= (i < a.length ? a[i] : 0) ^ b[i];
  }
  return diff == 0;
}

router.post('/webhooks/payments', (req) async {
  final event = req.jsonMap;
  final id = event['id'];
  if (id is! String || id.isEmpty) {
    throw const RouteError.badRequest('The event has no id.');
  }
  try {
    // The provider's event id is the row id: a repeat is a 409.
    await tables(req).createRow(
      databaseId: 'main',
      tableId: 'payment_events',
      rowId: id,
      data: {'type': '${event['type']}'},
    );
  } on AppwriteException catch (e) {
    if (e.code != 409) rethrow;
    req.log('Payment event seen before', {'id': id});
  }
  return const RouteResponse.empty();
}, middleware: [requireSignature(webhookSecret)]);
```

- **Sign `req.bytes`, the body as it arrived**, never a re-encoded
  `req.json`: key order and spacing change the bytes.
- **The scheme is the provider's.** This one is `sha256=<hex>` over the body
  (GitHub's). Others sign a timestamp with the body, send base64, or several
  signatures: read the provider's documentation, keep the constant-time
  comparison and the empty-secret check, and refuse a timestamp older than a
  few minutes when the scheme has one.
- **Providers repeat deliveries.** Record the provider's event id before
  acting, as above, and answer 2xx for a repeat.
- **Answer fast.** A domain call is cut off after 60 seconds (next section),
  and providers give up sooner. Store the event and return; do slow work in
  `onSchedule` or an event handler on the stored row.
- The secret is a secret variable of the function, passed into `buildRouter`
  like `adminSecret`; tests sign with a fake one.

## Take a webhook of Appwrite

A function of the same project does not need one: subscribe the function to
the event and handle it in `onEvent`. Nobody can forge an event, `execute`
stays closed and no secret is kept. A webhook is for events of **another**
project or server.

<!-- app-names: webhookPassword -->
```dart
router.post('/webhooks/appwrite', (req) {
  final row = req.jsonMap;
  req.log('Webhook', {'id': row[r'$id']});
  return const RouteResponse.empty();
}, middleware: [
  requireBasicAuth(username: 'appwrite', password: webhookPassword),
]);
```

- In the settings of the webhook: the URL on the domain of the function, the
  same username and password, and certificate verification on, or the
  password can go to somebody else's server. `execute` is `any`.
- **The signature cannot be checked in a function.** Appwrite's documentation
  describes `x-appwrite-webhook-signature-256`, but Appwrite drops every
  `x-appwrite-*` header sent to the domain of a function (checked on 2.8.0).
  The delivery id, the event and the webhook id do not arrive either: give
  each event a webhook and a path of its own.
- The body is what the event carries, the row or the user itself.
- Appwrite repeats a delivery that failed, and turns the webhook off after
  ten failures in a row (`_APP_WEBHOOK_MAX_FAILED_ATTEMPTS`). Make the handler
  idempotent by the id in the body, and answer 2xx for a repeat.

## Answer in parts

For an answer that grows, such as a model's, or progress of work:

<!-- app-names: answerWords -->
```dart
/// Gives each word as an event, and an event `end` when all were said.
Stream<ServerEvent> answerWords(
  RouteRequest req,
  Stream<String> words,
) async* {
  if (req.callerJwt == null) throw const RouteError.unauthorized();
  await for (final word in words) {
    yield ServerEvent(jsonEncode(word));
  }
  yield ServerEvent('', event: 'end');
}

router.post('/ask', (req) => RouteResponse.events(answerWords(req, words)));
```

- Parts arrive as they come only on the function's domain, for 60 seconds at
  most. Through the executions API the whole body arrives at the end.
- A `RouteError` before the first part is an ordinary refusal. An error after
  it breaks the answer off, so end with an event of your own.
- `req.callerJwt` is unchecked: verify it with `requireAccount` when the
  answer depends on who calls.
- The subscription is cancelled when the caller goes away.
- In tests `response.events` and `response.parts` hold what was sent, and
  `response.brokeOff` says the stream ended with an error.

## Long work and timeouts

From "Execution modes", `docs/products/functions/execute`:

| Execution | Cut off after | Who gets the answer |
|---|---|---|
| Synchronous through the SDK or the executions API (`async: false`) | 30 seconds | the caller |
| A request to the function's domain | 60 seconds | the caller |
| Asynchronous (`async: true`), a schedule, an event | the function's `timeout` setting | nobody: Appwrite does not store the response |

- **Work that may pass 30 seconds does not belong in a synchronous call.**
  Have the caller create the execution with `async: true` (`xasync: true` in
  the Dart SDKs) and read the outcome from a row the function writes, or
  store a job row in the route and do the work in `onSchedule`.
- **The answer of a schedule, an event or an asynchronous execution reaches
  nobody.** Its status still marks the execution `completed` or `failed`
  (500 and above), so answer `RouteResponse.empty()` on success and let
  failures be 5xx; put results in a table and details in the log.
- **Give every outbound call a deadline** shorter than the caller's, so the
  function answers instead of being cut off:

<!-- app-names: within rates fetch -->
```dart
import 'dart:async';

/// Runs [work], and refuses with 504 when it takes longer than [limit].
Future<T> within<T>(Duration limit, Future<T> Function() work) async {
  try {
    return await work().timeout(limit);
  } on TimeoutException {
    throw const RouteError(
      504,
      type: 'upstream_timeout',
      message: 'A service the function calls did not answer in time.',
    );
  }
}

router.get('/rates', (req) async {
  final current = await within(const Duration(seconds: 5), rates.fetch);
  return RouteResponse.json(current);
});
```

- `timeout` stops waiting, not the work: the call it gave up on still runs.
  Do not repeat a write after it unless the write is safe to run twice.
- The function's `timeout` is a setting on the server (deploy.md), not code.

## Handlers that are safe to run twice

A schedule can start again before the last run ended, a user can press a
button twice, and a provider repeats a webhook. Appwrite's documentation adds
three traps (`docs/products/functions/execute`, "Events";
`docs/apis/events`, "Known limitations"):

- An event the function itself causes starts it again: a handler of
  `...rows.*.update` that updates the same row runs without end.
- `buckets.*.files.*.create` fires for every uploaded chunk; the file is
  complete when `chunksTotal` equals `chunksUploaded`.
- Delivery of an event is not guaranteed.

Write handlers so that a second run changes nothing. Which technique
depends on the effect:

| The effect | A second run | Enough |
|---|---|---|
| Absolute: set a value (`status = paid`), create a row with a fixed id, delete | sets the same value again | read, skip when it is already done, write; no record of events |
| Relative or outside: add to a balance, send an email or a push, call a payment API | does it twice | record the event id first (a row whose id is the event's), act only when the record is new |

An absolute action, read-skip-update:

<!-- app-names: markPaid -->
```dart
/// Marks orders paid when a payment row is created.
void markPaid(FunctionRouter router, TablesOf tables) {
  router.onEvent('tablesdb.*.tables.payments.rows.*.create', (req) async {
    final orderId = req.jsonMap['orderId'] as String;
    final t = tables(req);
    final order = await t.getRow(
      databaseId: 'main',
      tableId: 'orders',
      rowId: orderId,
    );
    // Done by an earlier run: skip the write and the update event it makes.
    if (order.data['status'] == 'paid') return const RouteResponse.empty();
    await t.updateRow(
      databaseId: 'main',
      tableId: 'orders',
      rowId: orderId,
      data: {'status': 'paid'},
    );
    return const RouteResponse.empty();
  });
}
```

Two runs at once may both write `paid`; the result is the same, which is
why no event table is needed. The skip is there to spare a write and the
`...rows.*.update` event it would start. Credit 100 to a balance the same
way and two runs credit 200: that is when the event table, as in the
webhook above or the profile below, is needed.

A create with a fixed id:

<!-- app-names: tables -->
```dart
router.onEvent('users.*.create', (req) async {
  final userId = req.jsonMap[r'$id'] as String;
  try {
    await tables(req).createRow(
      databaseId: 'main',
      tableId: 'profiles',
      rowId: userId, // one profile per user, whatever runs twice
      data: {'plan': 'free'},
    );
  } on AppwriteException catch (e) {
    if (e.code != 409) rethrow; // an earlier run made it
  }
  return const RouteResponse.empty();
});
```

| Risk | Technique |
|---|---|
| The same create twice | a row id derived from what it is about (the user id, the provider's event id, a caller's `Idempotency-Key` header); treat 409 as done |
| The handler triggers itself | subscribe to the narrowest event (`...update.status`, not `...update`); return early when the row already has the value the handler would write; keep what the handler writes in another table than the one it listens to |
| A file event per chunk | return early until `chunksTotal == chunksUploaded` |
| A lost event | a schedule that sweeps for rows still in the old state |
| Two schedule runs at once | make each step safe to repeat; claim a job by updating its status and skip jobs already claimed |

Test it by sending the same event twice with `FunctionTester.event(...)` and
asserting that the fake holds one row.

## Log without secrets

Appwrite does not log request and response bodies; only what the function
logs is kept, for a limited time ("Execution details" and "Log retention",
`docs/products/functions/executions`). So logs must carry what debugging
needs, and nothing that must stay private.

<!-- app-names: logFailure -->
```dart
/// Logs what failed without the response body, which may hold user data.
void logFailure(RouteRequest req, String what, AppwriteException e) =>
    req.error(what, {'code': e.code, 'type': e.type});
```

| Log | Never log |
|---|---|
| ids: the execution id, the row id, `req.userId` | `x-appwrite-key`, `x-appwrite-user-jwt`, `authorization`, `cookie`, a shared secret or signature header |
| the route pattern (`logRequests: true` does it) | the raw header getters: `apiKey`, `userJwt`, `authorization`, `cookie`, `customHeaders`, `headers.all`, `value(name)`, `req.header(name)` |
| `ctx.req` or `ctx.req.headers` itself: `toString()` and `toMap()` keep the names and print `***` for the secrets above and every custom header | a URL or query string that may carry a token |
| counts, durations, statuses, a failure's `code` and `type` | request and response bodies, emails, phone numbers, tokens of other services |
| the name of a variable that is missing | the value of any variable |

- Masking covers only what the context prints for you. A value read from a
  header, the body or a variable is raw: decide before logging it.
- `FunctionRouter(logRequests: true)` gives one line per execution with the
  pattern, the status and the time; add ids with `req.log`.
- An unhandled exception is logged with its text and stack trace. Do not put
  a secret or user data in an exception message.
- A test can assert what was logged: `response.logs` and `response.errors`.

## Not supported / limits

- None of these helpers is in the packages: copy what the function needs.
- No rate limiting: a function keeps no state between executions that all
  instances share. Count in a table, or limit in front of the function.
- Do not count on work after the answer: finish
  (`await`) everything before the handler returns.
- Signature schemes other than `sha256=<hex>` over the body are yours to
  write from the provider's documentation.

## See also

- errors-and-middleware.md: `requireUser`, `requireSecret`, `beforeSend`,
  `attributes`.
- routing.md: `req.jsonMap`, `req.bytes`, `onSchedule`, `onEvent`.
- context.md: the headers and variables the helpers read.
- testing.md: fakes of `dart_appwrite` services; schedules and events.
- deploy.md: `execute`, `scopes`, `timeout`, secret variables.
- with-appwrite-typed.md: `clients(request)` and `caller` in a generated
  function replace the client helpers here.
