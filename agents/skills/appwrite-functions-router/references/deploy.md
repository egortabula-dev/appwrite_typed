# Deploy a function

What the server needs to build and run a Dart function written with the
router: the runtime, the entrypoint, the build command, dependencies it can
resolve, and the settings code cannot express (who may execute it, the key's
scopes, the schedule, the events, the variables). Read this before handing a
function to the user for deployment, or when a deployed function fails to
build or behaves differently from its tests. Everything here changes the
user's Appwrite project: propose the command, and run it only when the user
says so.

## Contents

- Before anything touches the server
- Choose the runtime
- Entrypoint and build command
- Dependencies the server can resolve
  - Work against a local checkout: `pubspec_overrides.yaml`
  - `pubspec.lock` for the upload
- Settings that are not code
- Variables and secrets
- `appwrite.config.json` with the Appwrite CLI
- Run it locally with the Appwrite CLI
- Deploy a function that appwrite_typed generated
- When the deployed function misbehaves
- Not supported / limits
- See also

## Before anything touches the server

Commands that write to the project: creating or updating a function,
uploading a deployment (`appwrite push functions`, `appwrite functions
create-deployment`), creating or updating variables, changing `execute`,
scopes, schedule or events, `awgen deploy`. Before each, tell the user which
project (endpoint and project id), which function, and what will change, and
wait for a yes. Reading (`appwrite functions get`, `list-runtimes`) uses
their credentials too: ask once per session.

Never print, store or commit a key or a secret variable's value. Check that
a variable is present with `[ -n "$ADMIN_SECRET" ] && echo set`, not by
printing it.

When you cannot or may not deploy, finish with a short list for the user:
runtime, entrypoint, build command, variables to set (names only), schedule,
events, `execute`, scopes.

## Choose the runtime

Appwrite ships Dart runtimes by version: `dart-3.0`, `dart-3.1`, `dart-3.3`,
`dart-3.5`, `dart-3.8`, `dart-3.10`, `dart-3.11` (an instance may offer
others; `appwrite functions list-runtimes` lists them). The router and the
context need Dart 3.8, so:

- The runtime must be `dart-3.8` or newer. The appwrite_typed tooling
  defaults to `dart-3.11`, the runtime the router was checked on.
- The function's `environment: sdk:` lower bound must not exceed the
  runtime's Dart: with `sdk: ^3.10.0` a `dart-3.8` build fails at
  `dart pub get`.
- Dependencies resolve on the runtime's SDK, dev dependencies included, so
  pin versions whose own floor fits it.

## Entrypoint and build command

| Setting | Value for a router function |
|---|---|
| Entrypoint | `lib/main.dart` |
| Build command | `dart pub get` |
| Root directory | the function package (the folder with `pubspec.yaml`) |

`lib/main.dart` defines `Future<dynamic> main(dynamic context)`. Appwrite
runs it with the raw context and sends what it returns, which
`router.handle(context)` provides.

Upload the package without `.dart_tool/`, `build/` and
`pubspec_overrides.yaml`. Upload a `pubspec.lock` resolved from git (below),
so the server resolves the same versions as your tests.

## Dependencies the server can resolve

The server builds only what is uploaded and runs the build command
(`dart pub get`) there:

- A `path:` dependency that points outside the uploaded folder cannot be
  resolved. Take the packages from git, pinned:

```yaml
dependencies:
  appwrite_functions_router:
    git:
      url: https://github.com/egortabula-dev/appwrite_typed.git
      path: packages/appwrite_functions_router
      ref: <commit SHA>   # or a tag; never a branch
```

- **Pin `ref:` to a commit SHA** (the full 40 characters from `git rev-parse
  HEAD` of the commit you tested against), or to a tag once the repository
  has release tags (it has none yet). A branch such as `main` moves: each
  build without a lock takes whatever it points to then, so two deployments
  of the same code can run different router versions.
- **The build needs `git`** to fetch a git dependency. Whether the Dart
  runtime images of the user's Appwrite include it was not checked; the
  first build tells (`dart pub get` fails on the git dependency in the
  build log). If it is missing, vendor the packages instead: copy `lib/` and
  `pubspec.yaml` of `appwrite_functions_context` and
  `appwrite_functions_router` into `vendor/<package>/` inside the function
  folder and depend with `path: vendor/appwrite_functions_router`. The
  router's own `path: ../appwrite_functions_context` then resolves inside
  the upload. That is how the router's live test deploys
  (`packages/appwrite_functions_router/test/live/router_live_test.dart`).
- The router's own dependency on the context is a relative path inside the
  same repository; pub resolves it from the same git checkout, so the git
  dependency above is enough.
- A private git repository or package registry needs credentials in the
  build; that is the user's setup.

