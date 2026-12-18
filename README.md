# Appwrite Typed

Typed Dart and Flutter packages for projects on [Appwrite](https://appwrite.io):
clients generated from a declarative spec and the schema of the server, cloud
functions with typed requests and responses, and a server SDK in the same
style. What is written by hand on every Appwrite project is generated, typed
so that a mistake does not compile.

> Not affiliated with or endorsed by Appwrite.

## Packages

| Package | What it is | Usable alone |
|---|---|---|
| [`appwrite_typed`](packages/appwrite_typed) | Core of the generated Flutter clients: typed filters, errors, realtime, auth | — |
| [`appwrite_typed_gen`](packages/appwrite_typed_gen) | The generator and its CLI, `awgen`: client packages and the packages of cloud functions, from one spec | — |
| [`appwrite_functions_context`](packages/appwrite_functions_context) | Typed context of an Appwrite cloud function, with no dependencies | yes |
| [`appwrite_functions_router`](packages/appwrite_functions_router) | Router for cloud functions: routes, typed refusals, middleware, guards, schedules and events | yes |
| [`appwrite_typed_server`](packages/appwrite_typed_server) | The core on the server, on `dart_appwrite`: tables, users, files, messaging, teams, videos | — |
| [`appwrite_typed_core`](packages/appwrite_typed_core) | What the two cores share; no Appwrite SDK | — |

None of them is on pub.dev yet.

## Documentation

The full documentation of `appwrite_typed` and the generator is in
[packages/appwrite_typed/README.md](packages/appwrite_typed/README.md), in
Russian. It is the source of truth about what is supported until the
documentation site is published.

Examples, each with its spec, schema snapshot and generated package, are in
[`examples/`](examples).

## Repository

```
packages/        Dart packages
examples/        example projects and live tests
agents/skills/   skills for AI coding agents
```

How to work in this repository — for people and agents — is in
[AGENTS.md](AGENTS.md).

## License

[MIT](LICENSE)
