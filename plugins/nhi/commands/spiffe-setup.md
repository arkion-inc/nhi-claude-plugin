---
description: D-014 SPIFFE setup wizard — check tenant config, then guide tenant-root or per-realm intermediate provisioning. Usage — /spiffe-setup, /spiffe-setup status, /spiffe-setup tenant-root <trust_domain>, /spiffe-setup intermediate <realm_id>
---

# /spiffe-setup — D-014 tenant trust domain + nested realm intermediates

Walks the operator through SPIFFE provisioning under the **D-014** architecture:
**tenant** = trust domain (own root CA) → **realm** = nested intermediate CA → SVID leaf chains `leaf → intermediate → tenant root`.

## What this command does

1. **`/spiffe-setup`** (or `/spiffe-setup status`) — call `get_tenant_spiffe_config` and report whether the tenant root is provisioned (the answer drives every next step). If provisioned, also list realms and which have an `intermediate_ca_id` bound.
2. **`/spiffe-setup tenant-root <trust_domain>`** — call `provision_tenant_root` (one-time per tenant). Confirms the inputs before mutating, then writes `tenant_spiffe_config` and returns the root cert PEM.
3. **`/spiffe-setup intermediate <realm_id>`** — call `provision_realm_intermediate` to mint the realm's nested intermediate CA from the tenant root. Reports the intermediate cert + chain.

## Rules

- **Order matters:** tenant root first, then per-realm intermediates. The intermediate endpoint errors with *"Tenant SPIFFE config not initialized; provision the tenant root CA first"* if you skip step 2.
- **Trust domain is tenant-wide.** Every realm in the tenant shares one trust domain (the legacy per-realm `spiffe_trust_domain` unique constraint was dropped in D-014). Don't try to set a different trust domain on each realm.
- **A realm binds an intermediate, never a root.** The MCP `set_realm_spiffe_config` validates this — supplying a root CA id will be rejected.
- **Destructive guard:** `provision_tenant_root` accepts `replace_existing: true` for re-provisioning the root. Always confirm with the operator before passing it — replacing the tenant root invalidates every realm intermediate signed under the old one.
- **Legacy fallback:** the older `register_local_cert_authority` still works as a realm-bound compat shim for un-migrated realms, but new setups should use the tenant-root + provision-intermediate flow.

## After provisioning

- Trust bundle (`/api/v1/realms/{id}/trust_bundle.pem`) returns **both** the realm intermediate **and** the tenant root, so workloads verify the full chain in one fetch.
- Realm CRL (`/api/v1/realms/{id}/crl.pem`) is signed by the **intermediate** (D-014a, per-intermediate CRL).
- Tell the operator to also assign a workload attestor (`register_workload_attestor`) before SVID issuance — without one, `/svid/issue` returns *"No OIDC workload attestors configured for this tenant"*.
