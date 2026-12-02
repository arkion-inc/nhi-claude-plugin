#!/usr/bin/env bash
set -uo pipefail   # -e omitted intentionally; we handle errors manually

REPO_URL="https://github.com/arkion-inc/nhi-claude-plugin"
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

success "git      $(git --version | awk '{print $3}')"
success "claude   $(claude --version 2>&1 | head -1)"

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

if [[ -d "$PLUGIN_CACHE" ]]; then
  VERSION=$(ls "$PLUGIN_CACHE" | head -1)
  PLUGIN_DIR="$PLUGIN_CACHE/$VERSION"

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
  die "Plugin cache not found at $PLUGIN_CACHE"
fi

echo "  Start Claude Code and configure NHI in /plugin → Installed → Configure options."
echo "  Enter the HTTPS MCP endpoint and service key there, then run /nhi:connection test."

# ── Done ──────────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}${GREEN}  Setup complete!${RESET}"
echo ""
echo -e "${BOLD}  Commands${RESET}"
echo -e "  ${CYAN}/cert-audit${RESET}            full certificate inventory"
echo -e "  ${CYAN}/expiring-certs [N]${RESET}    certs expiring in N days (default 30)"
echo -e "  ${CYAN}/compliance-report${RESET}     full PKI compliance report"
echo -e "  ${CYAN}/nhi <action>${RESET}          certificate & PKI skill"
echo -e "  ${CYAN}/nhi:connection${RESET}            check/test/switch MCP connections"
echo ""
echo -e "${BOLD}  Plugin management${RESET}"
echo -e "  ${CYAN}claude plugin list${RESET}"
echo -e "  ${CYAN}claude plugin update ${PLUGIN_NAME}@${MARKETPLACE_NAME}${RESET}"
echo -e "  ${CYAN}claude plugin disable ${PLUGIN_NAME}@${MARKETPLACE_NAME}${RESET}"
echo ""
