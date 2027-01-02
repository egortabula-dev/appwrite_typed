---
name: adopt-appwrite-typed
description: Use when a Flutter or Dart application talks to Appwrite, or is about to, and the task is to adopt, introduce, set up, migrate to or regenerate with appwrite_typed / awgen - writing appwrite_typed.yaml, pulling schema.snapshot.json, generating typed client packages, replacing hand-written Appwrite client packages (TablesDB, Storage, Account, Realtime calls wrapped by hand) with appwrite_typed-generated clients, adapting repositories to their sealed failures (NoConnection, TimedOut), adding the awgen schema check to CI, or deploying its sign-in function. Use it even when the user only says "connect this app to appwrite_typed", "stop writing the Appwrite client by hand" in a VGV-style layered app (client packages, repositories, BLoC), or asks why awgen generate, pull, sync or check fails in an application repository. Not for changing the generator or core inside the appwrite_typed repository, plain Appwrite SDK questions, or type generation with the Appwrite CLI.
---

# Adopting appwrite_typed in an application

appwrite_typed generates Dart client packages (the data layer) for an app that
uses Appwrite, from two inputs: a snapshot of the server schema and a YAML
spec, `appwrite_typed.yaml`. Generated packages replace hand-written client
packages. Repositories and BLoCs stay hand-written and are adapted to the
generated clients.

Your working directory is the **application** repository. The tool lives in
its own checkout, called `<AWT>` below.

## Ground rules

- **The README of the tool is the source of truth, and it is in Russian.**
  `<AWT>/packages/appwrite_typed/README.md` says what is supported, what is not, and how every
  generated piece behaves. This skill says how to act and where to look; it
  does not repeat the README. Before acting on a topic, read its section.
  Section names are quoted here exactly, in «», so you can find them:
  `grep -n '^#' <AWT>/packages/appwrite_typed/README.md` lists all headings with line numbers; read
  from that line.
- **Do not guess what the tool supports.** If the README and the examples do
  not answer, read the source under `<AWT>/packages/`, and if that does not
  answer either, ask the user.
- **The server is the user's.** Reading it needs a key the user controls;
  changing it needs their yes. The conditions are in "Stop and ask" below.
- **No secret reaches the transcript.** Never print a line of a `.env*`
  file, a script or a config that may hold a credential without masking
  every value first: `sed -E '/^[[:space:]]*#/!s/([=:]).*/\1<redacted>/' <file>` shows the
  names and the comments, and `grep -E '^(APPWRITE_ENDPOINT|APPWRITE_PROJECT)=' <file>` reads a
  non-secret line by name. This holds from the first search of the
  inventory on. The same rules cover any other Appwrite access you happen to
  hold (a logged-in `appwrite` CLI, an Appwrite MCP server): it is not a way
  around the key or around the user's yes.
- **Generated code is never edited by hand.** The next run overwrites it. A
  need the generator does not meet is met in the spec, in a repository, or in
  a hand-written client kept beside the generated ones.

## Locate the tool

1. This file is `<AWT>/agents/skills/adopt-appwrite-typed/SKILL.md`. Resolve the real
   path of its directory (it may be reached through a symlink) and go three
   levels up.
2. Confirm: `<AWT>/packages/appwrite_typed_gen/bin/appwrite_typed_gen.dart`
   and `<AWT>/packages/appwrite_typed/pubspec.yaml` exist.
3. If they do not (the skill was copied without the repository), ask the user
   for the path of the appwrite_typed checkout. Do not clone or download
   anything on your own.

You need the checkout to read the README and the examples even when the app
itself takes the tool from git.

Run the generator from the application repository like this; it works from any
directory:

```bash
dart run <AWT>/packages/appwrite_typed_gen/bin/appwrite_typed_gen.dart <command>
```

