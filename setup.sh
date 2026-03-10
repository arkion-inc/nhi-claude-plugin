#!/usr/bin/env bash
set -uo pipefail   # -e omitted intentionally; we handle errors manually

REPO_URL="https://github.com/Aeyrix-Inc/nhi-claude-plugin"
PLUGIN_NAME="nhi"
MARKETPLACE_NAME="nhi-claude-plugin"
DEFAULT_INSTALL_DIR="$HOME/nhi-claude-plugin"

# ── Colours ───────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

info()    { echo -e "${CYAN}[•]${RESET} $*"; }
success() { echo -e "${GREEN}[✔]${RESET} $*"; }
warn()    { echo -e "${YELLOW}[!]${RESET} $*"; }
die()     { echo -e "${RED}[✘]${RESET} $*" >&2; exit 1; }

# ── Header ────────────────────────────────────────────────────────────────────
echo -e "${BOLD}"
echo "  ███╗   ██╗██╗  ██╗██╗"
echo "  ████╗  ██║██║  ██║██║"
echo "  ██╔██╗ ██║███████║██║"
echo "  ██║╚██╗██║██╔══██║██║"
echo "  ██║ ╚████║██║  ██║██║"
echo "  ╚═╝  ╚═══╝╚═╝  ╚═╝╚═╝  Claude Plugin — Setup"
echo -e "${RESET}"

# ── Step 1: Prerequisites ─────────────────────────────────────────────────────
echo -e "\n${BOLD}Step 1 — Checking prerequisites${RESET}"

command -v git    &>/dev/null || die "git not found. Install from https://git-scm.com"
command -v claude &>/dev/null || die "Claude Code CLI not found. Install from https://claude.ai/code"
command -v python3 &>/dev/null || die "python3 not found"

success "git      $(git --version | awk '{print $3}')"
success "claude   $(claude --version 2>&1 | head -1)"
success "python3  $(python3 --version 2>&1)"

# ── Step 2: Clone or update ───────────────────────────────────────────────────
echo -e "\n${BOLD}Step 2 — Clone / update repository${RESET}"

INSTALL_DIR="${1:-$DEFAULT_INSTALL_DIR}"

if [[ -d "$INSTALL_DIR/.git" ]]; then
  warn "Already exists at $INSTALL_DIR — pulling latest..."
  git -C "$INSTALL_DIR" pull --ff-only || die "git pull failed"
  success "Repository updated → $INSTALL_DIR"
else
  info "Cloning into $INSTALL_DIR ..."
  git clone "$REPO_URL" "$INSTALL_DIR" || die "git clone failed"
  success "Repository cloned → $INSTALL_DIR"
fi

# ── Step 3: Add marketplace ───────────────────────────────────────────────────
echo -e "\n${BOLD}Step 3 — Register marketplace${RESET}"

KNOWN="$HOME/.claude/plugins/known_marketplaces.json"

if [[ -f "$KNOWN" ]] && grep -q "\"$MARKETPLACE_NAME\"" "$KNOWN"; then
  warn "Marketplace '$MARKETPLACE_NAME' already registered"
else
  claude plugin marketplace add "$INSTALL_DIR" \
    && success "Marketplace '$MARKETPLACE_NAME' registered" \
    || die "Failed to add marketplace"
fi

# ── Step 4: Install plugin ────────────────────────────────────────────────────
echo -e "\n${BOLD}Step 4 — Install plugin${RESET}"

CACHE="$HOME/.claude/plugins/cache"
PLUGIN_CACHE="$CACHE/$MARKETPLACE_NAME/$PLUGIN_NAME"

if [[ -d "$PLUGIN_CACHE" ]]; then
  warn "Plugin '$PLUGIN_NAME@$MARKETPLACE_NAME' already installed"
  info  "To update run: claude plugin update ${PLUGIN_NAME}@${MARKETPLACE_NAME}"
else
  claude plugin install "${PLUGIN_NAME}@${MARKETPLACE_NAME}" \
    && success "Plugin '${PLUGIN_NAME}@${MARKETPLACE_NAME}' installed (scope: user)" \
    || die "Failed to install plugin"
fi

# ── Step 5: Verify ────────────────────────────────────────────────────────────
echo -e "\n${BOLD}Step 5 — Verify installation${RESET}"

INSTALLED_CACHE="$CACHE/$MARKETPLACE_NAME/$PLUGIN_NAME"

if [[ -d "$INSTALLED_CACHE" ]]; then
  VERSION=$(ls "$INSTALLED_CACHE" | head -1)
  PLUGIN_DIR="$INSTALLED_CACHE/$VERSION"

  [[ -f "$PLUGIN_DIR/.claude-plugin/plugin.json" ]] \
    && success "plugin.json     found" \
    || warn    "plugin.json     missing"

  [[ -f "$PLUGIN_DIR/.mcp.json" ]] \
    && success ".mcp.json       found" \
    || warn    ".mcp.json       missing"

  [[ -d "$PLUGIN_DIR/commands" ]] \
    && success "commands/       $(ls "$PLUGIN_DIR/commands" | wc -l | tr -d ' ') files" \
    || warn    "commands/       missing"

  [[ -d "$PLUGIN_DIR/agents" ]] \
    && success "agents/         $(ls "$PLUGIN_DIR/agents"   | wc -l | tr -d ' ') files" \
    || warn    "agents/         missing"

  [[ -d "$PLUGIN_DIR/skills" ]] \
    && success "skills/         found" \
    || warn    "skills/         missing"

  [[ -f "$PLUGIN_DIR/hooks/hooks.json" ]] \
    && success "hooks.json      found" \
    || warn    "hooks.json      missing"
