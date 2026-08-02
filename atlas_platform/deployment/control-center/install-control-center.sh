#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
COMPOSE_FILE="$REPO_ROOT/deployment/docker-compose/control-center.yml"
ENV_FILE="/etc/atlas-control/control-center.env"
INSTALL_CONF="/etc/atlas-control/install.conf"
INSTALL_ROOT="/opt/atlas-platform"
ATLAS_USER="atlas"
ATLAS_INITIAL_PASSWORD="atlas"
DEFAULT_PORT="8088"
DEFAULT_TIMEZONE="America/Toronto"

log()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[OK]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

trap 'die "Control Center installation failed on line $LINENO."' ERR

[[ $EUID -eq 0 ]] || die "Run this installer with sudo."
[[ -f "$COMPOSE_FILE" ]] || die "Missing Compose file: $COMPOSE_FILE"

source /etc/os-release
[[ "${ID:-}" == "ubuntu" ]] || die "Ubuntu Server is required."

random_secret() {
    openssl rand -hex 32
}

detect_primary_ip() {
    hostname -I 2>/dev/null |
        tr ' ' '\n' |
        awk '/^[0-9]+\./ && $1 !~ /^127\./ { print; exit }'
}

validate_hostname() {
    [[ "$1" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$ ]] ||
        die "Invalid hostname: $1"
}

echo
echo "============================================================"
echo "          Atlas Control Center Installation"
echo "============================================================"
echo

CURRENT_HOSTNAME="$(hostnamectl --static 2>/dev/null || hostname)"
read -r -p "Control Center hostname [${CURRENT_HOSTNAME}]: " SERVER_NAME
SERVER_NAME="${SERVER_NAME:-$CURRENT_HOSTNAME}"
validate_hostname "$SERVER_NAME"

read -r -p "Timezone [${DEFAULT_TIMEZONE}]: " TIMEZONE
TIMEZONE="${TIMEZONE:-$DEFAULT_TIMEZONE}"

read -r -p "Dashboard HTTP port [${DEFAULT_PORT}]: " HTTP_PORT
HTTP_PORT="${HTTP_PORT:-$DEFAULT_PORT}"
[[ "$HTTP_PORT" =~ ^[0-9]+$ ]] || die "HTTP port must be numeric."
(( HTTP_PORT >= 1 && HTTP_PORT <= 65535 )) || die "Invalid HTTP port."

echo
echo "Configuration"
echo "-------------"
echo "Hostname: $SERVER_NAME"
echo "Timezone: $TIMEZONE"
echo "Port:     $HTTP_PORT"
echo
read -r -p "Proceed? [y/N]: " proceed
[[ "$proceed" =~ ^[Yy]$ ]] || die "Installation cancelled."

export DEBIAN_FRONTEND=noninteractive

log "Running preflight checks"
AVAILABLE_KB="$(df -Pk / | awk 'NR==2 {print $4}')"
(( AVAILABLE_KB >= 4194304 )) ||
    die "At least 4 GiB of free disk space is required."

MEMORY_KB="$(awk '/MemTotal/ {print $2}' /proc/meminfo)"
if (( MEMORY_KB < 3145728 )); then
    warn "Less than 3 GiB of RAM detected. Atlas Control may be constrained."
fi

log "Setting hostname and timezone"
hostnamectl set-hostname "$SERVER_NAME"
timedatectl set-timezone "$TIMEZONE"

if grep -qE '^127\.0\.1\.1[[:space:]]' /etc/hosts; then
    sed -i -E "s/^127\.0\.1\.1[[:space:]].*/127.0.1.1 ${SERVER_NAME}/" /etc/hosts
else
    printf '127.0.1.1 %s\n' "$SERVER_NAME" >> /etc/hosts
fi

log "Updating Ubuntu and installing prerequisites"
apt-get update
apt-get upgrade -y
apt-get install -y \
    ca-certificates \
    curl \
    git \
    gnupg \
    jq \
    openssl \
    rsync \
    unattended-upgrades

log "Creating Atlas administrator"
if ! id "$ATLAS_USER" >/dev/null 2>&1; then
    useradd -m -s /bin/bash "$ATLAS_USER"
    echo "${ATLAS_USER}:${ATLAS_INITIAL_PASSWORD}" | chpasswd
fi
usermod -aG sudo "$ATLAS_USER"

log "Installing virtualization guest utilities when applicable"
VIRT="$(systemd-detect-virt 2>/dev/null || true)"
case "$VIRT" in
    oracle)
        apt-get install -y virtualbox-guest-utils
        systemctl enable --now vboxservice || true
        ;;
    vmware)
        apt-get install -y open-vm-tools
        systemctl enable --now open-vm-tools || true
        ;;
    kvm|qemu)
        apt-get install -y qemu-guest-agent
        systemctl enable --now qemu-guest-agent || true
        ;;
esac

log "Installing Docker Engine"
for package in docker.io docker-doc docker-compose docker-compose-v2 \
               podman-docker containerd runc; do
    apt-get remove -y "$package" >/dev/null 2>&1 || true