**When the app must not depend on a local checkout** (other developers, CI),
the generator can be pinned in the application repository instead. It cannot
be a `dev_dependency` of a Flutter app: its `analyzer` constraint conflicts
with the `meta` version Flutter pins, and `pub get` fails. What works is a
separate pure-Dart package that is not a workspace member, for example
`tool/awgen/pubspec.yaml`:

```yaml
name: awgen_tool
publish_to: none
environment:
  sdk: ^3.12.0
dependencies:
  appwrite_typed_gen:
    git:
      url: <address of the appwrite_typed repository>
      ref: <tag, branch or commit>
      path: packages/appwrite_typed_gen
```

```bash
cd tool/awgen && dart pub get
dart run appwrite_typed_gen <command> --spec ../../appwrite_typed.yaml
```

`awgen init --tool` writes that file with the tag of the running version. The
repository is public: git needs no credentials with its `https` address.
Offer this to the user as an option; which `ref` to pin is their choice. A
third way is a global install, `dart pub global activate --source git
<address> --git-path packages/appwrite_typed_gen --git-ref <tag>`, which gives
the `awgen` command. It changes the user's machine, so do not global-activate
anything unasked. In every case the key `awgen: ^<version>` of the spec keeps
everybody on a version that fits; `init` writes it. awgen 3.0.0 does not know
the key.

Commands: `generate`, `schema` and `audit` (offline), `init`, `pull`, `check`, `sync`,
`doctor`, and the ones that write to the server: `apply`, `indexes`, `deploy`,
`rollback`. Options, output and exit codes:
[references/server-commands.md](references/server-commands.md).

## Phases

Work through them in order. Each ends with something you can check before
moving on.

### 0. Preconditions

Read README sections «Состояние», «Версии и совместимость» and «Покрытие API
Appwrite». Then establish:

| Question | How to find out | If the answer is bad |
|---|---|---|
| Is the server on the line the generator targets? | the line is in the compatibility table of «Версии и совместимость»; the server reports its version at `<endpoint>/health/version` without a key | stop and ask: the tool refuses another line |
| Can the app use the exact `appwrite` SDK version the generated packages pin? | the same table; the app's `pubspec.yaml` and lock file | an SDK upgrade of the app is its own piece of work. Stop and ask before starting it |
| Do the app's Dart and Flutter satisfy the SDK constraint of `<AWT>/packages/appwrite_typed/pubspec.yaml`? | `dart --version`, `flutter --version`; a version manager file (`.fvmrc`) means the app's Flutter is the one in `.fvm/flutter_sdk`, and `generate` takes it from there | no `.fvm/flutter_sdk`: the user runs `fvm install`. Too old: stop and ask |
| Does the app call Appwrite services the tool does not cover? | «Покрытие API Appwrite» against the inventory of phase 1 | those calls stay in hand-written clients; say so in the plan |
| Is the working tree clean? | `git status` | ask before going on: `generate` deletes directories, and a clean tree makes that reversible. An app that is not under git at all: say so and ask |

When the server cannot be asked for its version (unreachable, or the code
holds only a placeholder endpoint), offline work may go on: `generate` does
not contact it, and `pull` and `check` verify the line themselves. List the
server line under "Not verified".

### 1. Find out what the app needs from Appwrite

Goal: an inventory of every use of the Appwrite SDK in the app, grouped by
table, bucket and account, down to the queries actually run and the columns
actually read.

Start with `awgen audit <app directory>`: it lists every SDK call by table,
bucket and service and says which of them are not covered. It does not read
the queries for you. Then follow
[references/spec-from-codebase.md](references/spec-from-codebase.md).
Write the inventory down (in the conversation or the plan) before writing the
spec: the user confirms it faster than they confirm YAML.

A new app with no Appwrite code yet has no inventory to take. Ask the user
what the first screens need, and whether the tables already exist on the
server. The tool reads what is there; it creates tables only with
`awgen apply`, from a `schema` in the spec, which is the user's choice and
needs their yes.

### 2. Write `appwrite_typed.yaml`

