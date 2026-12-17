# Changelog

## [2.7.2](https://github.com/egortabula-dev/appwrite_typed/compare/v2.7.1...v2.7.2) (2026-12-17)


### Features

* **gen:** let a route answer with one of several statuses of success ([b018927](https://github.com/egortabula-dev/appwrite_typed/commit/b01892791af029e49db70579a07860c3612e7838))
* **server:** read the links of relationship columns in listTables ([7223d6c](https://github.com/egortabula-dev/appwrite_typed/commit/7223d6cd08a0837434e61edb746747da0727b175))


### Bug Fixes

* **gen:** subscribe functions to row events of databases of either type ([25628ef](https://github.com/egortabula-dev/appwrite_typed/commit/25628ef7323bb513dd78ad85150e659864bf86e6))

## 2.7.1 (2026-12-17)

### Generator and spec
- Function routes: `output: redirect` with `status`, `input: raw` (any body with its content type), an optional last path segment `$name?`, and `cors` for the function.
- Function `events:` for tables in `uses.tables`: typed handlers `on<Model>Created/Updated/Deleted`, both event prefixes, subscriptions set on deploy.
- A table of one row: `row: global`.
- `generate --only`, `readOnly` for users and teams, messaging without topics on the server, snake_case push kinds, a `// dart format off` header in generated files, and other generator fixes.

### Runtime
- An id no row can have is now `NotFound`, not `Unexpected`.
- `AuthAccount.passwordUpdatedAt` and `accessedAt`.
- `FunctionResponse.headers` and `location`.
- Function packages re-export fpdart, `ID`, `Permission` and `Role`.
- New in appwrite_typed_server: `DatabaseSchemaClient` lists the tables of a database with their columns and deletes the rows of any table by queries.
- Router 0.4.2: `RouteRequest.form`.

All checked with unit tests and, where the server decides, live on Appwrite 2.7.3. Details: [#73](https://github.com/egortabula-dev/appwrite_typed/pull/73).

## 2.7.0

First release of the 2.7 line.
