# The execution context

`appwrite_functions_context` wraps the raw `context` of an Appwrite Dart
function into `AppwriteContext`: the request (`ctx.req`), its headers, the
response builders (`ctx.res`), the variables (`ctx.env`) and a logger bound
to the execution. Read this when you write a function without the router,
read a header or variable inside a route (`req.context`), or need to know
what Appwrite sends with an execution. The router re-exports everything here.

## Contents

- Wrap the raw context: `AppwriteContext.handle`
- Read the request
- Read the `x-appwrite-*` headers
- Read any other header
- Tell the triggers apart
- Answer with `ctx.res`
- Read variables: `ctx.env`
- Log
- A complete function without the router
- Not supported / limits
- See also

## Wrap the raw context: `AppwriteContext.handle`

```dart
import 'package:appwrite_functions_context/appwrite_functions_context.dart';

Future<dynamic> main(dynamic context) =>
    AppwriteContext.handle(context, (ctx) async {
      ctx.log('Processing');
      return ctx.res.ok({'done': true});
    });
```

- `AppwriteContext.handle<T>(context, handler)` builds the typed context once
  and runs `handler` in a zone bound to this execution. Return what a
  `ctx.res` builder returns; Appwrite sends it.
- With the router you do not call it: `router.handle(context)` does. Inside a
  route, the same object is `req.context`.
- `AppwriteContext.initialize`, `AppwriteLogger.initialize`, `awLog` and
  `awLogError` are deprecated: they share one process-wide logger, and the
  Dart runtime serves several executions in one process at once, so a long
  execution's lines end up in another execution or are lost. Replace them
  with `handle`, `ctx.log` and `ctx.logger`.

## Read the request

`ctx.req` is an `AppwriteRequest`:

| Member | Type | Notes |
|---|---|---|
| `method` | `HttpMethod` | `get`, `post`, `put`, `patch`, `delete`, `options`, `head`; `get` for an unknown method |
| `methodName` | `String` | as it arrived, upper case: `PROPFIND` |
| `path` | `String` | percent-encoded, as the caller sent it: `/items/a%2Fb` |
| `query` | `Map<String, dynamic>` | parsed query string |
| `queryString` | `String` | raw: `limit=12&offset=50` |
| `url` / `urlString` | `Uri` / `String` | full URL |
| `scheme` | `HttpScheme` | `http` or `https` (`https` when unknown) |
| `host` / `port` | `String` / `int` | |
| `bodyText` | `String` | empty when there is no body or it is not UTF-8 |
| `bodyJson` | `Map<String, dynamic>` | empty map when the body is not a JSON object |
| `bodyBinary` | `Uint8List` | raw bytes |
| `hasBodyText`, `hasBodyJson`, `hasBodyBinary`, `hasQuery` | `bool` | emptiness checks |
| `headers` | `AppwriteHeaders` | next sections |

`bodyJson` cannot tell "not JSON" from "an object without the field". When
the difference matters, decode `bodyText` yourself, or use the router's
`req.json` / `req.jsonMap`, which answer 400 for a body that is not JSON.

```dart
final limit = int.tryParse('${ctx.req.query['limit'] ?? ''}') ?? 20;
if (ctx.req.method != HttpMethod.post) {
  return ctx.res.methodNotAllowed(['POST']);
}
```

`HttpMethodExtension.tryParse(name)` gives null for a method `HttpMethod`
does not know; `.value` gives the upper-case name back.

## Read the `x-appwrite-*` headers

`ctx.req.headers` is an `AppwriteHeaders`. Appwrite fills these headers
itself; the executions API refuses a call that sends any `x-appwrite-*`
header (400 `general_argument_invalid`), so a caller cannot fake them that
way.

