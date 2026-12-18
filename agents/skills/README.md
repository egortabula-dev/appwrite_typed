# Skills for AI coding agents

Skills teach an AI coding agent how to work with appwrite_typed in an
application repository. Each skill is a folder with a `SKILL.md` (when to use
it and the workflow) and `references/` (detail the agent reads only when the
task needs it).

| Skill | Use it when |
|---|---|
| [`adopt-appwrite-typed`](adopt-appwrite-typed/SKILL.md) | an app that talks to Appwrite by hand moves to appwrite_typed for the first time: inventory, first spec, first `generate`, replacing hand-written clients, CI check |
| [`appwrite-typed`](appwrite-typed/SKILL.md) | an app or a function already uses generated packages: changing the spec, writing repositories, auth, Realtime, files, functions, server code, errors, tests |
| [`upgrade-appwrite-typed`](upgrade-appwrite-typed/SKILL.md) | an app or a function already on appwrite_typed moves to a newer release, or its server to a newer Appwrite line: refs and SDK pins, spec and snapshot, regeneration, fixing breaking changes (2.7 → 3.0 listed), redeploying functions |
| [`appwrite-functions-router`](appwrite-functions-router/SKILL.md) | an Appwrite Dart function is written with `appwrite_functions_router` and `appwrite_functions_context`, by hand or inside a package appwrite_typed generated: routes, middleware, typed errors, schedule and event triggers, tests, deploy, and recipes for webhooks, CORS, calls to Appwrite and handlers safe to repeat |

The skills read the README and the examples of this repository, so they
expect a checkout of it on the machine. They find it from their own path;
when a skill is copied without the repository, it asks for the path.

## Install

### Claude Code

Claude Code loads skills from `~/.claude/skills/` (every project) and from
`.claude/skills/` of a project. Link the folders rather than copying them, so
that a `git pull` of this repository updates the skills:

```bash
mkdir -p ~/.claude/skills
ln -s <path to appwrite_typed>/agents/skills/appwrite-typed ~/.claude/skills/appwrite-typed
ln -s <path to appwrite_typed>/agents/skills/adopt-appwrite-typed ~/.claude/skills/adopt-appwrite-typed
ln -s <path to appwrite_typed>/agents/skills/appwrite-functions-router ~/.claude/skills/appwrite-functions-router
ln -s <path to appwrite_typed>/agents/skills/upgrade-appwrite-typed ~/.claude/skills/upgrade-appwrite-typed
```

For one application only, link into `<app>/.claude/skills/` instead. Claude
Code then offers the skill by its description; `/appwrite-typed` calls it by
name.

### Other agents

An agent that reads `AGENTS.md` (Codex, Cursor, Gemini CLI and others) does
not load skill folders by itself. Add a line to the `AGENTS.md` of the
application that points at the skill:

```markdown
Before working with appwrite_typed or its generated packages, read
<path to appwrite_typed>/agents/skills/appwrite-typed/SKILL.md and follow it.
```

The skill names its reference files with relative links, so any agent that
can read files can follow them.

## Keep a skill true to the code

- `python3 agents/skills/<skill>/scripts/check_references.py` lists
  every type or call named in the skill that the packages and examples lack.
  CI runs it (`.github/workflows/agent_skills.yml`), so a rename in the code
  fails the build until the skill follows.
- A change in behaviour that a skill describes updates the skill in the same
  pull request, like the README.

## Evals

Each skill has `evals/<case>/`: a prompt, the expected outcome and one grader
per checked statement, in the layout `claude plugin eval` reads. A case with
input files has `place-files.sh`, which builds the application the agent works
in. Run them from the skill folder (real, billed model runs):

```bash
claude plugin eval . --scaffold --allow-tools Write,Edit,Bash
```
