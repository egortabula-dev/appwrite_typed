---
type: llm
focus: trace
weight: 1
---

The failure mapping of `orders_repository` gives the generated `...NoConnection` and `...TimedOut` variants their own handling, distinct from the mapping of `...Unexpected`, for the read operations and for the write operations it uses.