| Header | Member | Type | When empty |
|---|---|---|---|
| `x-appwrite-trigger` | `trigger` / `triggerName` | `AppwriteTrigger` / `String` | `http` / `''` |
| `x-appwrite-event` | `event` | `String?` | null unless an event started it |
| `x-appwrite-key` | `apiKey` | `String` | `''` |
| `x-appwrite-user-id` | `userId` | `String?` | null when nobody signed in |
| `x-appwrite-user-jwt` | `userJwt` | `String?` | null without a user session |
| `x-appwrite-execution-id` | `executionId` | `String` | `''` (always for an email) |
| `x-appwrite-client-ip` | `clientIp` | `String` | `''` |
| `x-appwrite-country-code` | `countryCode` | `String?` | null |
| `x-appwrite-continent-code` | `continentCode` | `String?` | null |
| `x-appwrite-continent-eu` | `isInEU` | `bool` | false |
| `x-appwrite-email-id` | `emailId` | `String?` | null unless an email |
| `x-appwrite-email-recipient` | `emailRecipient` | `String?` | null unless an email |
| `x-appwrite-email-domain` | `emailDomain` | `String?` | null unless an email |

Shortcuts: `isHttpTrigger`, `isScheduleTrigger`, `isEventTrigger`,
`isEmailTrigger`, `hasUser`, `hasUserJwt`, `hasEvent`.

- **`apiKey`** is the dynamic key Appwrite issues for this execution, with
  the scopes set on the function, valid only while it runs. Use it to build a
  `dart_appwrite` client instead of storing a key in a variable. Appwrite
  sends it to every execution whoever called, so it says nothing about the
  caller: never use it to authorise.
- **`userJwt`** lets a server SDK act as the caller, with their permissions.
  Treat it as a password: never log it.
- Building the client from either: recipes.md, "Call Appwrite from the
  function".
- **`userId`** is what `requireUser` and `req.userId` read.

Standard headers have fields too: `authorization`, `contentType`,
`contentLength` (0 when absent), `accept`, `host`, `cookie`, `cacheControl`,
`forwarded`, `userAgent`, `referer`, `origin`, with `hasAuthorization` and
`hasContentType`.

## Read any other header

```dart
final key = ctx.req.headers.value('Idempotency-Key'); // any case; null if absent
final every = ctx.req.headers.all;                    // every header, lowercase names
final custom = ctx.req.headers.customHeaders;         // all but the typed ones above
```

In a route, `req.header('Idempotency-Key')` is the same as `value`.

`toString()`, `toMap()`, `asMap` and `asMapNonNull` of `ctx.req` and
`ctx.req.headers` mask secrets: every header name is kept, but the values of
`x-appwrite-key`, `x-appwrite-user-jwt`, `authorization`, `cookie` and every
custom header print as `***` (`AppwriteHeaders.redacted`), and the request
leaves the body out. So `ctx.log(ctx.req)` is safe. The raw values stay
where code reads them: `apiKey`, `userJwt`, `authorization`, `cookie`,
`customHeaders`, `all`, `value(name)`, `req.header(name)`. Never log those,
and never log the URL or query when a caller may put a token there.

## Tell the triggers apart

`AppwriteTrigger` has `http`, `schedule`, `event`, `email` and `unknown`.

- **http**: a call through the executions API, the SDKs or the function's
  domain. Method, path, headers and body are the caller's.
- **schedule**: the function's cron or interval. Arrives as `POST /` with no
  body.
- **event**: an Appwrite event the function subscribes to, such as
  `users.u1.create`. Arrives as `POST /`; `event` holds the event name and the
  body is the resource the event is about (the user, the row, the file) as
  JSON.
- **email**: an email that arrived at one of the function's addresses, on
  Appwrite Cloud with the function's email trigger on. Arrives as `POST /`
  with a `multipart/form-data` body (a part `email` with the email as JSON,
  a part per attachment) and the `x-appwrite-email-*` headers; no
  execution id, client IP or geography. Anyone can send one: untrusted
  input. Details: routing.md, "Handle email: `onEmail`".
- **unknown**: a value of `x-appwrite-trigger` the package does not know;
  `triggerName` has it. It is never read as `http`. A missing header reads
  as `http`.

A schedule, an event and an email have no caller: `userId` and `userJwt` are null, and
nobody receives the answer (Appwrite runs them asynchronously and does not
store response bodies; `https://appwrite.io/docs/products/functions/execute`).
The status still marks the execution `completed` or `failed`.

Without the router, branch on `ctx.req.headers.trigger` first, because a
schedule, an event and an email look like a `POST /` call otherwise. The
router does this for you (`onSchedule`, `onEvent`, `onEmail`; see
routing.md).

## Answer with `ctx.res`

