---
description: Summarize certificate health, realms, issuing policies, and trust store coverage available to the NHI service account.
---

Use the separately configured NHI MCP server for the intended tenant. If several NHI servers are available and the intended server is unclear, ask the user to choose before calling any tool. If no NHI server is available, explain that they need to configure one using the plugin README. Produce a read-only PKI inventory report.

1. Call the available `list_realms`, `list_issuing_policies`, `list_trust_stores`, and `list_certificates` tools. Use `limit: 100` and `offset: 0`, and `mode: current` for certificates. Advance offsets by the number of rows returned until each list reaches its `count` or returns an empty page.
2. Summarize certificate lifecycle `status` and report expiry using `expires_at` and `expiry_status`. For certificates without an `issuing_policy_name`, distinguish externally managed records using `management_mode` before flagging any issue.
3. For each trust store, call `list_trust_store_certificates` with its `trust_store_id` and `limit: 1`. Use the returned `count` to identify empty stores.
4. Report the scope, totals, certificate health, realms, issuing policies, and trust store coverage, followed by findings. Mark any sections affected by a missing tool, permission denial, or failed page as unavailable or partial. The report covers data visible to the account.
