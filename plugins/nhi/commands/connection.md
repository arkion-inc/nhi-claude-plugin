---
description: Show or change the current NHI MCP connection. Usage — /connection or /connection change
---

The user's request is: `$ARGUMENTS`

## Determine the action

- If `$ARGUMENTS` is empty, blank, missing, "status", or "show" → go to **Show Config**
- If `$ARGUMENTS` is "change", "switch", or "reset" → go to **Change Connection**
- If `$ARGUMENTS` is "test" → go to **Test Connection**
- For anything else → go to **Show Config** (default)

**IMPORTANT:** Do NOT run any `claude mcp remove` or `claude mcp add-json` commands unless the user explicitly chose "change", "switch", or "reset" as the argument.

## Show Config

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

4. **Stop here.** Do not proceed to change or reset anything.

## Change Connection

This is a **multi-turn** flow. You MUST use AskUserQuestion and stop after each step. Do NOT proceed to the next step until the user replies.

### Step 1 — Show config and ask what to change

1. Show the current config (same as Show Config above).
2. Use the AskUserQuestion tool to ask: "What would you like to change? (endpoint / service key / both)"
3. **STOP. Do not output anything else. Wait for the user's reply.**

### Step 2 — Confirm before resetting

Once the user replies with their choice:

1. Use the AskUserQuestion tool to ask: "This will remove the current MCP server registration and re-add it, clearing cached credentials. Proceed? (yes / no)"
2. **STOP. Do not output anything else. Wait for the user's reply.**

### Step 3 — Execute only after explicit "yes"

Once the user confirms with "yes":

1. Run via Bash tool — first remove, then re-add:
   ```
   claude mcp remove nhi -s user
   ```
   ```
   claude mcp add-json nhi '{"type":"http","url":"${input:nhi_endpoint}","headers":{"Authorization":"Bearer ${input:nhi_service_key}"}}' --scope user
   ```
2. Tell the user: "Credentials cleared. The next MCP call will prompt you for the new endpoint and service key. You can trigger this by running any NHI command, e.g. `/cert-audit`."

If the user says "no", reply: "No changes made." and stop.

## Test Connection

1. Call `list_realms` via MCP to check if the connection is alive.
2. If successful, report: "Connection validated" and show the current endpoint where it gets connected to.
3. If it fails, report: "Connection failed" and suggest running `/connection change` to reconfigure.

## Rules

- Never display or attempt to resolve the actual service key value.
- **Never run remove/re-add commands unless the user explicitly requested a change AND confirmed.**
- The default action is always to show config — never modify anything unless explicitly asked.
