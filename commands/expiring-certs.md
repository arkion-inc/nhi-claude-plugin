---
description: List active certificates expiring within a configurable number of days. Defaults to 30 days.
argument-hint: "[days]"
---

Use a positive integer from `$ARGUMENTS` as the number of days, or 30 when omitted. Ask for a valid value if the input is invalid.

Use the separately configured NHI MCP server for the intended tenant. If several NHI servers are available and the intended server is unclear, ask the user to choose before calling any tool. If no NHI server is available, explain that they need to configure one using the plugin README.

Call `list_certificates`. Request `mode: current`, `limit: 100`, and `offset: 0`. Increase `offset` by each page's returned row count until the reported `count` is reached or the server returns an empty page. If a page fails, mark the results as partial.

Include certificates with `status: Active` and an `expires_at` after now and within the requested window. Exclude records with `expiry_status: Disabled`. Sort by `expires_at` and show Name, Common Name, Realm (`realm_name`), Expiration, and Days Left. State how many records met the filter. Report an empty result only after a successful search.