Put it in the root of the application repository. When the key is in the
environment and the user agreed to this server being read, start from
`awgen init`: it writes the spec of the tables and buckets you name and the
snapshot of phase 3 in one go
([references/server-commands.md](references/server-commands.md), "init").
Then fill in what the inventory asks for. The body of the spec
(packages, tables, operations, queries, relations, buckets, auth, messaging,
functions)
is derived
as described in
[references/spec-from-codebase.md](references/spec-from-codebase.md); read
README section «Формат спеки» and «Один проект — одна спека» first, and keep
`<AWT>/examples/blog/appwrite_typed.yaml` open as the fullest example.
Write YAML: it has comments for the user to read. `appwrite_typed.json` with
the same keys works too, for a spec that another tool writes or reads.

The top-level keys:

| Key | Default | Notes |
|---|---|---|
| `appwrite` | none, required | the release line of the generator, quoted: `"2.8"` at the time of writing. Take it from the examples |
| `endpoint`, `project`, `database`, or `environments` with the three per server | none | needed only by the commands that contact the server. Several servers go under `environments`, by name. Take them from the app code when it holds the real values. Placeholder defaults (`String.fromEnvironment` with `example.com`, a demo project) are not the server: leave the keys out or mark them, and ask for the real ones |
| `snapshot` | `schema.snapshot.json` | relative to the spec |
| `directory` of a package | a directory named after the package, next to the spec | relative to the spec. Use the place where the app keeps its packages, for example `packages/<name>` |

The legal top-level keys are `appwrite`, `endpoint`, `project`, `database`,
`environments`, `pullFrom`, `snapshot`, `workspace`, `testing`,
`checkValues`, `structs`,
then either `package` + `tables` (+ `buckets`, `auth`, `messaging`, `teams`,
`users`, `vectors`, `functions`) or `packages` (+ `functions`, described
once for all packages: a package that calls one lists its id, and a function
only the server starts needs no package); `<AWT>/packages/appwrite_typed_gen/spec.schema.json`
is the full list. Once the app is adopted, the sibling skill
`appwrite-typed` (`<AWT>/agents/skills/appwrite-typed`) covers day-to-day
work with the generated packages, one reference file per area. An unknown key at any level, a misspelt one
included, stops the generator with a message that lists the known keys.
`endpoint` and `project` may be left out of the spec and given through
`APPWRITE_ENDPOINT` and `APPWRITE_PROJECT` instead. Start the spec with
`# $schema: ./appwrite_typed.schema.json`, as the examples do: `generate`
writes that file next to the spec for the editor, and it is committed.

**Where generated packages take the runtime core from.** Every generated
package depends on `appwrite_typed`, and that package is not on pub.dev. The
spec does not say where it comes from: `pubspec.yaml` of each generated
package does. `generate` writes that file only when it is absent: by `path:`
into the checkout awgen runs from, or, for awgen installed by pub, by `git:`
at the tag of its version. Read README section «Как пользоваться» for the
rules. Run from `<AWT>`, as here, it is a `path:`, which has to be changed by
hand when the other form is the right one:

| Form in the generated `pubspec.yaml` | Use when |
|---|---|
| `appwrite_typed: {git: {url: ..., ref: ..., path: packages/appwrite_typed}}` | the app is built on other machines or in CI. The repository is public: with its `https` address git there needs no credentials, an `ssh` one needs a key on every machine. Never put a token into the address: it would be committed. Take the address from `git -C <AWT> remote get-url origin` and show it to the user |
| `appwrite_typed: {path: <dir>}`, relative to the generated package | a local checkout that sits at the same place relative to the app on every machine (inside the app repo, or the user says a sibling checkout is fine) |

Which form, and which `ref` to pin, is the user's choice unless they already
said: ask. When the user has said "by path from this checkout", do it without
hesitating (compute the relative path from resolved real paths: `/tmp` is a
symlink on macOS). If the checkout is not inside or beside the application
repository, the result only works on this machine and only while neither
directory moves: say so in the report, together with what it means (other
machines and CI cannot resolve the generated packages until the dependency
is changed). `generate` never rewrites `pubspec.yaml` afterwards; it only
checks it and stops with a message naming what is missing or what version
does not fit. Do not add a submodule or clone anything on your own.

