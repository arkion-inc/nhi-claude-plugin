#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# NHI REST API Client
# Based on OpenAPI 3.0.3 spec at https://d7osmsu4f1pq1.cloudfront.net/
# Servers: https://development.aeyrixlab.ca | http://localhost:8000
# Auth: Bearer token (login first, then use the access_token)
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

# ── Configuration ───────────────────────────────────────────────────────────
NHI_BASE_URL="${NHI_BASE_URL:-https://development.aeyrixlab.ca}"
NHI_TOKEN="${NHI_TOKEN:-}"
NHI_TENANT_ID="${NHI_TENANT_ID:-prod_demo}"
NHI_PORTAL_ID="${NHI_PORTAL_ID:-t-prod_demo}"
VERBOSE="${VERBOSE:-false}"

# ── Helpers ─────────────────────────────────────────────────────────────────
usage() {
  cat <<'USAGE'
NHI REST API Client
Based on Swagger spec: https://d7osmsu4f1pq1.cloudfront.net/

Usage: ./api-client.sh [OPTIONS] <COMMAND> [ARGS...]

Options:
  -u, --url URL            Base URL (or set NHI_BASE_URL)
                           e.g. https://development.aeyrixlab.ca
  -t, --token TOKEN        Bearer token (or set NHI_TOKEN)
  -T, --tenant-id ID       Tenant ID header (or set NHI_TENANT_ID)
  -v, --verbose            Show full request/response
  -h, --help               Show this help

─── Authentication ───────────────────────────────────────────────────────
  login                    --email EMAIL --password PASS
  logout
  oidc-login               --portal-id PORTAL_ID
  oidc-code                --code CODE [--state STATE]
  forgot-password          --email EMAIL
  reset-password           --token TOKEN --new-password PASS
  change-password          --old-password OLD --new-password NEW
  login-settings           (public, no auth needed)

─── Users ────────────────────────────────────────────────────────────────
  create-user              --email EMAIL --first-name FN --last-name LN [--role ROLE]
  activate-user            --token TOKEN
  list-users               [--page N] [--per-page N] [--search Q] [--sort-by F] [--sort-order asc|desc]
  get-user                 --id UUID
  get-self
  edit-user                --id UUID --data JSON
  edit-self                --data JSON
  enable-users             --ids UUID,UUID,...
  deactivate-users         --ids UUID,UUID,...
  delete-users             --ids UUID,UUID,...
  resend-email             --id UUID
  download-users           [--format csv|xlsx|json]

─── Column Preferences ──────────────────────────────────────────────────
  get-col-prefs
  set-col-prefs            --data JSON
  get-default-col-prefs
  assign-default-col-prefs

─── Widgets ──────────────────────────────────────────────────────────────
  get-widget-selection
  set-widget-selection     --data JSON
  get-widget-keys
  get-widget-data          --keys KEY1,KEY2,...

─── Principals ───────────────────────────────────────────────────────────
  list-principals          --data JSON
  get-principal-types

─── Send Lists ───────────────────────────────────────────────────────────
  create-send-list         --name NAME [--description DESC] [--recipients R1,R2]
  list-send-lists          [--page N] [--per-page N] [--search Q]
  get-send-list            --id UUID
  edit-send-list           --id UUID --data JSON
  delete-send-lists        --ids UUID,UUID,...

─── Automations ──────────────────────────────────────────────────────────
  create-automation        --data JSON
  list-automations         [--page N] [--per-page N] [--search Q]
  get-automation           --id UUID
  edit-automation          --id UUID --data JSON
  enable-automations       --ids UUID,UUID,...
  disable-automations      --ids UUID,UUID,...
  delete-automations       --ids UUID,UUID,...
  download-automations     [--format csv|xlsx|json]
  get-automation-events

─── Events ───────────────────────────────────────────────────────────────
  get-event-payloads

─── Permissions ──────────────────────────────────────────────────────────
  assign-permission        --data JSON
  list-permissions         [--page N] [--per-page N] [--search Q]
  get-permission           --id UUID
  edit-permission          --id UUID --data JSON
  get-principal-perms      --id UUID
  get-self-perms
  enable-permissions       --ids UUID,UUID,...
  disable-permissions      --ids UUID,UUID,...
  delete-permissions       --ids UUID,UUID,...
  get-all-actions          [--resource-type TYPE]
  get-resource-options     [--resource-type TYPE]

─── Permission Sets ──────────────────────────────────────────────────────
  create-perm-set          --data JSON
  list-perm-sets           [--page N] [--per-page N] [--search Q]
  get-perm-set             --id UUID
  edit-perm-set            --id UUID --data JSON
  delete-perm-sets         --ids UUID,UUID,...

─── Settings ─────────────────────────────────────────────────────────────
  get-settings
  set-email-provider       --data JSON
  test-email               --data JSON
  set-password-settings    --data JSON
  set-sso                  --data JSON
  set-mcp                  --data JSON
  activate-scim
  deactivate-scim
  set-scim                 --data JSON
  regen-scim
  set-llm                  --data JSON
  list-llm-models          --data JSON
  set-landing              --data JSON
  add-share-list           --data JSON
  delete-share-list        --data JSON
  list-share-list          --data JSON

─── Logs ─────────────────────────────────────────────────────────────────
  list-logs                [--page N] [--per-page N] [--search Q]

─── Health ───────────────────────────────────────────────────────────────
  system-health            [--query PARAMS]
  cluster-overview         [--query PARAMS]

─── DEKs (Encryption Keys) ──────────────────────────────────────────────
  create-dek
  edit-dek                 --id UUID --data JSON
  rotate-data-key
  rotate-master-key
  rotate-dek
  backup-dek               --id UUID

─── Resources ────────────────────────────────────────────────────────────
  transfer-ownership       --data JSON

─── Landing / Timezones ──────────────────────────────────────────────────
  get-landing
  get-timezones

Examples:
  # Login and get a token
  ./api-client.sh -u https://development.aeyrixlab.ca login --email admin@example.com --password secret

  # Use the token for subsequent calls
  export NHI_BASE_URL=https://development.aeyrixlab.ca
  export NHI_TOKEN=eyJhbGciOi...
  ./api-client.sh list-users --page 1 --per-page 10
  ./api-client.sh get-self
  ./api-client.sh get-settings
  ./api-client.sh system-health
USAGE
  exit 0
}

