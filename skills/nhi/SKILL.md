---
name: nhi
description: Manage NHI certificates, realms, issuing policies, trust stores, and SPIFFE identities through the NHI MCP server.
---

# NHI Skill

Use the separately configured NHI MCP server for the intended tenant. If several NHI servers are available and the intended server is unclear, ask the user to choose before calling any tool. If no NHI server is available, explain that they need to configure one using the plugin README. Only use tools advertised for the current connection. When a tool is unavailable or an operation is denied by the backend, explain the limitation and use the NHI portal for workflows that require it.

## Trigger
Use `/nhi:nhi <action> [args]` or describe what you want in natural language.

## Actions

### Certificate Lifecycle
| Action | Description | Key MCP Tool |
|--------|-------------|--------------|
| `list` | List accessible current certificates or use an explicit version mode | `list_certificates` |
| `list-in <realm_id>` | List certificates scoped to one realm | `list_certificates_in_realm` |
| `show <id>` | Find details by `history_id` | `get_certificate_details` |
| `request` | Request a certificate using the live schema and selected issuing policy | `request_certificate` |
| `renew <id>` | Renew an existing certificate | `renew_certificate` |
| `reissue <id>` | Reissue with a new key | `reissue_certificate` |
| `revoke <id>` | Revoke a certificate | `revoke_certificate` |
| `retire <id>` | Retire a certificate | `retire_certificate` |
| `rollback <history_id> <target_version_no>` | Roll back to a previous version | `rollback_certificate` |
| `export <certificate_version_id> <format>` | Export a public certificate as DER or PKCS#7 using the version `id` | `export_certificate` |

### Infrastructure
| Action | Description | Key MCP Tool |
|--------|-------------|--------------|
| `realms` | List all realms | `list_realms` |
| `realm <id>` | Realm details + policies | `get_realm_details` |
| `policies` | List all issuing policies | `list_issuing_policies` |
| `policy <id>` | Issuing policy details | `get_issuing_policy_details` |
| `policy-kind <issuing_policy_id>` | Read the policy_kind (`x509`, `x509_svid`, `jwt_svid`) | `get_issuing_policy_kind` |
| `policy-kind <issuing_policy_id> <policy_kind>` | Set/change the policy_kind | `set_issuing_policy_kind` |
| `trust-stores` | List all trust stores | `list_trust_stores` |
| `trust-store <id>` | Trust store details + certs | `get_trust_store_details` + `list_trust_store_certificates` |

### Realm SPIFFE

Use `/nhi:spiffe-setup` for status and first-time setup guidance. New setups start in the NHI portal by selecting a SPIFFE root CA and setting a realm marker. Use the portal for trust-anchor and intermediate provisioning, trust-bundle and CRL downloads, and JWT signing-key administration.

| Action | Description | MCP Tool |
|--------|-------------|----------|
| `realm-spiffe <realm_id>` | Read the realm trust domain, trust anchor, and intermediate IDs | `get_realm_spiffe_config` |
| `set-realm-spiffe <realm_id> <trust_domain> <ca_id>` | Explicitly update the trust domain and bind an existing intermediate CA. The `ca_id` identifies the intermediate | `set_realm_spiffe_config` |
| `attestor <realm_id> list` | List workload attestors on a realm | `list_workload_attestors` |
| `attestor <realm_id> add` | Register a reviewed workload attestor on a realm | `register_workload_attestor` |
| `attestor delete <workload_attestor_id>` | Delete the named workload attestor | `delete_workload_attestor` |
| `federation <local_realm_id> list` | List the realm's federation relationships | `list_realm_federations` |
| `federation <local_realm_id> add` | Create a reviewed federation relationship | `create_realm_federation` |
| `federation delete <realm_federation_id>` | Delete the named relationship | `delete_realm_federation` |
| `register-agent <agent_inventory_id>` | Check the SPIFFE readiness of an existing agent bound to a realm | `register_ai_agent` |
| `issue-svid <agent_inventory_id>` | Issue an in-process X.509-SVID. The backend sets its lifetime | `issue_ai_agent_svid` |
| `refresh-svid <agent_inventory_id> <previous_fingerprint>` | Issue a fresh X.509-SVID using the actual previous fingerprint as a required input | `refresh_ai_agent_svid` |

For attestor and federation changes, follow the live input schema and confirm the exact selector or federation trust domain and endpoint with the user. For SVID issuance and refresh, report the SPIFFE ID, certificate identifiers, and expiry. Do not echo the encoded certificate.

### Connection

Use `/nhi:connection` to find the connection status in `/mcp`, `/nhi:connection test` to test the connection with an available read-only list tool, or `/nhi:connection change` for instructions to update the endpoint and service key in the separately configured NHI connector.

## Notes

- For any write, including certificate or SVID issuance, policy changes, and SPIFFE binding changes, confirm the exact operation and target with the user before calling the tool. Report success only after the tool returns a successful result.
- Use `history_id` for certificate details, renewal, reissuance, revocation, retirement, and rollback. Use the certificate version `id` for export. Restrict exports to public DER or PKCS#7 and a user-approved local path. Report the saved path without echoing the encoded bytes.
- For certificate lists use `limit`, `offset`, and the server's `count`. Read expiry from `expires_at` and retain the returned lifecycle `status`. Flag unavailable data instead of inferring success or a zero count.
- Revocation reasons:
  - `UNSPECIFIED`
  - `KEY_COMPROMISE`
  - `CERTIFICATE_AUTHORITY_COMPROMISE`
  - `AFFILIATION_CHANGED`
  - `SUPERSEDED`
  - `CESSATION_OF_OPERATION`
  - `PRIVILEGE_WITHDRAWN`
  - `A_A_COMPROMISE`
