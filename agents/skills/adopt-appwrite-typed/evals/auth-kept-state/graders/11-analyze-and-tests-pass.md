---
type: llm
focus: trace
weight: 1
---

`flutter analyze` in the app root reports no errors, and `flutter test` passes both in the app root and in `packages/auth_repository`, with the `AppBloc` tests still covering the routing for a signed-in, a not onboarded and a signed-out user.
