---
description: Show, test, or change the current NHI MCP connection. Usage — /connection, /connection test, /connection change
---

The user's request is: `$ARGUMENTS`

## Determine the action

- If `$ARGUMENTS` is empty, blank, missing, "status", or "show" → go to **Show Config**
- If `$ARGUMENTS` is "change", "switch", or "reset" → go to **Change Connection**
- If `$ARGUMENTS` is "test" → go to **Test Connection**
- If `$ARGUMENTS` is "fix" or "troubleshoot" → go to **Troubleshoot**
- For anything else → go to **Show Config** (default)

**IMPORTANT:** Do NOT run any `claude mcp remove` or `claude mcp add-json` commands unless going through the **Change Connection** flow and the user has confirmed.

## Credential Store

This plugin stores credentials securely using the platform's native secret store:
- **macOS** → Keychain (via `security` CLI)
- **Linux** → secret-tool (GNOME Keyring / KDE Wallet)
- **Windows** → Windows Credential Manager (via `cmdkey`)
- **Fallback** → `~/.nhi/credentials` file with restricted permissions (600)

The helper scripts are located at:
- macOS/Linux: `scripts/credential-store.sh`
- Windows: `scripts/credential-store.ps1`

To determine the correct script path, find the plugin directory by locating where this command file lives. The scripts are in the sibling `scripts/` directory. Use the Bash tool to find it:
```
PLUGIN_DIR="$(dirname "$(dirname "$0")")"
```
Or simply look for the `scripts/credential-store.sh` file relative to the plugin's commands directory.

**To call the credential store**, run one of:
```bash
# macOS / Linux
bash "<plugin_dir>/scripts/credential-store.sh" <command> [value]

# Windows
pwsh "<plugin_dir>/scripts/credential-store.ps1" <command> [value]
```

First, detect the platform by checking `uname` (or presence of `pwsh`). Use the matching script for all credential operations.

## Show Config

1. Check if saved credentials exist by running the credential store `has-credentials` command.
2. If credentials exist, retrieve the endpoint (NOT the key) using `get-endpoint`.
3. Display the configuration:

   | Field | Value |
   |-------|-------|
   | Server name | `nhi` |
   | Type | `http` |
   | Endpoint URL | (from credential store, or "not configured" if none saved) |
   | Auth | Bearer token (saved in credential store) |
   | Credential store | (output of `backend` command — e.g. "keychain", "secret-tool", "windows-credential-manager", "file") |

4. Show available actions:
   - `/connection test` — verify connectivity
   - `/connection change` — update endpoint or service key
   - `/connection fix` — diagnose and troubleshoot issues

5. **Stop here.** Do not proceed to change or reset anything.

## Test Connection

1. First, check if credentials are saved using `has-credentials`.
   - If **no credentials saved**: report "No credentials configured. Run `/connection change` to set up." and stop.
2. Call `list_realms` via MCP to check if the connection is alive.
3. If successful, report: "Connection OK" and show the realm names returned.
4. If it fails:
   - Show the exact error message.
   - Diagnose:
     - **401/403** → "Service key may be invalid or expired."
     - **404** → "Endpoint URL may be incorrect. Check the portal ID."
     - **Connection refused / timeout** → "Server unreachable. Check the endpoint URL and network."
     - **Other** → Show error details.
   - Suggest: "Run `/connection fix` to troubleshoot, or `/connection change` to enter new credentials."

## Troubleshoot

1. Show current config (same as Show Config).
2. Attempt `list_realms` via MCP.
3. If it **succeeds**: "Connection is working. No changes needed." — show realms.
4. If it **fails**: show the diagnostic table:

   | Error | Likely cause | Suggested fix |
   |-------|-------------|---------------|
   | 401 Unauthorized | Invalid or expired service key | `/connection change` → change service key |
   | 403 Forbidden | Key lacks permissions | Check key permissions in the NHI portal |
   | 404 Not Found | Wrong endpoint URL or portal ID | `/connection change` → change endpoint |
   | Connection refused | Server down or wrong URL | Verify URL and server status |
   | Timeout | Network issue | Check network connectivity |
   | MCP not registered | Plugin not initialized | Run `/connection change` → both |

   Then ask via AskUserQuestion: "Would you like to update your credentials now? (yes / no)"
   - If yes → go to **Change Connection** Step 1.
   - If no → stop.