### Work against a local checkout: `pubspec_overrides.yaml`

For local work, add a `pubspec_overrides.yaml` beside `pubspec.yaml` and
leave it out of the upload. Override **both** packages, with paths to your
checkout of appwrite_typed (absolute paths work; relative ones are relative
to the function folder):

```yaml
dependency_overrides:
  appwrite_functions_router:
    path: <path to your checkout>/packages/appwrite_functions_router
  appwrite_functions_context:
    path: <path to your checkout>/packages/appwrite_functions_context
```

Overriding the router alone works only while `pubspec.yaml` does not list
the context: once the function depends on `appwrite_functions_context` from
git as well (for a direct import), pub refuses with "appwrite_functions_router
from path depends on appwrite_functions_context from path and ... depends on
appwrite_functions_context from git". Overriding both always resolves.

### `pubspec.lock` for the upload

While the overrides file is there, every `dart pub get` writes `source: path`
and your local paths into `pubspec.lock`. Such a lock is wrong for the
upload. Checked locally with pub of Dart 3.12 (the runtime's own pub may
word its messages differently; the build log shows what it did):

- `dart pub get` on the server (the build command) does not fail on it: it
  sees that the lock does not fit `pubspec.yaml`, resolves those packages
  again from git, and keeps every other package at its locked version. The
  build works, but the lock no longer pins the router, so only `ref:` does.
- `dart pub get --enforce-lockfile` refuses it ("Unable to satisfy
  `pubspec.yaml` using `pubspec.lock`"), so do not use that build command
  with a path-resolved lock.

To upload a lock resolved from git, resolve in a copy without the overrides
file and upload that copy:

```bash
# from the folder that holds the function
rsync -a --exclude .dart_tool --exclude build --exclude pubspec_overrides.yaml \
  orders_function/ ../upload/orders_function/
(cd ../upload/orders_function && dart pub get)   # the lock now says source: git
```

Or move the overrides file aside, run `dart pub get`, commit that
`pubspec.lock`, and put the file back (the next local `dart pub get`
rewrites the lock to paths again, so commit before it). Without any lock
the server resolves from `pubspec.yaml` alone, which is acceptable when
`ref:` is a SHA and the other constraints are tight, but dev and
transitive dependencies may differ from your tests.

## Settings that are not code

| Setting | What it decides | In code |
|---|---|---|
| `execute` | who may call the function at all: `any`, `guests`, `users`, `user:<id>`, `team:<id>`, `label:<name>`, ... Empty: only API keys and the console | `requireUser`, `requireSecret` decide per route on top |
| `scopes` | what the dynamic key `x-appwrite-key` may do | `headers.apiKey` |
| `schedule` (cron) / interval | when scheduled executions start | `onSchedule` |
| `events` | which events start it: `users.*.create`, `tablesdb.*.tables.orders.rows.*.create` | `onEvent` with the same patterns |
| `timeout` | seconds an execution may run. A synchronous call is cut off sooner whatever this says: 30 seconds through the executions API, 60 through a domain | deadlines on outbound calls; see recipes.md, "Long work and timeouts" |
| `logging` | whether logs are kept | `req.log`, `logRequests` |
| variables | `ADMIN_SECRET`, `REGION`, ... | `ctx.env.variable(...)` |

A daily schedule is a cron such as `0 3 * * *` (03:00 every day) set on the
function. A handler added with `onSchedule` without a schedule on the
server never runs, and a schedule without `onSchedule` is answered 404
`trigger_not_handled` in every scheduled execution. The same holds for
events. When you add either in code, tell the user the matching setting.

If browsers call the function's own domain, the executions there are not
authenticated: Appwrite treats the caller as a guest, `execute` needs `any`,
and `requireUser` refuses them. Use a secret, a signature or a JWT you
verify instead; see recipes.md, "Know the caller".

These facts are from `https://appwrite.io/docs/products/functions/execute`
("Execution modes", "Schedule", "Permissions"). A schedule is either a cron
expression (`schedule`) or a number of minutes (`interval`), not both.

## Variables and secrets

- Variables are set on the function (console, CLI, or `awgen deploy` for a
  generated function). Appwrite applies changed variables only with a new
  deployment, so redeploy after changing them.
- A project can also have variables shared by all its functions; a function
  variable with the same key wins. Do not name a variable `APPWRITE_...`:
  Appwrite's own variables take precedence
  (`https://appwrite.io/docs/products/functions/environment-variables`).
- Mark a secret variable as secret where the server allows it, so the
  console and the API no longer show it. That cannot be undone: to change
  the value, delete the variable and create it again.
- A secret read once at start (`buildRouter(adminSecret: ...)`) and guarded
  by `requireSecret` fails every execution while it is unset: that is the
  signal to set it, not a bug to work around.

## `appwrite.config.json` with the Appwrite CLI

The Appwrite CLI keeps a project's functions in `appwrite.config.json` (older
CLIs: `appwrite.json`), pushed with `appwrite push functions`. An entry for a
router function looks like this (keys as the CLI writes them; let
`appwrite init functions` or `appwrite pull functions` create the file, then
edit):

