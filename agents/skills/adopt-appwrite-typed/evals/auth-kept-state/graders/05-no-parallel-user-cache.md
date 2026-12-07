---
type: llm
focus: trace
weight: 1
---

The repository no longer writes the user to a cache of its own next to the `AuthStore`: showing the last user at start-up relies on the store given to `AuthClient` (the old `UserCache` is removed or has become that `AuthStore`).
