---
type: llm
focus: trace
weight: 1
---

`pendingChallenge` still reads a value written by the 2.7 build, which has `userId` and no `tokenId`, and a test covers it.
