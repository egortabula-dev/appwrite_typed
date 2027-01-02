# Testing a function

`FunctionTester` runs a function the way Appwrite runs it, with no server: it
builds the context the Dart runtime builds, calls the entry point, and returns
the answer with the lines the function logged. Read this when you write or fix
tests of a function built on the router or on the context alone, need to test
a schedule or an event, give a test its variables, or fake a service.

## Contents

- Set up
- Test a route
- What `TestResponse` holds
- Send any request
- Test a schedule, an event and an email
- Test guards and refusals
- Give the function its variables
- Fake what the function calls
  - A fake `TablesDB`
- Test logic without a request
- Test a function without the router
- Run the loop
- Not supported / limits
- See also

## Set up

```yaml
dev_dependencies:
  lints: ^6.0.0
  test: ^1.25.0
```

```dart
import 'package:appwrite_functions_router/appwrite_functions_router.dart';
import 'package:appwrite_functions_router/testing.dart'; // FunctionTester, TestResponse
import 'package:orders_function/router.dart';
import 'package:test/test.dart';
```

<!-- app-names: InMemoryOrderStore buildRouter OrderNotFound -->

`package:appwrite_functions_router/testing.dart` re-exports
`package:appwrite_functions_context/testing.dart`, so a function that
depends on the router alone needs nothing else. Tests run with `dart test`.

## Test a route

Build the router with test values and hand its `handle` to the tester. A new
router per test keeps state from leaking between tests:

```dart
void main() {
  late InMemoryOrderStore store;
  late FunctionTester tester;

  setUp(() {
    store = InMemoryOrderStore();
    tester = FunctionTester(
      buildRouter(adminSecret: 'test-secret', store: store).handle,
    );
  });

  test('creates an order', () async {
    final response = await tester.post(
      '/orders',
      json: {'item': 'tea', 'quantity': 2},
    );

    expect(response.status, 201);
    expect(response.json, {'id': 'o1', 'item': 'tea', 'quantity': 2});
    expect(response.logs.first, 'Created order o1');
  });

  test('answers 404 for an unknown order', () async {
    final response = await tester.get('/orders/o9');

    expect(response.status, 404);
    expect(response.json, {'type': 'order_not_found', 'message': 'No order o9.'});
  });
}
```

`FunctionTester(main)` also works: it tests the real `lib/main.dart`, with
what it builds from the process environment. Prefer the router built with
test values; keep one smoke test of `main` if `main` does more than
`router.handle`.

## What `TestResponse` holds

| Member | Type | Notes |
|---|---|---|
| `status` | `int` | |
| `headers` | `Map<String, String>` | lowercase names |
| `bytes` | `Uint8List` | the body as sent |
| `text` | `String` | UTF-8 |
| `json` | `Object?` | decoded; throws `FormatException` when the body is not JSON |
| `parts` | `List<Uint8List>` | the parts of a streamed answer, in order |
| `events` | `List<ServerEvent>` | the events of a `text/event-stream` body |
| `brokeOff` | `bool` | a stream failed after its first part |
| `logs` | `List<String>` | lines of `ctx.log` / `req.log`, in order; a `data` argument is its own line |
| `errors` | `List<String>` | lines of `ctx.error` / `req.error`, unhandled exceptions, 5xx refusals |

With `logRequests: true`, the last line of `logs` is the request line
(`POST /orders → 201 in 3 ms`); assert with `first`, `contains` or
`startsWith` rather than the whole list, since the time varies.

## Send any request

| Call | Body | Other named arguments |
|---|---|---|
| `get(path, ...)` | none | `headers`, `query`, `userId`, `userJwt` |
| `delete(path, ...)` | none (no body arguments) | same |
| `post(path, ...)`, `put(path, ...)`, `patch(path, ...)` | `json:` or `text:` or `bytes:` (one at most) | same |
| `request(HttpMethod.head, path, ...)`, `request(HttpMethod.options, path, ...)` | as `post` | also `trigger`, `event` |
| `request(HttpMethod, path, ...)` | as `post` | also `trigger`, `event` |
| `send('PROPFIND', path, ...)` | as `post` | a method by name, even unknown |
| `schedule()` | none | runs as the schedule |
| `event(name, {payload})` | `payload` as JSON | runs as the event |

