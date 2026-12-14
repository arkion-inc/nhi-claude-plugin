---
description: View, test, or reconfigure the NHI MCP connection.
argument-hint: "[test|change|fix]"
disable-model-invocation: true
---

The requested action is `$ARGUMENTS`.

Use the separately configured NHI MCP server for the intended tenant. If several NHI servers are available and the intended server is unclear, ask the user to choose before calling any tool. If no NHI server is available, explain that they need to configure one using the plugin README.

- With no argument, or with `status` or `show`, direct the user to `/mcp` to see the NHI server status. Mention `/nhi:connection test` and `/nhi:connection change`.
- With `test`, call an advertised read-only list tool on the selected NHI MCP server with `limit: 1`. Prefer `list_realms`. If it is unavailable, use the first available tool from `list_certificates`, `list_issuing_policies`, and `list_trust_stores`. A successful empty list still verifies that the connection and the selected read permission work. If none of these tools is available, report that the read test could not run and direct the user to `/mcp`.
- With `fix` or `troubleshoot`, run the same test. For HTTP 401, ask the user to check the service account token and its portal. For HTTP 403 or MCP error `-32001`, ask them to check the service account permissions. If discovery fails or the server exposes no tools, ask the portal administrator to check **Allow MCP Access** and the account's permissions. For HTTP 404, compare the URL with **Configure MCP** in the portal. For transport failures, check HTTPS connectivity. A generic MCP failure does not identify its cause.
- With `change`, `switch`, or `reset`, point the user to the client’s MCP or connector settings and the README connection instructions. Have them verify the tenant URL with their NHI administrator and use the authentication method approved for that tenant. They can run `/nhi:connection test` again after setup.

Keep credentials in the approved client configuration. Do not ask for them in chat, inspect local credentials, repeat raw connection errors, or fall back to direct HTTP calls.
