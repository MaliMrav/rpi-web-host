# 5. Prepare host directories and persistent storage

The deployment separates configuration, secrets and application data.

## 5.1 Create the directory structure

The examples below assume the administrator account is logged in and has a matching primary group. Check with `id` first:

```bash
id
```

Create the Compose project directory, owned by the normal administrator:

```bash
sudo install -d \
    -o "$(id -un)" -g "$(id -gn)" -m 0755 \
    /srv/docker/compose/wordpress
```

Create a root-only directory for secret source files:

```bash
sudo install -d \
    -o root -g root -m 0700 \
    /srv/docker/compose/wordpress/secrets
```

Create the persistent application and database directories:

```bash
sudo install -d \
    -o root -g root -m 0750 \
    /srv/docker/data/wordpress/html \
    /srv/docker/data/wordpress/mariadb
```

Inspect the result:

```bash
sudo tree -pug /srv/docker
```

The intended structure is:

```text
/srv/docker/
|-- compose/
|   `-- wordpress/              administrator-owned
|       `-- secrets/            root:root, 0700
`-- data/                       root:root
    `-- wordpress/              root:root
        |-- html/               root:root, 0750 initially
        `-- mariadb/            root:root, 0750 initially
```

The `html` and `mariadb` directories are initially empty. The official image entrypoints prepare ownership and data when the containers initialise. Do not populate the MariaDB data directory manually.

## 5.2 Copy the deployment files

Clone the repository on the Raspberry Pi:

```bash
cd ~
git clone https://github.com/MaliMrav/rpi-web-host.git
cd rpi-web-host
```

Copy the Compose project files into the host's Compose directory:

```bash
cp deploy/wordpress/compose.yaml \
    /srv/docker/compose/wordpress/compose.yaml

cp deploy/wordpress/.env.example \
    /srv/docker/compose/wordpress/.env
```

Edit `.env` with the values for your network and public site:

```bash
vi /srv/docker/compose/wordpress/.env
```

The `.env` file is intentionally excluded from Git. Do not commit it.

## 5.3 Choose a host address and unused Docker subnets

The `HOST_BIND_IP` must be an address assigned to the Raspberry Pi. Prefer a DHCP reservation in the router.

The example Compose project uses two Docker bridge subnets. Check existing routes before selecting them:

```bash
ip route
```

Make sure the frontend and backend subnets do not overlap with:

- Your physical LAN.
- A VPN.
- Other Docker networks.
- Other routed networks reachable from the host.

If an overlap exists, choose two unused private subnets and update `.env` accordingly.

## 5.4 Generate the database secrets

Do not use example passwords and do not type real passwords into `compose.yaml`.

Generate independent random secrets:

```bash
sudo sh -c '
    set -eu
    umask 077

    openssl rand -hex 32 \
        > /srv/docker/compose/wordpress/secrets/mariadb_root_password

    openssl rand -hex 32 \
        > /srv/docker/compose/wordpress/secrets/wordpress_db_password

    chmod 0400 \
        /srv/docker/compose/wordpress/secrets/mariadb_root_password \
        /srv/docker/compose/wordpress/secrets/wordpress_db_password
'
```

The MariaDB root secret remains readable only by root.

The WordPress image reads its database password file at application runtime as the `www-data` account. Before setting its group ownership, verify the numeric group ID inside the exact WordPress image you selected:

```bash
sudo docker run --rm \
    --entrypoint sh \
    wordpress:7.2.0-php8.5-apache \
    -c 'id www-data'
```

The tested image reports UID 33 and GID 33. Do not assume this if you change image variants; verify the group ID again.

For the tested image, make the WordPress database secret readable by GID 33 while keeping the secret directory inaccessible to ordinary host users:

```bash
sudo chgrp 33 \
    /srv/docker/compose/wordpress/secrets/wordpress_db_password

sudo chmod 0440 \
    /srv/docker/compose/wordpress/secrets/wordpress_db_password
```

Verify both files:

```bash
sudo stat -c '%A %U:%G %n' \
    /srv/docker/compose/wordpress/secrets/mariadb_root_password \
    /srv/docker/compose/wordpress/secrets/wordpress_db_password
```

Expected permissions for the tested image:

```text
-r-------- root:root       mariadb_root_password
-r--r----- root:www-data   wordpress_db_password
```

The numeric group 33 is a property of the tested image, not a universal rule for every WordPress image. Re-check the image if you change it.

## 5.5 Keep secrets out of Git and shell history

Never commit:

- `.env`.
- `secrets/`.
- Database dumps.
- Private keys.
- Passwords or access tokens.

Protect backups as carefully as the live credentials. A backup containing a database and WordPress files may contain personal data and password hashes.
