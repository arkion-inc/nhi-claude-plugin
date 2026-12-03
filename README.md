The NHI plugin connects Claude Code to your Arkion NHI portal for certificate lifecycle management and PKI reporting.

## Install

For a local installation, use the NHI plugin package from [GitHub Releases](https://github.com/arkion-inc/nhi-claude-plugin/releases) and follow [Claude Code’s instructions for loading a plugin from a local archive](https://code.claude.com/docs/en/plugins/create#load-a-plugin-from-a-directory-or-zip).

## Supported apps

The bundled connection uses a tenant URL and service account token entered through Claude Code's plugin configuration dialog. This connection is supported in Claude Code.

For Claude chat and Cowork, your NHI administrator must provide a separately configured OAuth connector for your deployment. The connector must be submitted and paired with this plugin through Anthropic's directory before the paired directory experience is available. Chat skips a bundled MCP server whose URL contains a user configuration reference. Cowork skips a server when a referenced configuration option has no default. [Claude plugin support by app](https://claude.com/docs/plugins/platform-support#compare-component-support-by-app) · [Connector submission and pairing](https://claude.com/docs/directory/publish#submit-your-plugin-and-your-mcp-server-as-a-connector)

## Connect in Claude Code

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

## Example requests

These requests use read-only tools and the data visible to the connected account.

- “List my current certificates and show their realm, expiration date, and issuing policy.”
- “Show active certificates expiring in the next 60 days, ordered by expiration.”
- “Report the certificate count for each trust store and flag empty trust stores.”

If a tool is unavailable or an account lacks permission, the plugin reports the affected data as unavailable or partial.

## Data and privacy

The plugin includes Markdown instructions and one remote Streamable HTTP MCP server declaration. Claude Code sends the configured service account token as an authorization header to the tenant HTTPS endpoint you select. The NHI application applies the account's tenant permissions, performs the permitted operation, and returns its result.

MCP requests contain the selected tool and its arguments, such as certificate or realm identifiers, search filters, and requested lifecycle changes. Tool responses can contain certificate subject fields, names, identifiers, lifecycle status, expiration dates, and PKI configuration. Claude receives those responses to answer your request. Subject fields and inventory names may contain personal or organization information.

NHI processes the requests within your deployment. Operation records, audit events, and deployment logs are governed by that deployment's configuration. Ask its administrator for the applicable logging, access, and retention details. Supported certificate exports are saved to a local path when you request them.

[Arkion Privacy Policy](https://arkion.ai/privacy)

## Support and security

For setup problems and tool behavior, open an issue in the [NHI plugin repository](https://github.com/arkion-inc/nhi-claude-plugin/issues). Include the plugin version, the affected command, and a sanitized description of the result.

Report suspected security vulnerabilities through [Arkion's security contact](https://arkion.ai/security). Keep credentials, private keys, and sensitive tenant data in your organization's approved support channel.

## License

This plugin distribution uses the [Apache License 2.0](LICENSE).
