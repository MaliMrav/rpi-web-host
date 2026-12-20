# 1. Project overview and architecture

## Goal

Build a self-hosted CMS on a Raspberry Pi 4 or Raspberry Pi 5 using Docker Compose.

This guide starts with a clean Raspberry Pi OS Lite installation and finishes with WordPress served through an existing reverse proxy.

The design intentionally separates:

1. The Raspberry Pi host.
2. The WordPress application container.
3. The MariaDB database container.
4. The public-facing reverse proxy.

## Logical architecture

```text
                         PUBLIC INTERNET
                                |
                          TCP 80 / 443
                                |
                                v
                    +-----------------------+
                    | Existing reverse      |
                    | proxy (Nginx)         |
                    | TLS certificate       |
                    +-----------------------+
                                |
                     Private HTTP origin
                      HOST_ADDRESS:8081
                                |
                                v
+----------------------------------------------------------------+
| Raspberry Pi host                                              |
|                                                                |
|  Physical Ethernet interface: HOST_ADDRESS                     |
|                                                                |
|  Docker                                                        |
|                                                                |
|  +--------------------------------+                                  |
|  | WordPress container      |                                  |
|  | Apache + PHP + WordPress |                                  |
|  +--------------------------------+                                  |
|        | frontend network   | backend network                  |
|        |                    |                                   |
|        |                    v                                   |
|        |          +----------------------+                     |
|        |          | MariaDB container    |                     |
|        |          | Database             |                     |
|        |          +----------------------+                     |
|        |                                                        |
|  Published host port: HOST_ADDRESS:8081 -> container:80        |
|  MariaDB port 3306 is not published on the host.               |
+----------------------------------------------------------------+
```

## Network responsibilities

The Compose project defines two user-created bridge networks.

| Network | Example subnet | Members | Purpose |
|---|---|---|---|
| `frontend` | `10.88.10.0/24` | WordPress | Receives published web traffic and provides the preferred default route |
| `backend` | `10.88.20.0/24` | WordPress, MariaDB | Private application-to-database communication |

The application container belongs to both networks. MariaDB belongs only to `backend`.

The `backend` network is configured as `internal: true`. It does not provide a route to external networks. WordPress uses the frontend network for outbound connectivity.

The example subnets are not universal defaults. Check the host's existing routes and the surrounding LAN before using them. Change the values in `.env` if they overlap with another network.

Docker's embedded DNS makes the MariaDB service discoverable by its Compose service name, `mariadb`, from WordPress. The database address is therefore configured as `mariadb:3306`; it is not hard-coded to a container IP.

## Addressing and exposure

The example publishes the WordPress container's port 80 on one specific address on the Raspberry Pi host:

```text
HOST_ADDRESS:8081 -> WordPress container:80
```

This is deliberately not a wildcard binding such as `0.0.0.0:8081`. Binding to a specific host address reduces accidental exposure on other host interfaces, but it does not replace firewall rules.

The reverse proxy should be the only system allowed to reach this origin port in the finished deployment. During commissioning, an administrator's trusted LAN device may be permitted temporarily for testing.

MariaDB listens on port 3306 inside its Docker network. There is no `ports:` declaration for MariaDB.

## Why use a reverse proxy?

The reverse proxy remains the public entry point. It handles:

- Public DNS names.
- TLS certificates and HTTPS.
- HTTP-to-HTTPS redirection.
- Forwarding requests to the private WordPress origin.
- Forwarding the original hostname and HTTPS scheme to WordPress.

The Raspberry Pi hosting the CMS does not need to receive direct Internet connections.

## Storage responsibilities

Persistent data is stored on the host, outside the writable layer of either container:

```text
/srv/docker/
|-- compose/
|   `-- wordpress/
|       |-- compose.yaml
|       |-- .env
|       `-- secrets/
`-- data/
    `-- wordpress/
        |-- html/
        `-- mariadb/
```

- `compose/wordpress`: deployment configuration.
- `compose/wordpress/secrets`: credentials used by the services.
- `data/wordpress/html`: WordPress files, themes, plugins and uploads.
- `data/wordpress/mariadb`: MariaDB database files.

Docker's own internal storage remains in its default location, normally `/var/lib/docker`.

## Scope and non-goals

This guide documents one WordPress site and one MariaDB instance. It does not configure a multi-host container cluster, database replication, high availability, a mail server, or a public DNS provider's specific Dynamic DNS client.

Those can be designed separately when required.
