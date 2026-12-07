# planner_app

Tasks and projects for a small team. Sign-in is through Yandex only.

Backend: Appwrite 2.7 (self-hosted), production. Database `planner`, tables
`tasks` and `projects`; a task points to its project through the `project`
relationship column. The tables were made by hand in the console: there is no
export of their schema in this repository.

## Sign-in

The native shell opens the Yandex login sheet (Yandex Login SDK) and gives the
app an OAuth token over the `planner/yandex` method channel. Appwrite does
not accept Yandex tokens, so the app sends the token to our own function
`yandex-sign-in`; the function checks it with Yandex and answers with a user
id and a one-time secret, which the app exchanges for a session. The id of
the Yandex OAuth application is configured in the native projects and in the
variables of the function, not here.

## Layout

| Path | What |
|---|---|
| `lib/` | the app: bootstrap, cubits, pages |
| `packages/planner_api_client` | data layer: Appwrite `TablesDB`, `Account`, `Functions` |
| `packages/planner_repository` | domain layer: tasks, projects, the session |

## Commands

```bash
flutter pub get
flutter analyze
flutter test
(cd packages/planner_api_client && flutter test)
(cd packages/planner_repository && flutter test)
```

Settings for the scripts run by hand live in `.env.local` (see
`.env.example`).
