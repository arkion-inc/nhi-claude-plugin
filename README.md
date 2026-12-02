# NHI Claude Plugin

A [Claude Code](https://claude.ai/code) plugin for the NHI PKI platform — manage certificates, realms, issuing policies, and trust stores directly from your editor via MCP.

See the [plugin README](plugins/nhi/README.md) for connection setup, usage, and privacy information.

---

## Requirements

| Tool | Version | Install |
|------|---------|---------|
| [Claude Code](https://claude.ai/code) | ≥ 2.1.281 | `npm install -g @anthropic-ai/claude-code` |
| [Git](https://git-scm.com) | any | `brew install git` |

You will also need:
- The full HTTPS MCP endpoint URL from **Configure MCP** in your NHI portal
- A service account token issued for that portal with the required permissions
- **Allow MCP Access** enabled for the tenant in NHI

---

## Installation

### Step 1 — Clone the repository

```bash
git clone https://github.com/arkion-inc/nhi-claude-plugin ~/nhi-claude-plugin
```

> You can clone to any directory. The path used here (`~/nhi-claude-plugin`) is the default.

---

### Step 2 — Register as a local marketplace

```bash
claude plugin marketplace add ~/nhi-claude-plugin
```

Expected output:
```
Adding marketplace...
✔ Successfully added marketplace: nhi-claude-plugin
```

---

### Step 3 — Install the plugin

```bash
claude plugin install nhi@nhi-claude-plugin
```

Expected output:
```
Installing plugin "nhi@nhi-claude-plugin"...
✔ Successfully installed plugin: nhi@nhi-claude-plugin (scope: user)
```

---

### Step 4 — Verify

```bash
claude plugin list
```

Expected output:
```
❯ nhi@nhi-claude-plugin
    Version: 1.2.2
    Scope:   user
    Status:  ✔ enabled
```

---

### Step 5 — First launch

Start Claude Code in any project:

```bash
claude
```

Enter the HTTPS MCP endpoint and service account token when Claude Code prompts you. If the dialog does not open, go to **Installed** in `/plugin`, select NHI, and choose **Configure options**. Claude Code masks the token and stores it in its secure credential store. It sends it as a bearer header to the configured endpoint. Use the URL copied from your NHI portal.

Run `/reload-plugins` and check the server with `/mcp` or `/nhi:connection test`.

---

## Usage

### Commands

Type any of these directly in Claude Code:

| Command | Description |
|---------|-------------|
| `/nhi:cert-audit` | Full certificate inventory — status, realm, expiry |
| `/nhi:expiring-certs` | Certificates expiring in the next 30 days |
| `/nhi:expiring-certs 60` | Certificates expiring in the next N days |
| `/nhi:compliance-report` | PKI compliance report — realms, policies, trust stores, health |
| `/nhi:connection` | Find the NHI server status in `/mcp` |
| `/nhi:connection test` | Test the connection with an available read-only list tool |
| `/nhi:connection change` | Find the configuration dialog to update the endpoint or service account token |
| `/nhi:spiffe-setup` | Check Realm SPIFFE status and find the setup steps in the NHI portal |
### Skill

```
/nhi:nhi list
/nhi:nhi show <history_id>
/nhi:nhi request
/nhi:nhi renew <history_id>
/nhi:nhi reissue <history_id>
/nhi:nhi revoke <history_id>
/nhi:nhi retire <history_id>
/nhi:nhi rollback <history_id> <target_version_no>
/nhi:nhi export <certificate_version_id> <der|pkcs7>
/nhi:nhi realms
/nhi:nhi realm <realm_id>
/nhi:nhi policies
/nhi:nhi policy <issuing_policy_id>
/nhi:nhi trust-stores
/nhi:nhi trust-store <trust_store_id>
```

### Connection

Use `/mcp` to view connection status and `/nhi:connection test` to verify the connection. To change the endpoint or rotate the token, go to **Installed** in `/plugin`, select NHI, and choose **Configure options**. After saving, run `/reload-plugins`.

When upgrading from 1.2.1 or earlier, enter both values again in **Configure options**. If you previously added a standalone NHI MCP server, remove that older entry from its original scope after verifying the plugin connection.

### Agents

Use these in natural language:

```
Use the cert-analyst agent to show me certificate <name>
Use the policy-checker agent to review all trust stores
```

---

## Plugin Management

| Action | Command |
|--------|---------|
| List installed plugins | `claude plugin list` |
| Update to latest version | `claude plugin update nhi@nhi-claude-plugin` |
| Disable (keep installed) | `claude plugin disable nhi@nhi-claude-plugin` |
| Re-enable | `claude plugin enable nhi@nhi-claude-plugin` |
| Uninstall | `claude plugin uninstall nhi@nhi-claude-plugin` |
| Reconfigure connection | In `/plugin`, select **Installed**, NHI, then **Configure options** |

---

## Updating

Pull the latest changes and update the installed plugin:

```bash
git -C ~/nhi-claude-plugin pull
claude plugin update nhi@nhi-claude-plugin
```

Restart Claude Code to apply the update.

---

## Automated Setup

The setup script installs the plugin. Configure and test the connection in Claude Code after setup:

```bash
bash ~/nhi-claude-plugin/setup.sh
```

Or with a custom install path:

```bash
bash setup.sh /path/to/install
```

---

## Structure

```
nhi-claude-plugin/
├── .claude-plugin/
│   └── marketplace.json        Marketplace manifest
├── plugins/
│   └── nhi/
│       ├── .claude-plugin/
│       │   └── plugin.json     Plugin metadata
│       ├── .mcp.json           MCP server config with plugin option references
│       ├── commands/
│       │   ├── cert-audit.md
│       │   ├── expiring-certs.md
│       │   ├── compliance-report.md
│       │   ├── connection.md
│       ├── agents/
│       │   ├── cert-analyst.md
│       │   └── policy-checker.md
│       ├── README.md           Plugin setup, usage, and privacy
│       └── skills/
│           └── nhi/
│               └── SKILL.md
├── setup.sh                    Automated install
└── README.md
```

---

## Security

This plugin has been scanned with [Cisco AI Defense Skill Scanner](https://github.com/cisco-ai-defense/skill-scanner) using all analyzers (static, bytecode, pipeline, behavioral, LLM) under **strict** policy.

**Result: SAFE** — 0 critical, 0 high, 0 medium findings.

---

## Troubleshooting

**Plugin not showing after install**
Restart Claude Code. Plugin changes require a restart to take effect.

**MCP connection refused**
Check the HTTPS URL in **Configure options** against the one in your NHI portal, then use `/nhi:connection fix` to check for connectivity or authentication errors.

**Wrong endpoint or expired service account token**

Update the values in **Configure options**, run `/reload-plugins`, and retry `/nhi:connection test`.

**Marketplace already registered error**
Safe to ignore — it means the marketplace was registered in a previous install. The plugin will still install correctly.

---

## License

This project is dual-licensed. You may use it under either:

- **[GNU General Public License v3.0](LICENSE)** — for open-source and community use (copyleft: modifications must remain open source)
- **[Apache License 2.0](LICENSE-APACHE)** — for commercial and partnership use (permissive: modifications may remain proprietary)

For Anthropic partnership integrations, Claude marketplace distribution, and enterprise deployments, the Apache 2.0 license applies.
