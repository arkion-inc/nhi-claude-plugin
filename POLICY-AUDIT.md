# NHI Claude Plugin — Policy Audit Report

**Date:** 2026-03-12
**Goal:** Prepare plugin for official Anthropic plugin directory submission

---

## HIGH Priority — Must Fix Before Submission

### 1. Resolved bearer token written to ~/.claude.json

**Issue:** The `/connection change` flow runs `claude mcp add-json` with the resolved bearer token, writing it in plaintext to `~/.claude.json`.

**Why it matters:** Anthropic's MCP docs recommend environment variable references or `apiKeyHelper` — not hardcoded secrets in config files. This is the most likely review blocker.

**Fix options:**
- **Option A:** Use an environment variable (e.g. `${NHI_SERVICE_KEY}`) that `.mcp.json` references, and have the credential store populate it at session start.
- **Option B (preferred):** Use `apiKeyHelper` to dynamically retrieve the token from the native credential store (Keychain/secret-tool/Credential Manager) at MCP connection time. No secrets ever written to `~/.claude.json`.

---

## MEDIUM Priority — Should Fix

### 2. No README.md

The plugin marketplace expects documentation. Add a README.md covering:
- What the plugin does
- Installation instructions
- Available commands (/connection, /cert-audit, /expiring-certs, /compliance-report)
- Authentication setup
- Supported platforms

### 3. No LICENSE file

Required for official/marketplace plugins. Choose an appropriate license (MIT, Apache 2.0, etc.).

### 4. Missing plugin.json metadata

Add these fields to `.claude-plugin/plugin.json`:
- `homepage` — link to product/docs
- `repository` — GitHub repo URL
- `license` — license identifier (e.g. "MIT")
- `keywords` — e.g. ["nhi", "certificates", "pki", "mcp", "security"]

---

## LOW Priority — Nice to Fix

### 5. Plaintext credential fallback

**Issue:** When macOS Keychain / Linux secret-tool / Windows Credential Manager are unavailable, credentials fall back to `~/.nhi/credentials` in plaintext (chmod 600 only).

**Fix:** Add a visible warning when the file fallback is active so users know their token is not encrypted.

### 6. Zip file tracked in repo

**Issue:** `nhi-plugin-claude.zip` is inside the plugin directory.

**Fix:** Add `*.zip` to `.gitignore` or remove before submission.

---

## Passing — No Issues

| Area | Status |
|------|--------|
| `.mcp.json` structure (`${input:...}` + `password: true`) | PASS |
| Plugin directory structure (commands, agents, skills, hooks, scripts) | PASS |
| `plugin.json` core schema (name, version, description, author) | PASS |
| Hooks (only run `echo` — benign) | PASS |
| Agents (no raw key exposure, user confirmation for destructive ops) | PASS |
| Credential store using native OS secret stores | PASS |
| External MCP connection pattern | PASS |
| Shell scripts follow expected plugin conventions | PASS |

---

## Submission Checklist

- [x] Fix bearer token in ~/.claude.json (HIGH) — switched to `apiKeyHelper` in connection.md
- [ ] Add README.md
- [ ] Add LICENSE file
- [ ] Add missing plugin.json fields (homepage, repository, license, keywords)
- [x] Add warning for plaintext credential fallback — warnings added to both credential-store scripts
- [x] Add *.zip to .gitignore — already present
- [ ] Submit via https://platform.claude.com/plugins/submit or https://claude.ai/settings/plugins/submit