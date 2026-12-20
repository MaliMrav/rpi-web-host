# Raspberry Pi Web Host

A practical, reproducible guide to building a self-hosted website platform on a Raspberry Pi 4 or Raspberry Pi 5.

The first deployment uses:

- Raspberry Pi OS Lite (64-bit), based on Debian.
- Docker Engine and Docker Compose.
- WordPress with Apache and PHP.
- MariaDB for persistent application data.
- A private Docker backend network for the database.
- An existing Nginx reverse proxy for public HTTPS access.

The guide is based on a working installation commissioned on a Raspberry Pi 4. It is written so that another person can reproduce the installation from a freshly imaged system, and adapt it to a Raspberry Pi 5.

> **Scope:** This repository documents the Raspberry Pi host and the WordPress/MariaDB deployment. It does not teach Docker networking from first principles, nor does it require the reader to use the example's reverse-proxy, DNS provider or router.

## What you will build

```text
Internet
   |
   | HTTPS :443
   v
Existing reverse proxy (Nginx)
   |
   | Private HTTP connection to Raspberry Pi host
   v
Raspberry Pi host
   |
   | Docker published port
   v
WordPress container
   |
   | Private Docker backend network
   v
MariaDB container
```

The reverse proxy terminates TLS. The Raspberry Pi host publishes only the WordPress HTTP port on its LAN address. MariaDB has no published host port.

WordPress is attached to two user-defined Docker networks:

- `frontend`: provides the application with its outbound/default route and receives the published web traffic.
- `backend`: an internal network shared with MariaDB.

MariaDB joins only the backend network.

## Installation guide

Follow the documents in order:

1. [Project overview and architecture](docs/01-overview-and-architecture.md)
2. [Prepare the SD card or SSD with Raspberry Pi Imager](docs/02-raspberry-pi-imager.md)
3. [First boot and base operating-system setup](docs/03-first-boot.md)
4. [Install Docker Engine and Compose](docs/04-install-docker.md)
5. [Prepare host directories and permissions](docs/05-host-layout-and-storage.md)
6. [Deploy WordPress and MariaDB](docs/06-deploy-wordpress.md)
7. [Connect an existing Nginx reverse proxy](docs/07-reverse-proxy-and-dns.md)
8. [Operations, updates and backups](docs/08-operations-and-backups.md)
9. [Troubleshooting](docs/09-troubleshooting.md)

## Tested baseline

The initial working deployment used the following versions and configuration:

| Component | Tested baseline |
|---|---|
| Hardware | Raspberry Pi 4 Model B, 8 GB |
| Processor architecture | ARM64 (`aarch64`) |
| Operating system | Raspberry Pi OS Lite 64-bit, Debian 13 (Trixie) |
| Docker Engine | 29.10.2 |
| Docker Compose plugin | 5.8.1 |
| WordPress image | `wordpress:7.2.0-php8.5-apache` |
| MariaDB image | `mariadb:11.8.10` |
| Reverse proxy | Nginx on a separate Debian-based Raspberry Pi |

These are the versions used for the original working deployment, not a promise that they will remain the newest or preferred versions forever. Before a future installation or upgrade, check the official project documentation and image tags. Keep image versions pinned; do not replace them with `latest` in a reproducible deployment.

## Before you begin

You will need:

- A Raspberry Pi 4 or Raspberry Pi 5.
- A reliable power supply appropriate for the model.
- A microSD card for initial commissioning. An SSD is recommended for a long-lived CMS/database installation.
- A computer with Raspberry Pi Imager.
- Wired Ethernet and access to your router's DHCP reservation settings.
- A LAN address reserved for the Raspberry Pi.
- An SSH client.
- An existing reverse proxy and domain name if you want public HTTPS access.
- A DNS provider capable of pointing your domain to your public address. If your public IPv4 address is dynamic, use a Dynamic DNS mechanism.

You should understand basic Linux administration, SSH, IP addressing and DNS. The guide explains the commands it uses, but it is not a substitute for understanding the network in which the Raspberry Pi will operate.

## Important security principles

- Do not expose the Raspberry Pi's Docker host directly to the Internet when an existing reverse proxy can be used.
- Allow the reverse proxy to reach only the published WordPress origin port.
- Do not publish the MariaDB port.
- Do not put passwords, private keys, `.env` files or secret files in Git.
- The `docker` group grants effectively root-level control. This guide uses `sudo docker ...` rather than adding the normal administrator account to that group.
- Back up both the database and WordPress files. A database backup alone is not a complete website backup.
- A Docker bridge network is useful segmentation, not an absolute security boundary.

## Repository layout

```text
rpi-web-host/
|-- README.md
|-- LICENSE
|-- .gitignore
|-- .editorconfig
|-- docs/
|   |-- 01-overview-and-architecture.md
|   |-- 02-raspberry-pi-imager.md
|   |-- 03-first-boot.md
|   |-- 04-install-docker.md
|   |-- 05-host-layout-and-storage.md
|   |-- 06-deploy-wordpress.md
|   |-- 07-reverse-proxy-and-dns.md
|   |-- 08-operations-and-backups.md
|   `-- 09-troubleshooting.md
|-- deploy/
|   `-- wordpress/
|       |-- compose.yaml
|       `-- .env.example
`-- scripts/
    `-- backup-wordpress.sh
```

## Contributing

Corrections, tested variations and improvements are welcome. Please do not include personal credentials, public IP addresses, private LAN details or unredacted configuration files in issues or pull requests.


## Official documentation

- [Raspberry Pi Imager](https://www.raspberrypi.com/documentation/computers/imager.html)
- [Raspberry Pi headless setup](https://www.raspberrypi.com/documentation/computers/getting-started.html)
- [Docker Engine on Debian](https://docs.docker.com/engine/install/debian/)
- [Docker Compose file reference](https://docs.docker.com/reference/compose-file/)
- [Docker port publishing](https://docs.docker.com/engine/network/port-publishing/)
- [WordPress official Docker image](https://hub.docker.com/_/wordpress)
- [MariaDB official Docker image](https://hub.docker.com/_/mariadb)
- [Let's Encrypt challenge types](https://letsencrypt.org/docs/challenge-types/)