die() { echo "ERROR: $*" >&2; exit 1; }

require_val() {
  [[ -n "${2:-}" ]] || die "Option $1 requires a value"
  echo "$2"
}

# ── HTTP caller ─────────────────────────────────────────────────────────────
api_call() {
  local method="$1"
  local path="$2"
  local body="${3:-}"

  local url="${NHI_BASE_URL}${path}"
  local -a curl_args=(-sS -X "${method}" "${url}" -H "Content-Type: application/json")

  # Auth header (skip for public endpoints)
  if [[ -n "${NHI_TOKEN}" ]]; then
    curl_args+=(-H "Authorization: Bearer ${NHI_TOKEN}")
  fi

  # Tenant ID header
  if [[ -n "${NHI_TENANT_ID}" ]]; then
    curl_args+=(-H "x-tenant-id: ${NHI_TENANT_ID}")
  fi

  # Request body
  if [[ -n "${body}" ]]; then
    curl_args+=(-d "${body}")
  fi

  if [[ "$VERBOSE" == "true" ]]; then
    echo ">> ${method} ${url}" >&2
    [[ -n "${body}" ]] && echo ">> ${body}" | python3 -m json.tool 2>/dev/null || true
  fi

  local http_code response
  response=$(curl "${curl_args[@]}" -w "\n%{http_code}" 2>&1)
  http_code=$(echo "${response}" | tail -1)
  response=$(echo "${response}" | sed '$d')

  if [[ "$VERBOSE" == "true" ]]; then
    echo "<< HTTP ${http_code}" >&2
  fi

  # Pretty-print JSON response
  if echo "${response}" | python3 -m json.tool > /dev/null 2>&1; then
    echo "${response}" | python3 -m json.tool
  else
    echo "${response}"
  fi

  # Return non-zero for error status codes
  if [[ "${http_code}" -ge 400 ]] 2>/dev/null; then
    return 1
  fi
}

# ── Parse global flags ─────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    -u|--url)        NHI_BASE_URL=$(require_val "$1" "${2:-}"); shift 2 ;;
    -t|--token)      NHI_TOKEN=$(require_val "$1" "${2:-}"); shift 2 ;;
    -T|--tenant-id)  NHI_TENANT_ID=$(require_val "$1" "${2:-}"); shift 2 ;;
    -v|--verbose)    VERBOSE=true; shift ;;
    -h|--help)       usage ;;
    -*)              break ;;
    *)               break ;;
  esac
