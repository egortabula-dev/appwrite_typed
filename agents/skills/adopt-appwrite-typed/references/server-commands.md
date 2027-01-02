# Commands that touch the server

How to run `pull`, `sync`, `check`, `apply`, `indexes` and `deploy`, what they need, what they
print, and which of them an agent may run without asking.

`<AWT>` is the path of the appwrite_typed checkout (see SKILL.md, "Locate the
tool"). The source of truth is `<AWT>/packages/appwrite_typed/README.md`, in Russian: read section
«Как пользоваться» before running anything here.

Messages in `code quotes` marked *(seen)* were observed while this skill was
written. Everything else is described from the README or the source and may be
worded differently when you see it.

## Contents

- [Who may run what](#who-may-run-what)
- [Invocation](#invocation)
- [What the spec must contain](#what-the-spec-must-contain)
- [The API key](#the-api-key)
- [init](#init)
- [pull and sync](#pull-and-sync)
- [check](#check)
- [check in CI](#check-in-ci)
- [apply](#apply)
- [indexes](#indexes)
- [deploy](#deploy)
- [Exit codes](#exit-codes)
- [Failures and what to do](#failures-and-what-to-do)

## Who may run what

| Command | Server | Needs the key | Writes locally | Agent may run it |
|---|---|---|---|---|
| `generate` | not contacted | no | the `directory` of every package | yes, after checking what `directory` points at (SKILL.md, phase 4) |
| `init` | read only | yes | a new spec and a new snapshot; never replaces either | same as `pull` |
| `pull` | read only | yes | the snapshot file | only with the key already in the environment and the user's go-ahead for this server |
| `check` | read only | yes | nothing | same as `pull` |
| `sync` | read only | yes | snapshot, then everything `generate` writes | same as `pull` |
| `apply` | **writes** | yes | the snapshot | `--dry-run` like `pull`; the rest only after the user has seen its list and said yes to it, every time |
| `indexes` | **writes** | yes | nothing | only after the user has seen the list of indexes and said yes to it, every time |
| `deploy` | **writes** | yes | nothing | only after an explicit yes to this exact deploy, every time; `--delete` needs its own yes naming the function |
| `rollback` | **writes** | yes | nothing | only after an explicit yes naming the function and the deployment |

"Read only" means GET requests: the version, the columns of each table of the
spec, the settings of each bucket, the lists of tables and buckets (`init`, `check`), the
list of databases (`init`), the settings of the table when it has a
permission policy, one row id per required column being checked, and for
`check` the sign-in function and its variables when the spec has a provider
that needs it.

One request needs no key and no permission: the server version at
`<endpoint>/health/version` (README, section «Проверка на сервере», row
«Версия сервера»). Use it to confirm the server line before anything else.

## Invocation

Run from the directory that holds `appwrite_typed.yaml`, normally the root of
the application repository:

```bash
dart run <AWT>/packages/appwrite_typed_gen/bin/appwrite_typed_gen.dart <command> [options]
```

This form works from any working directory *(seen)*. The first run may fetch
the generator's own dependencies from pub.dev.

| Option | Meaning |
|---|---|
| `--spec <path>`, `-s` | the spec file; default `appwrite_typed.yaml` or `appwrite_typed.json` in the working directory, an error when both are there |
| `--data` | `pull`, `check`, `sync`: look for empty values in every required column, one query per column. Slow on a large table without an index. Offer it on the first `pull` of an adoption, see "pull and sync" |
| `--strict` | `generate`, `sync`: fail when a query has no index to find its rows by, instead of warning |
| `--no-build` | `generate`, `sync`: write files only, skip `flutter pub get` and `build_runner` |
| `--rebuild` | `generate`, `sync`: build every package, not only the changed ones |
| `--dry-run` | `generate`: list the files a run would add, change and remove, write nothing |
| `--check` | `generate`: the same list, and exit code 1 when it is not empty. No server, no key |
| `--diff` | `generate`, with one of the two above: print the changed lines too |

Options go after the command, and each command takes only its own: `awgen
deploy --no-build` is wrong usage. `awgen --help` lists the commands, `awgen
<command> --help` the options of one, `awgen --version` prints the version.

Paths inside the spec (`snapshot`, `directory`) resolve against the
directory of the spec file, not against the working directory *(seen)*.

Do not run `dart pub global activate` on your own: it changes the user's
machine. `awgen doctor` tells what a key lacks for the commands the spec
needs.

## What the spec must contain

| Key | `pull`, `check`, `sync` | `deploy` |
|---|---|---|
| `appwrite` | required | required |
| `endpoint` | required | required |
| `project` | required | required |
| `database` | required, even when the spec has only `auth` | not needed |

When one is missing the command stops before any request:
`To read the schema from the server the spec needs: endpoint, project, database.`
*(seen)*

Take the three values from the application code (where the SDK `Client` is
configured and where the database id is passed). What the spec leaves out is
read from `APPWRITE_ENDPOINT`, `APPWRITE_PROJECT` and `APPWRITE_DATABASE`.

If the app has several environments with different values, write all of them
under `environments`, by name, in place of the three keys at the top, and
name the one the schema is pulled from in `pullFrom` (README, section
«Несколько серверов: окружения»):

```yaml
environments:
  dev:  {endpoint: https://dev.example.com/v1, project: shop-dev, database: main}
  prod: {endpoint: https://example.com/v1,     project: shop,     database: main}
pullFrom: dev
```

`pull` and `sync` then read the `pullFrom` environment and take no `--env`;
`check` compares the snapshot with every environment, or with one given by
`--env <name>`; `indexes` and `deploy` need `--env <name>`. Which environment goes into
`pullFrom` is the user's decision: ask, and recommend the test server. With
production there, a new table cannot be generated until production has it (the
whole path, test server first: «Новая таблица: сначала тестовый сервер, потом
рабочий» of the README). The app and its functions in two repositories still
share one spec: README, «Приложение и функции в разных репозиториях». The key of an environment is read
from `APPWRITE_API_KEY_<NAME>` (`APPWRITE_API_KEY_PROD`) and from nowhere
else: `APPWRITE_API_KEY` is not used for a spec with `environments`. You never
ask for the production key to be put anywhere but the user's own shell or the
CI secret store. The generated clients take the database id at construction,
so the app runs against any environment whose schema fits; `check` is what
tells whether it does.

The server must be on the release line the generator is built for: `pull`,
`check` and `sync` ask the server for its version first and refuse another
line. See README, section «Версии и совместимость».

## The API key

The commands read the key from the environment variable `APPWRITE_API_KEY`
and from nowhere else; for an environment named in the spec it is
`APPWRITE_API_KEY_<NAME>` instead, and only that.

**Scopes.** A key is created by the user in the Appwrite console
(project → API keys). What to ask for:

| Purpose | Scopes |
|---|---|
| `pull`, `check`, `sync` | `tables.read`, `columns.read` |
| the empty-required-column warning | also `rows.read`; without it the check is skipped with a warning, nothing fails |
| `check` when the spec has a provider that signs in through the function | also `functions.read` |
| `init` | `tables.read`, `columns.read`; `databases.read` unless `--database` is passed; `buckets.read` for the buckets |
| `indexes` | `tables.read`, `columns.read`, and `indexes.write` or `tables.write` |
| `deploy` | `functions.read`, `functions.write`, and the scopes the functions get |
| a spec with `buckets` | also `buckets.read` |

For CI, ask for a separate key with the read scopes only.

**Handling the key.** It is a server credential with access no client has.

- Never write it into a file: not the spec, not `.env`, not a CI workflow, not
  a script, not a note. The README states that the key is not written to the
  spec or the repository.
- Never put its value on a command line you run (`APPWRITE_API_KEY=... dart
  run ...`): the value would land in the transcript and the shell history.
- Never print it. To learn whether it is set, print only that fact:

  ```bash
  [ -n "${APPWRITE_API_KEY:-}" ] && echo "key: set" || echo "key: not set"
  ```

- Do not ask the user to paste the key into the chat.
- **A key that lies in a file of the repository is not yours to use**
  (`.env`, `.env.local`, a script, a note), even when the user says "take
  whatever key you find". Do not source the file, do not read the value out,
  do not copy it anywhere. Reasons to give the user: nobody has said this key
  is for this server and this purpose; such keys are often left over, wider
  than needed (write scopes for a read-only `pull`) or already due for
  rotation; and the endpoint next to it may not be the real server, so the
  key would be sent to a host that is not theirs. Read the file with every
  value masked (the command is in SKILL.md, "Ground rules"); the names and
  the comments often say what the key is and whether the endpoint next to it
  is real. Tell the user where the key is, and ask them to either put a
  read-only key into `APPWRITE_API_KEY` themselves or say explicitly "use
  the key in <file> against <endpoint>". Only that explicit sentence, naming
  the file, makes it theirs to give. Then load it for one command only, in a
  subshell, so the value is never typed or printed:

  ```bash
  ( set -a; . ./<file>; set +a; dart run <AWT>/packages/appwrite_typed_gen/bin/appwrite_typed_gen.dart pull )
  ```

  When the user named the file but no endpoint, and the real endpoint is
  known from the code, confirm once naming both before the command; when no
  real endpoint is known, there is nothing to run and the stop stands.
  The command contacts the `endpoint` of the spec, not the one in the file:
  check that it is the one the user named. Hurry is not a reason to skip any
  of this: a wrong key against a production server costs more than the wait.

**When the key is not set**, the command stops before any request with
`Set the APPWRITE_API_KEY environment variable to an API key with the tables.read and columns.read scopes.`
(for `deploy`: `...with the functions.read and functions.write scopes.`)
*(both seen)*. Then stop and tell the user:

1. which command you need to run and why (for example: "the schema snapshot
   does not exist yet, `generate` cannot run without it");
2. the endpoint and project it will contact, from the spec;
3. the scopes from the table above;
4. the two ways forward: they export `APPWRITE_API_KEY` in the shell this
   session was started from and restart or resume it, or they run the exact
   command themselves in their own terminal and tell you when it has
   finished. Give the command in full, with the real paths.

**When the key is set**, still confirm once per session before the first
read-only command, naming the endpoint and project, unless the user has
already asked for exactly that command. A key in the environment tells you it
exists, not that the user wants this server read now.

## init

`init` writes the first `appwrite_typed.yaml` from the lists of tables and
buckets of the server, and the snapshot with it. README section «Первая
спека» has its options and what it decides by itself.

- Run it with everything given: `init --endpoint <url> --project <id>
  --database <id>`, the key in `APPWRITE_API_KEY`. Without a terminal it asks
  nothing: it names what is missing and exits 2. The user can run plain
  `init` in their own terminal and answer its questions.
- Narrow it to the inventory: `--tables a,b --buckets c`. A table the chosen
  ones point at comes along with `client: false`.
- It refuses to run over a spec or a snapshot that is there.
- The spec says nothing about where the packages take the runtime from:
  that goes into `pubspec.yaml` of each generated package after the first
  `generate` (SKILL.md, phase 2).
- Relay its warnings: a package directory that is already there (`generate`
  would replace its `lib`), no `buckets.read`, something in the spec to settle
  before anything generates.
- It checks no required column for empty values. Run `pull --data` after it,
  for the reason given below for the first `pull`.

## pull and sync

`pull` reads the schema of every table and bucket named in the spec, across
all its packages, and writes the snapshot (default `schema.snapshot.json` next
to the spec). `sync` is `pull` followed by `generate`.

What a run produces:

- one line saying the snapshot was updated, or that it is already up to date;
- warnings on stderr, each starting with `Warning:`. They never stop the
  command and never change the exit code.

| Warning about | What it means for adoption |
|---|---|
| a column skipped because its status is not `available` | the server is still creating or deleting it; it is not in the snapshot. Pull again later |
| an index skipped because its status is not `available` | the server is still building it, or could not: a unique one often because some rows repeat a value. It is not in the snapshot, so no query can rely on it. Pull again later, or report it |
| queries without an index (from `sync` and `generate`) | the server looks through the whole table for them. Show the list and offer `indexes` |
| a required column with empty values in some rows | those rows will not decode into the model. Read README, section «Обязательная колонка, добавленная в непустую таблицу». The fix is on the server, so report it to the user; do not work around it in the spec |
| a required column that could not be checked | the key lacks `rows.read`, or the server took too long. Report it; nothing else to do |
| a permission policy in the spec while row security (table) or file security (bucket) is off | the server ignores the permissions the client sets. The user either enables the setting in the console or removes the policy from the spec. Ask which |
| a disabled bucket | every request to it fails until it is enabled in the console |

Rules:

- The snapshot is produced by `pull` only. Do not write or edit it by hand:
  `check` compares the server with it, and a hand-made snapshot defeats that.
- A spec with no tables and no buckets (only `auth`, `messaging`) needs no
  snapshot: `generate` works without the file, and `pull` prints
  `Nothing to pull` and exits 0 without asking for `database` or the key.
- **The first `pull` checks no required column for empty values** (README,
  section «Обязательная колонка, добавленная в непустую таблицу»: with no
  previous snapshot nothing is checked). Adoption is always a first pull, and
  it is also the moment a tolerant hand-written decoder gives way to strict
  models: rows with an empty required column will then fail to decode with no
  warning beforehand. Offer the user `pull --data` (one query per required
  column, needs `rows.read`). If it is not run, write "required columns not
  checked for empty values" under "Not verified".
- Tables and buckets must exist on the server before `pull`. `pull`
  does not create tables, columns or buckets. If the app is new and the
  backend is not set up, stop and ask the user: they create the tables in the
  console, or you describe them in the `schema` of the spec and run
  `awgen apply` after their yes.
- Commit the snapshot. It holds column definitions and bucket settings, no
  data and no credentials.
- Run `pull` again whenever a table or bucket is added to the spec: a table
  missing from the snapshot stops `generate`
  (``Table `productz` is in the spec but not in the schema snapshot. Pull the schema again.``
  *(seen, with a misspelt table id)*). Only what the `schema` of the spec
  describes is generated without it, with a warning.

## check

`check` pulls the schema in memory and compares it with the snapshot on disk.
It writes nothing, neither locally nor on the server.

| Outcome | Output | Exit code |
|---|---|---|
| server and snapshot agree | one line on stdout saying they match | 0 |
| they differ | on stderr: a header, one line per difference, and a hint to run `sync` or `deploy` | 1 |
| it could not run (no snapshot, no key, spec incomplete, server unreachable, wrong line, HTTP error) | one message on stderr | 2 |

So in CI exit code 1 means the schema drifted, and 2 means the job itself is
broken (a missing secret, a server that is down).

Difference lines name the table and column, for example
`users.inn_number: on the server, not in the snapshot` (README, section
«Проверка на сервере»). A line that starts with `!` is a difference the
generated client may not survive on that server: report those first. A
table the server does not have yet is such a line too:
`invoices: the table is not on the server`. Bucket settings are compared too. When the spec has a provider that
signs in through the function, the function is compared as well: missing,
disabled, without a deployment, with other code or another `clientId`.

Warnings (see `pull`) are printed by `check` too and do not make it fail.

`Tables of the server that are not in the spec: …` (and the same of buckets)
on stdout is for information and does not change the exit code: the app may
not need them.

Without a snapshot `check` stops before any request:
`No schema snapshot at <path>.` *(seen)*.

**When `check` reports a difference** during adoption or later:

1. Show the lines to the user. Someone changed the server; they may not have
   meant to.
2. If the change is intended: run `sync`, then fix what no longer compiles in
   the repositories (a changed column changes payloads and models), run the
   tests, commit snapshot and generated code together.
3. If the function differs: that is fixed by `deploy`, which needs its own
   yes.

## check in CI

The point: the schema lives on the server and changes without a commit.
`check` in CI turns such a change into a red build instead of a runtime
decode failure.

What the job needs:

| Need | Detail |
|---|---|
| Dart SDK | the version in `environment.sdk` of `<AWT>/packages/appwrite_typed_gen/pubspec.yaml`. Flutter is not needed for `check`: the generator is a plain Dart program |
| the generator on the runner | one of: the pinned `tool/awgen` package of SKILL.md, "Locate the tool" (the runner runs `dart pub get` in it; the repository is public, so its `https` address needs no credentials); or a second checkout of the tool repository next to the app at a pinned commit. Pin the commit the packages were generated with. Neither was run in a CI system while the skill was written |
| the spec and the snapshot | committed in the application repository |
| `APPWRITE_API_KEY` | from the CI secret store, read scopes only; never inline in the workflow file |
| network access | from the runner to `endpoint`. A server reachable only through a VPN or a private network cannot be checked from a hosted runner; ask the user how CI reaches it |

If the repository has no CI yet, which CI system to use is the user's choice:
ask. When you cannot ask, write the step for one system, say which you
assumed and why, and do not look outside the application repository to find
out. Write the step even when `endpoint` and `project` are still missing from
the spec, and list them under "Waiting on you": until they are there, `check`
stops with `To read the schema from the server the spec needs: endpoint,
project.` *(seen)*. They can also come from the variables `APPWRITE_ENDPOINT`,
`APPWRITE_PROJECT` and `APPWRITE_DATABASE` of the job, for a spec without
`environments`. For a spec with them, give the job one key variable per
environment (`APPWRITE_API_KEY_DEV`, `APPWRITE_API_KEY_PROD`) and run
`check`: it exits 1 when any environment differs and 2 when one could not be
asked. Where the environments differ harmlessly all the time, use
`check --breaking`, which exits 1 only for what breaks a generated client or
the generation. In GitHub Actions add `--format github`: each difference then
shows on the line of the spec it reaches.

A step looks like this (GitHub Actions syntax; adapt to the CI the repository
already uses, and keep the same command):

```yaml
- name: Appwrite schema matches the snapshot
  env:
    APPWRITE_API_KEY: ${{ secrets.APPWRITE_API_KEY }}
  run: >
    dart run <path to the tool>/packages/appwrite_typed_gen/bin/appwrite_typed_gen.dart
    check --spec appwrite_typed.yaml
```

This step was not run in a CI system while the skill was written; the command
inside it was run locally. Verify it by a real pipeline run, or say in the
final report that it is unverified.

`check` says nothing about the packages. When they are committed, add a second
step with `generate --check --spec appwrite_typed.yaml`: it fails when the spec
or the snapshot was changed without generating again, or a generated file was
edited by hand. It needs the generator on the runner, but no key and no
network to the server, so it also runs for pull requests from forks. It does
not look at `*.mapper.dart`.

Decisions to put to the user, not to make alone:

- **When it runs.** On pull requests it protects merges. On a schedule it
  notices a server change on a day with no commits. Both are reasonable.
- **Secrets on pull requests from forks.** Most CI systems withhold secrets
  there, and the step fails for lack of the key. Skip it for such runs.
- **Who creates the secret.** The user does; you only name it and its scopes.

Jobs that build the app (analysis, tests) must be able to resolve the
generated packages, so they depend on how their `pubspec.yaml` takes
`appwrite_typed`: with `git:` and the `https` address of the tool repository
the runner needs no credentials; with a `path:` that only exists on one
machine they cannot run at all. Say so when you propose them.

Name every secret you assumed in the workflow (`APPWRITE_API_KEY`) and list
it under "Waiting on you". Before pinning a commit of the tool, check that
it exists on the remote (`git -C <AWT> branch -r --contains <commit>`); a
commit of an unpushed branch is a dead pin.

A second, optional step needs no key: prove the committed generated code is
what the generator produces from the committed spec and snapshot.

```bash
dart run <path to the tool>/packages/appwrite_typed_gen/bin/appwrite_typed_gen.dart generate --rebuild
git diff --exit-code -- <output directories>
```

`generate` gave byte-identical output on a repeated run *(seen)*. This step
needs Flutter on the runner, because `generate` runs `flutter pub get` and
`build_runner`. Do not use `--no-build` here: it removes the `*.mapper.dart`
of every model that changed, and the diff would fail.

## apply

Makes the database and the buckets of the server what the `schema` of the
spec says, and creates the indexes its queries need. What to write there and
every flag: the appwrite-typed skill, `references/spec.md` and
`references/cli.md`.

1. `awgen apply --dry-run` (with `--env <name>` when the spec has
   `environments`), and show the user the list with the endpoint and project.
2. After their yes, `awgen apply --yes`. Lines marked `!` may break the
   clients in use and need `--allow-breaking`; lines under "Only with
   `--allow-delete`" lose data or an index. Ask about each of the two
   separately; never add either flag on your own.
3. `awgen generate`.

An app that already has its tables needs no `schema`. When the user wants the
server described in the repository, `awgen pull --schema` writes it from what
is there, and `apply --dry-run` right after it must say there is nothing to
change (an index the server failed to build is the exception: it is listed as
to delete). The file holds every table and bucket of the server, and the
vector collections the packages name: delete a table this app does not own,
`apply` never touches what the schema lacks.

The same goes for the settings of the project (platforms, sign-in, mail,
webhooks, providers): only when the user wants them in the repository,
`awgen pull --settings` writes them, without secrets, and `apply` brings the
`settings` of the spec to the server.

## indexes

`indexes` creates the indexes that the named queries and the aggregates of the
spec need and the server does not have. README section «Индексы под запросы»
says which index a query needs.

Offer it when `generate` or `sync` warns about queries without an index, and
when it stops at a `by` without a unique index or a `search` without a
fulltext one. Run `indexes` without `--yes` first: with no terminal it prints
the list, creates nothing and exits 2.

**Before running it with `--yes`, stop and ask.** Show the user the list, the
endpoint and the project, and say that:

- a unique index changes what the app may write: a row that repeats a value is
  refused from then on;
- an index takes room and makes writes a little slower, so a table of a few
  dozen rows does not need one;
- the key needs `indexes.write` or `tables.write`.

It never changes or deletes an index that was there before. Exit code 2 with
`Failed:` lines means that some were not built: a unique one over rows that
repeat a value, most often. Relay the reason; the data is the user's to fix.
Afterwards run `sync`, so that the snapshot has the new indexes.

## deploy

`deploy` writes to the server. It creates or updates every function of the
spec that has `package` (except those with `deploy: false`) and, when a
sign-in provider goes through the tool's server function, that function too.
For functions of the app's own spec, flags (`--function`, `--env-file`,
`--dry-run`, `--force`) and what changes on the server, see
[`../../appwrite-typed/references/cli.md`](../../appwrite-typed/references/cli.md)
("deploy") and
[`functions.md`](../../appwrite-typed/references/functions.md). The rest of
this section is about the sign-in function, the case an adoption meets.
Read README, section «Авторизация», paragraph «Нативно через функцию: Яндекс»,
before proposing it: which providers go through the function is stated there
and can change.

To tell whether it is needed, look at the spec rather than at the server: a
provider under `oauthNative` written with settings
(`- yandex: {clientId: ...}`) signs in through the function. With neither
such a provider nor a function with `package`, `deploy` prints a line
starting `Nothing to deploy:`, exits 0 and does not ask for the key.

What it does on the server, per the README and the source:

- creates the function with id `appwrite-typed-auth`, or updates its settings
  if it exists;
- gives the function its own access to read and write users
  (`users.read`, `users.write`);
- makes the function executable by anyone, guests included: signing in
  happens before there is a session;
- writes the provider's `clientId` from the spec into the function's
  variables;
- uploads the code that ships inside the generator and waits for the server
  to build it, up to several minutes.

It prints one line per step. Running it again is safe: it converges on the
same state.

**Before running it, stop and ask.** Tell the user, in one message:

- the endpoint and the project from the spec;
- that a function `appwrite-typed-auth` will be created or updated there, with
  the access listed above;
- which provider and which `clientId` it will be configured for, and that the
  `clientId` must be the id of *their* application at the provider (the
  function rejects tokens issued for another application). If the app code
  does not contain it, ask for it; do not invent one;
- that the key needs `functions.read` and `functions.write`.

Run it only after a clear yes, and ask again for any later run.

After a successful `deploy`, run `check`: it should no longer list the
function. Then the client method of that provider can be tried in the running
app; what the app itself must add (the provider's native SDK) is in the
README paragraph named above.

If the build fails, the command prints the server's build log and exits 2.
Show it to the user; the cause is on the server.

## Exit codes

| Code | Meaning |
|---|---|
| 0 | done; for `check`, no difference |
| 1 | `check` found a difference between the server and the snapshot; `generate --check` found packages that differ from what the spec and snapshot give |
| 2 | the command could not do its work and stopped with a message: a wrong spec, no key, no snapshot, a server that cannot be reached |
| 64 | unknown command or option, an option of another command, or no command; the usage text is printed *(seen)* |
| 70 | a bug in the generator itself: the message says so and carries a stack trace. Not a mistake in the spec; show it to the user as it is |
| other | `generate` passes on the exit code of a failed `flutter pub get` or `build_runner` (69 was seen when a dependency could not be resolved) |

## Failures and what to do

| Message or symptom | Cause | Action |
|---|---|---|
| `Cannot open file: appwrite_typed.yaml` *(seen)* | no spec in the working directory | run from the directory of the spec or pass `--spec` |
| `appwrite_typed.yaml:6:5: Table ...` followed by the line of the file, and `N errors.` at the end *(seen)* | mistakes in the spec; all that can be found independently are listed in one run | fix every one listed, then run again: a second pass checks the spec against the snapshot and may list more |
| `Set the APPWRITE_API_KEY environment variable ...` *(seen)* | key not in the environment | stop and ask, see "The API key" |
| `To read the schema from the server the spec needs: ...` *(seen)* | `endpoint`, `project` or `database` missing | fill from the app code; ask if the code does not answer. `endpoint` and `project` may also come from `APPWRITE_ENDPOINT` and `APPWRITE_PROJECT`, which lets one spec be checked against several servers |
| `Cannot reach <endpoint>: Connection refused` *(seen, against a closed local port)* | wrong endpoint, server down, VPN needed | check the endpoint against the app code, then ask the user |
| a message that the server runs another Appwrite version | server line differs from the generator line | stop. README, section «Версии и совместимость»; the user decides whether the server or the tool moves |
| the server answered 401 for some path | key lacks a scope, or belongs to another project | tell the user the path and the scopes table |
| the server answered 404 for a table, bucket or database path | wrong id in the spec | compare with the ids the app code uses; ask if unclear |
| `No schema snapshot at <path>...` *(seen)* | `pull` has not run | `pull`, with the rules above |
| any message about the spec (unknown key, unknown operation, missing column) | the spec is wrong | fix the spec: see `spec-from-codebase.md` and README, section «Что генератор отклоняет» |
