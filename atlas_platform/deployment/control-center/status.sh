#!/usr/bin/env bash
set -Eeuo pipefail

ENV_FILE="/etc/atlas-control/control-center.env"
INSTALL_ROOT="/opt/atlas-platform"
COMPOSE_FILE="$INSTALL_ROOT/deployment/docker-compose/control-center.yml"

[[ -f "$ENV_FILE" ]] || {
    echo "Atlas Control Center is not installed."
    exit 1
}

docker compose \
    --env-file "$ENV_FILE" \
    -f "$COMPOSE_FILE" \
    ps

echo
curl -fsS http://127.0.0.1:"$(awk -F= '$1=="ATLAS_HTTP_PORT"{print $2}' "$ENV_FILE")"/health/live
echo
