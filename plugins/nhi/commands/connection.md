---
description: Show the current NHI MCP endpoint and API key configuration from .mcp.json.
---

Read the `.mcp.json` file in the plugin directory and display the current connection configuration.

## Steps

1. Read the `.mcp.json` file from the plugin directory using the Read tool.
2. Display the configuration:

   | Field | Value |
   |-------|-------|
   | Server name | `nhi` |
   | Type | (from `.mcpServers.nhi.type`) |
   | Endpoint URL | (from `.mcpServers.nhi.url` — show the template variable or resolved value) |
   | Default URL | (from `inputs[0].default`) |
   | Auth | Bearer token via `nhi_service_key` |

3. Show the input configuration:
   - `nhi_endpoint` — what it expects, its default value
   - `nhi_service_key` — note that it is password-protected (never display the actual key)

4. To change the endpoint or key, tell the user to run:
   ```
   claude plugin configure nhi@nhi-claude-plugin
   ```
   Or restart Claude Code to be re-prompted.

## Rules

- Only read the `.mcp.json` file — do not call MCP tools or bash scripts.
- Never display or attempt to resolve the actual service key value.