done

# Allow public endpoints without token
COMMAND="${1:-help}"
shift || true

# Base URL is always required
[[ -n "${NHI_BASE_URL}" ]] || die "Base URL required. Use -u or set NHI_BASE_URL."

# Remove trailing slash from base URL
NHI_BASE_URL="${NHI_BASE_URL%/}"

# ── Parse subcommand arguments ─────────────────────────────────────────────
ID="" EMAIL="" PASSWORD="" OLD_PASSWORD="" NEW_PASSWORD="" TOKEN_ARG=""
FIRST_NAME="" LAST_NAME="" ROLE="" NAME="" DESCRIPTION="" RECIPIENTS=""
PAGE="" PER_PAGE="" SEARCH="" SORT_BY="" SORT_ORDER="" FORMAT=""
DATA="" IDS="" KEYS="" PORTAL_ID="" CODE="" STATE_ARG="" QUERY=""
RESOURCE_TYPE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --id)             ID=$(require_val "$1" "${2:-}"); shift 2 ;;
    --ids)            IDS=$(require_val "$1" "${2:-}"); shift 2 ;;
    --email)          EMAIL=$(require_val "$1" "${2:-}"); shift 2 ;;
    --password)       PASSWORD=$(require_val "$1" "${2:-}"); shift 2 ;;
    --old-password)   OLD_PASSWORD=$(require_val "$1" "${2:-}"); shift 2 ;;
    --new-password)   NEW_PASSWORD=$(require_val "$1" "${2:-}"); shift 2 ;;
    --token)          TOKEN_ARG=$(require_val "$1" "${2:-}"); shift 2 ;;
    --first-name)     FIRST_NAME=$(require_val "$1" "${2:-}"); shift 2 ;;
    --last-name)      LAST_NAME=$(require_val "$1" "${2:-}"); shift 2 ;;
    --role)           ROLE=$(require_val "$1" "${2:-}"); shift 2 ;;
    --name)           NAME=$(require_val "$1" "${2:-}"); shift 2 ;;
    --description)    DESCRIPTION=$(require_val "$1" "${2:-}"); shift 2 ;;
    --recipients)     RECIPIENTS=$(require_val "$1" "${2:-}"); shift 2 ;;
    --page)           PAGE=$(require_val "$1" "${2:-}"); shift 2 ;;
    --per-page)       PER_PAGE=$(require_val "$1" "${2:-}"); shift 2 ;;
    --search)         SEARCH=$(require_val "$1" "${2:-}"); shift 2 ;;
    --sort-by)        SORT_BY=$(require_val "$1" "${2:-}"); shift 2 ;;
    --sort-order)     SORT_ORDER=$(require_val "$1" "${2:-}"); shift 2 ;;
    --format)         FORMAT=$(require_val "$1" "${2:-}"); shift 2 ;;
    --data)           DATA=$(require_val "$1" "${2:-}"); shift 2 ;;
    --keys)           KEYS=$(require_val "$1" "${2:-}"); shift 2 ;;
    --portal-id)      PORTAL_ID=$(require_val "$1" "${2:-}"); shift 2 ;;
    --code)           CODE=$(require_val "$1" "${2:-}"); shift 2 ;;
    --state)          STATE_ARG=$(require_val "$1" "${2:-}"); shift 2 ;;
    --query)          QUERY=$(require_val "$1" "${2:-}"); shift 2 ;;
    --resource-type)  RESOURCE_TYPE=$(require_val "$1" "${2:-}"); shift 2 ;;
    *)                die "Unknown argument: $1" ;;
  esac
done

# ── Build paginated list body ──────────────────────────────────────────────
build_paginated_body() {
  python3 -c "
import json, sys
args = dict(a.split('=',1) for a in sys.argv[1:] if '=' in a)
body = {}
if args.get('page'):       body['page'] = int(args['page'])
if args.get('per_page'):   body['per_page'] = int(args['per_page'])
if args.get('search'):     body['search'] = args['search']
if args.get('sort_by'):    body['sort_by'] = args['sort_by']
if args.get('sort_order'): body['sort_order'] = args['sort_order']
print(json.dumps(body))
" "page=${PAGE}" "per_page=${PER_PAGE}" "search=${SEARCH}" "sort_by=${SORT_BY}" "sort_order=${SORT_ORDER}"
}

