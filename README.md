The NHI plugin provides certificate lifecycle and PKI reporting workflows for Arkion NHI. To use NHI tools, connect your tenant separately in Claude before running the plugin’s commands.

## Install

For a local installation, use the NHI plugin package from [GitHub Releases](https://github.com/arkion-inc/nhi-claude-plugin/releases) and follow [Claude Code’s instructions for loading a plugin from a local archive](https://code.claude.com/docs/en/plugins/create#load-a-plugin-from-a-directory-or-zip).

## Connect to NHI

1. Ask your NHI administrator to enable **Allow MCP Access** for your tenant. In the NHI portal, open **Configure MCP** and copy the full tenant HTTPS endpoint.
2. In Claude Code, add the approved tenant endpoint as a remote HTTP MCP server. Follow the [Claude Code remote MCP setup guide](https://code.claude.com/docs/en/mcp#option-1-add-a-remote-http-server). In Claude Chat or Cowork, use the connector your organization provides or follow [Claude’s custom connector setup](https://support.claude.com/en/articles/11176164-use-connectors-to-extend-claude-s-capabilities#custom-connectors).
3. Use the authentication method approved for that tenant. For an OAuth-enabled tenant connector, Claude discovers the sign-in settings from the endpoint and opens the NHI sign-in page. Sign in with your NHI account; the tools Claude receives match that account's NHI permissions. If the tenant uses a service account token instead, use only the permissions you need and enter the credential through your approved MCP client configuration. Keep credentials out of conversations and shared repository files.
4. Verify the connection in Claude’s connector controls. In Claude Code, use the MCP panel to check the server and its available tools, then run `/nhi:connection test`.

If several NHI servers are connected, identify the tenant and server you want to use. The plugin uses the selected server for its tool calls. When upgrading from v1.2.7, set up the separate connection for your tenant. v1.2.9 needs no reconfiguration if you already use v1.2.8. The [v1.2.7 GitHub release](https://github.com/arkion-inc/nhi-claude-plugin/releases/tag/v1.2.7) remains available for the previous bundled Claude Code setup.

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

If a tool is unavailable or an account lacks permission, the plugin reports the affected data as unavailable or partial. When NHI cannot complete a request, the error includes a support reference. Give that reference to your NHI administrator so they can find the matching diagnostic record.

## Data and privacy

The plugin provides Markdown instructions. When you request an NHI operation, Claude uses your separately configured NHI server. The connector authenticates according to your client configuration. NHI applies the account's tenant permissions, performs the permitted operation, and returns the result.

MCP requests contain the selected tool and its arguments, such as certificate or realm identifiers, search filters, and requested lifecycle changes. Tool responses can contain certificate subject fields, names, identifiers, lifecycle status, expiration dates, and PKI configuration. Claude receives those responses to answer your request. Subject fields and inventory names may contain personal or organization information.

NHI processes the requests within your deployment. Operation records, audit events, and deployment logs are governed by that deployment's configuration. Ask its administrator for the applicable logging, access, and retention details. Supported certificate exports are saved to a local path when you request them.

[Arkion Privacy Policy](https://arkion.ai/privacy)

## Support and security

For setup problems and tool behavior, open an issue in the [NHI plugin repository](https://github.com/arkion-inc/nhi-claude-plugin/issues). Include the plugin version, the affected command, and a sanitized description of the result.

Report suspected security vulnerabilities through [Arkion's security contact](https://arkion.ai/security). Keep credentials, private keys, and sensitive tenant data in your organization's approved support channel.

## License

This plugin distribution uses the [Apache License 2.0](LICENSE).
