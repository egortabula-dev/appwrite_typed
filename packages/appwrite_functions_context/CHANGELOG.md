# Changelog

## [0.8.0](https://github.com/egortabula-dev/appwrite_typed/compare/appwrite_functions_context-v0.7.0...appwrite_functions_context-v0.8.0) (2026-12-18)


### Features

* **appwrite_functions_context:** answer in parts with res.stream and res.events ([e364ef5](https://github.com/egortabula-dev/appwrite_typed/commit/e364ef57943e5c43a871cbd3026f33761dfc51db))
* **appwrite_functions_router:** guard a route by a username and password ([55ec0e9](https://github.com/egortabula-dev/appwrite_typed/commit/55ec0e99599e77c727e683329dedcc191d359f0e))

## 0.7.0 (2026-12-10)

- `AppwriteTrigger.email`: Appwrite Cloud executes a function when an email
  arrives at its address. `AppwriteHeaders` reads `emailId`,
  `emailRecipient` and `emailDomain`, and `isEmailTrigger`.
- A trigger the package does not know is `AppwriteTrigger.unknown`, no longer
  `http`, and `AppwriteHeaders.triggerName` keeps the value as it was sent.
  A switch over `AppwriteTrigger` needs the two new cases.
- `FunctionTester.email(...)` runs a function as an email does.

## 0.6.0 (2026-12-09)

- `AppwriteEnvironment.variable(key)` reads any variable of the function,
  such as one set in its settings; an empty one reads as not set.
- `FunctionTester(main, environment: {...})` gives `ctx.env` the variables
  of the function in place of those of the process.

## 0.5.0 (2026-12-07)

A stub context in tests must follow the runtime more closely: `ctx.res.json`
now calls the runtime's `text(body, statusCode, headers)`, and
`ctx.res.redirect` always passes headers as a third argument. Appwrite's own
runtime takes both.

- `FunctionTester` in `package:appwrite_functions_context/testing.dart` runs
  a function as Appwrite does, with no server, and returns its answer and
  logs.
- `ctx.res.json` sends any JSON value, a list or a scalar too, and takes
  headers; a `content-type` given in them is kept.
- `ctx.res.empty` and `ctx.res.redirect` take headers.
- `headers.all` holds every header by lowercase name, and `headers.value`
  reads any header whatever its case.
- `req.methodName` is the method as it arrived; `HttpMethodExtension.tryParse`
  gives null for an unknown method.
- A body that is not UTF-8 no longer breaks the context: `bodyText` is
  empty.

## 0.4.0 (2026-10-30)

<!-- Release notes generated using configuration in .github/release.yml at main -->

## What's Changed
### ✨ Features
* feat(appwrite_functions_context): add AppwriteContext.handle so logs stay with their own execution by @egortabula in https://github.com/egortabula-dev/appwrite-functions/pull/1
### 🧹 Maintenance
* ci: run release-please with GitHub release notes and PR title checks by @egortabula in https://github.com/egortabula-dev/appwrite-functions/pull/2

## New Contributors
* @egortabula made their first contribution in https://github.com/egortabula-dev/appwrite-functions/pull/1

**Full Changelog**: https://github.com/egortabula-dev/appwrite-functions/compare/v0.3.0...v0.4.0

## 0.3.0

The package moved out of the Widgy monorepo and private registry into this
repository, and was renamed from `widgy_appwrite_context`. Its history came
with it. No API changed.
