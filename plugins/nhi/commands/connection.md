---
description: View, test, or reconfigure the NHI MCP connection.
argument-hint: "[test|change|fix]"
disable-model-invocation: true
---

The requested action is `$ARGUMENTS`.

- With no argument, or with `status` or `show`, direct the user to `/mcp` to see the NHI server status. Mention `/nhi:connection test` and `/nhi:connection change`.
- With `test`, call an advertised read-only list tool on this plugin's NHI MCP server with `limit: 1`. Prefer `list_realms`. If it is unavailable, use the first available tool from `list_certificates`, `list_issuing_policies`, and `list_trust_stores`. A successful empty list still verifies that the connection and the selected read permission work. If none of these tools is available, report that the read test could not run and direct the user to `/mcp`.
- With `fix` or `troubleshoot`, run the same test. For HTTP 401, ask the user to check the service account token and its portal. For HTTP 403 or MCP error `-32001`, ask them to check the service account permissions. If discovery fails or the server exposes no tools, ask the portal administrator to check **Allow MCP Access** and the account's permissions. For HTTP 404, compare the URL with **Configure MCP** in the portal. For transport failures, check HTTPS connectivity. A generic MCP failure does not identify its cause.
- With `change`, `switch`, or `reset`, direct the user to **Configure options** for NHI in the Installed tab of `/plugin`. Ask them to enter the HTTPS MCP URL and the service account token issued for that portal in the configuration dialog. They can then run `/reload-plugins` and `/nhi:connection test`.

Keep the token in Claude Code's masked configuration dialog. Do not ask for it in chat, inspect local credentials, repeat raw connection errors, or fall back to direct HTTP calls.
