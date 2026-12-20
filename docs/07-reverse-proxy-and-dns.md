# 7. DNS, firewall and reverse-proxy integration

This chapter is optional if the WordPress service is being used only on a private LAN. It describes the recommended arrangement when an existing reverse proxy provides public HTTPS access.

The examples use documentation-only hostnames and private addresses. Replace them with values for your own network.

## 7.1 DNS

The public hostname must resolve to the public address of the network where the reverse proxy is reachable.

For a static public address, this is normally an A record for the apex hostname. If the public IPv4 address changes, use the DNS provider's Dynamic DNS service.

For a `www` alias, use either:

- A CNAME pointing to the canonical hostname; or
- A separately maintained dynamic record if the DNS provider requires it.

Do not publish an AAAA record unless public IPv6 routing and firewall access to the reverse proxy are deliberately configured and tested. A stale or unreachable AAAA record can cause clients to fail even when IPv4 works.

If using Dynamic DNS, designate one updater for each record. Avoid configuring the router and a host-side DDNS client to compete for the same record.

## 7.2 Firewall and routing

The intended traffic path is:

```text
Internet
   |
   | TCP 80 / 443
   v
Router / firewall
   |
   v
Reverse proxy
   |
   | TCP 8081 (private LAN)
   v
Raspberry Pi host
   |
   v
WordPress container
```

Recommended access policy:

| Source | Destination | Port | Purpose |
|---|---|---:|---|
| Internet | Reverse proxy | TCP 80 | HTTP and HTTP-01 certificate validation |
| Internet | Reverse proxy | TCP 443 | HTTPS |
| Reverse proxy | Raspberry Pi host | TCP 8081 | WordPress origin |
| LAN administrators | Raspberry Pi host | TCP 22 | SSH administration |
| Other networks | MariaDB | None | No direct database access |

Do not port-forward the WordPress host port from the Internet. The router should expose the reverse proxy, not the application host.

Restrict the inter-VLAN rule for the origin port to the reverse proxy's address. During commissioning, a temporary rule for a trusted administrator workstation may be used, then removed.

Docker manages firewall rules for published ports. Do not casually flush Docker's iptables/nftables rules or assume that a generic host firewall rule controls every Docker-published port. Review Docker's port-publishing documentation and the host's firewall design together.

## 7.3 Reverse-proxy requirements

The reverse proxy must forward the original HTTP host and the HTTPS scheme. At minimum, the proxy location should set:

```nginx
proxy_http_version 1.1;

proxy_set_header Host              $host;
proxy_set_header X-Real-IP         $remote_addr;
proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
proxy_set_header X-Forwarded-Proto $scheme;
proxy_set_header X-Forwarded-Host  $host;

proxy_redirect off;

proxy_pass http://192.168.50.20:8081;
```

Replace `192.168.50.20` and `8081` with the Raspberry Pi host address and the `WORDPRESS_HTTP_PORT` value.

The TLS certificate must cover the canonical hostname and any `www` alias that users can visit over HTTPS.

A simple Nginx layout can use:

- An HTTP server block on port 80 that redirects to HTTPS.
- An HTTPS server block for the canonical site hostname that proxies to WordPress.
- An optional HTTPS server block for `www` that redirects to the canonical hostname.

If the `www` name is served over HTTPS before being redirected, the certificate must include that name too.

Always test Nginx before reloading:

```bash
sudo nginx -t
sudo systemctl reload nginx
```

Do not replace an existing shared proxy configuration wholesale. Add the website server blocks without disturbing other virtual hosts or certificate references.

## 7.4 WordPress canonical URL

The supplied Compose file defines:

```php
define( 'WP_HOME', 'https://example.com' );
define( 'WP_SITEURL', 'https://example.com' );
```

through `WORDPRESS_CONFIG_EXTRA`.

Set `WORDPRESS_SITE_URL` in `.env` to the canonical public URL before the first WordPress installation.

These constants prevent WordPress from adopting the temporary private IP and port as its public identity.

The official WordPress image supports reverse-proxy deployments where the proxy sets `X-Forwarded-Proto` correctly. The HTTPS scheme must be forwarded consistently.

## 7.5 Certificate issuance

Obtain a trusted certificate for the canonical hostname and any supported aliases.

For Let's Encrypt HTTP-01 validation, inbound TCP port 80 must reach the validation endpoint on the reverse proxy. Other challenge types have different requirements.

After certificate issuance:

1. Confirm the certificate includes every served hostname.
2. Confirm Nginx references the correct certificate and key.
3. Run `sudo nginx -t`.
4. Reload Nginx.
5. Test the canonical HTTPS hostname from a separate device.

References:

- [Let's Encrypt challenge types](https://letsencrypt.org/docs/challenge-types/)
- [Docker port publishing](https://docs.docker.com/engine/network/port-publishing/)
- [WordPress official image](https://hub.docker.com/_/wordpress/)