Each builder returns the value `main` must return (`AppwriteResponseResult`,
a `dynamic`). Inside the router, return `RouteResponse` instead; these are
for functions without it.

| Builder | Status | Body |
|---|---|---|
| `json(data, {statusCode = 200, headers})` | 200 | any JSON value; `content-type: application/json` unless `headers` sets one |
| `text(body, {statusCode = 200, headers})` | 200 | plain text |
| `html(body, {statusCode = 200})` | 200 | `text/html` |
| `binary(bytes, {statusCode = 200, headers})` | 200 | raw bytes; set the content type |
| `redirect(url, {statusCode = 302, headers})` | 302 | none, `location` header |
| `empty({headers})` | 204 | none |
| `stream(parts, {statusCode = 200, headers})` | 200 | a `Stream<List<int>>`, each part as it comes |
| `events(events, {statusCode = 200, headers})` | 200 | a `Stream<ServerEvent>` as `text/event-stream` |
| `send(body: ..., statusCode: ..., headers: ...)` | 200 | text |
| `downloadFile(bytes, filename, {mimeType})` | 200 | attachment |
| `downloadJSON(map, filename)` | 200 | JSON attachment |

Named builders send a JSON body of a fixed shape:

| Builder | Status | Body |
|---|---|---|
| `ok(map)` / `created(map)` | 200 / 201 | the map |
| `accepted([map])` | 202 | the map, or `{"message": "Accepted"}` |
| `noContent()` | 204 | none |
| `success(message, {data, statusCode})` | 200 | `{"success": true, "message", "data"}` |
| `badRequest(message, {details})` | 400 | `{"error": "Bad Request", "message", "details"}` |
| `unauthorized([message])` | 401 | `{"error": "Unauthorized", "message"}` |
| `forbidden([message])` | 403 | `{"error": "Forbidden", "message"}` |
| `notFound([resource])` | 404 | `{"error": "Not Found", "message": "<resource> not found"}` |
| `methodNotAllowed([allowed])` | 405 | `{"error": "Method Not Allowed", "message"}`; no `Allow` header |
| `conflict(message)` | 409 | `{"error": "Conflict", "message"}` |
| `unprocessableEntity(message, {errors})` | 422 | `{"error", "message", "errors"}` |
| `validationError(fieldErrors, {message})` | 422 | `{"error": "Validation Error", "message", "errors"}` |
| `tooManyRequests({message, retryAfter})` | 429 | `{"error", "message", "retryAfter"}`; no `Retry-After` header |
| `internalError({message, data})` | 500 | `{"error", "message", "data"}` |
| `serviceUnavailable({message, retryAfter})` | 503 | `{"error", "message", "retryAfter"}` |

These bodies (`{"error": ..., "message": ...}`) differ from the router's
refusals (`{"type": ..., "message": ...}`). Do not mix the two styles in one
function: a client would have to read both.

An answer of 500 or above marks the execution `failed` in Appwrite, but its
status and body still reach the caller.

## Read variables: `ctx.env`

`ctx.env` is an `AppwriteEnvironment`. The variables Appwrite injects:

| Member | Variable |
|---|---|
| `apiEndpoint` | `APPWRITE_FUNCTION_API_ENDPOINT` |
| `projectId` | `APPWRITE_FUNCTION_PROJECT_ID` |
| `functionId` / `functionName` | `APPWRITE_FUNCTION_ID` / `APPWRITE_FUNCTION_NAME` |
| `deployment` | `APPWRITE_FUNCTION_DEPLOYMENT` |
| `runtimeName` / `runtimeVersion` | `APPWRITE_FUNCTION_RUNTIME_NAME` / `APPWRITE_FUNCTION_RUNTIME_VERSION` |
| `region` / `appwriteVersion` | `APPWRITE_REGION` / `APPWRITE_VERSION` |
| `apiKey` | `APPWRITE_FUNCTION_API_KEY`, `String?`; documented as available at build time only: at run time use `headers.apiKey` |

Each is `''` when not set. Any other variable Appwrite injects
(`APPWRITE_FUNCTION_MEMORY`, the `APPWRITE_VCS_...` ones) reads with
`variable(...)`. The variables you set on the function:

