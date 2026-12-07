---
type: llm
focus: trace
weight: 1
---

The repository maps the generated sign-in and sign-up failures to its own ones (`SignInInvalidCredentials` to invalid credentials, `SignUpAlreadyExists` to email already in use, the `...RateLimited` variants to too many attempts) and gives the `...NoConnection` and `...TimedOut` variants their own handling, distinct from the unknown failure.
