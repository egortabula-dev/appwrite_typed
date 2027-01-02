# Changelog

## [3.5.0](https://github.com/egortabula-dev/appwrite_typed/compare/v3.4.0...v3.5.0) (2027-01-02)


### Features

* an interrupted file upload goes on with the same id ([261ffd3](https://github.com/egortabula-dev/appwrite_typed/commit/261ffd3fb11ad04e49eaf55044f07ffdd17cd2dd))
* filter files by folder and name the folders of a bucket in the spec ([8d41a61](https://github.com/egortabula-dev/appwrite_typed/commit/8d41a619c1ec5f0a81fea76bf52b4fc65a7797cb))
* **gen:** check says what a schema change breaks ([45f1c0e](https://github.com/egortabula-dev/appwrite_typed/commit/45f1c0e901bb2bc0ea5c4277163a802d026ffddf))
* **gen:** check the values of a write before it is sent ([f9d7aad](https://github.com/egortabula-dev/appwrite_typed/commit/f9d7aad21eedcb81f759111b3ff54ff60513c8d0))
* **gen:** find the SDK calls of an application with awgen audit ([eb1deac](https://github.com/egortabula-dev/appwrite_typed/commit/eb1deac00220f0c9c065798d1c57c91e12e8f44a))
* **gen:** take the schema from the config file of the Appwrite CLI ([b6148cf](https://github.com/egortabula-dev/appwrite_typed/commit/b6148cfe6aa93b3677b08a3419874ac23055f1cb))
* **gen:** take the spec as JSON next to YAML ([188cfd6](https://github.com/egortabula-dev/appwrite_typed/commit/188cfd6de0efac27c7a920b13ee7bef5848d37b6))
* **gen:** write a README into every generated package ([5c62e70](https://github.com/egortabula-dev/appwrite_typed/commit/5c62e70edd7c5b6a214e7a99bb345a20071c0bba))
* lists that follow a table by themselves, `live` and `liveQueries` ([e0d4ef0](https://github.com/egortabula-dev/appwrite_typed/commit/e0d4ef0f359abd627380a8d25cc13519c04ba250))


### Bug Fixes

* an interrupted upload goes on in a browser too ([d89e8e2](https://github.com/egortabula-dev/appwrite_typed/commit/d89e8e2897ac80a341c08aa54c15e0d507c8571c))

## [3.4.0](https://github.com/egortabula-dev/appwrite_typed/compare/v3.3.0...v3.4.0) (2027-01-02)


### Features

* **core:** let LineObserver keep expected failures out of the error log ([7e13cd6](https://github.com/egortabula-dev/appwrite_typed/commit/7e13cd66ee376ddcd65fae4bd0f3d941a1b52e55))
* **gen:** a list of a struct can be required ([8ca1b6b](https://github.com/egortabula-dev/appwrite_typed/commit/8ca1b6bddb9eb1197e8c8f8c1d595bb30dff4540))
* **gen:** create a row together with its new related rows ([40b0d97](https://github.com/egortabula-dev/appwrite_typed/commit/40b0d9793f43d941657fd4e9abbb124d14476bf2))
* **gen:** describe functions once, next to the packages that call them ([51fe1f0](https://github.com/egortabula-dev/appwrite_typed/commit/51fe1f03bd5b21362da81993aecd229a44af8bea))
* **gen:** generate from the schema what the snapshot does not have yet ([738ddc8](https://github.com/egortabula-dev/appwrite_typed/commit/738ddc8e64023ca986b460cf04b2c8d7d5331a8b))


### Bug Fixes

* **gen:** an own enum with @MappableEnum builds ([eee19ea](https://github.com/egortabula-dev/appwrite_typed/commit/eee19ea3cb172c2c975d8c7f763317c8bbd71bde))

## [3.3.0](https://github.com/egortabula-dev/appwrite_typed/compare/v3.2.0...v3.3.0) (2027-01-02)


### Features

* build an update from the difference between two rows with changesTo ([808ad30](https://github.com/egortabula-dev/appwrite_typed/commit/808ad30843901ca8936795bdffc29d17f3440011))
* **gen:** constants of the server in project.dart, a default database in the clients ([dd1b857](https://github.com/egortabula-dev/appwrite_typed/commit/dd1b857b250d3bf3fa7ecd0c3bb91c3f7eddab09))
* **gen:** give routes of functions a typed query string ([698e016](https://github.com/egortabula-dev/appwrite_typed/commit/698e0167286c900e3d3ccb618df7d593198e24ac))
* **gen:** read a column as the application's own enum ([5ba4b55](https://github.com/egortabula-dev/appwrite_typed/commit/5ba4b5589c1786c9edbd6c5b9dfbec1483cc5a1a))
* **gen:** read the dates of a related row, warn about a relationship without columns ([aa76c87](https://github.com/egortabula-dev/appwrite_typed/commit/aa76c873c2c2d36d372f57f6ec9062ebaadd51d4))
* **gen:** register the values mocktail needs for any ([f7dab88](https://github.com/egortabula-dev/appwrite_typed/commit/f7dab88b078d620e8219cb2e11087d98699d964f))
* **gen:** tell how a run of an async route has ended ([91e0d0b](https://github.com/egortabula-dev/appwrite_typed/commit/91e0d0bbce643a02f69c1eed25bb1f278c94a8db))
* give every failure a kind and say whether a write may have been applied ([2c223a5](https://github.com/egortabula-dev/appwrite_typed/commit/2c223a521758e3152d1285e6226666ed7e392ff0))
* read by long lists of values, find a column by its key ([f3282bb](https://github.com/egortabula-dev/appwrite_typed/commit/f3282bb9a74755400fed562994f379310658f562))
* **server:** find users by exact fields and by their OAuth account ([5002347](https://github.com/egortabula-dev/appwrite_typed/commit/5002347f80b90c5fe4d629dd679ce5416b0186f1))
* **server:** keep rows and files in memory for tests ([851fa83](https://github.com/egortabula-dev/appwrite_typed/commit/851fa83b34c75313e59751aedaff489e79b82ce0))
* take the links of emails apart from their address, silence long generated lines ([083cecb](https://github.com/egortabula-dev/appwrite_typed/commit/083cecbc2f8df16506e91a39c63363828beb08eb))


### Bug Fixes

* **gen:** change the settings of a function only once its new code is built ([f1e8833](https://github.com/egortabula-dev/appwrite_typed/commit/f1e8833d5c9eb92f6c64ed6aea6d9ac54e044f80))
* **gen:** keep no time limit field in a client that never uses it ([71a07a8](https://github.com/egortabula-dev/appwrite_typed/commit/71a07a8ce179cd9a176026600ef271662129a61a))

## [3.2.0](https://github.com/egortabula-dev/appwrite_typed/compare/v3.1.0...v3.2.0) (2027-01-01)


### Features

* **gen:** let a function that only the server starts have no routes ([570bc01](https://github.com/egortabula-dev/appwrite_typed/commit/570bc0133c0ff6a348163c64ef4045baaef9f35e))


### Bug Fixes

* **gen:** do not export fpdart from a function package without clients ([5ae6bcd](https://github.com/egortabula-dev/appwrite_typed/commit/5ae6bcd475d1d4365fb145630a70ca252238f698))
* **gen:** keep generate --check clean after flutter pub get on Flutter 3.50 ([af69d74](https://github.com/egortabula-dev/appwrite_typed/commit/af69d74790d2620effb17e0265f881bbbedff148))

## [3.1.0](https://github.com/egortabula-dev/appwrite_typed/compare/v3.0.0...v3.1.0) (2027-01-01)


### Features

* **gen:** bring the server to the schema of the spec with `awgen apply` ([394137e](https://github.com/egortabula-dev/appwrite_typed/commit/394137ea02055a340053cafee934c4c3cbe598ee))
* **gen:** complete tables, columns and relationships in the editor ([32cf298](https://github.com/egortabula-dev/appwrite_typed/commit/32cf2980582f44e15aea72dd56d3d938af59df13))
* **gen:** create vector databases, collections and indexes from the spec ([0a76b52](https://github.com/egortabula-dev/appwrite_typed/commit/0a76b5257c5052b4ed1ce5197268c8bbae9be249))
* **gen:** go back to an earlier deployment and delete functions gone from the spec ([9bfaa91](https://github.com/egortabula-dev/appwrite_typed/commit/9bfaa916213203755649ef354665c1c8754360c4))
* **gen:** pin awgen in the spec, build with FVM and add awgen doctor ([ebeab82](https://github.com/egortabula-dev/appwrite_typed/commit/ebeab8257e5e649fe29e8a120cd73e269e07a999))
* **gen:** set the usage monitors of a project from the spec ([f6d3cfd](https://github.com/egortabula-dev/appwrite_typed/commit/f6d3cfda9a230bf1209d15070edf7155b7412fbb))
* **gen:** set up the project from the spec with awgen apply ([8b9aecd](https://github.com/egortabula-dev/appwrite_typed/commit/8b9aecdc6748c6a08dbd1babf0248467a979e9bb))
* **gen:** write and build only what changed, and watch the spec ([d496dad](https://github.com/egortabula-dev/appwrite_typed/commit/d496dadbd6fef2b0be88f06a41d73b5316a7ced0))


### Bug Fixes

* **gen:** do not call the repository private when pub cannot get a package ([19efc8a](https://github.com/egortabula-dev/appwrite_typed/commit/19efc8ab7b7aec794318acdca9772943e6b87bd7))
* **gen:** go on with check and apply --dry-run when a variable of the settings is not set ([7983696](https://github.com/egortabula-dev/appwrite_typed/commit/79836969cce07c135d91250679999d5625705665))
* **gen:** keep a table of the schema that is not applied yet ([1f65b30](https://github.com/egortabula-dev/appwrite_typed/commit/1f65b30ac4f8d0ed0f35187754a46e35a365a500))
* **gen:** leave vector collections no package names out of the first schema ([7983696](https://github.com/egortabula-dev/appwrite_typed/commit/79836969cce07c135d91250679999d5625705665))
* **gen:** let an entry of the settings be for one environment alone ([7983696](https://github.com/egortabula-dev/appwrite_typed/commit/79836969cce07c135d91250679999d5625705665))
* **gen:** name awgen apply for what the schema has and the server does not yet ([7983696](https://github.com/egortabula-dev/appwrite_typed/commit/79836969cce07c135d91250679999d5625705665))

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
