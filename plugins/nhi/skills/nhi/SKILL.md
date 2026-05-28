# NHI Skill

Manage NHI certificates and PKI infrastructure using the NHI MCP server.

## Trigger
Use `/nhi <action> [args]` or describe what you want in natural language.

## Actions

### Certificate Lifecycle
| Action | Description | Key MCP Tool |
|--------|-------------|--------------|
| `list` | List all certificates | `list_certificates` |
| `list-in <realm_id>` | List certificates scoped to one realm | `list_certificates_in_realm` |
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
| `policy-kind <id>` | Read the policy_kind (`x509`, `x509_svid`, `jwt_svid`) | `get_issuing_policy_kind` |
| `policy-kind <id> <kind>` | Set/change the policy_kind | `set_issuing_policy_kind` |
| `trust-stores` | List all trust stores | `list_trust_stores` |
| `trust-store <id>` | Trust store details + certs | `get_trust_store_details` + `list_trust_store_certificates` |

### SPIFFE 2.0 (D-014: tenant trust domain + nested realm intermediates)

Under D-014 each **tenant** is a trust domain with its **own root CA** (the isolation boundary), and each **realm** is a **nested intermediate CA** signed by that root. SVID leaves chain `leaf → realm intermediate → tenant root`. Trust domain is **shared by every realm in the tenant** (the legacy 1:1 unique constraint was dropped). Realm CRLs are signed by the intermediate (per-intermediate CRL).

#### MCP-accessible SPIFFE tools (callable directly via the connector)
| Action | Description | MCP Tool |
|--------|-------------|----------|
| `realm-spiffe <realm_id>` | Read a realm's SPIFFE state — trust domain, `spiffe_ca_id`, `intermediate_ca_id` | `get_realm_spiffe_config` |
| `set-realm-spiffe <realm_id> <ca_id>` | Bind a realm to its intermediate CA (validates the CA is `IntermediateCA`, not a root) | `set_realm_spiffe_config` |
| `attestor <realm_id> add` / `list` / `delete` | OIDC workload attestors on a realm | `register_workload_attestor` / `list_workload_attestors` / `delete_workload_attestor` |
| `federation <realm_id> add` / `list` / `delete` | Cross-trust-domain federations | `create_realm_federation` / `list_realm_federations` / `delete_realm_federation` |
| `issue-svid <agent_id>` | Issue an X.509-SVID for a registered AI agent | `issue_ai_agent_svid` |
| `refresh-svid <agent_id>` | Re-issue an SVID before expiry | `refresh_ai_agent_svid` |
| `register-agent` | Register an AI agent under a realm | `register_ai_agent` |

#### REST-only flows (no MCP tool wrapper yet — call via HTTP)
The D-014 provisioning lifecycle and PEM downloads are not yet exposed as MCP tools — use the `/spiffe-setup` slash command (which composes the REST calls) or call HTTP directly:
| Action | HTTP |
|--------|------|
| Read tenant SPIFFE config (FE state signal) | `GET /api/v1/cert_authorities/local/tenant_root` |
| Provision the tenant root CA (one-time per tenant) | `POST /api/v1/cert_authorities/local/tenant_root` |
| Provision a realm's nested intermediate | `POST /api/v1/realms/{id}/provision_intermediate` |
| Download trust bundle (root + intermediate) | `GET /api/v1/realms/{id}/trust_bundle.pem` |
| Download per-intermediate CRL (D-014a) | `GET /api/v1/realms/{id}/crl.pem` |
| Provision/rotate the realm JWT signing key | `POST /api/v1/realms/{id}/jwt_signing_key` |

**Flow rule of thumb:** call `GET /tenant_root` first. If `provisioned == false`, the right next action is **Provision Tenant Root**; otherwise it's **Provision Intermediate** per realm. The legacy realm-bound `register_local_cert_authority` (MCP tool) is retained as a compat shim — prefer the tenant-root + provision-intermediate two-step for new setups.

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