# Convert comma-separated IDs to JSON array of UUIDs
ids_to_json() {
  python3 -c "
import json, sys
ids = [i.strip() for i in sys.argv[1].split(',') if i.strip()]
print(json.dumps({'ids': ids}))
" "$1"
}

# ── Require auth for protected endpoints ───────────────────────────────────
require_auth() {
  [[ -n "${NHI_TOKEN}" ]] || die "Token required. Login first or use -t/NHI_TOKEN."
}

# ── Command dispatch ───────────────────────────────────────────────────────
case "${COMMAND}" in

  # ── Authentication ───────────────────────────────────────────────────
  login)
    [[ -n "$EMAIL" ]]    || die "--email is required"
    [[ -n "$PASSWORD" ]] || die "--password is required"
    api_call POST "/api/v1/users/login" "$(python3 -c "import json,sys; print(json.dumps({'email':sys.argv[1],'password':sys.argv[2]}))" "$EMAIL" "$PASSWORD")"
    ;;

  logout)
    require_auth
    api_call POST "/api/v1/users/logout"
    ;;

  oidc-login)
    PORTAL_ID="${PORTAL_ID:-${NHI_PORTAL_ID}}"
    [[ -n "$PORTAL_ID" ]] || die "--portal-id is required"
    api_call GET "/api/v1/${PORTAL_ID}/users/oidc_login"
    ;;

  oidc-code)
    [[ -n "$CODE" ]] || die "--code is required"
    local_body=$(python3 -c "
import json, sys
body = {'code': sys.argv[1]}
if sys.argv[2]: body['state'] = sys.argv[2]
print(json.dumps(body))
" "$CODE" "$STATE_ARG")
    api_call POST "/api/v1/users/oidc_code" "${local_body}"
    ;;

  forgot-password)
    [[ -n "$EMAIL" ]] || die "--email is required"
    api_call POST "/api/v1/users/forgot_password" "$(python3 -c "import json,sys; print(json.dumps({'email':sys.argv[1]}))" "$EMAIL")"
    ;;

  reset-password)
    [[ -n "$TOKEN_ARG" ]]    || die "--token is required"
    [[ -n "$NEW_PASSWORD" ]] || die "--new-password is required"
    api_call POST "/api/v1/users/reset_password" "$(python3 -c "import json,sys; print(json.dumps({'token':sys.argv[1],'new_password':sys.argv[2]}))" "$TOKEN_ARG" "$NEW_PASSWORD")"
    ;;

  change-password)
    require_auth
    [[ -n "$OLD_PASSWORD" ]] || die "--old-password is required"
    [[ -n "$NEW_PASSWORD" ]] || die "--new-password is required"
    api_call POST "/api/v1/users/change_password" "$(python3 -c "import json,sys; print(json.dumps({'old_password':sys.argv[1],'new_password':sys.argv[2]}))" "$OLD_PASSWORD" "$NEW_PASSWORD")"
    ;;

  login-settings)
    api_call GET "/api/v1/users/get_login_settings"
    ;;

  # ── Users ────────────────────────────────────────────────────────────
  create-user)
    require_auth
    [[ -n "$EMAIL" ]]      || die "--email is required"
    [[ -n "$FIRST_NAME" ]] || die "--first-name is required"
    [[ -n "$LAST_NAME" ]]  || die "--last-name is required"
    local_body=$(python3 -c "
import json, sys
body = {'email':sys.argv[1],'first_name':sys.argv[2],'last_name':sys.argv[3]}
if sys.argv[4]: body['role'] = sys.argv[4]
print(json.dumps(body))
" "$EMAIL" "$FIRST_NAME" "$LAST_NAME" "$ROLE")
    api_call POST "/api/v1/users/create" "${local_body}"
    ;;

  activate-user)
    [[ -n "$TOKEN_ARG" ]] || die "--token is required"
    api_call POST "/api/v1/users/activate" "$(python3 -c "import json,sys; print(json.dumps({'token':sys.argv[1]}))" "$TOKEN_ARG")"
    ;;

  list-users)
    require_auth
    api_call POST "/api/v1/users/list" "$(build_paginated_body)"
    ;;

  get-user)
    require_auth
    [[ -n "$ID" ]] || die "--id is required"
    api_call GET "/api/v1/users/${ID}"
    ;;

  get-self)
    require_auth
    api_call GET "/api/v1/users/self"
    ;;

  edit-user)
    require_auth
    [[ -n "$ID" ]]   || die "--id is required"
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call PATCH "/api/v1/users/${ID}/edit" "${DATA}"
    ;;

  edit-self)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call PATCH "/api/v1/users" "${DATA}"
    ;;

  enable-users)
    require_auth
    [[ -n "$IDS" ]] || die "--ids is required"
    api_call POST "/api/v1/users/enable" "$(ids_to_json "${IDS}")"
    ;;

  deactivate-users)
    require_auth
    [[ -n "$IDS" ]] || die "--ids is required"
    api_call POST "/api/v1/users/deactivate" "$(ids_to_json "${IDS}")"
    ;;

  delete-users)
    require_auth
    [[ -n "$IDS" ]] || die "--ids is required"
    api_call DELETE "/api/v1/users/delete" "$(ids_to_json "${IDS}")"
    ;;

  resend-email)
    require_auth
    [[ -n "$ID" ]] || die "--id is required"
    api_call POST "/api/v1/users/resend_confirmation_email" "$(python3 -c "import json,sys; print(json.dumps({'id':sys.argv[1]}))" "$ID")"
    ;;

  download-users)
    require_auth
    local_body="{}"
    [[ -n "$FORMAT" ]] && local_body="{\"format\":\"${FORMAT}\"}"
    api_call POST "/api/v1/users/download" "${local_body}"
    ;;

  # ── Column Preferences ──────────────────────────────────────────────
  get-col-prefs)
    require_auth
    api_call GET "/api/v1/users/column_preferences"
    ;;

  set-col-prefs)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/users/column_preferences" "${DATA}"
    ;;

  get-default-col-prefs)
    require_auth
    api_call GET "/api/v1/users/column_preferences/default"
    ;;

  assign-default-col-prefs)
    require_auth
    api_call POST "/api/v1/users/column_preferences/default/assign"
    ;;

  # ── Widgets ─────────────────────────────────────────────────────────
  get-widget-selection)
    require_auth
    api_call GET "/api/v1/widgets/selection"
    ;;

  set-widget-selection)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/widgets/selection" "${DATA}"
    ;;

  get-widget-keys)
    require_auth
    api_call GET "/api/v1/widgets/keys"
    ;;

  get-widget-data)
    require_auth
    [[ -n "$KEYS" ]] || die "--keys is required (comma-separated)"
    api_call POST "/api/v1/widgets/data" "$(python3 -c "
