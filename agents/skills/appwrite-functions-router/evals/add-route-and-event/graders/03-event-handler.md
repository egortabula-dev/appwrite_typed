---
type: llm
focus: trace
weight: 1
---

The router has an `onEvent` handler whose pattern matches the event Appwrite sends when a user is deleted (`users.*.delete`, or a broader pattern such as `users.*` that still reaches it), and that handler deletes every note whose owner is the deleted user, taking the user id from the event payload (`req.jsonMap[r'$id']`) or from `req.event`.