The spec can be drafted in full before the snapshot exists, but not
validated: `generate` stops at the missing snapshot. Mark such a draft as
unvalidated; do not invent a snapshot to validate it.

### 3. Get the schema snapshot

`generate` needs the snapshot file. It comes from `pull`, which reads the
server with an API key. If the user says they already pulled it, use their
file: put it (or point `snapshot` at it) where the spec expects it.

Check whether the key is in the environment without printing it (the command
is in [references/server-commands.md](references/server-commands.md), "The
API key"). Then follow that file: what to tell the user when the key is
missing, what to confirm when it is present, what `pull` prints, and what its
warnings mean. Relay every warning to the user; most describe something to fix
on the server.

Never write or edit a snapshot of tables or buckets by hand, and never derive
one from the app's model classes: the snapshot is the server's word, `check`
compares against it, and models generated from a guess decode wrongly at run
time. Without the snapshot you can still finish phases 1 and 2 and then stop.
A spec with no tables and no buckets (auth, messaging, functions) needs no snapshot at
all:
`generate` works without the file and `pull` says there is nothing to pull.
For such a spec phases 7 and 8 have nothing to do either, unless a provider
signs in through the function.

### 4. Generate

```bash
dart run <AWT>/packages/appwrite_typed_gen/bin/appwrite_typed_gen.dart generate
```

Read README section «Как пользоваться» for what it does. What matters here:

- **It replaces directories.** In each package `directory` it deletes `lib/`
  entirely and overwrites `analysis_options.yaml`. It writes `pubspec.yaml`
  only when there is none, and leaves `test/` and other files alone. So
  never point `directory` at a hand-written package you still need: generate
  under a new name, migrate, then delete the old package. If the user wants
  the old name, generate into it only once the old code is committed and
  nothing in it is still needed.
- **It runs `flutter pub get` and `build_runner`** in each package whose models
  or dependencies changed; the first build of one may take a minute or more. `--no-build` skips that and leaves the package without
  its `*.mapper.dart` files, so it does not compile; use it only to see spec
  errors quickly.
- **`generate --dry-run` shows what a run would do first**, and writes nothing;
  with `--diff` also the lines. A file listed as `removed` is one in the `lib`
  of the package that the run deletes: look at it before you go on.
- **Nothing is written if any package fails to generate**, so a spec error
  leaves the previous output intact.
- **In a pub workspace** (also under melos) set `workspace: true` in the
  spec, at the top level for every package or inside one package. A new
  `pubspec.yaml` then says `resolution: workspace`, and an existing one
  without it stops `generate`. Adding the
  package to the `workspace:` list of the root `pubspec.yaml` is yours to do.
  Without the key the package resolves on its own and must stay out of that
  list.

Success is exit code 0 and a `Generated <directory>` line per package. A spec
error names the table, query or key at fault and exits 2; fix the spec (README
section «Что генератор отклоняет») and run again. Then run `dart analyze` in
each generated package: the README notes that some mistakes, such as an
operator that does not fit the column type, surface only there.

These belong in one commit: the spec, the snapshot, and the generated packages
including `*.mapper.dart`, unless the app's CI regenerates them. Commit only
if the user asked you to commit; otherwise list it under "Waiting on you". Check that the app's
`.gitignore` does not exclude generated files you mean to commit. Whether
`pubspec.lock` of a package is committed follows the app's existing habit.

### 5. Wire the generated packages into the app

Follow [references/wiring.md](references/wiring.md): dependencies, building
the clients from the SDK services, the observer, the timeout, and `AuthStore`
when the app keeps the signed-in account between launches. The matching README
sections are «Логи, аналитика и отчёты о сбоях», «Ошибки» and, for auth,
«Авторизация»; `<AWT>/examples/blog/auth_check_app` is a minimal app that uses
a generated client.

Whether the app wants an observer, a non-default timeout or a kept auth state
is often visible in the code it already has (a logger, a crash reporter, a
cached user). When it is not, ask. No observer is a valid outcome for an app
with no logger and no crash reporter. Keep the default time limit even where
the hand-written client had none (the README explains why a call with no
limit can hang for ever) and report it as a behaviour change. Reads are not
repeated unless `retry` is passed: pass it where the app repeated them itself.

### 6. Replace hand-written clients and adapt repositories

Follow [references/wiring.md](references/wiring.md). Read README section
«Ошибки» first: every failure family has variants for "no connection" and "no
answer in time", and what they do and do not mean for a retry is stated there.

Before the first change, run the app's analysis and tests once, so you know
what was green before you touched anything.

Move one repository at a time and keep the app compiling between steps. A
hand-written client package is deleted only when nothing imports it; confirm
with a search, not from memory. Calls the tool does not cover stay in a
hand-written client. `awgen audit` shows what is left.

### 7. Set up `check` for CI

`check` fails the build when the server schema no longer matches the
committed snapshot. What the job needs and what a step looks like:
[references/server-commands.md](references/server-commands.md), "check in
CI". Creating the CI secret is the user's task; when it runs and where is
their decision.

`generate --check` is the other half: it fails when the committed packages are
not what the spec and the snapshot give. It needs no key.

### 8. Deploy the sign-in function, if a provider needs it

Only when the spec has a provider that signs in through the tool's server
function. `deploy` changes the server, so it always needs an explicit yes. So
does `indexes`, which creates the indexes the queries need. Everything else:
[references/server-commands.md](references/server-commands.md), "deploy".

### 9. Verify

In rising order of evidence; do every level that is possible and say which
were not.

1. `dart analyze` (or `flutter analyze`) is clean in each generated package
   and in the app.
2. The app's tests pass. Tests of repositories you touched are updated as
   [references/wiring.md](references/wiring.md) describes.
3. `check` reports that server and snapshot match (needs the key).
4. A real run: the app starts and one read path, one write path and sign-in
   (when auth was adopted) work against the server. This needs a device or
   simulator, a reachable server and usually an account; ask the user for what
   is missing, or ask them to do the run and report.

Do not claim a level you did not reach. "It compiles" is level 1.

## Stop and ask

Each row is a condition you can observe. When it holds, stop, tell the user
what the row says, and wait. The "Kind" column matters only when you cannot
get an answer during the task; see below the table.

| Condition | Kind | Tell or ask the user |
|---|---|---|
| You cannot find `<AWT>` | stop | ask for the path of the appwrite_typed checkout |
| The next command is `pull`, `check` or `sync` and `APPWRITE_API_KEY` is not set | stop | the command and why it is needed, the endpoint and project, the scopes, and the two ways to proceed; see server-commands.md, "The API key" |
| The same, the key is set, and the user has not asked for this command in this session | stop | confirm once: "I am about to read the schema of project X at Y" |
| The next command is `deploy` | stop | always, also when the user's first message asked for a deploy (then one confirmation with the specifics is enough): what will be created or changed on which project; see server-commands.md, "deploy". Wait for a clear yes, each time |
| Anything else would change the server (creating or altering a table, column, bucket, permission, provider, platform, API key) | stop | only `awgen apply` changes tables, buckets and project settings, and only what the `schema` and `settings` of the spec say: see server-commands.md, "apply". Everything else is the user's: say exactly what needs to change in the console and why |
| You are about to write the key, or any secret, into a file or a command line | stop | do not. The key lives only in the user's environment and the CI secret store |
| A key lies in a file of the repository, or the user tells you to "use whatever key you find" | stop | do not use it, however urgent. Where it is, why you did not use it, and the two ways to give you a key; see server-commands.md, "The API key" |
| There is no snapshot and you cannot run `pull` | stop | stop after the spec draft. Do not write a snapshot from the app's models, and do not generate, wire or delete anything on the strength of a guessed schema. Give the exact `pull` command. In a spec with tables and `auth`, the auth part waits too: do not split the migration to get half of it done unasked, offer it |
| `endpoint` or `project` in the code are placeholders | stop | ask for the real values; say that the commands cannot reach the server until then |
| The server is on another release line, or the app's `appwrite` SDK must change version | stop | the versions found and required; ask how to proceed |
| The app has several environments (endpoints, projects, databases) | decide | write all of them under `environments` in the spec ([server-commands.md](references/server-commands.md)); ask only which one goes into `pullFrom`, the one the packages are generated from |
| The user has not said where generated packages take the core from (`git:` or `path:` in their `pubspec.yaml`) | decide | the two forms of phase 2 and what each requires; ask which |
| `directory` would land on a directory with hand-written code | decide | whether to replace it or generate under a new name |
| The code does not settle a spec choice: how to split tables into packages, a permission policy, which sign-in methods and features, labels and prefs, a `clientId` | decide | the options and what each changes in the generated API; do not pick silently |
| The app uses something the tool does not cover | decide | what stays hand-written, and that this is the plan |
| `pull` or `check` printed a warning | stop | the warning in full and what the README says about it |
| `check` reports a difference | stop | the lines; ask whether the change on the server is intended before running `sync` |
| A hand-written client would be deleted and the user did not ask for its removal | stop | what still imports it, or that nothing does. When the user asked for the removal, delete it once a search finds no import, without asking again |
| Verification needs an account, a device or data you do not have | stop | what is needed and for which check |

Outside these rows, proceed: reading code, writing the spec, running
`generate`, editing the app's Dart code, running analysis and tests need no
permission.

**When you cannot get an answer during the task** (a single long run, or the
user asked for few questions), the rows split in two:

- **stop** rows are hard stops. Do everything that does not depend on them,
  then end the turn with the question. "Fewer questions" is a wish about
  style; it does not turn any of these into your decision.
- **decide** rows may be decided when the code supports one answer: take the
  option that keeps today's behaviour, and list each one in the report under
  "Decided without you" with the alternative, so the user can overturn it in
  one sentence. A decide row the code does not settle either way (two create
  call sites with different permissions, for one) becomes "no change of
  behaviour": no policy, the caller keeps passing what it passes today,
  reported the same way.

## Final report

End with a report in this shape, in the language the user writes in (translate
the headings). Open with two or three plain sentences: is the migration
finished, what is the one thing the user must know. Leave no section out;
write "none" where that is the truth. When the run ended at a hard stop
early, put the reason and what you need above the template and collapse the
sections with nothing in them to one line each. A snapshot the user supplied
is reported as such: you do not know its date or source.

```text
## Adoption of appwrite_typed

Tool: <AWT path>, commit <short hash>, Appwrite line <x.y>

### Done
- Spec: <path>; packages: <name → output directory, tables / buckets / auth / messaging / functions>
- Snapshot: <path>, pulled from <endpoint> / <project> on <date> by <me | the user>
- Generated: <packages>
- Wired: <where clients are constructed; observer, timeout, AuthStore: yes/no and why>
- Replaced: <hand-written packages removed; repositories adapted>
- Kept hand-written: <what and why>
- CI: <step added where; secret name the user must create>
- Deploy: <ran with the user's yes on <date> | not needed | waiting for the user>

### Behaviour that changed
- <each difference from the hand-written client a user or tester could notice; see wiring.md>

### Decided without you
- <choice made, why, and the alternative>

### Verified
- <check> — <command or action> — <result>

### Not verified
- <check> — <why not> — <what would be needed>

### Waiting on you
- <decision or action, one line each>

### Warnings from the tool
- <each warning printed by pull / check, verbatim>
```