There are no `head` or `options` shortcuts: send those methods with
`request(HttpMethod.head, '/orders')` and `request(HttpMethod.options,
'/orders', headers: {...})` (a CORS preflight, for example). A `DELETE`
with a body also goes through `request(HttpMethod.delete, path, json: ...)`.

- `path` is as it arrives, percent-encoded, and may carry a query string:
  `tester.get('/orders/a%2Fb?limit=10')`. `query:` adds to it.
- `json:` sets `content-type: application/json`; `text:` and `bytes:` send no
  content type unless you pass one in `headers`.
- `userId:` stands for a signed-in caller (`x-appwrite-user-id`); `userJwt:`
  for their token. Without them the request is anonymous.
- Every request carries `x-appwrite-key: test-key`,
  `x-appwrite-execution-id: test-execution` and
  `x-appwrite-client-ip: 127.0.0.1`.
- Sending two bodies throws `ArgumentError`.

## Test a schedule, an event and an email

```dart
test('the schedule purges', () async {
  await store.create(item: 'tea', quantity: 1);

  final response = await tester.schedule();

  expect(response.status, 204);
  expect(response.logs.first, 'Purged 1 orders');
});

test('a created user is welcomed', () async {
  final response = await tester.event('users.u1.create', payload: {r'$id': 'u1'});

  expect(response.status, 204);
  expect(response.logs.first, 'Welcome u1');
});

test('an event nobody handles is 404 and an error line', () async {
  final response = await tester.event('users.u1.delete');

  expect(response.status, 404);
  expect(response.json, containsPair('type', 'trigger_not_handled'));
  expect(response.errors, ['No onEvent handler matches the event.']);
});
```

<!-- app-names: create -->

- `schedule()` and `event()` send `POST /` with the trigger headers, as
  Appwrite does; the router never routes them by path.
- Give `event()` a `payload` shaped like the real resource (`$id` and the
  fields the handler reads). Without one there is no body, and a handler that
  reads `req.jsonMap` answers 400.
- Test the full event name Appwrite sends (`users.u1.create`,
  `tablesdb.main.tables.orders.rows.r1.create`), not the pattern: the point
  is to prove the pattern matches.
- Send an event twice when the handler writes: the second run must change
  nothing (recipes.md, "Handlers that are safe to run twice").
