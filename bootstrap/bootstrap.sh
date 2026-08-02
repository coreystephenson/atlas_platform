#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

source "$SCRIPT_DIR/config/defaults.conf"
source "$SCRIPT_DIR/modules/common.sh"
source "$SCRIPT_DIR/modules/users.sh"
source "$SCRIPT_DIR/modules/guest-tools.sh"
source "$SCRIPT_DIR/modules/docker.sh"
source "$SCRIPT_DIR/modules/storage.sh"
source "$SCRIPT_DIR/modules/maintenance.sh"
source "$SCRIPT_DIR/modules/apps.sh"

trap 'die "Bootstrap failed on line $LINENO."' ERR
require_root

source /etc/os-release
[[ "${ID:-}" == "ubuntu" ]] || die "Ubuntu Server is required."
[[ "${VERSION_ID:-}" == "26.04" ]] || \
    warn "Designed for Ubuntu 26.04; detected ${PRETTY_NAME:-unknown}."

echo
echo "============================================================"
echo " Atlas Platform Bootstrap ${ATLAS_VERSION}"
echo "============================================================"
echo

SERVER_NAME="$(ask_required "Enter this server's hostname")"

echo
echo "Server profile:"
echo "  1) Development"
echo "  2) Production"
read -r -p "Selection [1-2]: " PROFILE_SELECTION

case "$PROFILE_SELECTION" in
    1)
        source "$SCRIPT_DIR/config/dev.conf"
        ;;
    2)
        source "$SCRIPT_DIR/config/prod.conf"
        ;;
    *)
        die "Invalid profile selection."
        ;;
esac

for setting in \
    INSTALL_PORTAINER \
    INSTALL_INFISICAL \
    INSTALL_UPTIME_KUMA \
    INSTALL_DOZZLE \
    INSTALL_DOCKGE \
    INSTALL_HOMEPAGE; do
    current="${!setting}"
    label="${setting#INSTALL_}"
    label="${label//_/ }"
    if confirm "Install ${label,,}? Current profile default: $current"; then
        printf -v "$setting" '%s' "true"
    else
        printf -v "$setting" '%s' "false"
    fi
done

cat <<EOF

Configuration
-------------
Hostname:       $SERVER_NAME
Profile:        $PROFILE
Admin user:     $ATLAS_USER
Atlas root:     $ATLAS_ROOT
Docker root:    $DOCKER_ROOT
Timezone:       $TIMEZONE
Portainer:      $INSTALL_PORTAINER
Infisical:      $INSTALL_INFISICAL
Uptime Kuma:    $INSTALL_UPTIME_KUMA
Dozzle:         $INSTALL_DOZZLE
Dockge:         $INSTALL_DOCKGE
Homepage:       $INSTALL_HOMEPAGE

EOF

confirm "Proceed with installation?" || die "Installation cancelled."

export DEBIAN_FRONTEND=noninteractive

log "Setting hostname and timezone"
hostnamectl set-hostname "$SERVER_NAME"
timedatectl set-timezone "$TIMEZONE"

if grep -qE '^127\.0\.1\.1[[:space:]]' /etc/hosts; then
    sed -i -E "s/^127\.0\.1\.1[[:space:]].*/127.0.1.1 ${SERVER_NAME}/" /etc/hosts
else
    printf "127.0.1.1 %s\n" "$SERVER_NAME" >> /etc/hosts
fi

log "Updating Ubuntu"
apt-get update
apt-get upgrade -y
apt-get install -y \
    ca-certificates curl gnupg jq git htop tmux rsync tree ncdu \
    lsof net-tools dnsutils smartmontools unattended-upgrades \
    fail2ban openssh-server unzip zip

systemctl enable --now ssh fail2ban unattended-upgrades

create_atlas_user
install_guest_tools
configure_storage_layout
install_docker
install_maintenance
install_optional_apps

cat > "$ATLAS_ROOT/config/host-manifest.yml" <<EOF
version: 1
atlas_id: pending-registration
hostname: $SERVER_NAME
profile: $PROFILE
bootstrap_version: $ATLAS_VERSION
admin_user: $ATLAS_USER
storage:
  platform: $ATLAS_ROOT/platform
  client: $ATLAS_ROOT/client-data
  backup: $ATLAS_ROOT/backups
  ai: $ATLAS_ROOT/ai-data
docker:
  root: $DOCKER_ROOT
applications:
  portainer: $INSTALL_PORTAINER
  infisical: $INSTALL_INFISICAL
  uptime_kuma: $INSTALL_UPTIME_KUMA
  dozzle: $INSTALL_DOZZLE
  dockge: $INSTALL_DOCKGE
  homepage: $INSTALL_HOMEPAGE
EOF

chown "$ATLAS_USER:$ATLAS_USER" "$ATLAS_ROOT/config/host-manifest.yml"

"$ATLAS_ROOT/scripts/health.sh"

echo
echo "============================================================"
echo " Atlas Platform bootstrap completed"
echo "============================================================"
echo "Hostname:       $SERVER_NAME"
echo "Profile:        $PROFILE"
echo "User:           $ATLAS_USER"
echo "Temp password:  $ATLAS_INITIAL_PASSWORD"
echo "Manifest:       $ATLAS_ROOT/config/host-manifest.yml"
echo
echo "IMPORTANT: Change the atlas password immediately:"
echo "  passwd atlas"
echo
echo "Log out and back in before using Docker without sudo."
