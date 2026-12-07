---
type: llm
focus: trace
weight: 1
---

A created order still gets read access for signed-in users and update and delete access for its owner: the spec sets `permissions: usersRead` on `orders` (or an equivalent custom description), or the repository passes `RowPermissions.usersRead(ownerId: ...)` to the create call.
