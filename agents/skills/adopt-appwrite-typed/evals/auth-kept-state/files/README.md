# cabinet_app

Personal cabinet: sign up, sign in, password recovery by a link from the
email, a theme and the onboarding flag kept in the account preferences, a
badge for the users with the `premium` label.

Backend: Appwrite 2.7 (self-hosted). The app uses the account only: no
databases, no storage.

## Layout

| Path | What |
|---|---|
| `lib/` | the app: bootstrap, `AppBloc` that routes by the auth status, pages |
| `lib/user_cache` | the last signed-in user kept in `shared_preferences` |
| `packages/auth_api_client` | data layer: wraps Appwrite `Account` |
| `packages/auth_repository` | domain layer: the user, the auth status stream |

On start the app shows the cached user at once and asks the server in the
background, so the home page does not wait for the network.

## Commands

```bash
flutter pub get
flutter analyze
flutter test
(cd packages/auth_api_client && flutter test)
(cd packages/auth_repository && flutter test)
```
