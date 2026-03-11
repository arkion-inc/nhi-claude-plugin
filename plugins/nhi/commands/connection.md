---
description: Show or change the current NHI MCP connection. Usage — /connection or /connection change
---

The user's request is: `$ARGUMENTS`

## If `$ARGUMENTS` is empty or "status" — show current config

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

## If `$ARGUMENTS` is "change", "switch", or "reset" — change connection

1. Show the current config (same as above).
2. Ask the user what they want to change:
   - **Endpoint URL only** — change where the plugin connects
   - **Service key only** — rotate or update the API key
   - **Both** — new environment entirely
3. Run via Bash tool — first remove, then re-add:
   ```
   claude mcp remove nhi -s user
   ```
   ```
   claude mcp add-json nhi '{"type":"http","url":"${input:nhi_endpoint}","headers":{"Authorization":"Bearer ${input:nhi_service_key}"}}' --scope user
   ```
   This clears the cached endpoint and service key and re-registers the server so the next MCP call will prompt for fresh credentials.
4. Tell the user: "Credentials cleared. The next MCP call will prompt you for the new endpoint and service key. You can trigger this by running any NHI command, e.g. `/cert-audit`."

## If `$ARGUMENTS` is "test" — verify connectivity

1. Call `list_realms` via MCP to check if the connection is alive.
2. If successful, report: "Connection validated and show the current endpoint where it gets connected to"
3. If it fails, report: "Connection failed" and suggest running `/connection change` to reconfigure.

## Rules

- Never display or attempt to resolve the actual service key value.
- When resetting inputs, always confirm with the user before removing and re-adding the MCP server.
