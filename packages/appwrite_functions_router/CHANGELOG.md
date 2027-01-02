# Changelog

## [0.5.1](https://github.com/egortabula-dev/appwrite_typed/compare/appwrite_functions_router-v0.5.0...appwrite_functions_router-v0.5.1) (2027-01-02)


### Features

* **core:** let LineObserver keep expected failures out of the error log ([7e13cd6](https://github.com/egortabula-dev/appwrite_typed/commit/7e13cd66ee376ddcd65fae4bd0f3d941a1b52e55))


### Documentation

* **router:** link the note on expected failures to its section ([f92590d](https://github.com/egortabula-dev/appwrite_typed/commit/f92590dc6d9faaaa6f3f948bb020724a44138f52))

## [0.5.0](https://github.com/egortabula-dev/appwrite_typed/compare/appwrite_functions_router-v0.4.2...appwrite_functions_router-v0.5.0) (2026-12-18)


### Features

* **appwrite_functions_router:** answer in parts with RouteResponse.stream and .events ([0816d7a](https://github.com/egortabula-dev/appwrite_typed/commit/0816d7a88c7ac532138b05ade649090c5c1cea0d))
* **appwrite_functions_router:** guard a route by a username and password ([55ec0e9](https://github.com/egortabula-dev/appwrite_typed/commit/55ec0e99599e77c727e683329dedcc191d359f0e))

## 0.4.2 (2026-12-17)

- `RouteRequest.form`: the fields of an `application/x-www-form-urlencoded`
  body.

## 0.4.1 (2026-12-10)

- Needs `appwrite_functions_context` 0.7.0.
- `onEmail` handles the emails that arrive at the function's addresses on
  Appwrite Cloud. An email without `onEmail`, and an execution started by a
  trigger the router does not know, is answered 404 `trigger_not_handled`
  and logged with `ctx.error`; before, both were routed by path as HTTP.
- `RouteRequest.userJwt` and `RouteRequest.executionId`.

## 0.4.0 (2026-12-10)

- `RouteRequest.log` and `RouteRequest.error` write to the log and the
  errors of their own execution: `request.log('...')` instead of
  `request.context.log('...')`.

## 0.3.0 (2026-12-09)

- Needs `appwrite_functions_context` 0.6.0: functions read their variables
  through `ctx.env.variable(key)`, and tests give them with
  `FunctionTester(main, environment: {...})`.

## 0.2.0 (2026-12-08)

- `package:appwrite_functions_router/testing.dart` exports `FunctionTester`
  and the rest of `package:appwrite_functions_context/testing.dart`, so a
  function that depends on the router alone can be tested.

## 0.1.0 (2026-12-07)

First release.

- `FunctionRouter`: routes by method and path, with `:name` parameters,
  404 and 405 with `Allow`.
- `RouteRequest` with a JSON body that answers 400 when malformed, headers,
  query, the caller and the trigger; `RouteResponse` as a value.
- `RouteError` for typed refusals; any other exception is logged and
  answered 500 without detail.
- Middleware with `use`, per route, `onRequest` and `onResponse`.
- Guards `requireUser` and `requireSecret`.
- `group` and `mount`, for prefixes and API versions.
- `onSchedule` and `onEvent`, with event patterns that match the events
  they begin; a trigger with no handler is a 404, never routed by path.
- `beforeSend` hooks run on every answer, refusals included.
- One log line per execution with `logRequests`.