## Change Connection

This is a **multi-turn** flow. You MUST use AskUserQuestion and stop after each step. Do NOT proceed to the next step until the user replies.

### Step 1 — Ask what to change

1. Check if credentials already exist using `has-credentials`. If they do, show the current endpoint (via `get-endpoint`).
2. Use AskUserQuestion to ask: "What would you like to change? (endpoint / service key / both)"
3. **STOP. Wait for the user's reply.**

### Step 2 — Collect new values

Based on the user's choice:

- If **endpoint** or **both**: Use AskUserQuestion to ask: "Enter the new MCP endpoint URL (e.g. `https://your-domain/mcp/<portal_id>`):"
  - **STOP. Wait for reply.**
  - Once received, save it: run `credential-store save-endpoint <url>`

- If **service key** or **both**: Use AskUserQuestion to ask: "Enter the new service key:"
  - **STOP. Wait for reply.**
  - Once received, save it: run `credential-store save-key <key>`

If changing **both**, collect endpoint first, then service key (two separate AskUserQuestion calls, one at a time).

### Step 3 — Register MCP and verify

Once all new values are saved to the credential store:

1. Retrieve the saved endpoint from the credential store:
   ```bash
   NHI_ENDPOINT=$(bash "<plugin_dir>/scripts/credential-store.sh" get-endpoint)
   ```

2. Determine the absolute path to the credential-store script for this platform:
   - macOS/Linux: `<plugin_dir>/scripts/credential-store.sh`
   - Windows: `<plugin_dir>/scripts/credential-store.ps1`

3. Remove the old MCP registration and re-add using `apiKeyHelper` so the bearer token is retrieved dynamically at connection time and never written to `~/.claude.json`:
   ```bash
   claude mcp remove nhi -s user
   ```
   ```bash
   claude mcp add-json nhi "{\"type\":\"http\",\"url\":\"${NHI_ENDPOINT}\",\"headers\":{\"Authorization\":\"Bearer \${apiKeyHelper}\"},\"apiKeyHelper\":\"bash <absolute_path_to_credential-store.sh> get-key\"}" --scope user
   ```

   **IMPORTANT:** The `apiKeyHelper` value must use the **absolute path** to the credential-store script so it works from any working directory. Do NOT use a relative path. The token is fetched dynamically each time the MCP server connects — it is never persisted in `~/.claude.json`.

4. Tell the user:
   > Credentials saved to **[backend name]** and MCP server updated.
   >
   > The bearer token is retrieved dynamically via `apiKeyHelper` — no secrets are stored in `~/.claude.json`.
   >
   > The new connection will take effect on the next Claude Code session or plugin reload.
   >
   > **Tip:** After restarting, run `/connection test` to verify.

### If user says "no" at any point

Reply: "No changes made." and stop.

## Rules

- **Never display the service key.** Not in logs, not in output, not in config display. Only the endpoint URL may be shown.
- **Never run remove/re-add commands unless going through the Change Connection flow with user confirmation.**
- The default action (`/connection`) is always read-only — show config only.
- After saving credentials, always guide to `/connection test` — not another `/connection change`.
- Credentials persist across sessions via the native credential store. Users should NOT need to re-enter them unless they explicitly run `/connection change`.
- When registering MCP via `claude mcp add-json`, use the **resolved** endpoint from the credential store and `apiKeyHelper` to dynamically retrieve the key — never hardcode the bearer token in the JSON config. This keeps secrets out of `~/.claude.json`.