import json, sys
keys = [k.strip() for k in sys.argv[1].split(',') if k.strip()]
print(json.dumps({'keys': keys}))
" "$KEYS")"
    ;;

  # ── Principals ──────────────────────────────────────────────────────
  list-principals)
    require_auth
    api_call POST "/api/v1/principals" "${DATA:-{}}"
    ;;

  get-principal-types)
    require_auth
    api_call GET "/api/v1/principals/types"
    ;;

  # ── Send Lists ──────────────────────────────────────────────────────
  create-send-list)
    require_auth
    [[ -n "$NAME" ]] || die "--name is required"
    local_body=$(python3 -c "
import json, sys
body = {'name': sys.argv[1]}
if sys.argv[2]: body['description'] = sys.argv[2]
if sys.argv[3]: body['recipients'] = [r.strip() for r in sys.argv[3].split(',') if r.strip()]
print(json.dumps(body))
" "$NAME" "$DESCRIPTION" "$RECIPIENTS")
    api_call POST "/api/v1/send_lists" "${local_body}"
    ;;

  list-send-lists)
    require_auth
    api_call POST "/api/v1/send_lists/list" "$(build_paginated_body)"
    ;;

  get-send-list)
    require_auth
    [[ -n "$ID" ]] || die "--id is required"
    api_call GET "/api/v1/send_lists/${ID}"
    ;;

  edit-send-list)
    require_auth
    [[ -n "$ID" ]]   || die "--id is required"
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call PATCH "/api/v1/send_lists/${ID}" "${DATA}"
    ;;

  delete-send-lists)
    require_auth
    [[ -n "$IDS" ]] || die "--ids is required"
    api_call DELETE "/api/v1/send_lists/delete" "$(ids_to_json "${IDS}")"
    ;;

  # ── Automations ─────────────────────────────────────────────────────
  create-automation)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/automations" "${DATA}"
    ;;

  list-automations)
    require_auth
    api_call POST "/api/v1/automations/list" "$(build_paginated_body)"
    ;;

  get-automation)
    require_auth
    [[ -n "$ID" ]] || die "--id is required"
    api_call GET "/api/v1/automations/${ID}"
    ;;

  edit-automation)
    require_auth
    [[ -n "$ID" ]]   || die "--id is required"
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call PATCH "/api/v1/automations/${ID}" "${DATA}"
    ;;

  enable-automations)
    require_auth
    [[ -n "$IDS" ]] || die "--ids is required"
    api_call POST "/api/v1/automations/enable" "$(ids_to_json "${IDS}")"
    ;;

  disable-automations)
    require_auth
    [[ -n "$IDS" ]] || die "--ids is required"
    api_call POST "/api/v1/automations/disable" "$(ids_to_json "${IDS}")"
    ;;

  delete-automations)
    require_auth
    [[ -n "$IDS" ]] || die "--ids is required"
    api_call DELETE "/api/v1/automations/delete" "$(ids_to_json "${IDS}")"
    ;;

  download-automations)
    require_auth
    local_body="{}"
    [[ -n "$FORMAT" ]] && local_body="{\"format\":\"${FORMAT}\"}"
    api_call POST "/api/v1/automations/download" "${local_body}"
    ;;

  get-automation-events)
    require_auth
    api_call GET "/api/v1/automations/events"
    ;;

  # ── Events ──────────────────────────────────────────────────────────
  get-event-payloads)
    api_call GET "/api/v1/events/payloads"
    ;;

  # ── Permissions ─────────────────────────────────────────────────────
  assign-permission)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required (principal_id, resource_id, actions, resource_type)"
    api_call POST "/api/v1/permissions/assign" "${DATA}"
    ;;

  list-permissions)
    require_auth
    api_call POST "/api/v1/permissions/list" "$(build_paginated_body)"
    ;;

  get-permission)
    require_auth
    [[ -n "$ID" ]] || die "--id is required"
    api_call GET "/api/v1/permissions/${ID}"
    ;;

  edit-permission)
    require_auth
    [[ -n "$ID" ]]   || die "--id is required"
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call PATCH "/api/v1/permissions/${ID}" "${DATA}"
    ;;

  get-principal-perms)
    require_auth
    [[ -n "$ID" ]] || die "--id is required"
    api_call GET "/api/v1/permissions/assignments/${ID}"
    ;;

  get-self-perms)
    require_auth
    api_call GET "/api/v1/permissions/assignments/self"
    ;;

  enable-permissions)
    require_auth
    [[ -n "$IDS" ]] || die "--ids is required"
    api_call POST "/api/v1/permissions/assignments/enable" "$(ids_to_json "${IDS}")"
    ;;

  disable-permissions)
    require_auth
    [[ -n "$IDS" ]] || die "--ids is required"
    api_call POST "/api/v1/permissions/assignments/disable" "$(ids_to_json "${IDS}")"
    ;;

  delete-permissions)
    require_auth
    [[ -n "$IDS" ]] || die "--ids is required"
    api_call DELETE "/api/v1/permissions/assignments/delete" "$(ids_to_json "${IDS}")"
    ;;

  get-all-actions)
    require_auth
    local_qs=""
    [[ -n "$RESOURCE_TYPE" ]] && local_qs="?resource_type=${RESOURCE_TYPE}"
    api_call GET "/api/v1/permissions/actions/all${local_qs}"
    ;;

  get-resource-options)
    require_auth
    local_qs=""
    [[ -n "$RESOURCE_TYPE" ]] && local_qs="?resource_type=${RESOURCE_TYPE}"
    api_call GET "/api/v1/permissions/resource-options${local_qs}"
    ;;

  # ── Permission Sets ─────────────────────────────────────────────────
  create-perm-set)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/permissions/sets" "${DATA}"
    ;;

  list-perm-sets)
    require_auth
    api_call POST "/api/v1/permissions/sets/list" "$(build_paginated_body)"
    ;;

  get-perm-set)
    require_auth
    [[ -n "$ID" ]] || die "--id is required"
    api_call GET "/api/v1/permissions/sets/${ID}"
    ;;

  edit-perm-set)
    require_auth
    [[ -n "$ID" ]]   || die "--id is required"
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call PATCH "/api/v1/permissions/sets/${ID}" "${DATA}"
    ;;

  delete-perm-sets)
    require_auth
    [[ -n "$IDS" ]] || die "--ids is required"
    api_call DELETE "/api/v1/permissions/sets/delete" "$(ids_to_json "${IDS}")"
    ;;

  # ── Settings ────────────────────────────────────────────────────────
  get-settings)
    require_auth
    api_call GET "/api/v1/settings"
    ;;

  set-email-provider)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/settings/email_provider" "${DATA}"
    ;;

  test-email)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/settings/test_email" "${DATA}"
    ;;

  set-password-settings)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/settings/password" "${DATA}"
    ;;

  set-sso)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/settings/sso" "${DATA}"
    ;;

  set-mcp)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/settings/mcp" "${DATA}"
    ;;

  activate-scim)
    require_auth
    api_call POST "/api/v1/settings/scim/activate"
    ;;

  deactivate-scim)
    require_auth
    api_call POST "/api/v1/settings/scim/deactivate"
    ;;

  set-scim)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/settings/scim" "${DATA}"
    ;;

  regen-scim)
    require_auth
    api_call POST "/api/v1/settings/scim/regen"
    ;;

  set-llm)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/settings/llm" "${DATA}"
    ;;

  list-llm-models)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/settings/llm/models" "${DATA}"
    ;;

  set-landing)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/settings/landing" "${DATA}"
    ;;

  add-share-list)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/settings/share_list" "${DATA}"
    ;;

  delete-share-list)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call DELETE "/api/v1/settings/share_list" "${DATA}"
    ;;

  list-share-list)
    require_auth
    api_call POST "/api/v1/settings/share_list/list" "${DATA:-{}}"
    ;;

  # ── Logs ────────────────────────────────────────────────────────────
  list-logs)
    require_auth
    api_call POST "/api/v1/logs/list" "$(build_paginated_body)"
    ;;

  # ── Health ──────────────────────────────────────────────────────────
  system-health)
    require_auth
    local_qs=""
    [[ -n "$QUERY" ]] && local_qs="?${QUERY}"
    api_call GET "/api/v1/health/system_health${local_qs}"
    ;;

  cluster-overview)
    require_auth
    local_qs=""
    [[ -n "$QUERY" ]] && local_qs="?${QUERY}"
    api_call GET "/api/v1/health/cluster_overview${local_qs}"
    ;;

  # ── DEKs ────────────────────────────────────────────────────────────
  create-dek)
    require_auth
    api_call POST "/api/v1/deks/create"
    ;;

  edit-dek)
    require_auth
    [[ -n "$ID" ]]   || die "--id is required"
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/deks/${ID}" "${DATA}"
    ;;

  rotate-data-key)
    require_auth
    api_call POST "/api/v1/deks/rotate_data_key"
    ;;

  rotate-master-key)
    require_auth
    api_call POST "/api/v1/deks/rotate_master_key"
    ;;

  rotate-dek)
    require_auth
    api_call POST "/api/v1/deks/rotate"
    ;;

  backup-dek)
    require_auth
    [[ -n "$ID" ]] || die "--id is required"
    api_call POST "/api/v1/deks/${ID}/backup"
    ;;

  # ── Resources ───────────────────────────────────────────────────────
  transfer-ownership)
    require_auth
    [[ -n "$DATA" ]] || die "--data JSON is required"
    api_call POST "/api/v1/resources/transfer_ownership" "${DATA}"
    ;;

  # ── Landing / Timezones ─────────────────────────────────────────────
  get-landing)
    api_call GET "/api/v1/landing"
    ;;

  get-timezones)
    api_call GET "/api/v1/timezones"
    ;;

  # ── Fallback ────────────────────────────────────────────────────────
  help) usage ;;
  *)   die "Unknown command: ${COMMAND}. Run with --help for usage." ;;
esac
