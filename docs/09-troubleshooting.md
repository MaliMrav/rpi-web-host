# 9. Troubleshooting

This chapter covers common problems observed during the original installation.

## Compose reports a YAML indentation error

YAML indentation uses spaces, not tabs.

In `vi`, enable space expansion:

```vim
:set expandtab
```

To display tabs and other whitespace:

```vim
:set list
```

Then validate:

```bash
sudo docker compose config --quiet
```

## Compose reports an unsupported `gw_priority` option

The example uses `gw_priority` to select the preferred default gateway for a container connected to multiple networks.

Use Docker Engine 28.0 or later and Docker Compose 2.33.1 or later:

```bash
sudo docker version
sudo docker compose version
```

Update the Docker Engine and/or Compose plugin from the official Docker APT repository if necessary.

## Port 8081 is not reachable

Check that the host address is assigned:

```bash
ip -br addr
```

Check the published port:

```bash
sudo docker compose ps
```

Test locally on the Raspberry Pi:

```bash
curl -sSI http://HOST_ADDRESS:8081/
```

If the local test works but the reverse proxy cannot connect, inspect inter-VLAN firewall policy and routing. The reverse proxy needs access to the Raspberry Pi host's published port.

Remember that a port-publishing rule is bound to the configured host IP. A typo in `HOST_BIND_IP` can prevent the service from starting or make it bind to an unintended interface.

## Nginx returns 502 Bad Gateway

Check the origin directly from the reverse-proxy host:

```bash
curl -sSI http://HOST_ADDRESS:8081/
```

If that fails, investigate the path between the proxy and Raspberry Pi.

If it succeeds, inspect the Nginx upstream address, port, server block and error log.

## Nginx returns 404 for the bare domain

Check that the HTTPS server block includes the canonical hostname in `server_name`.

A `www` hostname and the bare/apex hostname are different names. A redirect to the bare hostname will fail if the reverse proxy has no matching virtual host for it.

Also check that the certificate includes every hostname clients are expected to visit.

## Browser cannot reach the site after HTTP redirects to HTTPS

Check these separately:

1. Public DNS for the bare hostname and `www` alias.
2. Router/firewall forwarding of TCP 80 and 443 to the reverse proxy.
3. Nginx listening sockets.
4. Nginx virtual-host matching.
5. Certificate names and validity.
6. Reverse-proxy connectivity to the WordPress origin.
7. WordPress canonical URL and forwarded HTTPS header.

Useful local proxy test:

```bash
curl -kSI \
    --resolve example.com:443:127.0.0.1 \
    https://example.com/wp-admin/install.php
```

This forces the request to local Nginx while preserving the hostname and TLS SNI name. Use `-k` only for diagnosis; it disables certificate verification for that test.

## WordPress redirects to a private IP address

Set the final public HTTPS URL in `.env` before installation:

```text
WORDPRESS_SITE_URL=https://example.com
```

The Compose file uses this value for `WP_HOME` and `WP_SITEURL`.

If WordPress has already been installed with the wrong URL, correct the configuration deliberately before continuing.

## WordPress cannot read its database password secret

The WordPress PHP process runs as `www-data`. The file-backed Compose secret must be readable by that process.

Verify the numeric group ID in the exact WordPress image:

```bash
sudo docker run --rm \
    --entrypoint sh \
    wordpress:7.2.0-php8.5-apache \
    -c 'id www-data'
```

For the tested image, the group ID is 33. The host secret file is therefore set to group 33 and mode 0440, while the parent secrets directory remains mode 0700 and root-owned.

If you change the WordPress image variant, verify the group ID again.

## MariaDB does not become healthy

Inspect the logs:

```bash
sudo docker compose logs --tail=100 mariadb
```

Check that:

- The database data directory exists.
- The directory is writable by the MariaDB entrypoint during initialisation.
- Both MariaDB secret files exist.
- The secrets contain non-empty values.
- No existing or partially initialised database files are being mistaken for a fresh installation.

Do not delete the database directory as a troubleshooting shortcut. It may contain the only copy of the site's data.

## Docker memory-controller warning

Inspect:

```bash
cat /sys/fs/cgroup/cgroup.controllers
cat /proc/cmdline
```

If the memory controller is unavailable, consult the optional cgroup section in the first-boot guide. Do not edit the boot command line without checking its existing contents and preserving its single-line format.

## MariaDB `io_uring` warning

A message that MariaDB cannot initialise `io_uring` and falls back to `libaio` is not necessarily a database failure. Check that MariaDB reaches `ready for connections` and that the Compose health check becomes healthy.

Do not weaken host kernel security settings merely to remove a non-fatal performance-path warning.

## Apache cannot determine its fully qualified domain name

The Apache message about not being able to determine a fully qualified domain name is usually a warning, not a WordPress startup failure. Confirm that Apache reports normal operation and WordPress responds before deciding whether to add a `ServerName` directive.

## Useful diagnostic commands

```bash
sudo docker compose ps
sudo docker compose logs --tail=100 wordpress mariadb
sudo docker network ls
sudo docker network inspect wordpress_frontend
sudo docker network inspect wordpress_backend
sudo docker inspect wordpress-wordpress-1
ip -br addr
ip route
```

Container names may differ if the Compose project name has been changed. Use `docker compose ps` to identify the actual names.
