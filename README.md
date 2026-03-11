# NHI Claude Plugin

A [Claude Code](https://claude.ai/code) plugin for the NHI PKI platform — manage certificates, realms, issuing policies, trust stores, and AWS infrastructure directly from your editor via MCP.

---

## Requirements

| Tool | Version | Install |
|------|---------|---------|
| [Claude Code](https://claude.ai/code) | ≥ 2.1 | `npm install -g @anthropic-ai/claude-code` |
| [Git](https://git-scm.com) | any | `brew install git` |
| Python 3 | ≥ 3.8 | pre-installed on macOS |
| [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) | ≥ 2.x | `brew install awscli` *(optional — for AWS operations)* |

You will also need:
- An NHI backend endpoint URL — `https://your-domain/mcp/<portal_id>`
- An NHI service key for authentication

---

## Installation

### Step 1 — Clone the repository

```bash
git clone https://github.com/Aeyrix-Inc/nhi-claude-plugin ~/nhi-claude-plugin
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
    Version: 1.0.1
    Scope:   user
    Status:  ✔ enabled
```

---

### Step 5 — First launch

Start Claude Code in any project:

```bash
claude
```

The first time an NHI tool is called, Claude Code will prompt for credentials — **once only**, then both values are saved to your macOS Keychain:

```
NHI MCP endpoint URL (e.g. https://your-domain/mcp/<portal_id>)
> https://your-domain/mcp/your-portal-id

NHI service key for authentication
> ••••••••••••••••••••••••••••••••  (input is masked)
```

---

## Usage

### Commands

Type any of these directly in Claude Code:

| Command | Description |
|---------|-------------|
| `/cert-audit` | Full certificate inventory — status, realm, expiry |
| `/expiring-certs` | Certificates expiring in the next 30 days |
| `/expiring-certs 60` | Certificates expiring in the next N days |
| `/compliance-report` | PKI compliance report — realms, policies, trust stores, health |
| `/connection` | Show current MCP endpoint and API key configuration |
| `/connection test` | Verify connectivity to the current endpoint |
| `/connection change` | Reset credentials and switch to a new endpoint or key |
| `/aws-ops <command>` | Run AWS CLI operations for NHI infrastructure |

### Skill

```
/nhi list                    List all certificates
/nhi show <history_id>       Full certificate details
/nhi request                 Issue a new certificate (guided)
/nhi renew <history_id>      Renew a certificate
/nhi reissue <history_id>    Reissue with a new key
/nhi revoke <history_id>     Revoke a certificate
/nhi retire <history_id>     Retire a certificate
/nhi rollback <id> <version> Roll back to a previous version
/nhi export <id> <format>    Export (pem / der / pkcs7 / pkcs12)
/nhi realms                  List all realms
/nhi realm <id>              Realm details + policies
/nhi policies                List all issuing policies
/nhi policy <id>             Issuing policy details
/nhi trust-stores            List all trust stores
/nhi trust-store <id>        Trust store details + certificates
```

### AWS Operations

Requires the AWS CLI to be installed and configured. Run via `/aws-ops` or ask Claude in natural language. Cross-platform: uses `aws-cli.sh` on macOS/Linux and `aws-cli.ps1` on Windows.

```
/aws-ops whoami              Check current AWS identity
/aws-ops eks list            List EKS clusters
/aws-ops eks status <name>   EKS cluster + nodes + pods
/aws-ops rds list            List RDS instances
/aws-ops rds status [id]     RDS instance details
/aws-ops ecr list            List ECR repositories
/aws-ops ecr images <repo>   Recent images in a repo
/aws-ops s3 ls [bucket]      List S3 buckets or objects
/aws-ops logs list [prefix]  CloudWatch log groups
/aws-ops logs tail <group>   Tail recent logs
/aws-ops infra               Full infrastructure summary
/aws-ops help                Show all available commands
```

All commands accept `--region REGION` and `--profile PROFILE` flags.

### Connection

View, test, or change the current NHI MCP connection:

```
/connection              Show current endpoint and auth config
/connection test         Verify connectivity to the current endpoint
/connection change       Reset credentials and switch to a new endpoint or key
```

To change the connection, `/connection change` will clear the cached credentials from the Keychain. The next MCP call will prompt for the new endpoint URL and service key.

You can also change manually:

```bash
claude mcp remove nhi -s user                      # clear cached credentials
claude mcp add-json nhi '{"type":"http","url":"${input:nhi_endpoint}","headers":{"Authorization":"Bearer ${input:nhi_service_key}"}}' --scope user  # re-register
```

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
| Reconfigure connection | `claude plugin configure nhi@nhi-claude-plugin` |
| Reset cached credentials | `claude mcp remove nhi -s user` then re-add (see `/connection change`) |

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

An interactive setup script is included that runs all steps above and tests your MCP connection:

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
│       ├── .mcp.json           MCP server config (endpoint + service key inputs)
│       ├── commands/
│       │   ├── cert-audit.md
│       │   ├── expiring-certs.md
│       │   ├── compliance-report.md
│       │   ├── connection.md
│       │   └── aws-ops.md
│       ├── agents/
│       │   ├── cert-analyst.md
│       │   └── policy-checker.md
│       ├── skills/
│       │   └── nhi/
│       │       └── SKILL.md
│       ├── scripts/
│       │   ├── aws-cli.sh      AWS CLI dispatcher (macOS/Linux)
│       │   └── aws-cli.ps1     AWS CLI dispatcher (Windows)
│       └── hooks/
│           └── hooks.json      Warns before destructive operations
├── setup.sh                    Automated install + connectivity test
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
Ensure your NHI backend is running and the endpoint URL is reachable. Use `/connection` to check your current config, or test manually:
```bash
curl -s https://your-domain/mcp/your-portal-id \
  -H "Authorization: Bearer your-service-key" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"test","version":"1.0"}},"id":1}'
```

**Wrong endpoint or expired service key**
Reset the cached credentials and re-enter them on next use:
```bash
claude mcp remove nhi -s user
claude mcp add-json nhi '{"type":"http","url":"${input:nhi_endpoint}","headers":{"Authorization":"Bearer ${input:nhi_service_key}"}}' --scope user
```

**AWS commands not working**
Ensure the AWS CLI is installed (`aws --version`) and configured with valid credentials (`aws sts get-caller-identity`).

**Marketplace already registered error**
Safe to ignore — it means the marketplace was registered in a previous install. The plugin will still install correctly.
