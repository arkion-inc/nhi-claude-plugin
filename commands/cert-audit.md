---
description: Audit the current certificates accessible to the NHI service account.
---

Use `list_certificates` from the MCP server bundled with this plugin. Request `mode: current`, `limit: 100`, and `offset: 0`. Increase `offset` by each page's returned row count until the reported `count` is reached or the server returns an empty page. If a page fails, mark the audit as partial.

Show a table with `name`, `common_name`, `status`, `realm_name`, `expires_at`, and `issuing_policy_name`. Summarize the returned lifecycle statuses. Use `expiry_status` to flag expired or disabled certificates, including active certificates whose expiry is already in the past.

Keep the audit within the permissions of this account. Report missing tools or unavailable data explicitly.
