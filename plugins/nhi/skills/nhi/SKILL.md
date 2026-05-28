# NHI Skill

Manage NHI certificates and PKI infrastructure using the NHI MCP server.

## Trigger
Use `/nhi <action> [args]` or describe what you want in natural language.

## Actions

### Certificate Lifecycle
| Action | Description | Key MCP Tool |
|--------|-------------|--------------|
| `list` | List all certificates | `list_certificates` |
| `show <id>` | Full details for a certificate | `get_certificate_details` |
| `request` | Issue a new certificate (prompts for required fields) | `request_certificate` |
| `renew <id>` | Renew an existing certificate | `renew_certificate` |
| `reissue <id>` | Reissue with a new key | `reissue_certificate` |
| `revoke <id>` | Revoke a certificate | `revoke_certificate` |
| `retire <id>` | Retire a certificate | `retire_certificate` |
| `rollback <id> <version>` | Roll back to a previous version | `rollback_certificate` |
| `export <id> <format>` | Export (der/pkcs7) — saved to file, not echoed | `export_certificate` |

### Infrastructure
| Action | Description | Key MCP Tool |
|--------|-------------|--------------|
| `realms` | List all realms | `list_realms` |
| `realm <id>` | Realm details + policies | `get_realm_details` |
| `policies` | List all issuing policies | `list_issuing_policies` |
| `policy <id>` | Issuing policy details | `get_issuing_policy_details` |
| `trust-stores` | List all trust stores | `list_trust_stores` |
| `trust-store <id>` | Trust store details + certs | `get_trust_store_details` + `list_trust_store_certificates` |

### SPIFFE 2.0 (D-014: tenant trust domain + nested realm intermediates)

Under D-014 each **tenant** is a trust domain with its **own root CA** (the isolation boundary), and each **realm** is a **nested intermediate CA** signed by that root. SVID leaves chain `leaf → realm intermediate → tenant root`. Trust domain is **shared by every realm in the tenant** (the legacy 1:1 unique constraint was dropped). Realm CRLs are signed by the intermediate (per-intermediate CRL).

| Action | Description | Key MCP Tool |
|--------|-------------|--------------|
| `tenant-spiffe` | Show whether the tenant root is provisioned + trust domain + root CA id | `get_tenant_spiffe_config` (REST: `GET /api/v1/cert_authorities/local/tenant_root`) |
| `provision-tenant-root <trust_domain>` | One-time setup: mint the tenant root CA + write `tenant_spiffe_config` | `provision_tenant_root` |
| `provision-intermediate <realm_id>` | Mint a realm's nested intermediate CA from the tenant root | `provision_realm_intermediate` |
| `realm-spiffe <realm_id>` | Show a realm's SPIFFE state (trust domain, intermediate_ca_id, attestors, federations) | `get_realm_spiffe_config` |
| `set-realm-spiffe <realm_id> <ca_id>` | Bind a realm to its intermediate CA (validates the CA is `IntermediateCA`, not a root) | `set_realm_spiffe_config` |
| `trust-bundle <realm_id>` | Download the realm trust bundle (root + intermediate) — exported to file | `download_realm_trust_bundle` |
| `crl <realm_id>` | Download the realm CRL (signed by the intermediate) | `download_realm_crl` |
| `attestors <realm_id>` | List/register OIDC workload attestors on a realm | `list_workload_attestors` / `register_workload_attestor` |
| `federations <realm_id>` | List/create cross-trust-domain federations | `list_realm_federations` / `create_realm_federation` |

**Flow rule of thumb:** call `tenant-spiffe` first. If `provisioned == false`, the right next action is "Provision Tenant Root"; otherwise it's "Provision Intermediate" per realm. The legacy realm-bound `register_local_cert_authority` is retained as a compat shim — prefer the tenant-root + provision-intermediate two-step.

### Connection

Use `/connection` to view, test, or change the current NHI MCP connection.

| Action | Description |
|--------|-------------|
| `/connection` | Show current endpoint URL, auth type, and defaults from `.mcp.json` |
| `/connection test` | Verify connectivity by calling `list_realms` via MCP |
| `/connection change` | Reset cached credentials and switch to a new endpoint or key |

## Notes
- Certificate operations go through the `nhi` MCP server.
- For destructive operations (revoke, retire, rollback), always confirm with the user before calling the tool.
- `history_id` is the certificate's unique identifier — use `list` to find it if you only have a name.
- Supported export formats: `der`, `pkcs7`. Always write to a file and confirm the path — do not echo raw bytes.
- Revocation reasons:
  - `UNSPECIFIED`
  - `KEY_COMPROMISE`
  - `CERTIFICATE_AUTHORITY_COMPROMISE`
  - `AFFILIATION_CHANGED`
  - `SUPERSEDED`
  - `CESSATION_OF_OPERATION`
  - `PRIVILEGE_WITHDRAWN`
  - `A_A_COMPROMISE`
