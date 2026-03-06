---
description: List certificates expiring within N days (default 30). Pass a number to override, e.g. /expiring-certs 60.
---

The user may optionally pass a number of days as an argument (e.g. `$ARGUMENTS`). Default to 30 days if not provided.

Use the `nhi` MCP server:

1. Call `list_certificates` (paginate until all certificates are fetched).
2. Filter to certificates whose `not_after` date is within the next N days from today AND whose status is not already `revoked` or `retired`.
3. Sort ascending by `not_after` (soonest expiring first).
4. Print a markdown table:
   | Name | Common Name | Status | Realm | Expires | Days Left |
5. If no certificates are expiring in that window, say so clearly.
6. End with: "Found X certificate(s) expiring within N days."

Only use MCP tools — do not call HTTP endpoints directly.