else
  die "Plugin cache not found at $INSTALLED_CACHE"
fi

# ── Step 6: Test MCP endpoint ─────────────────────────────────────────────────
echo -e "\n${BOLD}Step 6 — Test MCP endpoint${RESET}"

read -rp "  NHI MCP endpoint URL [https://your-domain/mcp/<portal_id>]: " NHI_URL
read -rsp "  NHI service key: " NHI_KEY
echo ""

if [[ -z "$NHI_URL" || -z "$NHI_KEY" ]]; then
  warn "Skipping MCP connectivity test (no credentials provided)"
else
  info "Connecting to $NHI_URL ..."

  RESULT=$(python3 - "$NHI_URL" "$NHI_KEY" <<'PYEOF'
import urllib.request, urllib.error, json, sys

URL, KEY = sys.argv[1], sys.argv[2]

def call(method, params, cid):
    payload = json.dumps({"jsonrpc":"2.0","method":method,"params":params,"id":cid}).encode()
    req = urllib.request.Request(URL, data=payload, headers={
        "Authorization": f"Bearer {KEY}",
        "Content-Type": "application/json",
        "Accept": "application/json, text/event-stream"
    }, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            raw = r.read().decode()
            for line in raw.splitlines():
                if line.startswith("data: "):
                    return json.loads(line[6:])
            return json.loads(raw)
    except urllib.error.HTTPError as e:
        print(f"ERR:HTTP {e.code} {e.reason}"); sys.exit(1)
    except Exception as e:
        print(f"ERR:{e}"); sys.exit(1)

r = call("initialize", {"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"nhi-claude-plugin","version":"1.0.0"}}, 1)
if "error" in r: print(f"ERR:{r['error']}"); sys.exit(1)
si = r["result"].get("serverInfo", {})
print(f"OK:server={si.get('name','?')} {si.get('version','?')} protocol={r['result'].get('protocolVersion','?')}")

r = call("tools/list", {}, 2)
tools = r.get("result", {}).get("tools", [])
print(f"TOOLS:{len(tools)}")

r = call("tools/call", {"name":"list_certificates","arguments":{"limit":1}}, 3)
data = json.loads(r.get("result",{}).get("content",[{}])[0].get("text","{}"))
print(f"CERTS:{data.get('count',0)}")

r = call("tools/call", {"name":"list_realms","arguments":{}}, 4)
data = json.loads(r.get("result",{}).get("content",[{}])[0].get("text","{}"))
realms = [x.get("name","?") for x in data.get("realms",[])]
print(f"REALMS:{len(realms)}:{', '.join(realms)}")
PYEOF
  )

  if echo "$RESULT" | grep -q "^ERR:"; then
    die "MCP test failed — $(echo "$RESULT" | grep '^ERR:' | cut -d: -f2-)"
  fi

  echo "$RESULT" | while IFS= read -r line; do
    case "$line" in
      OK:*)     success "Handshake    — ${line#OK:}" ;;
      TOOLS:*)  success "Tools        — ${line#TOOLS:} tools registered" ;;
      CERTS:*)  success "Certificates — $(printf "%'d" "${line#CERTS:}") total in tenant" ;;
      REALMS:*) COUNT=$(echo "${line#REALMS:}" | cut -d: -f1)
                NAMES=$(echo "${line#REALMS:}" | cut -d: -f2-)
                success "Realms       — $COUNT found: $NAMES" ;;
    esac
  done
fi

# ── Done ──────────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}${GREEN}  Setup complete!${RESET}"
echo ""
echo -e "${BOLD}  Commands${RESET}"
echo -e "  ${CYAN}/cert-audit${RESET}            full certificate inventory"
echo -e "  ${CYAN}/expiring-certs [N]${RESET}    certs expiring in N days (default 30)"
echo -e "  ${CYAN}/compliance-report${RESET}     full PKI compliance report"
echo -e "  ${CYAN}/nhi <action>${RESET}          certificate & infrastructure skill"
echo -e "  ${CYAN}/connection${RESET}            check/test/switch MCP connections"
echo ""
echo -e "${BOLD}  Plugin management${RESET}"
echo -e "  ${CYAN}claude plugin list${RESET}"
echo -e "  ${CYAN}claude plugin update ${PLUGIN_NAME}@${MARKETPLACE_NAME}${RESET}"
echo -e "  ${CYAN}claude plugin disable ${PLUGIN_NAME}@${MARKETPLACE_NAME}${RESET}"
echo ""