done

install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

ARCH="$(dpkg --print-architecture)"
CODENAME="${UBUNTU_CODENAME:-${VERSION_CODENAME}}"

cat > /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${CODENAME}
Components: stable
Architectures: ${ARCH}
Signed-By: /etc/apt/keyrings/docker.asc
EOF

apt-get update
apt-get install -y \
    containerd.io \
    docker-buildx-plugin \
    docker-ce \
    docker-ce-cli \
    docker-compose-plugin

groupadd -f docker
usermod -aG docker "$ATLAS_USER"
systemctl enable --now docker

log "Creating persistent Atlas directories"
install -d -m 0750 /etc/atlas-control
install -d -m 0755 "$INSTALL_ROOT"
install -d -m 0755 /atlas/platform /atlas/backups /atlas/client-data /atlas/ai-data

log "Copying deployment source"
rsync -a --delete \
    --exclude '.git' \
    --exclude 'node_modules' \
    "$REPO_ROOT/" "$INSTALL_ROOT/"

if [[ ! -f "$ENV_FILE" ]]; then
    log "Generating deployment secrets"
    umask 077
    cat > "$ENV_FILE" <<EOF
ATLAS_POSTGRES_PASSWORD=$(random_secret)
ATLAS_ADMIN_KEY=$(random_secret)
ATLAS_HTTP_PORT=${HTTP_PORT}
EOF
    chmod 0600 "$ENV_FILE"
else
    ok "Retaining existing environment secrets"
fi

log "Building and starting Atlas Control Center"
docker compose \
    --env-file "$ENV_FILE" \
    -f "$INSTALL_ROOT/deployment/docker-compose/control-center.yml" \
    up -d --build

log "Waiting for Control Center readiness"
READY="false"
for attempt in $(seq 1 90); do
    if curl -fsS "http://127.0.0.1:${HTTP_PORT}/health/live" >/dev/null 2>&1; then
        READY="true"
        break
    fi
    sleep 2
done

if [[ "$READY" != "true" ]]; then
    docker compose \
        --env-file "$ENV_FILE" \
        -f "$INSTALL_ROOT/deployment/docker-compose/control-center.yml" \
        ps
    die "Control Center did not become healthy within three minutes."
fi

PRIMARY_IP="$(detect_primary_ip)"
PRIMARY_IP="${PRIMARY_IP:-127.0.0.1}"
DASHBOARD_URL="http://${PRIMARY_IP}:${HTTP_PORT}"

cat > "$INSTALL_CONF" <<EOF
ROLE=control-center
HOSTNAME=${SERVER_NAME}
TIMEZONE=${TIMEZONE}
HTTP_PORT=${HTTP_PORT}
DASHBOARD_URL=${DASHBOARD_URL}
INSTALL_ROOT=${INSTALL_ROOT}
ENV_FILE=${ENV_FILE}
INSTALLED_AT=$(date --iso-8601=seconds)
EOF
chmod 0640 "$INSTALL_CONF"

log "Creating first one-time registration token"
ADMIN_KEY="$(awk -F= '$1 == "ATLAS_ADMIN_KEY" {print substr($0, index($0, "=") + 1)}' "$ENV_FILE")"

TOKEN_RESPONSE="$(
    curl -fsS \
        -X POST \
        "http://127.0.0.1:${HTTP_PORT}/api/v1/admin/registration-tokens" \
        -H "Content-Type: application/json" \
        -H "X-Atlas-Admin-Key: ${ADMIN_KEY}" \
        -d '{"expiresInMinutes":120,"description":"initial-control-center-installation"}'
)"

REGISTRATION_TOKEN="$(printf '%s' "$TOKEN_RESPONSE" | jq -r '.token')"
TOKEN_EXPIRY="$(printf '%s' "$TOKEN_RESPONSE" | jq -r '.expiresAt')"

cat > /root/atlas-first-registration.txt <<EOF
Atlas Control Center
Dashboard: ${DASHBOARD_URL}
Control Center URL: ${DASHBOARD_URL}
Registration token: ${REGISTRATION_TOKEN}
Token expiry: ${TOKEN_EXPIRY}
EOF
chmod 0600 /root/atlas-first-registration.txt

cat <<EOF

============================================================
 Atlas Control Center installed successfully
============================================================

Dashboard:
  ${DASHBOARD_URL}

Control Center URL for managed servers:
  ${DASHBOARD_URL}

First one-time registration token:
  ${REGISTRATION_TOKEN}

Token expiry:
  ${TOKEN_EXPIRY}

Saved securely to:
  /root/atlas-first-registration.txt

Service status:
  docker compose --env-file ${ENV_FILE} \
    -f ${INSTALL_ROOT}/deployment/docker-compose/control-center.yml ps

Logs:
  docker compose --env-file ${ENV_FILE} \
    -f ${INSTALL_ROOT}/deployment/docker-compose/control-center.yml logs

IMPORTANT:
  Change the temporary local password for atlas:
    passwd atlas

  Log out and back in before using Docker without sudo.

EOF
