The NHI plugin connects Claude Code to your Arkion NHI portal for certificate lifecycle management and PKI reporting.

## Install

For a local installation, use the NHI plugin package from [GitHub Releases](https://github.com/arkion-inc/nhi-claude-plugin/releases) and follow [Claude Code’s instructions for loading a plugin from a local archive](https://code.claude.com/docs/en/plugins/create#load-a-plugin-from-a-directory-or-zip).

## Connect to NHI

1. Ask your NHI administrator to enable **Allow MCP Access** for your tenant. Copy the full HTTPS URL from **Configure MCP** in the NHI portal. It uses the path `/mcp/t-<tenant_id>` and Streamable HTTP.
2. Obtain a service account token generated for that portal. Grant the service account only the required permissions. The backend advertises tools based on those permissions.
3. In Claude Code, run `/plugin configure nhi` if the setup dialog has not already opened.
4. Enter the endpoint and token in the dialog. Claude Code masks the token and stores it in its secure credential store.
5. Run `/reload-plugins`. Use `/mcp` to see the server status, or `/nhi:connection test` to test the connection with an available read-only list tool.

When switching from the previous marketplace install, open the configuration dialog and enter both values if prompted. To update the endpoint or rotate the token, use the same dialog and reload the plugin.

## Use the plugin

- `/nhi:cert-audit` shows the certificates your service account can access.
- `/nhi:expiring-certs 60` lists certificates expiring in the next 60 days.
- `/nhi:compliance-report` summarizes certificates, realms, issuing policies, and trust stores.
- `/nhi:nhi list` lists certificates. The same skill can inspect certificates and guide lifecycle operations.
- `/nhi:spiffe-setup` checks Realm SPIFFE configuration. Use the NHI portal for initial trust-anchor and intermediate setup and for trust-bundle and CRL downloads. The plugin supports the advertised realm, attestor, federation, and agent SVID operations.

## Data and privacy

The plugin consists of Markdown instructions and one remote Streamable HTTP MCP server declaration. Claude Code connects to the tenant HTTPS URL you enter.

Claude Code sends the service account token as a bearer header and sends MCP tool requests to the endpoint you configure. Verify the HTTPS URL against your NHI portal before entering the token. Your NHI server enforces the service account's permissions. The plugin includes instructions for saving supported certificate exports to a local file when requested.

[Arkion Privacy Policy](https://arkion.ai/privacy)

## License

This plugin distribution uses the [Apache License 2.0](LICENSE).
