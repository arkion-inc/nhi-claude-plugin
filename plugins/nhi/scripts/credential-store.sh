#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# NHI Credential Store — macOS Keychain / Linux secret-tool / fallback file
# Usage:
#   credential-store.sh save-endpoint <url>
#   credential-store.sh save-key <service_key>
#   credential-store.sh get-endpoint
#   credential-store.sh get-key
#   credential-store.sh delete
#   credential-store.sh has-credentials
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

SERVICE_NAME="nhi-mcp"
ACCOUNT_ENDPOINT="nhi_endpoint"
ACCOUNT_KEY="nhi_service_key"

# ── Detect platform ──────────────────────────────────────────────────────────
detect_backend() {
  if [[ "$(uname)" == "Darwin" ]] && command -v security &>/dev/null; then
    echo "keychain"
  elif command -v secret-tool &>/dev/null; then
    echo "secret-tool"
  else
    echo "file"
  fi
}

BACKEND=$(detect_backend)

# ── File-based fallback (plaintext with user-only permissions) ───────────────
CRED_DIR="${HOME}/.nhi"
CRED_FILE="${CRED_DIR}/credentials"

ensure_cred_dir() {
  mkdir -p "${CRED_DIR}"
  chmod 700 "${CRED_DIR}"
}

# ── macOS Keychain ───────────────────────────────────────────────────────────
keychain_save() {
  local account="$1" value="$2"
  # Delete existing entry silently, then add new one
  security delete-generic-password -s "${SERVICE_NAME}" -a "${account}" 2>/dev/null || true
  security add-generic-password -s "${SERVICE_NAME}" -a "${account}" -w "${value}" -U 2>/dev/null
}

keychain_get() {
  local account="$1"
  security find-generic-password -s "${SERVICE_NAME}" -a "${account}" -w 2>/dev/null
}

keychain_delete() {
  security delete-generic-password -s "${SERVICE_NAME}" -a "${ACCOUNT_ENDPOINT}" &>/dev/null || true
  security delete-generic-password -s "${SERVICE_NAME}" -a "${ACCOUNT_KEY}" &>/dev/null || true
}

keychain_has() {
  security find-generic-password -s "${SERVICE_NAME}" -a "${ACCOUNT_ENDPOINT}" -w &>/dev/null && \
  security find-generic-password -s "${SERVICE_NAME}" -a "${ACCOUNT_KEY}" -w &>/dev/null
}

# ── Linux secret-tool ────────────────────────────────────────────────────────
secrettool_save() {
  local account="$1" value="$2"
  echo -n "${value}" | secret-tool store --label="NHI MCP ${account}" service "${SERVICE_NAME}" account "${account}"
}

secrettool_get() {
  local account="$1"
  secret-tool lookup service "${SERVICE_NAME}" account "${account}"
}

secrettool_delete() {
  secret-tool clear service "${SERVICE_NAME}" account "${ACCOUNT_ENDPOINT}" 2>/dev/null || true
  secret-tool clear service "${SERVICE_NAME}" account "${ACCOUNT_KEY}" 2>/dev/null || true
}

secrettool_has() {
  secret-tool lookup service "${SERVICE_NAME}" account "${ACCOUNT_ENDPOINT}" &>/dev/null && \
  secret-tool lookup service "${SERVICE_NAME}" account "${ACCOUNT_KEY}" &>/dev/null
}

# ── File fallback ────────────────────────────────────────────────────────────
file_save() {
  local account="$1" value="$2"
  ensure_cred_dir
  # Read existing file or start fresh
  local tmp_file
  tmp_file=$(mktemp)
  if [[ -f "${CRED_FILE}" ]]; then
    grep -v "^${account}=" "${CRED_FILE}" > "${tmp_file}" 2>/dev/null || true
  fi
  echo "${account}=${value}" >> "${tmp_file}"
  mv "${tmp_file}" "${CRED_FILE}"
  chmod 600 "${CRED_FILE}"
}

file_get() {
  local account="$1"
  if [[ -f "${CRED_FILE}" ]]; then
    grep "^${account}=" "${CRED_FILE}" 2>/dev/null | head -1 | cut -d'=' -f2-
  fi
}

file_delete() {
  rm -f "${CRED_FILE}"
}

file_has() {
  [[ -f "${CRED_FILE}" ]] && \
  grep -q "^${ACCOUNT_ENDPOINT}=" "${CRED_FILE}" 2>/dev/null && \
  grep -q "^${ACCOUNT_KEY}=" "${CRED_FILE}" 2>/dev/null
}

# ── Dispatch ─────────────────────────────────────────────────────────────────
do_save() {
  local account="$1" value="$2"
  case "${BACKEND}" in
    keychain)    keychain_save "${account}" "${value}" ;;
    secret-tool) secrettool_save "${account}" "${value}" ;;
    file)        file_save "${account}" "${value}" ;;
  esac
}

do_get() {
  local account="$1"
  case "${BACKEND}" in
    keychain)    keychain_get "${account}" ;;
    secret-tool) secrettool_get "${account}" ;;
    file)        file_get "${account}" ;;
  esac
}

do_delete() {
  case "${BACKEND}" in
    keychain)    keychain_delete ;;
    secret-tool) secrettool_delete ;;
    file)        file_delete ;;
  esac
}

do_has() {
  case "${BACKEND}" in
    keychain)    keychain_has ;;
    secret-tool) secrettool_has ;;
    file)        file_has ;;
  esac
}

# ── Main ─────────────────────────────────────────────────────────────────────
COMMAND="${1:-help}"

case "${COMMAND}" in
  save-endpoint)
    [[ -n "${2:-}" ]] || { echo "ERROR: endpoint URL required" >&2; exit 1; }
    do_save "${ACCOUNT_ENDPOINT}" "$2"
    echo "Endpoint saved to ${BACKEND}"
    if [[ "${BACKEND}" == "file" ]]; then
      echo "WARNING: No native credential store available. Credentials are stored in plaintext at ${CRED_FILE} (chmod 600). Consider installing secret-tool (Linux) for encrypted storage." >&2
    fi
    ;;
  save-key)
    [[ -n "${2:-}" ]] || { echo "ERROR: service key required" >&2; exit 1; }
    do_save "${ACCOUNT_KEY}" "$2"
    echo "Service key saved to ${BACKEND}"
    if [[ "${BACKEND}" == "file" ]]; then
      echo "WARNING: No native credential store available. Credentials are stored in plaintext at ${CRED_FILE} (chmod 600). Consider installing secret-tool (Linux) for encrypted storage." >&2
    fi
    ;;
  get-endpoint)
    do_get "${ACCOUNT_ENDPOINT}"
    ;;
  get-key)
    do_get "${ACCOUNT_KEY}"
    ;;
  delete)
    do_delete
    echo "Credentials deleted from ${BACKEND}"
    ;;
  has-credentials)
    if do_has; then
      echo "true"
    else
      echo "false"
    fi
    ;;
  backend)
    echo "${BACKEND}"
    ;;
  help|*)
    echo "Usage: credential-store.sh {save-endpoint|save-key|get-endpoint|get-key|delete|has-credentials|backend} [value]"
    exit 0
    ;;
esac
