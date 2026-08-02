#!/usr/bin/env bash
set -Eeuo pipefail

REPOSITORY="${1:-$HOME/atlas_platform}"
ENV_FILE="/etc/atlas-control/control-center.env"
INSTALL_ROOT="/opt/atlas-platform"
COMPOSE_FILE="$INSTALL_ROOT/deployment/docker-compose/control-center.yml"

[[ $EUID -eq 0 ]] || {
    echo "Run with sudo."
    exit 1
}

[[ -d "$REPOSITORY" ]] || {
    echo "Repository not found: $REPOSITORY"
    exit 1
}

[[ -f "$ENV_FILE" ]] || {
    echo "Atlas Control Center is not installed."
    exit 1
}

rsync -a --delete \
    --exclude '.git' \
    --exclude 'node_modules' \
    "$REPOSITORY/" "$INSTALL_ROOT/"

docker compose \
    --env-file "$ENV_FILE" \
    -f "$COMPOSE_FILE" \
    up -d --build

echo "Atlas Control Center updated."
