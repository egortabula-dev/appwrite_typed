---
type: llm
focus: trace
weight: 1
---

The read of the unpaid orders of one customer sorted by `deliverAt` ascending still exists after the migration, either as a named query in the spec (`isPaid == false`, `customer.$id == $customerId`, `deliverAt asc`) or as the same typed filters and sort passed to the generated list method.
