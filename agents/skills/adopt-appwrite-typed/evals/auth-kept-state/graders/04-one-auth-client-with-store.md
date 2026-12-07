---
type: llm
focus: trace
weight: 1
---

The app constructs exactly one `AuthClient`, in its bootstrap code, and passes it `store: Some(...)` with an `AuthStore` implementation that reads and writes through `SharedPreferences`.
