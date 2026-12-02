The NHI plugin connects Claude Code to your Arkion NHI portal for certificate lifecycle management and PKI reporting.

## Connect to NHI

1. In your NHI portal, open **Configure MCP** and copy the full HTTPS endpoint URL.
2. Obtain a service key for that portal from your NHI administrator. Use a service account with the permissions you need.
3. In Claude Code, open `/plugin`, select **Installed**, choose NHI, and select **Configure options** if the setup dialog has not already opened.
4. Enter the endpoint and key in the dialog. Claude Code masks the key and stores it in its secure credential store.
5. Run `/reload-plugins`. Use `/mcp` to see the server status, or `/nhi:connection test` to test the connection with a read-only realm listing.

When upgrading from version 1.2.1 or earlier, enter both values again in **Configure options**. To update the endpoint or rotate the key, use the same dialog and reload the plugin.

## Use the plugin

- `/nhi:cert-audit` shows the certificates your service account can access.
- `/nhi:expiring-certs 60` lists certificates expiring in the next 60 days.
- `/nhi:compliance-report` summarizes certificates, realms, issuing policies, and trust stores.
- `/nhi:nhi list` lists certificates. The same skill can inspect certificates and guide lifecycle operations.
- `/nhi:spiffe-setup` guides tenant and realm SPIFFE setup where supported by your NHI deployment.

## Data and privacy

Claude Code sends the service key as a bearer header and sends MCP tool requests to the endpoint you configure. Verify the HTTPS URL against your NHI portal before entering the key. Your NHI server enforces the service account's permissions. The plugin includes instructions for saving supported certificate exports to a local file when requested.

[Arkion Privacy Policy](https://arkion.ai/privacy)

## License

This plugin distribution uses the [Apache License 2.0](LICENSE).
