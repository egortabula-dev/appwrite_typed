# appwrite_functions_context

[![style: lints][lints_badge]][lints_link]
[![Dart][dart_badge]][dart_link]
[![License: MIT][license_badge]][license_link]

> Appwrite hands your function an untyped `context`. This package hands you
> back a typed one.

A zero-dependency wrapper around the Appwrite Cloud Functions context: the
request, its headers, the response builders, and the environment — all typed,
all discoverable by autocompletion instead of by documentation.

## Contents

- [Overview](#overview)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Request](#request)
- [Headers](#headers)
- [Response](#response)
- [Environment](#environment)
- [Logging](#logging)
- [Testing](#testing)

## Overview

An Appwrite function receives one dynamic object and returns whatever it
likes. That is flexible and unhelpful: `context.req.bodyJson` might be a map
or might not exist, `context.req.headers['x-appwrite-key']` is a string typed
by hope, and the only way to learn what else is in there is to read
Appwrite's source.

This package resolves that object once, at the top of the handler, into
typed pieces:

- `AppwriteRequest` — body in three forms, method, URL parts, query
- `AppwriteHeaders` — the `x-appwrite-*` headers by name, not by string key
- `AppwriteResponse` — response builders, including the common HTTP statuses
- `AppwriteEnvironment` — the `APPWRITE_*` variables the runtime injects
- `ctx.log` / `ctx.error` — logging that stays with its own execution when
  requests run concurrently

It adds no dependencies. It is loaded by every function you write, so it has
no right to bring anything with it.

## Installation

```yaml
dependencies:
  appwrite_functions_context:
    git:
      url: https://github.com/egortabula-dev/appwrite_typed.git
      path: packages/appwrite_functions_context
```

Requires Dart 3.8 or newer, which covers every Appwrite runtime from
`dart-3.8` up.

## Quick start

```dart
import 'package:appwrite_functions_context/appwrite_functions_context.dart';

Future<dynamic> main(dynamic context) =>
    AppwriteContext.handle(context, (ctx) async {
      if (ctx.req.method != HttpMethod.post) {
        return ctx.res.methodNotAllowed(['POST']);
      }

      final accountId = ctx.req.bodyJson['accountId'];
      if (accountId is! String || accountId.isEmpty) {
        return ctx.res.badRequest('accountId is required');
      }

      ctx.log('Deleting account $accountId');

      return ctx.res.ok({'deleted': accountId});
    });
```

`AppwriteContext.initialize(context)` still works but is deprecated: it
routes logging through a process-wide logger, which mixes up executions
that run at the same time. See [Logging](#logging).

## Request

`ctx.req` — everything that arrived.

| Member | Type | Description |
|--------|------|-------------|
| `bodyText` | `String` | Raw body, empty when there is none |
| `bodyJson` | `Map<String, dynamic>` | Parsed body, empty map when it is not a JSON object |
| `bodyBinary` | `Uint8List` | Raw bytes, for uploads |
| `headers` | `AppwriteHeaders` | See below |
| `method` | `HttpMethod` | `get`, `post`, `put`, `patch`, `delete`, `options`, `head`; `get` for an unknown method |
| `methodName` | `String` | The method as it arrived, upper case, e.g. `PROPFIND` |
| `scheme` | `HttpScheme` | `http` or `https` |
| `url` | `Uri` | Full request URL |
| `host` / `port` / `path` | `String` / `int` / `String` | URL parts |
| `query` | `Map<String, dynamic>` | Parsed query string |
| `queryString` | `String` | Raw query string |
| `hasBodyText` / `hasBodyJson` / `hasBodyBinary` / `hasQuery` | `bool` | Emptiness checks |

Parsing the body from `bodyText` rather than `bodyJson` is worth doing when
you need to tell "not JSON" from "JSON without the field" — the two are
different mistakes, and the caller deserves to know which one it made.

The runtime's `context.req.raw`, a `shelf` request, has no counterpart here.
The runtime reads the whole body, 20 MB at most, before it calls the
function, so `raw` gives neither a stream of an upload nor a larger one:
`bodyBinary` is the same bytes.

## Headers

`ctx.req.headers` — the Appwrite-specific headers, typed.

| Member | Type | Description |
|--------|------|-------------|
| `trigger` | `AppwriteTrigger` | `http`, `schedule`, `event`, `email`, or `unknown` for a value the package does not know (never `http`) |
| `triggerName` | `String` | `x-appwrite-trigger` as it was sent |
| `event` | `String?` | Event name when the trigger is an event |
| `emailId` / `emailRecipient` / `emailDomain` | `String?` | The delivery id, the function's address and its domain, when the trigger is an email |
| `apiKey` | `String` | The dynamic key Appwrite issues for this execution |
| `userId` | `String?` | Caller's user id, when a user is attached |
| `userJwt` | `String?` | Caller's JWT, when one was sent |
| `executionId` | `String` | This execution's id, for correlating logs; empty for an email, which Appwrite sends without one |
| `clientIp` | `String` | Caller's address |
| `countryCode` / `continentCode` / `isInEU` | `String?` / `String?` / `bool` | Geography, as Appwrite resolved it |
| `contentType` / `contentLength` / `accept` / `authorization` | | Standard HTTP headers |
| `all` | `Map<String, String>` | Every header, by lowercase name |
| `value(name)` | `String?` | Any header, whatever its case |

The `apiKey` is worth knowing about: Appwrite issues a key scoped to what the
function declared, alive only for this execution. Use it instead of storing
a key in a variable.

Printing the request or its headers is safe: `toString()`, `toMap()`,
`asMap` and `asMapNonNull` of `ctx.req` and `ctx.req.headers` keep every
header name but print `***` for the values of `x-appwrite-key`,
`x-appwrite-user-jwt`, `authorization`, `cookie` and every custom header,
and leave the body out. The fields (`apiKey`, `userJwt`, `authorization`,
`cookie`, `customHeaders`), `all` and `value(name)` return the raw values,
so never log those.

```dart
ctx.log(ctx.req.headers);
// {"trigger": "http", "userId": "u1", "apiKey": "***",
//  "authorization": "***", "customHeaders": {"x-function-secret": "***"}, ...}
```

## Response

`ctx.res` — builders. The generic ones:

| Method | Status | Description |
|--------|--------|-------------|
| `json(data, {statusCode, headers})` | 200 | Any JSON value: an object, a list, a scalar |
| `text(body, {statusCode, headers})` | 200 | Plain text |
| `html(body, {statusCode})` | 200 | HTML |
| `binary(bytes, {statusCode, headers})` | 200 | Raw bytes |
| `redirect(url, {statusCode, headers})` | 302 | Redirect |
| `empty({headers})` | 204 | No content |
| `stream(parts, {statusCode, headers})` | 200 | A `Stream<List<int>>`, each part as it comes |
| `events(events, {statusCode, headers})` | 200 | A `Stream<ServerEvent>` as `text/event-stream` |

### An answer in parts

```dart
return ctx.res.events(
  words.map((word) => ServerEvent(jsonEncode(word))),
);
```

Appwrite 2.8 passes the parts on as they come only to a caller on the
domain of the function, for 60 seconds at most; the executions API gives the
whole body at the end. An error of the stream before its first part is a
500; after it the answer breaks off, and the caller sees no status of it.
The subscription is cancelled when the caller goes away.

In tests `FunctionTester` collects the stream: `response.parts`,
`response.events`, and `response.brokeOff` when it ended with an error.

And the named ones, which say the status out loud at the call site:

| Method | Status |
|--------|--------|
| `ok(data)` | 200 |
| `created(data)` | 201 |
| `accepted([data])` | 202 |
| `noContent()` | 204 |
| `badRequest(message)` | 400 |
| `unauthorized([message])` | 401 |
| `forbidden([message])` | 403 |
| `notFound([resource])` | 404 |
| `methodNotAllowed([allowed])` | 405 |
| `conflict(message)` | 409 |
| `unprocessableEntity(...)` | 422 |
| `tooManyRequests(...)` | 429 |
| `internalError(...)` | 500 |
| `serviceUnavailable(...)` | 503 |

## Environment

`ctx.env` — the variables the runtime injects, without the string keys.

| Member | Variable |
|--------|----------|
| `apiEndpoint` | `APPWRITE_FUNCTION_API_ENDPOINT` |
| `projectId` | `APPWRITE_FUNCTION_PROJECT_ID` |
| `functionId` / `functionName` | `APPWRITE_FUNCTION_ID` / `_NAME` |
| `deployment` | `APPWRITE_FUNCTION_DEPLOYMENT` |
| `runtimeName` / `runtimeVersion` | `APPWRITE_FUNCTION_RUNTIME_NAME` / `_VERSION` |
| `region` / `appwriteVersion` | `APPWRITE_REGION` / `APPWRITE_VERSION` |

One warning learned the hard way: `apiEndpoint` carries whatever scheme the
instance is configured with. A self-hosted Appwrite with
`_APP_OPTIONS_FORCE_HTTPS=disabled` hands functions an `http://` endpoint, a
proxy in front answers `301`, and an HTTP client following that redirect
turns a `DELETE` into a `GET` — every call reports success and nothing is
deleted. If your deletions silently do nothing, look here first.

## Logging

```dart
ctx.log('Processing', {'accountId': accountId});
ctx.error('Could not clear tokens', error);
```

Both accept an optional second argument, pretty-printed next to the message.
Logging `ctx.req` or `ctx.req.headers` masks the secrets among the headers
(see [Headers](#headers)); a raw value you read yourself is not masked.

Services and repositories that log take an `AppwriteLogger`, and the handler
hands them `ctx.logger`:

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

A logger is bound to one execution, which matters because the Dart runtime
serves several executions in one process at once: an event, a scheduled run
and an HTTP call can all be in flight together. The deprecated `awLog`,
`awLogError` and `AppwriteContext.initialize` share a single process-wide
logger, so a long run that shares a container with a cron trigger sends the
rest of its log into the cron execution, or loses it. Inside
`AppwriteContext.handle` they stay bound to their execution, which is enough
to migrate step by step.

## Testing

`FunctionTester`, from `package:appwrite_functions_context/testing.dart`,
runs a function the way Appwrite runs it, with no server. It builds the
context the Dart runtime builds, calls the function's `main` with it, and
returns what the function answered and logged:

```dart
import 'package:appwrite_functions_context/testing.dart';
import 'package:test/test.dart';

import 'package:delete_account/main.dart' as function;

void main() {
  const tester = FunctionTester(function.main);

  test('deletes an account', () async {
    final response = await tester.post(
      '/',
      json: {'accountId': 'a1'},
      userId: 'u1',
    );

    expect(response.status, 200);
    expect(response.json, {'deleted': 'a1'});
    expect(response.logs, ['Deleting account a1']);
  });
}
```

- `get`, `post`, `put`, `patch` and `delete` send a request; `request` takes
  the method as a value, and `send` takes it by name, even one `HttpMethod`
  does not know.
- A body is `json:`, `text:` or `bytes:` (not on `get` and `delete`);
  `headers:`, `query:`, `userId:` and `userJwt:` fill in the rest. `request`
  and `send` also take `trigger:` and `event:`. The path is given percent-encoded, as it
  arrives, and may carry a query string.
- `schedule()` and `event('users.u1.create', payload: {...})` run the
  function as a schedule or an event does: a POST to `/` with the trigger
  headers.
- `email({'id': 'd1', 'subject': ...}, attachments: {'attachment-0': bytes})`
  runs it as an email that arrives on Appwrite Cloud does: a POST to `/`
  with the trigger `email`, the `x-appwrite-email-*` headers, and a
  `multipart/form-data` body with the email as JSON in the part `email`
  and a part per attachment.
- A trigger `AppwriteTrigger` does not know is sent as a header:
  `post('/', headers: {'x-appwrite-trigger': 'webhook'})`.
- The answer has `status`, `headers`, `bytes`, `text`, `json`, and the lines
  written with `ctx.log` and `ctx.error` as `logs` and `errors`.

What the function throws reaches the test as it is.

<!-- Badge references -->
[lints_badge]: https://img.shields.io/badge/style-lints-40C4FF.svg
[lints_link]: https://pub.dev/packages/lints
[dart_badge]: https://img.shields.io/badge/Dart-%3E%3D3.8-0175C2?logo=dart
[dart_link]: https://dart.dev
[license_badge]: https://img.shields.io/badge/license-MIT-blue.svg
[license_link]: https://opensource.org/licenses/MIT