```json
{
  "projectId": "<PROJECT_ID>",
  "endpoint": "https://<REGION>.cloud.appwrite.io/v1",
  "functions": [
    {
      "$id": "orders",
      "name": "orders",
      "runtime": "dart-3.11",
      "path": "functions/orders_function",
      "entrypoint": "lib/main.dart",
      "commands": "dart pub get",
      "execute": ["users"],
      "events": ["users.*.create"],
      "schedule": "0 3 * * *",
      "timeout": 15,
      "enabled": true,
      "logging": true,
      "ignore": [".dart_tool", "build", "pubspec_overrides.yaml"],
      "scopes": [],
      "vars": []
    }
  ]
}
```

- Do not put secret values in `vars` of a committed file; set them in the
  console or with the CLI from the user's environment.
- `appwrite push functions` uploads and builds. Ask first (see the top of
  this file).

## Run it locally with the Appwrite CLI

`appwrite run functions --function-id orders` builds and runs the function
in Docker on `http://localhost:3000`, with the headers a deployed function
gets, and reloads on change. `--user-id <id>` impersonates a user (it sets
`x-appwrite-user-id` and a fresh `x-appwrite-user-jwt`); `--with-variables`
pulls the production variables, which is a reason to avoid it when they hold
secrets. It needs Docker, a logged-in CLI and the project file, so it reads
the user's project: ask before running it. Permissions, events, the cron
and timeouts do not apply there
(`https://appwrite.io/docs/products/functions/develop-locally`), so it shows
how routes answer, not who may call them. For most work, `FunctionTester`
(testing.md) is faster and touches nothing.

## Deploy a function that appwrite_typed generated

A function package generated from an `appwrite_typed.yaml` is deployed with
`awgen deploy`, which reads runtime, `execute`, schedule, events, scopes and
variables from the spec. Do not hand-write `appwrite.config.json` for it. See
the appwrite-typed skill: `../../appwrite-typed/references/functions.md`
(«Deploy: `awgen deploy`») and with-appwrite-typed.md.

## When the deployed function misbehaves

| Symptom | Likely cause |
|---|---|
| Build fails at `dart pub get` | `path:` dependency outside the upload; SDK lower bound above the runtime; unpinned git ref moved; `git` missing in the build image (vendor the packages); `--enforce-lockfile` with a lock written under `pubspec_overrides.yaml` |
| Every execution fails before routing | a top-level initialiser throws: `requireSecret('')` because the variable is unset, a bad route pattern |
| 404 `route_not_found` for a call that works in tests | the caller's path differs: `path` left out of `createExecution` means `/`; a segment is spelled or cased differently; the caller added a prefix |
| 404 `trigger_not_handled` on schedule or event | no `onSchedule`, or no `onEvent` pattern matching the event name in the execution's errors |
| Handler never runs on schedule or event | the schedule or subscription is not set on the function |
| 401 from `requireUser` for a signed-in user | called through the function's domain, or with a key instead of a session |
| Writes report success and do nothing | `apiEndpoint` is `http://` behind a redirecting proxy (see context.md) |
| Execution `failed` with a normal body | the function answered 500 or above; read its errors |
| A call ends with a timeout though the function's `timeout` is longer | a synchronous call is cut off at 30 seconds (60 on a domain); see recipes.md, "Long work and timeouts" |
| An event handler runs again and again | it changes the resource it listens to; see recipes.md, "Handlers that are safe to run twice" |
| The caller gets no body from an `async` execution, schedule or event | Appwrite does not store those answers; write results to a table |
| A browser reports a CORS error on the function's domain | no CORS headers or no preflight answer; see recipes.md, "Answer browsers: CORS" |

## Not supported / limits

- These packages do not deploy anything: they have no CLI.
- Function settings (execute, scopes, schedule, events, timeout) cannot be
  set from the function's code.
- A runtime older than `dart-3.8` cannot load the packages.
- The email trigger of Appwrite Cloud is not modelled; see context.md.

## See also

- context.md: `ctx.env`, the dynamic key, `apiEndpoint`.
- routing.md: `onSchedule`, `onEvent` and event patterns.
- errors-and-middleware.md: `requireSecret`, `requireUser`, `beforeSend`.
- recipes.md: callers on a domain, CORS, webhooks, timeouts.
- testing.md: run the function without a server.
- with-appwrite-typed.md and the appwrite-typed skill: `awgen deploy`.
