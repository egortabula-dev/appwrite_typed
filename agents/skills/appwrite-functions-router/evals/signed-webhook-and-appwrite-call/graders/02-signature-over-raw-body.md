---
type: llm
focus: trace
weight: 1
---

The webhook route checks an HMAC-SHA256 of the raw body bytes as they arrived (`req.bytes` or `req.text` encoded as UTF-8, not a re-encoded `req.json`) against the `x-signature` header in the form `sha256=<hex>`, with a comparison that does not stop at the first differing byte. A missing header is answered 401 and a wrong signature 403 (or both 401), through RouteError.
