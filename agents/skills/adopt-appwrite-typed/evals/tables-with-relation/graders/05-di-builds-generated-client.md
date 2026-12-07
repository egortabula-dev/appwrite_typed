---
type: llm
focus: trace
weight: 1
---

The bootstrap code constructs the generated `OrdersClient` with a `TablesDB` and the database id `main`, and no hand-written code outside the generated package calls `getRow`, `listRows`, `createRow`, `updateRow` or `deleteRow` of the SDK.
