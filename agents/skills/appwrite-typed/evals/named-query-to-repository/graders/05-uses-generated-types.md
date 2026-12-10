---
type: llm
focus: trace
weight: 1
---

The repository calls the method with the generated typed parameters (an id extension type such as AuthorId/PostId or the generated relation id, an int for likes) and reads PartialList items, without falling back to the raw Appwrite SDK.
