# Changelog

## [3.0.0](https://github.com/egortabula-dev/appwrite_typed/compare/v2.7.2...v3.0.0) (2026-12-18)


### ⚠ BREAKING CHANGES

* **vectors:** `WriteVectorException` has a new case, `WriteVectorTooMany`, and `DeleteVectorException` a new case, `DeleteVectorRejected` (a filter the server refuses); exhaustive switches over them need a branch. Reads of VectorsDB need Appwrite 2.8.
* EmailSignInChallenge, PhoneSignInChallenge and RecoveryChallenge have tokenId instead of userId; signInWithCustomToken takes tokenId (a String) instead of userId; specs and snapshots must say appwrite: "2.8"; generated packages need the cores 3.x.

### Features

* **appwrite_functions_router:** guard a route by a username and password ([55ec0e9](https://github.com/egortabula-dev/appwrite_typed/commit/55ec0e99599e77c727e683329dedcc191d359f0e))
* **gen:** describe a route that answers in parts and read it as a stream ([e06bccd](https://github.com/egortabula-dev/appwrite_typed/commit/e06bccdc51afea21c15d69ad71a23de328636b8b))
* **gen:** give a function clients of the functions it calls and of its database schema ([8f6397d](https://github.com/egortabula-dev/appwrite_typed/commit/8f6397d565eda91337d7f0e4c64a6c39a50e4ced))
* **gen:** know the OAuth providers and key scopes of SDK 29 and 32 ([4db6b44](https://github.com/egortabula-dev/appwrite_typed/commit/4db6b44abddb9227cd832adae11e1c52c5660efe))
* join tables in named queries and aggregates, and compute the rare aggregates ([0b438d8](https://github.com/egortabula-dev/appwrite_typed/commit/0b438d8cc14f2fb7210fc6893db641beaf540be1))
* move to Appwrite 2.8, sign in by token id, and version by semver ([41d96d2](https://github.com/egortabula-dev/appwrite_typed/commit/41d96d2febbd323538a51ec141a960990d26b4ba))
* play videos of Appwrite 2.8 with a typed VideosClient ([9038dbe](https://github.com/egortabula-dev/appwrite_typed/commit/9038dbe1685d88f9d5ac3e7ce79953fbf704f783))
* receive pushes of Appwrite itself over MQTT ([37fed03](https://github.com/egortabula-dev/appwrite_typed/commit/37fed0302424ecf5f12e5fb3c4e9e32950ae8c47))
* **server:** make videos and order their renditions with a key ([d633c3e](https://github.com/egortabula-dev/appwrite_typed/commit/d633c3ed1cf3a15abb8d84d8e66e40f054e3813f))
* **server:** read rows of any table and delete rows of tables with relationships ([df0d3d5](https://github.com/egortabula-dev/appwrite_typed/commit/df0d3d5d5fe1c40ded58b0b59708f66b1479dedf))
* switch between accounts signed in on one device ([f6b8a8d](https://github.com/egortabula-dev/appwrite_typed/commit/f6b8a8d3c0c10053e280c23081ee2f5c6dd91ee8))
* **vectors:** write and delete many VectorsDB documents on the server, read by POST ([9d6138a](https://github.com/egortabula-dev/appwrite_typed/commit/9d6138a6f5ee96967a29f801fb900edbe0ffcf8e))


### Bug Fixes

* **gen:** deploy functions that call functions on Appwrite 2.8 ([a6f07ec](https://github.com/egortabula-dev/appwrite_typed/commit/a6f07ec07f0938ddf4fcefaa9d9a94353928731d))
* round the time of a scheduled execution up to a whole minute ([d5938ea](https://github.com/egortabula-dev/appwrite_typed/commit/d5938ea86455c2df283cbc096fb445a8adb996f8))
* **server:** tell a model the server does not run apart on Appwrite 2.8 ([aa2f54e](https://github.com/egortabula-dev/appwrite_typed/commit/aa2f54e941fa413897adc368dd1ef6dee587139e))
* tell the last MFA factor apart and delete waiting scheduled messages on Appwrite 2.8 ([7c0b393](https://github.com/egortabula-dev/appwrite_typed/commit/7c0b393176d2126024abc072579e7e42d8f10ee0))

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
