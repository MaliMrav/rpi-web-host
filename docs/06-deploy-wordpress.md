# 6. Deploy WordPress and MariaDB

This chapter assumes:

- Docker Engine and the Compose plugin are installed.
- The host directories exist.
- The `.env` file has been customised.
- Both secret files have been generated with the permissions described in the storage chapter.

Work from the Compose project directory:

```bash
cd /srv/docker/compose/wordpress
```

## 6.1 Review `.env`

```bash
vi .env
```

Set:

- `HOST_BIND_IP`: the Raspberry Pi's reserved LAN address.
- `WORDPRESS_HTTP_PORT`: the host port the reverse proxy will use, for example `8081`.
- `WORDPRESS_SITE_URL`: the final public HTTPS URL, for example `https://www.example.net` or `https://example.com`.
- `FRONTEND_SUBNET` and `BACKEND_SUBNET`: two unused, non-overlapping Docker subnets.

Do not put database passwords in `.env`. They are supplied through Compose secrets.

## 6.2 Review the Compose file

```bash
vi compose.yaml
```

Understand the service responsibilities:

### WordPress

- Runs the official WordPress Apache/PHP image.
- Connects to MariaDB using the Compose service name `mariadb`.
- Reads its database password from a secret file.
- Stores WordPress files in `/srv/docker/data/wordpress/html`.
- Joins both the frontend and backend networks.
- Publishes container TCP port 80 on the configured host address and port.

### MariaDB

- Runs the official MariaDB image.
- Creates the `wordpress` database and application user on first initialisation.
- Reads root and application passwords from secret files.
- Stores database files in `/srv/docker/data/wordpress/mariadb`.
- Joins only the internal backend network.
- Does not publish TCP port 3306 on the Raspberry Pi host.

### Startup dependency

WordPress waits for MariaDB's health check to pass. This avoids starting WordPress while the database is still initialising.

The MariaDB image provides `healthcheck.sh`, which is used by the Compose health check.

### Network gateway priority

WordPress belongs to two networks. `gw_priority: 1` selects the frontend network as the preferred default gateway. The backend remains available for communication with MariaDB.

The `gw_priority` option requires Docker Compose 2.33.1 or later.

## 6.3 Validate the configuration

First check that the required host directories and secret files exist:

```bash
sudo ls -ld \
    /srv/docker/data/wordpress/html \
    /srv/docker/data/wordpress/mariadb \
    /srv/docker/compose/wordpress/secrets
```

Then validate Compose:

```bash
sudo docker compose config --quiet
```

No output indicates that Compose accepted the configuration.

To inspect the rendered configuration:

```bash
sudo docker compose config
```

Review the result locally. Do not publish configuration output if it contains private hostnames, addresses or other sensitive values.

## 6.4 Pull the images

```bash
sudo docker compose pull
```

The image tags are pinned in `compose.yaml`. Check the official image documentation before changing them:

- [WordPress official image](https://hub.docker.com/_/wordpress)
- [MariaDB official image](https://hub.docker.com/_/mariadb)

## 6.5 Start the application

```bash
sudo docker compose up -d
```

Check service status:

```bash
sudo docker compose ps
```

Expected state after first initialisation:

- MariaDB: `Up ... (healthy)`.
- WordPress: `Up`.

Review the first-start logs:

```bash
sudo docker compose logs --tail=80 mariadb wordpress
```

Expected messages include MariaDB creating the database and user, followed by `ready for connections`, and WordPress copying its initial files into `/var/www/html`.

Some non-fatal warnings may appear, depending on kernel and container capabilities. Investigate errors and repeated restarts rather than assuming every warning means the deployment failed.

## 6.6 Test from the Raspberry Pi host

Replace the example address with the value of `HOST_BIND_IP`:

```bash
curl -sSI http://192.168.50.20:8081/
```

Before WordPress has been installed, a redirect to the installation wizard is expected.

The `Location` header should use the canonical HTTPS host URL configured in `.env`, not the temporary LAN address.

If the response is a connection error, check:

```bash
sudo docker compose ps
sudo docker compose logs --tail=80 wordpress
sudo docker compose logs --tail=80 mariadb
```

## 6.7 Complete installation through the public hostname

Do not complete the WordPress installer using the temporary LAN IP address.

First configure DNS, the reverse proxy, TLS and the forwarded headers as described in the next chapter. Then open:

```text
https://example.com/wp-admin/install.php
```

Replace `example.com` with the canonical hostname configured in `.env`.

Complete the WordPress installation using a unique administrator username, a strong generated password and an administrative email address.

Keep search engine indexing discouraged until the site is ready to be public.

## 6.8 Verify the final service

From a separate browser or device, visit the public HTTPS hostname.

Also verify the application container and database remain healthy:

```bash
sudo docker compose ps
```

```bash
sudo docker compose logs --tail=30 wordpress mariadb
```

The database port should still have no host port mapping:

```bash
sudo docker compose port mariadb 3306
```

This should return no published address.
