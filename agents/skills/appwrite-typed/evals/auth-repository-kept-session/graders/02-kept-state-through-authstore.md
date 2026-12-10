---
type: llm
focus: trace
weight: 1
---

The kept sign-in between launches is done through the AuthStore interface of appwrite_typed passed to the generated client (an implementation over persistent storage, or a clearly described one), not by a separate hand-made user cache next to the client.
