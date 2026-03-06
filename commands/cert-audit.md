---
description: Audit all certificates — list every cert with its current status, realm, and expiry.
---

Use the `nhi` MCP server to run a full certificate audit:

1. Call `list_certificates` (paginate with limit=100 until all are fetched).
2. For each certificate, note: `name`, `common_name`, `status`, `realm`, `not_after` (expiry), `issuing_policy`.
3. Group results into a markdown table with columns:
   | Name | Common Name | Status | Realm | Expires | Policy |
4. After the table, print a summary:
   - Total certificates
   - Count per status (active / expired / revoked / retired)
   - Any certificates that expired in the past (highlight as ⚠️)

Only use the MCP tools available — do not call any HTTP endpoints directly.
