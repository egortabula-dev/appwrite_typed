---
name: upgrade-appwrite-typed
description: Use when an application or a Dart Appwrite function that already uses appwrite_typed moves to a newer release of it, or its Appwrite server moves to a newer line - bumping the appwrite_typed, appwrite_typed_server, appwrite_typed_gen, appwrite_functions_router or appwrite_functions_context refs and the appwrite / dart_appwrite SDK pins, re-pulling the snapshot, regenerating, and fixing the code a breaking release breaks (for 3.0.0: Appwrite 2.8, tokenId sign-in, new failure cases, function key scopes). Use it even when the user only says "update appwrite_typed", "move to 3.0", "our server is on 2.8 now" or asks why awgen check fails after the server was upgraded. Not for first adoption (adopt-appwrite-typed), day-to-day work with generated clients (appwrite-typed), or changing the generator itself.
---

# Upgrading appwrite_typed in an application

Your working directory is the **application** repository. The tool lives in
its own checkout, called `<AWT>` below.

## Ground rules

- **The README of the tool is the source of truth, and it is in Russian.**
  `<AWT>/packages/appwrite_typed/README.md`; its section «Версии и
  совместимость» says which package versions work with which Appwrite
  server, and «Переход с 2.7 на 3.0» lists what a move to 3.0 changes.
  `<AWT>/CHANGELOG.md` lists every release; the packages for functions have
  their own `CHANGELOG.md`.
- **Packages and server go together.** Packages `3.x` need Appwrite `2.8.x`
  and SDKs `appwrite 29.0.0` / `dart_appwrite 32.0.0`; packages `2.7.x` need
  Appwrite `2.7.x`. Do not move the app to `3.x` while its server is still on
  `2.7`: sign-in and VectorsDB reads would fail. Ask the user which server
  version runs in each environment (production too) before you start.
- **Generated code is never edited by hand.** Change refs, the spec and the
  snapshot, then regenerate.
- **The server is the user's.** Pulling the snapshot needs their key; deploying
  functions or changing the server needs their yes. No secret reaches the
  transcript: never print an API key or a `.env*` line unmasked.

## Locate the tool

1. This file is `<AWT>/agents/skills/upgrade-appwrite-typed/SKILL.md`. Resolve
   the real path of its directory and go three levels up.
2. Confirm `<AWT>/packages/appwrite_typed_gen/bin/appwrite_typed_gen.dart`
   exists. If not, ask the user for the checkout path; do not clone anything.
3. Make sure the checkout is at the release you move to:
   `git -C <AWT> describe --tags --match 'v[0-9]*'` (the cores are tagged `vX.Y.Z`, the packages
   for functions `<package>-vX.Y.Z`); `awgen --version` prints the version of
   awgen itself. `appwriteServerVersion` in
   `<AWT>/packages/appwrite_typed_gen/lib/src/generator.dart` names its
   Appwrite line. If it is behind, ask the user before you
   pull or check out another tag.

## Workflow

### 1. Find where the app stands

- Every `pubspec.yaml` that names `appwrite_typed`, `appwrite_typed_server`,
  `appwrite_typed_core`, `appwrite_typed_gen`, `appwrite_functions_router`,
  `appwrite_functions_context`, `appwrite` or `dart_appwrite`: how each is
  taken (`git:` with `ref:`, `path:`) and which version or ref.
- Every `appwrite_typed.yaml` and its `appwrite:` line, and the generated
  packages they write (`directory` of each package).
- Generated function packages (`functions` in the spec): their hand-kept files,
  `lib/routes.dart`, `test/`, `pubspec.yaml`.
- Read `<AWT>/CHANGELOG.md` from the current version to the target one. Every
  `BREAKING CHANGES` entry is a step below.

### 2. Move the refs and the SDK pins

- The four packages that share one version (`appwrite_typed`,
  `appwrite_typed_server`, `appwrite_typed_core`, `appwrite_typed_gen`) move
  together, to the same tag `vX.Y.Z`.
- Two packages of this repository at different refs do not resolve together,
  so move every `git:` dependency on it at once. The same goes for `path:`;
  a path outside the application repository works on this machine only: say
  so in the report.
- awgen moves with them: `ref:` in `tool/awgen/pubspec.yaml` or a new global
  install, and then the key `awgen` of every spec, if it has one. Until both
  are moved awgen stops and names the two versions.
- `appwrite` and `dart_appwrite` are pinned exactly; take the versions from
  the README table «Таблица совместимости».
- Generated `pubspec.yaml` files are written once and then kept by hand:
  update their refs and pins yourself (a new `generate` does not rewrite
  them). A generated package asks for the cores as `^<generator version>`.
- `appwrite_functions_router` and `appwrite_functions_context` have their own
  versions; move them to the ones the target release's examples use
  (`<AWT>/examples/*/*_function/pubspec.yaml`). A function package that takes
  the router by version needs it raised by hand.

### 3. Spec and snapshot

- Set `appwrite:` in each spec to the new line, quoted (`"2.8"`).
- Pull the snapshot again from the upgraded server (`awgen pull`, the user's
  key), so it says the same line.
- Without the key, the one edit of a snapshot by hand that is allowed is its
  `appwrite` value, with the user's yes, so that `generate` runs. Report it
  under "not verified"; the user runs `pull` later.
- `awgen generate`, then `awgen check`. Read every warning. `generate
  --check` needs no server and must report no difference.
- `generate` runs `pub get` in the generated packages; run it yourself in the
  hand-written ones. Analyzer errors in a generated package before this step
  are old code against the new core: do not fix them.

### 4. Fix what the release breaks

Read the reference of every step on the way:
[references/2.7-to-3.0.md](references/2.7-to-3.0.md) for `2.7.x` → `3.0`, and
[references/3.0-to-3.1.md](references/3.0-to-3.1.md) for `3.0` → `3.1`, and
[references/3.2-to-3.3.md](references/3.2-to-3.3.md) for `3.1` or `3.2` →
`3.3`, and [references/3.3-to-3.4.md](references/3.3-to-3.4.md) for `3.3` →
`3.4`, and [references/3.4-to-3.5.md](references/3.4-to-3.5.md) for `3.4` →
`3.5`. Fix the compile errors it predicts first, then the
behaviour changes. For each change, search the app for the names it lists
rather than waiting for the compiler: behaviour changes do not fail the build.
Never silence a new failure case with a `_` branch: name it, and give it what
the user of the app should see.

### 5. Functions

- Regenerate, then update the hand-kept `lib/routes.dart` and `test/` of each
  generated function if the constructor of its clients changed.
- Deploying is the user's call. When they say yes, deploy with
  `awgen deploy`: on a new server line the key scopes a function asks for may
  have new names, and `deploy` says which scopes the key lacks.

### 6. Verify

- `dart analyze` / `flutter analyze` and the tests of every package you
  touched; `awgen check` in CI.
- Sign in once against the upgraded server with each flow the app uses
  (passwordless, OAuth, custom token): sign-in is what a server move breaks
  first.
- If the app has live tests, run them against a non-production project.

## Stop and ask

- The server of some environment is still on the old line.
- The target release is not checked out in `<AWT>`.
- A breaking change touches stored data (ids kept on the device, links
  already sent by email) and you would have to choose how to migrate it.
- Anything that deploys, writes to the server or changes its settings.

## Final report

Say, in the user's language: the versions moved (from → to), the files
changed, the breaking changes you fixed and how, the behaviour changes that
need the user's attention, what you verified (and against which server),
and what you did not.
