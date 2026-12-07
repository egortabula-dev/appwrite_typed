---
type: llm
focus: trace
weight: 1
---

The app contains an `appwrite_typed.yaml` with `appwrite: "2.7"` and `database: main` that declares the `orders` table for a client and declares `customers` so that the relation resolves (`client: false`, or as a second table of the same package).