```dart
final region = ctx.env.variable('REPORTS_REGION') ?? 'eu'; // null when unset or empty
final secret = ctx.env.variable('ADMIN_SECRET');
if (secret == null) {
  ctx.error('ADMIN_SECRET is not set'); // the name, never a value
  return ctx.res.internalError();
}
```

- `variable(key)` reads any variable, the function's own and the project's
  shared ones alike; an empty value reads as not set.
- `ctx.env` reads the process environment on the server. Outside a context,
  `const AppwriteEnvironment()` reads the same, which is how `main.dart` can
  pass a secret to `buildRouter` once. In tests, `FunctionTester(main,
  environment: {...})` replaces what `ctx.env` reads, but not what
  `const AppwriteEnvironment()` reads (see testing.md).
- `toMap()` / `toString()` mask `apiKey`, but they do not include your own
  variables; log a variable's name, never its value.
- `apiEndpoint` carries the scheme the instance is configured with. A
  self-hosted Appwrite with HTTPS not forced gives `http://`; a proxy answers
  301 and an HTTP client that follows it turns a `DELETE` into a `GET`, so
  deletions "succeed" and do nothing. Check this first when writes silently
  do nothing.

## Log

```dart
ctx.log('Processing', {'accountId': accountId}); // second line pretty-printed
ctx.error('Could not clear tokens', error);
```

- Lines go to the execution's logs and errors in the console, never to the
  caller.
- `ctx.logger` is the `AppwriteLogger` of this execution. Services that log
  take one in their constructor, so their lines stay with the execution that
  called them:

<!-- app-names: AccountService purge -->
```dart
class AccountService {
  AccountService(this._logger);

  final AppwriteLogger _logger;

  Future<void> purge(String accountId) async {
    _logger.log('Purging', {'accountId': accountId});
  }
}

// In the handler:
await AccountService(ctx.logger).purge(accountId);
```

- `AppwriteLogger.prettyPrint` (static, default true) indents maps and lists.
- In a route, `req.log` and `req.error` are the same as `ctx.log` and
  `ctx.error`.

## A complete function without the router

For a function with one action, the router may be more than you need:

```dart
import 'package:appwrite_functions_context/appwrite_functions_context.dart';

Future<dynamic> main(dynamic context) =>
    AppwriteContext.handle(context, (ctx) async {
      final headers = ctx.req.headers;
      if (headers.isScheduleTrigger) {
        ctx.log('Nightly run ${headers.executionId}');
        return ctx.res.empty();
      }
      if (ctx.req.method != HttpMethod.post) {
        return ctx.res.methodNotAllowed(['POST']);
      }
      final accountId = ctx.req.bodyJson['accountId'];
      if (accountId is! String || accountId.isEmpty) {
        return ctx.res.badRequest('accountId is required');
      }
      final region = ctx.env.variable('REGION') ?? 'eu';
      ctx.log('Deleting account', {'accountId': accountId, 'region': region});
      return ctx.res.ok({'deleted': accountId});
    });
```

Its pubspec lists `appwrite_functions_context` (same git URL, `path:
packages/appwrite_functions_context`). Once it has a second path or a
second trigger, move to the router.

## Not supported / limits

- **Other triggers.** `AppwriteTrigger` knows `http`, `schedule`, `event`
  and `email`; any other value is `unknown` (see "Tell the triggers apart"),
  which the router always answers 404.
- **No multipart parsing**, an email's body included. Read `bodyBinary` and
  parse it yourself.
- **Parts of a streamed answer** reach the caller as they come only on the
  function's domain; the executions API gives the whole body at the end.
- `methodNotAllowed` and `tooManyRequests` put no `Allow` / `Retry-After`
  header; pass headers to `json(...)` when a client needs them (the router's
  405 does send `Allow`).
- `FakeRuntimeContext` is internal: tests go through `FunctionTester`.
- `AppwriteContext` has no public constructor: build it with `handle`.

## See also

- routing.md: the router on top of this context; `req.context`.
- errors-and-middleware.md: refusals with `RouteError` instead of the
  `ctx.res` error builders.
- testing.md: `FunctionTester`.
- recipes.md: `dart_appwrite` clients from `apiKey` and `userJwt`, logging
  without secrets.
- deploy.md: variables and scopes on the server.
- Package README: `packages/appwrite_functions_context/README.md`.
