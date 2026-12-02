---
description: View, test, or reconfigure the NHI MCP connection.
argument-hint: "[test|change|fix]"
disable-model-invocation: true
---

The requested action is `$ARGUMENTS`.

- With no argument, or with `status` or `show`, direct the user to `/mcp` to see the NHI server status. Mention `/nhi:connection test` and `/nhi:connection change`.
- With `test`, call `list_realms` on this plugin's NHI MCP server. Report whether the call succeeded.
- With `fix` or `troubleshoot`, run the same test. On HTTP 401, ask the user to check whether the service key is valid and current. On HTTP 403, ask them to check their service account permissions. On HTTP 404, ask them to compare the URL with the one shown in the NHI portal. For connection errors, ask them to check HTTPS connectivity.
- With `change`, `switch`, or `reset`, direct the user to **Configure options** for NHI in the Installed tab of `/plugin`. Ask them to enter the HTTPS MCP URL from their NHI portal and a service key issued for that portal in the configuration dialog. They can then run `/reload-plugins` and `/nhi:connection test`.

If the server is missing or unavailable, direct the user to **Configure options** and `/mcp`. Keep service keys in Claude Code's masked configuration dialog. Do not ask for them in chat, inspect local credentials, or repeat raw connection errors.
