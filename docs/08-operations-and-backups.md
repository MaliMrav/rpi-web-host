# 8. Operations, updates and backups

Run Compose commands from the WordPress project directory:

```bash
cd /srv/docker/compose/wordpress
```

## 8.1 Routine status checks

```bash
sudo docker compose ps
sudo docker compose logs --tail=80 wordpress mariadb
sudo docker stats --no-stream
```

Check host storage:

```bash
df -h
```

Check Docker storage:

```bash
sudo docker system df
```

Do not prune images, volumes or containers indiscriminately on a production host.

## 8.2 Start, stop and restart

Start services:

```bash
sudo docker compose up -d
```

Stop services without deleting persistent data:

```bash
sudo docker compose stop
```

Start stopped services:

```bash
sudo docker compose start
```

Restart the WordPress service:

```bash
sudo docker compose restart wordpress
```

Stop the project:

```bash
sudo docker compose down
```

`docker compose down` removes the project containers and networks, but the bind-mounted host data directories remain.

Do not use `docker compose down -v` as a routine stop command. Understand exactly what a volume-removal command will delete before using it.

## 8.3 Updating application images

The Compose file pins explicit image tags. Do not use `latest` for a reproducible deployment.

Before changing a WordPress or MariaDB image tag:

1. Read the official image documentation and release notes.
2. Check architecture support for ARM64.
3. Take a consistent database and WordPress-files backup.
4. Change the tag in `compose.yaml`.
5. Validate the Compose file.
6. Pull the new image.
7. Recreate the services.
8. Inspect logs and verify the site.

Typical commands after updating the image tags:

```bash
sudo docker compose config --quiet
sudo docker compose pull
sudo docker compose up -d
sudo docker compose ps
sudo docker compose logs --tail=80 wordpress mariadb
```

Do not assume that changing an image tag is a database rollback strategy. Database migrations may make a downgrade unsafe.

## 8.4 Backup requirements

A useful WordPress recovery set contains:

1. A database dump.
2. The WordPress files, including uploads, themes and plugins.
3. The Compose file and `.env` configuration.
4. The secret files, stored separately and securely.

The repository includes `scripts/backup-wordpress.sh`. It stops WordPress briefly to prevent application writes, creates a logical MariaDB dump using a temporary client credentials file inside the database container, archives the WordPress files, and archives the Compose configuration and secrets. The configuration archive is sensitive and is created with root-only permissions.

Run it as root:

```bash
sudo sh scripts/backup-wordpress.sh
```

The script assumes the default paths used in this guide:

- Compose project: `/srv/docker/compose/wordpress`
- WordPress data: `/srv/docker/data/wordpress`
- Backup destination: `/srv/backups/wordpress`

The script restarts WordPress when it exits, including when a backup step fails. Review the script before using it and test the result. A backup operation is not a substitute for a tested restore procedure.

Store backups off the Raspberry Pi as well. A backup on the same microSD card or SSD does not protect against device failure, theft or filesystem corruption.

## 8.5 Restore planning

A restore should use a matched database backup and WordPress-files backup from the same recovery point.

At a high level:

1. Stop WordPress to prevent writes.
2. Restore the WordPress files.
3. Initialise or restore MariaDB using a supported database restore procedure.
4. Confirm file ownership and permissions.
5. Start MariaDB and wait for its health check.
6. Start WordPress.
7. Check logs and test the public site.
8. Confirm the canonical URL and HTTPS behaviour.

Test the restore procedure periodically on a separate instance. A backup that has never been restored is not a proven recovery plan.

## 8.6 Credentials and rotation

The official MariaDB image uses the root and application password files during initial database creation.

Changing the contents of a secret file after database initialisation does not automatically change the password stored inside MariaDB. Rotate the database account password in MariaDB and update the application secret as one coordinated operation.

Keep the secret directory root-only and protect off-host copies of the secret files.
