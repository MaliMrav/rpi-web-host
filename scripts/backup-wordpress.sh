#!/bin/sh
#
# Create a coordinated WordPress backup:
#   - MariaDB logical dump
#   - WordPress files
#   - Compose configuration and local secrets
#
# Run as root:
#   sudo sh scripts/backup-wordpress.sh
#
set -eu

PROJECT_DIR="${PROJECT_DIR:-/srv/docker/compose/wordpress}"
DATA_DIR="${DATA_DIR:-/srv/docker/data/wordpress}"
BACKUP_DIR="${BACKUP_DIR:-/srv/backups/wordpress}"
STAMP="$(date +%Y%m%d-%H%M%S)"

if [ "$(id -u)" -ne 0 ]; then
    echo "Run this script with sudo." >&2
    exit 1
fi

if [ ! -f "$PROJECT_DIR/compose.yaml" ]; then
    echo "Compose file not found: $PROJECT_DIR/compose.yaml" >&2
    exit 1
fi

if [ ! -f "$PROJECT_DIR/secrets/mariadb_root_password" ]; then
    echo "MariaDB root secret not found." >&2
    exit 1
fi

if [ ! -f "$PROJECT_DIR/.env" ]; then
    echo ".env file not found." >&2
    exit 1
fi

install -d -o root -g root -m 0700 "$BACKUP_DIR"
umask 077

cd "$PROJECT_DIR"

RUNNING_SERVICES="$(docker compose ps --status running --services)"

printf '%s\n' "$RUNNING_SERVICES" | grep -qx "wordpress" || {
    echo "WordPress service is not running." >&2
    exit 1
}

printf '%s\n' "$RUNNING_SERVICES" | grep -qx "mariadb" || {
    echo "MariaDB service is not running." >&2
    exit 1
}

DB_DUMP="$BACKUP_DIR/wordpress-db-$STAMP.sql"
FILES_ARCHIVE="$BACKUP_DIR/wordpress-files-$STAMP.tar.gz"
CONFIG_ARCHIVE="$BACKUP_DIR/wordpress-config-$STAMP.tar.gz"

restart_wordpress() {
    docker compose start wordpress >/dev/null 2>&1 || true
}

# Stop front-end writes while the database and file snapshots are taken.
docker compose stop wordpress
trap restart_wordpress EXIT
trap 'exit 1' HUP INT TERM

docker compose exec -T --user 0 mariadb sh -ec '
    umask 077
    credentials="$(mktemp)"
    trap '\''rm -f "$credentials"'\'' EXIT

    {
        printf "[client]\nuser=root\npassword="
        cat /run/secrets/mariadb_root_password
        printf "\n"
    } > "$credentials"

    mariadb-dump \
        --defaults-extra-file="$credentials" \
        --single-transaction \
        --routines \
        --triggers \
        --databases wordpress
' > "$DB_DUMP"

tar -czf "$FILES_ARCHIVE" -C "$DATA_DIR" html

# This archive contains credentials. It is root-only and must be stored
# and transferred with the same care as the live secrets.
tar -czf "$CONFIG_ARCHIVE" \
    -C "$PROJECT_DIR" \
    compose.yaml .env secrets

test -s "$DB_DUMP"
test -s "$FILES_ARCHIVE"
test -s "$CONFIG_ARCHIVE"

(
    cd "$BACKUP_DIR"
    sha256sum \
        "$(basename "$DB_DUMP")" \
        "$(basename "$FILES_ARCHIVE")" \
        "$(basename "$CONFIG_ARCHIVE")" \
        > "wordpress-$STAMP.sha256"
)

docker compose start wordpress
trap - EXIT HUP INT TERM

echo "Backup completed:"
echo "  $DB_DUMP"
echo "  $FILES_ARCHIVE"
echo "  $CONFIG_ARCHIVE"
echo "  $BACKUP_DIR/wordpress-$STAMP.sha256"
echo
echo "Copy backups off-host and protect the configuration archive."
