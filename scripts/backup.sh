#!/bin/bash
set -euo pipefail
SITE="${1:-frontend}"
# Use sudo for docker commands if needed, but better to run the whole script with sudo
DOCKER="docker"
COMPOSE="docker compose -f pwd.yml"

CONTAINER=$($COMPOSE ps -q backend)
DATE=$(date +%Y-%m-%d_%H-%M)

echo "[+] Backing up site: $SITE..."
$DOCKER exec "$CONTAINER" bench --site "$SITE" backup --with-files

# Get latest backup
BACKUP_DIR="sites/$SITE/private/backups"
LATEST=$($DOCKER exec "$CONTAINER" ls -t "$BACKUP_DIR" | grep "database" | head -1)

echo "[+] Latest backup file: $LATEST"

# Get network name
NETWORK=$($DOCKER inspect "$CONTAINER" --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}' | awk '{print $1}')

# Get sites volume name
SITES_VOL=$($DOCKER inspect "$CONTAINER" --format '{{range .Mounts}}{{if eq .Destination "/home/frappe/frappe-bench/sites"}}{{.Name}}{{end}}{{end}}')

echo "[+] Uploading to MinIO..."
$DOCKER run --rm --network "$NETWORK" \
  -v "$SITES_VOL:/sites" \
  --entrypoint sh \
  minio/mc:latest -c "
    mc alias set local http://minio:9000 minioadmin minioadmin123 2>/dev/null
    mc cp /sites/$SITE/private/backups/$LATEST local/frappe-backups/$SITE/$DATE-$LATEST
    echo '[✓] Uploaded: $DATE-$LATEST'
  "
