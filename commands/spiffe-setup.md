---
description: Check NHI Realm SPIFFE status and guide the operator to the portal for trust-anchor and intermediate setup.
argument-hint: "[status [realm_id]]"
disable-model-invocation: true
---

Use the separately configured NHI MCP server for the intended tenant. If several NHI servers are available and the intended server is unclear, ask the user to choose before calling any tool. If no NHI server is available, explain that they need to configure one using the plugin README.

Interpret `$ARGUMENTS` as follows:

- With no arguments or with `status`, list the accessible realms using `list_realms`. Use `get_realm_spiffe_config` for the selected realm. If none is selected, show the available realm names and IDs and ask which one to inspect.
- With `status <realm_id>`, call `get_realm_spiffe_config` with that `realm_id`. Report the configured `spiffe_trust_domain`, trust anchor (`spiffe_ca_id`), and intermediate (`intermediate_ca_id`). Report any missing values explicitly. The returned configuration alone does not establish issuance readiness.
- For provisioning requests, including the former `tenant-root` and `intermediate` actions, point the operator to the NHI portal. For new setups, create or select a Local KMS-backed SPIFFE root with a Root Trust Domain in CA Inventory, then initialize Realm SPIFFE using that root and the realm marker. The portal supports the required realm-marker input. After setup, rerun `/nhi:spiffe-setup status <realm_id>`.

Keep this command read-only. Direct operators to the portal for trust-anchor or intermediate replacement, trust-bundle and CRL downloads, or JWT signing-key administration. If a read tool is unavailable due to the account's permissions, report the remaining status as unknown.