- `email(json, attachments: {...}, recipient: ...)` sends what Appwrite
  Cloud sends for an email: `POST /`, `x-appwrite-trigger: email`, the
  `x-appwrite-email-*` headers (the id is the JSON's `id`), no execution id,
  and a `multipart/form-data` body with the part `email` (the JSON) and one
  part per attachment, named by its key:

  <!-- app-names: pdfBytes -->
  ```dart
  final response = await tester.email(
    {
      'id': 'd1',
      'messageId': '<m1@example.net>',
      'from': 'Walter <walter@example.net>',
      'subject': 'Order 1042',
      'text': 'It did not arrive.',
      'attachments': [
        {'id': 'attachment-0', 'name': 'receipt.pdf', 'size': pdfBytes.length},
      ],
    },
    attachments: {'attachment-0': pdfBytes},
    recipient: 'support@orders-myproject.appwrite.email',
  );
  ```
- A trigger the packages do not know goes as a header:
  `tester.post('/', headers: {'x-appwrite-trigger': 'webhook'})` is answered
  404 `trigger_not_handled`.

## Test guards and refusals

```dart
test('admin routes need the secret', () async {
  expect((await tester.post('/admin/purge')).status, 401);
  expect(
    (await tester.post('/admin/purge', headers: {'x-function-secret': 'wrong'})).status,
    403,
  );
  expect(
    (await tester.post('/admin/purge', headers: {'x-function-secret': 'test-secret'})).status,
    200,
  );
});

test('an empty secret fails when the router is built', () {
  expect(() => buildRouter(adminSecret: '', store: store), throwsArgumentError);
});

test('GET /me needs a signed-in caller', () async {
  expect((await tester.get('/me')).status, 401);
  expect((await tester.get('/me', userId: 'u1')).json, {'userId': 'u1'});
});

test('a refusal is a value', () {
  final response = OrderNotFound('o1').toResponse();
  expect(response.status, 404);
  expect(response.body, {'type': 'order_not_found', 'message': 'No order o1.'});
});
```

For an unhandled exception assert the 500 body and that `response.errors`
names it (`contains(startsWith('Unhandled error in GET /x'))`): it proves the
caller learns nothing and the log has the cause.

## Give the function its variables

`FunctionTester(entryPoint, environment: {...})` replaces what `ctx.env` and
`req.context.env` read, for every request of that tester:

```dart
const tester = FunctionTester(main, environment: {'REGION': 'us'});
```

It does not change `Platform.environment` or a `const AppwriteEnvironment()`
read outside a context, such as a top-level router in `main.dart` reading a
secret once. That is the reason to build the router from arguments
(`buildRouter(adminSecret: ...)`) and test that, instead of testing `main`.

Never put a real secret in a test. Use obvious fakes (`test-secret`).

## Fake what the function calls

Hand the router interfaces, not concrete clients, and give tests an in-memory
implementation:

<!-- app-names: OrderStore Order -->
```dart
abstract interface class OrderStore {
  Future<Order> create({required String item, required int quantity});
  Future<Order?> find(String id);
  Future<int> purge();
}
```

- For `dart_appwrite` services (`TablesDB`, `Users`, ...), write a fake that
  `implements` the service, overrides only the methods the routes call, and
  throws for the rest from `noSuchMethod`. Throw
  `AppwriteException(message, code, type)` from it to test how a route maps
  server failures. `mocktail` works too if the project uses it. A full
  example follows.
- Never let a unit test reach a real Appwrite server: no endpoint, no key.
  A check against a live server is a separate, opt-in test the user runs.

### A fake `TablesDB`

A function that depends on `appwrite_typed_server` does not need one written
by hand: `FakeTablesDB`, `FakeStorage` and the mixin `FakeService` of
`package:appwrite_typed_server/testing.dart` keep rows and files in memory (see
the appwrite-typed skill, references/testing.md). Without that package:

The signatures are those of `dart_appwrite` 32.0.0; copy them from the SDK
version the function depends on (`TablesDB` in
`lib/services/tables_db.dart` of the package), because an override whose
parameters differ does not compile.

<!-- app-names: FakeOrders _row updates rows markPaid -->
```dart
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;

/// Rows in memory; only the calls the routes make.
final class FakeOrders implements TablesDB {
  /// Rows by `tableId/rowId`.
  final rows = <String, Map<String, dynamic>>{};

  /// The `data` of every updateRow call, in order.
  final updates = <Map<dynamic, dynamic>?>[];

  @override
  Future<models.Row> getRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    List<String>? queries,
    String? transactionId,
  }) async {
    final data = rows['$tableId/$rowId'];
    if (data == null) {
      throw AppwriteException('Row not found', 404, 'row_not_found');
    }
    return _row(databaseId, tableId, rowId, data);
  }

  @override
  Future<models.Row> updateRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    Map<dynamic, dynamic>? data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    updates.add(data);
    final merged = {
      ...?rows['$tableId/$rowId'],
      ...?data?.cast<String, dynamic>(),
    };
    rows['$tableId/$rowId'] = merged;
    return _row(databaseId, tableId, rowId, merged);
  }

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// A row with every field the model requires.
models.Row _row(
  String databaseId,
  String tableId,
  String rowId,
  Map<String, dynamic> data,
) => models.Row(
  $id: rowId,
  $sequence: '1',
  $tableId: tableId,
  $databaseId: databaseId,
  $createdAt: '2026-01-01T00:00:00.000+00:00',
  $updatedAt: '2026-01-01T00:00:00.000+00:00',
  $permissions: const [],
  data: data,
);
```

And a test that the handler of recipes.md, "Handlers that are safe to run
twice", writes once:

```dart
test('a second payment event writes nothing', () async {
  final tables = FakeOrders()..rows['orders/o1'] = {'status': 'new'};
  final router = FunctionRouter();
  markPaid(router, (_) => tables);
  final tester = FunctionTester(router.handle);

  const event = 'tablesdb.main.tables.payments.rows.p1.create';
  await tester.event(event, payload: {r'$id': 'p1', 'orderId': 'o1'});
  await tester.event(event, payload: {r'$id': 'p1', 'orderId': 'o1'});

  expect(tables.updates, hasLength(1));
  expect(tables.updates.single, equals({'status': 'paid'}));
  expect(tables.rows['orders/o1'], containsPair('status', 'paid'));
});
```

- `models.Row` has eight required fields: `$id`, `$sequence` (a `String`),
  `$tableId`, `$databaseId`, `$createdAt`, `$updatedAt`, `$permissions` and
  `data`. `models.Row.fromMap({...})` fills missing ones with `""`, but then
  `data` is the whole map, system fields included; the constructor keeps
  `data` to the columns.
- **Compare maps by content.** `updateRow` takes `Map? data`, and Dart's `==`
  on two maps (and on records or lists holding them) compares identity:
  `{'status': 'paid'} == {'status': 'paid'}` is `false`. Recording the call
  as a record or a class with `==` and then `expect(call, (...))` fails
  although the data is right. Keep the maps and assert with
  `equals({...})` or `containsPair(key, value)`, which compare deeply.
- Build `models.User` the same way, or with `models.User.fromMap({r'$id':
  'u1'})` when the test reads only the id.

## Test logic without a request

`RouteRequest` needs an `AppwriteContext`, which has no public constructor, so
a handler cannot be called with a hand-made request. Two consequences:

- Keep the work out of the handler: a handler reads the request, calls a
  plain Dart service, and turns the result into a `RouteResponse`. Test the
  service directly, and the handler through `FunctionTester`.
- Test one middleware on a router of its own:

```dart
test('requestId adds the execution id', () async {
  final router = FunctionRouter()
    ..use(requestId())
    ..get('/', (req) => RouteResponse.text('${req.attributes['requestId']}'));

  final response = await FunctionTester(router.handle).get('/');

  expect(response.text, 'test-execution');
  expect(response.headers['x-request-id'], 'test-execution');
});
```

<!-- app-names: requestId -->

`RouteResponse` and `RouteError` are plain values: construct them and read
`status`, `body`, `headers`, `type` without any tester.

## Test a function without the router

The same tester runs a function written on `AppwriteContext.handle`:

```dart
import 'package:appwrite_functions_context/testing.dart';
import 'package:delete_account/main.dart' as function;

const tester = FunctionTester(function.main, environment: {'REGION': 'us'});

test('deletes an account', () async {
  final response = await tester.post('/', json: {'accountId': 'a1'});

  expect(response.status, 200);
  expect(response.json, {'deleted': 'a1'});
  expect(response.logs.first, 'Deleting account');
});
```

<!-- app-names: delete_account -->

The entry point must return what a `ctx.res` builder returned; anything else
makes the tester throw `StateError`. What the function throws reaches the
test as it is.

## Run the loop

```bash
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

Fix what they report and run them again until all three are clean.

| A test sees | Usual cause |
|---|---|
| 404 `route_not_found` | the path differs from the pattern: a static segment spelled or cased differently, a group or mount prefix left out, one segment too many or too few |
| 405 | the path matches, the method does not |
| 404 `trigger_not_handled` | no `onSchedule`, or no `onEvent` pattern that is the beginning of the event name sent |
| 400 from a route that reads `req.jsonMap` | no `json:` body, or a `payload`-less `event()` |
| 500 and `Unhandled error in ...` in `response.errors` | an exception that is not a `RouteError`: a wrong `req.param` name, a value `jsonEncode` cannot encode, a cast |
| `ArgumentError` before any request | the router could not be built: two routes of one shape, a bad pattern, `requireSecret('')` |

## Not supported / limits

- No fake of the raw context in the public API (`FakeRuntimeContext` is
  internal), and no constructor for `AppwriteContext` or `RouteRequest`: go
  through `FunctionTester`.
- `schedule()` and `event()` take no headers or user; use `request(...)` with
  `trigger:` and `event:` for an unusual case. `email()` takes `headers:`.
- The tester does not enforce Appwrite's rules: it lets a test send
  `x-appwrite-*` headers that the real executions API refuses, and does not
  apply the function's `execute` permission, timeout or body size limit.
- Execution status (`failed` for 5xx) is not modelled; assert the status code.

## See also

- routing.md and errors-and-middleware.md: what the answers look like.
- recipes.md: helpers written to be tested this way (`accountOf:`, a tables
  factory).
- context.md: `ctx.env`, logging.
- with-appwrite-typed.md: tests of a generated function package
  (`ReportsRoutesImpl(env: ..., clients: ...)`).
- Package READMEs «Testing»: `packages/appwrite_functions_context/README.md`,
  `packages/appwrite_functions_router/README.md`.
