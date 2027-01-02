# The `awgen` command line

How an app developer runs the generator: which command to use for which
change, what `generate` writes and owns, its preview and CI flags, the
commands that read or write the server, environments, exit codes, the API
key, and where a generated package takes `appwrite_typed` from. Read it
before running any `awgen` command or when one fails. What to put in the spec
is in [spec.md](spec.md).

Every flag here was checked against the parser in
`packages/appwrite_typed_gen/lib/src/cli.dart`. For the full detail of the
commands that contact the server (who may run them, what each request reads,
CI job setup, failure messages), see
[server-commands.md](../../adopt-appwrite-typed/references/server-commands.md)
of the adoption skill; this file does not repeat it.

## Contents

- [Invoking it](#invoking-it)
- [Which command for which change](#which-command-for-which-change)
- [generate](#generate)
- [Where a generated package takes appwrite_typed from](#where-a-generated-package-takes-appwrite_typed-from)
- [doctor](#doctor)
- [audit](#audit)
- [init](#init)
- [pull and sync](#pull-and-sync)
  - [From the file of the Appwrite CLI](#from-the-file-of-the-appwrite-cli)
- [check](#check)
- [apply and the schema in the spec](#apply-and-the-schema-in-the-spec)
- [Settings of the project](#settings-of-the-project)
- [indexes](#indexes)
- [deploy](#deploy)
- [rollback](#rollback)
- [Environments and `pullFrom`](#environments-and-pullfrom)
- [The API key](#the-api-key)
- [Exit codes](#exit-codes)
- [In CI](#in-ci)
- [Common failures](#common-failures)
- [Not supported / limits](#not-supported--limits)
- [See also](#see-also)

## Invoking it

```bash
dart run <AWT>/packages/appwrite_typed_gen/bin/appwrite_typed_gen.dart <command> [options]
```

This works from any directory. An app can bring awgen in two more ways:

| Way | Run it | For |
|---|---|---|
| a package `tool/awgen` with `appwrite_typed_gen` by `git:` at a tag; `awgen init --tool` writes it | `cd tool/awgen && dart pub get && dart run appwrite_typed_gen <command> --spec ../../appwrite_typed.yaml` | a team and CI |
| `dart pub global activate --source git https://github.com/egortabula-dev/appwrite_typed.git --git-path packages/appwrite_typed_gen --git-ref v<version>` | `awgen <command>` | one developer |

Use whatever the app already uses, and do not install anything globally on
your own. awgen cannot be a `dev_dependency` of a Flutter app: its `analyzer`
wants another `meta` than Flutter pins. Below, `awgen` stands for any form.

The spec key `awgen: ^3.1.0` (optional, `init` writes it) says which versions
may run. Another one stops with `The spec is for awgen ^3.1.0, and this is
awgen ...`: install the version it names, do not edit the key unless the user
asks to move the project. awgen 3.0.0 does not know the key.

| Option | Commands | Meaning |
|---|---|---|
| `--spec <path>`, `-s` | all | the spec; default `appwrite_typed.yaml` or `appwrite_typed.json` in the working directory, an error when both are there |
| `--help` | all | `awgen --help` lists commands and exit codes; `awgen <command> --help` its options |
| `--version` | top level | prints generator version, Appwrite line and SDK version |

Options go after the command and each command takes only its own:
`awgen deploy --no-build` is a usage error (exit 64). Paths inside the spec
(`snapshot`, `directory`) are relative to the spec file, not the working
directory.

Commands and what they touch:

| Command | Server | Key | Writes locally |
|---|---|---|---|
| `generate` | no | no | every package's owned files (below), and the schema for the editor |
| `schema` | no | no | the schema for the editor only |
| `init` | reads | yes | a new spec, snapshot and schema for the editor; never replaces the first two |
| `pull` | reads | yes | the snapshot and the schema for the editor |
| `sync` | reads | yes | snapshot, then what `generate` writes |
| `check` | reads | yes | nothing |
| `apply` | **writes** (tables, columns, indexes, buckets, vector collections, settings of the project) | yes | the snapshot, when the server is the one it is pulled from |
| `indexes` | **writes** (creates indexes) | yes | nothing |
| `deploy` | **writes** (functions) | yes | nothing |
| `rollback` | **writes** (the active deployment of a function) | yes | nothing |
| `doctor` | reads; nothing with `--offline` | when set | nothing |
| `audit` | no | no | nothing; a draft spec with `--draft` |

Ask the user once per session before the first command that reads the
server, and every time before `apply`, `indexes`, `deploy` or `rollback`, naming the endpoint and
project and what will change.

## Which command for which change

| You changed | Run |
|---|---|
| only the spec (new query, operation, slice, relation, struct) | `generate` |
| the spec now names a table, bucket or vector collection not in the snapshot | `sync` (or `pull` then `generate`) |
| a column, table, index or enum on the server | `sync` |
| `schema` of the spec | `apply --dry-run`, show it, `apply` (asks), then `generate` |
| a new table or vector collection, with `schema` in the spec | write it in `schema` and in the package at once, `generate` (takes it from `schema` and warns), write the code; `apply` as in the row above before the code runs against a server, then `generate` |
| the server, in the console, and the spec has a `schema` | `pull --schema` (asks), then `generate` |
| `settings` of the spec | `generate --dry-run` checks what you wrote; `apply --only settings --dry-run`, show it, `apply` (asks) |
| a secret of `settings` (rotated) | set the variable, `apply --only settings --send-secrets` (asks) |
| several environments | one at a time: `apply --dry-run --env dev`, `apply --env dev`, `check --env dev`, then the same for the next |
| a deploy broke a function | `rollback --dry-run`, show it, `rollback` (asks); then fix the package |
| a query that needs an index | `indexes` (asks), then `sync`; with the table in `schema`: `apply`, then `generate` |
| a function's code or `deploy` settings | `deploy` (asks) |
| want to know what a spec edit moves | `generate --dry-run --diff` |
| want CI to catch drift | `check` (server vs snapshot) and `generate --check` (packages vs spec) |

## generate

Writes every package of the spec from the spec and the snapshot. No server,
no key. A spec with no tables, buckets or vector collections (only `auth`,
`messaging`, `functions`) needs no snapshot.

```bash
awgen generate                         # write and build
awgen generate --no-build              # write only
awgen generate --dry-run --diff        # show what would change, write nothing
awgen generate --check                 # exit 1 if packages differ from the spec (CI)
```

| Flag | Meaning |
|---|---|
| `--only <package>` | write and build only these packages, by directory name |
| `--build` / `--no-build` | default on: after writing, run, where needed, `flutter pub get` and `dart run build_runner build` in a Flutter package, `dart pub get` and `build_runner` in a `target: server` or function package. A failing step's exit code is passed on |
| `--rebuild` | build every package anew: after a change in the `appwrite_typed` packages themselves, or when a mapper file was edited or merged by hand |
| `--watch` | stay, and generate again when the spec, its files or the snapshot change; for a person at a terminal. An agent runs plain `generate` instead: this one never ends |
| `--strict` | a query without a suitable index in the snapshot is an error (nothing written), not a warning |
| `--dry-run` | list `added` / `changed` / `removed` files per package; exit 0 |
| `--check` | the same list; exit 1 when it is not empty |
| `--diff` | with `--dry-run` or `--check` only: also print the lines, in a form `git apply` accepts |

What a run owns and does:

- **The schema for the editor**, `appwrite_typed.schema.json` next to the
  spec, is written with the packages and compared by `--check`. It is one long
  line with the tables, columns and relationships of the project: commit it,
  never edit or read it. `awgen schema` writes it alone and tells which first
  line the spec lacks; `awgen schema --print` prints the schema of any spec.
- **All packages are generated first, then written.** A spec error in one
  package leaves every package untouched.
- **Only what changed is written and built.** `pub get` runs in a package
  that was never built, or whose `pubspec.yaml` or generator version changed;
  `build_runner` when a model or a type it imports changed, or a
  `*.mapper.dart` is missing. Up to four packages are built at once. Each
  ends with one line: `posts_client  2 files changed, built in 14 s` or
  `nothing changed, no build needed`. A run with nothing to do takes about
  2 s, a changed model 10-20 s, the first build of a package up to a minute
  or more: not a hang.
- **`lib/` of a client package is the generator's**: a file the spec does not
  give is deleted, so anything hand-written there is lost. The mapper of a
  changed model goes with `--no-build` and is built by the next `generate`.
  `analysis_options.yaml` is the generator's too.
- **`--only <package>`** (repeatable) writes and builds only the named
  packages, by directory name; the others are left as they are. An unknown
  name fails with the list of the spec's packages.
- **Every generated `.dart` file starts with `// dart format off`**, as the
  `*.mapper.dart` files do: `dart format --set-exit-if-changed` of the app,
  on another Dart version, leaves them alone. A file with a line the
  formatter cannot break also ignores `lines_longer_than_80_chars`.
- **Of a function package** the generator owns only `lib/main.dart`, the
  package's export file and `lib/src/generated/`; `lib/routes.dart` and
  `test/` are yours. See [functions.md](functions.md).
- **Written once, then yours:** `pubspec.yaml` (next section). `test/` is
  never touched.
- **A package removed from the spec** is not deleted, and `--check` does not
  see it. Remove its directory yourself.
- **Warnings** on stderr do not change the exit code: queries without an
  index (`Run awgen indexes to create them, then awgen sync`), and the like.
- `testing: true` in the spec adds `lib/testing.dart` with `fakeX()`
  builders ([testing.md](testing.md)).

`--dry-run` / `--check` output:

```text
$ awgen generate --check
posts_client
  changed  lib/src/posts_client.dart
  added    lib/testing.dart
```

- `removed`: a file in `lib/` (in a function package, in
  `lib/src/generated/`) that the spec no longer gives; a real run deletes it,
  hand-written or not.
- Compared: only what awgen writes itself, `lib/` and `analysis_options.yaml`.
  Not `pubspec.yaml` (listed as `added` only when missing), not
  `*.mapper.dart`. Hidden files and CRLF line endings do not matter.
- Exit 1 from `--check` means the spec or snapshot changed without
  regenerating, a generated file was edited by hand, or another awgen
  version wrote the package. Fix: `generate` and commit; move any hand edit
  into the spec.
- Colours only on a terminal; `NO_COLOR` turns them off.
- A spec error still exits 2.

**Workspace.** With `workspace: true` (top level or per package) a new
`pubspec.yaml` gets `resolution: workspace`, and an existing one must have
it; without the key it must not. The package must also be listed under
`workspace:` of the root `pubspec.yaml`. Then the root resolves dependencies,
and the version checks below are skipped for members.

## Where a generated package takes appwrite_typed from

`pubspec.yaml` is the package's, not the spec's. `generate` writes it only
when it is missing:

| Package kind | Dependencies written |
|---|---|
| Flutter (`target: flutter`) | `appwrite: 29.0.0` (exact), `appwrite_typed`, `dart_mappable`, `fpdart`, `flutter`; dev `build_runner`, `dart_mappable_builder` |
| `target: server` | `dart_appwrite: 32.0.0` (exact), `appwrite_typed_server`, `dart_mappable`, `fpdart` |
| function package | `appwrite_functions_router`, `dart_mappable` |

Nothing of this repository is on pub.dev yet, so its packages are taken from
where awgen itself comes from, and the first build works as it is:

- awgen run from a checkout: `path:` into that checkout. It holds on this
  machine only; for a package other machines or CI build, change it to `git:`
  by hand and tell the user;
- awgen installed by pub from git: `git:` with `ref: v<version of awgen>`.

```yaml
dependencies:
  appwrite_typed:
    git:
      url: https://github.com/egortabula-dev/appwrite_typed.git
      ref: v<version>
      path: packages/appwrite_typed
```

The file is then the user's: `generate` does not write it again.

A function package that `awgen deploy` uploads must use `git:`: the server
builds only what is uploaded, so `deploy` refuses `path:` dependencies
outside the function folder. Keep a local `path:` in `pubspec_overrides.yaml`,
which `deploy` does not upload.

Every run checks the existing `pubspec.yaml` and stops (exit 2) when:

- `name` differs from the package name in the spec;
- a dependency the code imports is missing (Flutter: `appwrite`,
  `appwrite_typed`, `dart_mappable`, `flutter`, `fpdart`; server:
  `appwrite_typed_server`, `dart_appwrite`, `dart_mappable`, `fpdart`;
  function: `appwrite_functions_router`, `dart_mappable`), or the model
  builders `build_runner`, `dart_mappable_builder`;
- a pub.dev version cannot fit: `appwrite` must allow the pinned SDK,
  `dart_appwrite` its pin, `appwrite_typed`/`appwrite_typed_server` a
  version of the generator's major from its own on, the router its
  constraint. A `path:`/`git:` dependency, one overridden
  in `dependency_overrides` or `pubspec_overrides.yaml`, and any dependency of
  a workspace member are not version-checked;
- `workspace: true` and `resolution: workspace` disagree.

Where a dependency comes from is not checked. `description` and `version` go
only into a new file; to get the file written again, delete it.

## doctor

Tells what is not in order with the spec, the tools, the snapshot, the
packages and the key. Changes nothing, never prints a key. Run it first when
something does not work and the cause is not clear.

| Flag | Meaning |
|---|---|
| `--env <name>`, `-e` | ask this server alone; all of `environments` when left out |
| `--offline` | ask no server |

Marks: `✓` in order, `✗` not in order (exit 1), `!` worth knowing, `-` not
looked at or not needed. Each `✗` says what to run.

For each server it says which scopes the key lacks for the commands the spec
has something for. They come from the list of keys when the key has
`keys.read`; of another key the scopes to read are tried by harmless `GET`
requests, and the ones to write cannot be told (`!`, not an error).

Its parts are Spec, Tools, Snapshot, Packages and Server. What it cannot
tell: why `pub get` failed (it does not run it; read the output of `pub get`
and [Common failures](#common-failures)), and anything of the key while
neither the spec nor `APPWRITE_ENDPOINT` names a server (`!`). Without
`--offline` it reads the server, so the rule of asking first holds; on a
machine without Flutter `cannot run flutter` is always `✗`.

The Flutter and the Dart a build uses, here and in `generate`:
`AWGEN_FLUTTER_ROOT`, else `.fvm/flutter_sdk` above the package, else `PATH`.
A `.fvmrc` without `.fvm/flutter_sdk` stops the build, and only the build:
`generate --check`, `--dry-run` and `--no-build` need no Flutter, so a CI
check works without `fvm install`.

## audit

```bash
awgen audit [directory]                        # default: the current one
awgen audit ../shop --draft appwrite_typed.yaml
```

Finds the calls of the Appwrite SDK (`appwrite` and `dart_appwrite`) in every
package of an application and tells of each whether a generated client does the
same: `✓` covered, with the operation of the spec after `->`; `!` covered with a
caveat that is named; `✗` not covered. Exit code 1 when there is a `✗`, also for
an SDK of another version. Use it to plan a migration and, during it, to see
what is left: generated packages are not in the report.

- No spec, key or server. The packages must be resolved by `pub get`; one that
  is not ends the command with code 2 and its name.
- Tests and generated files are skipped.
- Ids of tables, buckets and functions are followed through constants, enum
  fields, getters of subclasses, constructor and method arguments, across
  packages. A call whose id comes from data or `--dart-define` is under "that
  cannot be told from the code": look at it yourself.
- Filters are not translated. Only `Query` methods without a counterpart are
  marked.
- `--draft <file>` also writes a first spec: tables and buckets with the
  `operations` in use, sign-in methods, endpoint and project when the code has
  them. The queries and permissions of the calls are comments in it. It never
  replaces a file.

## init

Writes the first `appwrite_typed.yaml` and `schema.snapshot.json` from what
the server has. Refuses to run if either file exists.

```bash
awgen init --endpoint https://example.com/v1 --project my-project --database main
```

| Option | Meaning |
|---|---|
| `--endpoint <url>`, `--project <id>`, `--database <id>` | else from `APPWRITE_ENDPOINT`, `APPWRITE_PROJECT`, `APPWRITE_DATABASE`; else asked; the database is taken without asking when the project has one |
| `--tables a,b`, `--buckets a,b` | only these; tables they point at come along with `client: false` |
| `--split single` / `--split per-table` | one package (default) or one per table and bucket |
| `--package <name>` | name for `--split single`; default `appwrite_client` |
| `--directory <path>` | where packages go; default `packages` if it exists, else next to the spec |

- The key is read from `APPWRITE_API_KEY` or asked with hidden input, and
  written nowhere. With no terminal it asks nothing: it names what is missing
  and exits 2. Let the user run plain `awgen init` in their own terminal if
  values are unknown.
- Server-assigned ids get `model`/`plural` from the console name; a singular
  id gets a plural (`category` → `Categories`); clashing class names get a
  number (a bucket gets a `Stored` prefix); unsupported column types are left
  out of `columns`, and if such a column is required, `create` is dropped.
- It warns when a package directory already exists (`generate` would replace
  its `lib/`) and when the key lacks `buckets.read`.
- It checks no required column for empty values; run `pull --data` after it.
- Scopes: `tables.read`, `columns.read`; `databases.read` to list databases;
  `buckets.read` for buckets.

## pull and sync

`pull` reads the schema of every table, bucket and vector collection the spec
names, across all packages, and writes the snapshot. `sync` is `pull` then
`generate`.

| Flag | `pull` | `sync` | Meaning |
|---|---|---|---|
| `--data` | yes | yes | check every required column for empty values, one query per column (needs `rows.read`); default checks only columns that became required since the last snapshot |
| `--build`/`--no-build`, `--rebuild`, `--strict` | no | yes | as for `generate` |
| `--from-config <path>` | yes | yes | read the file of the Appwrite CLI instead of the server, see [below](#from-the-file-of-the-appwrite-cli); no key |
| `--schema` | yes | no | take what the server has into the `schema` of the spec, see [apply](#apply-and-the-schema-in-the-spec) |
| `--add <id>`, `--yes` | with `--schema` | no | also add this table or bucket of the server (repeatable); do not ask |

- Before anything, it asks `/health/version` and refuses a server of another
  release line.
- Prints `Updated <path>` or `The snapshot is up to date`.
- A table, bucket or collection of the spec missing on the server: nothing is
  written, and the message names them. One that the `schema` describes and the
  snapshot never had is only warned about: the snapshot is written without it.
- Columns and indexes the server is still building (status not `available`)
  are left out with a warning; pull again later.
- Warnings (never fatal): empty required columns (see
  [spec.md](spec.md#a-required-column-added-to-a-table-with-rows)), a
  permission policy on a table without row security, a disabled bucket.
- Never write or edit the snapshot by hand; commit it (no data, no secrets).
- With `environments`, the source is `pullFrom`; there is no `--env`.

### From the file of the Appwrite CLI

A project whose schema is kept with the Appwrite CLI (`appwrite pull tables`,
`appwrite push tables`) has it in `appwrite.config.json`, or `appwrite.json`
of an older CLI. `pull`, `sync` and `check` take
`--from-config appwrite.config.json` and then need neither the server nor a
key.

- It reads `tables`, `buckets` and the files `includes` names. The database is
  the one of the spec, `APPWRITE_DATABASE` or `pullFrom`; else the only one in
  the file.
- Not in the file: descriptions of columns, `transformations` of a bucket,
  vector collections (those of the snapshot stay). `collections` of the old
  Databases API are not read.
- It cannot tell the Appwrite version, rows without a value in a required
  column, or that the file is behind the server. `check --from-config` also
  skips `schema`, `settings` and functions, and prints what it skipped.
- It does not go with `--schema`, `--settings`, `--data` or `--env`.
- Use it when the user keeps the schema with that CLI. Otherwise the server,
  or the `schema` of the spec, is the source.

## check

Pulls the schema in memory and compares it with the snapshot. Writes
nothing. Also compares the functions of the spec with what is deployed
(settings, scopes, code, variables whose values are in the process
environment).

| Flag | Meaning |
|---|---|
| `--env <name>`, `-e` | with `environments`: only this one, or `all` (the default) |
| `--breaking` | exit 1 only for differences marked `!`, or when the packages can no longer be generated |
| `--format <text\|json\|github>` | `json`: one document on stdout; `github`: the text plus annotations of GitHub Actions on the lines of the spec |
| `--data` | as for `pull` |
| `--from-config <path>` | compare the snapshot with the [file of the Appwrite CLI](#from-the-file-of-the-appwrite-cli), not with the server |

```text
Environment `dev`: the server schema matches the snapshot
Environment `prod`: the server schema differs from the snapshot:
  ! payments: the table is not on the server
      shop_client: client `PaymentsClient`
    orders.legacy_code: on the server, not in the snapshot
  ! orders.due_at: in the snapshot, not on the server
      shop_client: query `orders.getOverdue` (where, orderBy), model `OrderDocument`, `createOrder`
    orders.old_note: in the snapshot, not on the server
      no client is affected
```

Under a difference is what it reaches in each package. One that reaches
nothing is not marked.

`!` marks what a client generated from the snapshot may not survive on that
server (a read that fails to decode, a request refused): a missing table,
bucket or column; a new required column; changed `required`, `array`,
relation or incompatible type; removed default; removed enum values; smaller
`size`/`max` or larger `min`; a missing unique or fulltext index; bucket
changes other than loosening; a sign-in function that differs. Not marked:
type changes within a family (`varchar`/`text`/...; `integer`/`bigint`),
added enum values (they read as `UnknownValue`), new defaults, a missing
plain index, an extra index.

- Lower limits and removed enum values reach writes only: the server still
  reads, filters and updates rows with the old values.
- `filters of the application in ...` means that only a filter written in the
  application could name the column: search the code for
  `<Model>Fields.<column>` before you call it harmless.
- It judges by the spec as it is now. Builds released from an older spec may
  still use a column: ask before it is deleted from a production server.
- `With this schema these will not be generated` (only for the `pullFrom`
  server): fix the named lines of the spec together with `sync`.
- `Warning: ... does not fit the snapshot`: uses are not known, so everything
  that may break is marked. Usually the spec is ahead: `sync` first.

JSON: `{differs, breaks, servers: [{environment, error, differs, breaks,
changes: [{place, message, breaks, note, affects: [{package, kind, name, in,
file, line, column}]}], generation, functions, schema, settings, notes,
outside}]}`. `affects` is null when not known. A wrong spec or a missing
snapshot prints no document: exit 2, text on stderr.

Tables and buckets of the server that the spec does not name are listed on
stdout and never fail the command. An environment that cannot be asked (no
key, no connection) does not stop the others, but the command then exits 2.

After a reported difference: show it to the user; if intended, `sync`, fix
what no longer compiles, run tests, commit snapshot and packages together.

## apply and the schema in the spec

A spec may have `schema`: what the server has to have, its tables, columns,
indexes, permissions and buckets ([spec.md](spec.md#the-server-in-the-spec-schema)).
`apply` makes the server so, and the project as
[`settings`](#settings-of-the-project) says. Without both the command stops:
there is nothing to apply.

| Flag | Meaning |
|---|---|
| `--env <name>`, `-e` | required with `environments` |
| `--dry-run` | show the changes, make none; exit 0 |
| `--only schema`, `--only settings` | that part of the spec alone |
| `--send-secrets` | send every secret of `settings` anew |
| `--allow-delete` | also delete columns and indexes the schema does not have, narrow a column (`size`, `min`, `max`, enum values), and make a vector collection with another `dimension` anew, **without its documents** |
| `--allow-breaking` | do not ask about changes marked `!`; needed for them with `--yes` |
| `--yes`, `-y` | do not ask; without a terminal and without it the command changes nothing and exits 2. With a line marked `!` and no `--allow-breaking` it changes nothing either, and exits 2 |

Without `--allow-delete` the lines under "Only with `--allow-delete`" are
left undone and the rest is made.

```text
$ awgen apply --dry-run
To change:
    + posts.summary: text?
  ! + posts.kind: enum
Only with `--allow-delete`, because something is lost:
  ! - posts.legacy: varchar(64)?, not in the schema
`!` marks what a client in use may not survive.
```

- Run `--dry-run`, show the user the list with the endpoint and project, and
  apply after their yes. Ask separately before `--allow-delete` and
  `--allow-breaking`, naming each such line.
- The list names a new column by its type alone, and a new table without its
  permissions: show the user the text of the schema with it.
- It also creates the indexes the queries of the spec need.
- It never touches a table, bucket or vector collection the schema lacks and never deletes a
  column to make it anew. Another type, list or not, `encrypt`, or another
  relationship is listed under "Not done by `awgen apply`" and the command
  exits 2: move the data by hand, through a new column.
- A column that becomes required is checked for rows without a value first.
- A rename is `renamedFrom: <old key>` at the new key. Without it `apply`
  sees a new column and one to delete.
- After it, run `generate`.

When the server was changed in the console, the schema is never edited
silently:

- `sync` and `pull` list the differences and ask whether to take them into
  the schema. Without a terminal they leave it alone and exit 1 (the snapshot
  is written all the same).
- `pull --schema` does it explicitly and edits only what differs; comments
  stay. It reports a new table of the server and adds it with `--add <id>`, a vector collection with
  `--add <database>/<collection>`.
- On a spec without `schema`, `pull --schema` writes `schema.yaml` with every
  table and bucket of the server and the vector collections the packages
  name, adds `schema: schema.yaml` to the spec, and lists what can now be
  removed from the packages. Vector collections no package names are only
  named. Delete from the file a table this app does not own.
  `apply --dry-run` right after it has nothing to change, except an index of
  a vector collection the server failed to build, which it lists as to
  delete.

`generate` warns when the schema is ahead of the snapshot, and `check`
compares every server with the schema too.

### Settings of the project

`settings` of the spec ([spec.md](spec.md#the-project-in-the-spec-settings))
goes with the same `apply`, `check` compares it too, and `generate` does not
use it.

- A secret is read from the user's environment and never printed. The server
  does not tell secrets, so a changed one is not noticed: it is sent with
  another change of the same thing, or with `--send-secrets`. Never ask the
  user to paste one; tell them the names of the variables to set.
- `!` here: switching something off, a stricter policy, a deletion, another
  mail server. Another type of the same provider or domain means delete and
  make anew, so it needs `--allow-delete`.
- An API key that is missing is named and the command exits 2: the user makes
  it in the console. awgen does not change the key it works with.
- `pull --settings`, for a spec without `settings`, writes `settings.yaml`
  from the server and `settings: settings.yaml` into the spec, with
  `{env: ...}` for every secret, and lists those variables. `apply --dry-run`
  right after it has nothing to change.
- A variable of `{env: NAME}` that is not set stops `apply` before anything
  is changed, exit 2; a secret's only when the secret is sent. `check` and
  `apply --dry-run` leave such a value out and say `Not compared: ...`. With `--send-secrets` every secret is sent, so every such variable
  has to be set. To rotate one secret: the user sets its variable, then
  `apply --only settings --send-secrets --dry-run`, show it, and the same
  without `--dry-run`.
- Scopes for the sections written, `.read` and `.write` for `apply`, `.read`
  for `check`:

  | Section | Scope |
  |---|---|
  | `platforms` | `platforms` |
  | `auth.oauth2` | `project.oauth2` |
  | `auth.policies` | `project.policies` |
  | `auth.mockPhones` | `mocks` |
  | `mail.templates` | `templates` |
  | `domains` | `rules` |
  | `messaging.providers`, `messaging.topics` | `providers`, `topics` |
  | `videoProfiles` | `project.videos.profiles` |
  | `keys`, `webhooks`, `teams`, `monitors` | the same name |
  | the rest: `auth.methods`, `mail.smtp`, `variables`, `api`, `project` | `project` |
- Server 2.8.2: `host` and `secure` of SMTP can be replaced but not cleared;
  letters need SMTP on, and the default letter comes back only in the console.

## indexes

For a table that is in `schema` this only shows which index serves which
query; `apply` creates them. For the others it creates on the
server the indexes the named queries and aggregates need and it lacks. Compares with the server itself, not the snapshot, and
copies a matching snapshot index so environments stay alike.

| Flag | Meaning |
|---|---|
| `--env <name>`, `-e` | required with `environments` |
| `--yes`, `-y` | create without asking; without a terminal and without `--yes` it lists, creates nothing and exits 2 |

```text
$ awgen indexes
Missing on the server:
  posts: fulltext index on title
    for posts.findPosts
  posts: index on type, views desc
    for posts.getPostsByType
Create these 2? [y/N]
```

Run it first without `--yes` to get the list, show it to the user with the
endpoint and project, and run with `--yes` only after their yes. A unique
index changes what the app may write: a row repeating the value is refused
from then on. It waits up to ten minutes for the build. It never changes or
deletes an existing index; it deletes only an index it created that the
server failed to build (typically a unique one over repeated values), prints
the reason and exits 2. Without `indexes.write` or `tables.write` it prints
console links instead. Then run `sync`.

## deploy

Creates or updates on the server every function of the spec that has
`package` (except `deploy: false`), and the sign-in function
`appwrite-typed-auth` when a provider of the spec signs in through it: sets
settings, scopes, variables, uploads the code and waits for the build.

| Flag | Meaning |
|---|---|
| `--env <name>`, `-e` | required with `environments` |
| `--function <id>`, `-f` | only this function (repeatable); `appwrite-typed-auth` is the sign-in function |
| `--env-file <path>` | `KEY=value` lines with values of the function's `env`; the process environment wins (repeatable) |
| `--dry-run` | show what would change, write nothing (needs `functions.read` only) |
| `--force` | upload the code even if unchanged |
| `--delete <id>` | instead of deploying, delete this function with its deployments, variables and executions (repeatable). Only a function that `awgen` deployed and the spec no longer has. It asks; `--yes` skips the question; without a terminal and without `--yes` nothing is deleted, exit 2. With `--dry-run` it only lists |

Variable values never live in the spec. A variable the run has no value for
stays as it is on the server; a required one that neither the run, nor the
function, nor the variables of the project have fails before any write
(reading those of the project takes `project.read`). Secrets
(`secret: true`) are never printed.

A function that already runs keeps its scopes, events, schedule and other
settings until the new code is built; they change right before that code is
made active. Variables, `runtime` and `specification.build` are set before
the build, which needs them. A failed build prints the server's build log and
exits 2: the old code runs on with its old settings and plain variables; a
changed secret keeps its new value, and the error names it. With nothing to deploy it
prints so and exits 0. A runtime or a `specification` the server lacks fails
before any write and names those it has. Functions `awgen` deployed that are
not in the spec are named after the run and left alone: another spec may own
them, so ask the user before `--delete`, which cannot be undone.

Ask before every run, naming the project, the
functions and what changes; `--dry-run` shows that. Full rules (code upload,
versions, scopes, `execute`): [functions.md](functions.md).

## rollback

Makes an earlier deployment of a function run again, when a deploy broke it.

| Flag | Meaning |
|---|---|
| `--env <name>`, `-e` | required with `environments` |
| `--function <id>`, `-f` | the function; may be left out when the spec deploys one |
| `--to <deployment>` | the deployment to run; the one built before the active one when left out |
| `--dry-run` | list the deployments, change nothing (needs `functions.read` only) |
| `--yes`, `-y` | do not ask |

- Only for a function this spec deploys (it has `package`), or
  `appwrite-typed-auth`. Another one is refused with the list of the known;
  the user activates its deployment in the console.
- Run `--dry-run`, show the list with the endpoint and project, and after the
  user's yes pass the id they saw: `rollback --function <id> --to <id> --yes`.
- The deployment runs with the variables it was built with. Settings and
  scopes stay as the last `deploy` left them.
- Tell the user what is left to do: the next `deploy` uploads the code of the
  package again, so the package has to be fixed or reverted first, also where
  CI deploys; what the broken version wrote is not undone; `check` shows a
  difference until a fixed version is deployed.

## Environments and `pullFrom`

For a spec with `environments` (see
[spec.md](spec.md#several-servers-environments)):

| Command | Server used |
|---|---|
| `pull`, `sync` | the `pullFrom` environment; no `--env` accepted |
| `check` | every environment, or `--env <name>` / `--env all` |
| `apply`, `indexes`, `deploy`, `rollback` | `--env <name>` is required; a writing command never picks a server itself |
| `generate` | none |

`--env` on a spec without `environments` is an error. An unknown name lists
the known ones. When `check` finds that a non-`pullFrom` environment differs,
that environment has to catch up (`apply --env` when the spec has `schema`
or `settings`, else the console and `indexes --env`; `deploy --env`); `sync` regenerates only from `pullFrom`.

## The API key

| Spec | Key variable | Endpoint, project, database |
|---|---|---|
| without `environments` | `APPWRITE_API_KEY` | spec, else `APPWRITE_ENDPOINT`, `APPWRITE_PROJECT`, `APPWRITE_DATABASE` |
| with `environments` | `APPWRITE_API_KEY_<NAME>` (e.g. `APPWRITE_API_KEY_PROD`) only | the spec only |

A key of one environment is never sent to another, which is why the plain
variable is not a fallback. An empty variable counts as unset.

Scopes:

| Purpose | Scopes |
|---|---|
| `pull`, `check`, `sync` | `tables.read`, `columns.read` |
| empty-required-column check | also `rows.read` (else a warning, nothing fails) |
| buckets in the spec | also `buckets.read` |
| vector collections in the spec | also `vectorsdb.collections.read` |
| `check` with functions or a sign-in provider via the function | also `functions.read` |
| `init` | `tables.read`, `columns.read`; `databases.read` unless `--database`; `buckets.read` |
| `apply` | `databases`, `tables`, `columns`, `indexes`, and `buckets` when the schema has them, each `.read` and `.write`; `rows.read`. With vector collections also `vectorsdb`, `vectorsdb.collections`, `vectorsdb.indexes`. With `settings`: [the scopes of its sections](#settings-of-the-project) |
| `indexes` | `tables.read`, `columns.read`, and `indexes.write` or `tables.write` |
| `rollback`, `deploy --delete` | `functions.read`, `functions.write` |
| `deploy` | `functions.read`, `functions.write`, and the scopes the functions get (`--dry-run`: `functions.read`); with `schema` and `uses` also `tables.read`, `buckets.read`, to see that the server has what the function uses; `project.read` only when a required variable is set for the whole project |
| `doctor` | none of its own; with `keys.read` it can also tell the scopes to write |

Handling it:

- Never print it, write it to a file (spec, `.env`, workflow, script), or put
  its value on a command line you run. Check presence only:
  `[ -n "${APPWRITE_API_KEY:-}" ] && echo set || echo "not set"`.
- Do not ask the user to paste it into the chat. When it is missing the
  command stops with `Set the APPWRITE_API_KEY environment variable to an API
  key with the ... scopes.`; tell the user which command, which server, which
  scopes, and let them export it or run the command themselves.
- A key found in a repository file is not yours to use without the user's
  explicit permission naming that file; the procedure is in
  [server-commands.md](../../adopt-appwrite-typed/references/server-commands.md#the-api-key).
- In CI the key comes from the secret store, read scopes only.

## Exit codes

| Code | Meaning |
|---|---|
| 0 | done; for `check` and `generate --check`, no difference |
| 1 | `check`: server differs from the snapshot (with `--breaking`: a `!` difference, or packages that can no longer be generated) or from the `schema` of the spec. `pull`, `sync` without a terminal: the server differs from the `schema`. `generate --check`: packages differ from the spec. `doctor`: something is not in order. `audit`: a call no client covers, or another version of the SDK |
| 2 | could not do the work: spec error, no key, no snapshot, no connection, wrong server line, an environment that could not be checked, an index that failed to build, a failed function build |
| 64 | command line not understood: unknown command or option, option of another command, no command, `--diff` without `--dry-run`/`--check` |
| 70 | a bug in awgen (printed with a stack trace); not a spec mistake: report it as is |
| other | `generate`/`sync` pass on the exit code of a failed `pub get` or `build_runner` |

## In CI

Two independent steps:

```bash
awgen generate --check --spec appwrite_typed.yaml   # no server, no key; packages match spec+snapshot
awgen check --spec appwrite_typed.yaml              # key from the secret store; server matches snapshot
```

- `generate --check` needs the generator and the committed packages, nothing
  else; it runs for pull requests from forks.
- `check` needs network access to the server and the read-only key
  (one variable per environment with `environments`). Exit 1 is schema
  drift, 2 a broken job. Where environments differ harmlessly all the time,
  use `check --breaking`.
- A project that keeps its schema with the Appwrite CLI can run
  `awgen check --from-config appwrite.config.json` without a key; it does not
  see that the server moved on.
- Jobs that build the app must resolve the generated packages' `git:`
  dependencies; a machine-local `path:` breaks them.

Which CI, when it runs and who creates secrets are the user's decisions;
details in
[server-commands.md](../../adopt-appwrite-typed/references/server-commands.md#check-in-ci).

## Common failures

| Message | Cause | Action |
|---|---|---|
| `Cannot open file: appwrite_typed.yaml` | no spec in the working directory | `cd` to it or pass `--spec` |
| `appwrite_typed.yaml:L:C: ...` with a caret and `Did you mean ...` | spec error | fix all listed; a second pass may list more; [spec.md](spec.md#what-the-generator-rejects) |
| `Table ... is in the spec but not in the schema snapshot. Pull the schema again.` | spec names a table not pulled | `sync` |
| `Warning: not in the schema snapshot, so taken from the `schema` of the spec: ...` | a new table, bucket or vector collection is generated before it is made | nothing until the code has to run; then `apply` (asks), then `generate` |
| `The server does not have: the table ..., used by ...` from `deploy` | the function uses what `schema` describes and this server lacks | `apply` there first (asks) |
| `Whether the server does cannot be told: the key in ... has no ... scope` from `deploy` | the same could not be looked up | the user adds `tables.read` / `buckets.read` to the key |
| `... is read from `NAME`, which is not set.` | `apply` needs a value of `settings` written as `{env: NAME}` | the user sets `NAME` (or `NAME_<ENV>`); never ask for the value |
| `... is not on the server, and to make it ... are needed` | an entry of `settings` without a needed field, or with one written for another environment alone beside a plain value | give the field, for this environment too |
| `No schema snapshot at <path>` | never pulled | `pull` (asks the user first) |
| `Set the APPWRITE_API_KEY... environment variable ...` | no key | [the API key](#the-api-key) |
| `To read the schema from the server the spec needs: endpoint, project, database.` | spec incomplete | fill from the app code or the variables |
| server of another release line | tool and server lines differ | stop; the user decides |
| `pubspec.yaml does not fit the generated code: ...` | manifest check | fix the named dependency or delete the file to regenerate it |
| `pub get` cannot get `appwrite_typed` | a pubspec with a pub.dev version, or an `ssh` address on a machine without a key | switch to `git:` with the `https` address (the repository is public) or to `path:` |
| `The spec is for awgen ..., and this is awgen ...` | the key `awgen` of the spec | run the version it wants, see [Invoking it](#invoking-it) |
| `... .fvmrc says the project has its own Flutter, and ... is not there` | FVM has not installed it | the user runs `fvm install`, or sets `AWGEN_FLUTTER_ROOT` |
| `Warning: the snapshot has no index for some queries ...` | missing indexes | `indexes`, then `sync`; or leave it for tiny tables |
| `The spec has several environments: say which one with --env <name>` | `apply`, `indexes`, `deploy` or `rollback` without `--env` | pass `--env` |
| `awgen 3.0.0: internal error. This is a bug in awgen` | generator bug | report the command and spec |

## Not supported / limits

- Only `apply`, `indexes`, `deploy` and `rollback` write to the server. What
  the `schema` and the `settings` of the spec do not hold is changed in the
  console; after a change of a table, `sync`.
- `pull`/`sync` against an environment other than `pullFrom`: change
  `pullFrom` in the spec instead (and know the packages follow it).
- `generate` does not delete the directory of a package removed from the
  spec, and does not rewrite an existing `pubspec.yaml`.
- `--check` does not compare `*.mapper.dart`; a full byte check of the build
  output needs `generate --rebuild` plus `git diff --exit-code` with Flutter on the
  runner.

## See also

- [spec.md](spec.md): writing the spec, index rules, environments.
- [functions.md](functions.md): function packages and `deploy`.
- [testing.md](testing.md): `testing: true` and live tests.
- [server-commands.md](../../adopt-appwrite-typed/references/server-commands.md):
  full detail on the server commands, key handling and CI.
- README sections «Как пользоваться», «Что изменит generate», «Первая
  спека», «Несколько серверов: окружения», «Индексы под запросы», «Выкатка
  функции: `awgen deploy`», «Версии и совместимость».
