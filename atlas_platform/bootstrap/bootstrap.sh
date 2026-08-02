#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

source "$SCRIPT_DIR/config/defaults.conf"
source "$SCRIPT_DIR/modules/common.sh"
source "$SCRIPT_DIR/modules/preflight.sh"
source "$SCRIPT_DIR/modules/packages.sh"
source "$SCRIPT_DIR/modules/users.sh"
source "$SCRIPT_DIR/modules/guest-tools.sh"
source "$SCRIPT_DIR/modules/storage.sh"
source "$SCRIPT_DIR/modules/docker.sh"
source "$SCRIPT_DIR/modules/maintenance.sh"
source "$SCRIPT_DIR/modules/apps.sh"
source "$SCRIPT_DIR/modules/agent.sh"
source "$SCRIPT_DIR/modules/validation.sh"

on_error() {
    local exit_code=$?
    local line_number="${1:-unknown}"
    warn "Bootstrap failed on line ${line_number} with exit code ${exit_code}."
    warn "Log file: ${ATLAS_LOG_FILE}"
    exit "$exit_code"
}
trap 'on_error $LINENO' ERR

require_root
preflight_checks

echo
echo "============================================================"
echo " Atlas Platform Bootstrap ${ATLAS_VERSION}"
echo "============================================================"
echo

SERVER_NAME="$(ask_required "Enter this server's hostname")"
validate_hostname "$SERVER_NAME"

echo
echo "Server profile:"
echo "  1) Development"
echo "  2) Production"
read -r -p "Selection [1-2]: " PROFILE_SELECTION

case "$PROFILE_SELECTION" in
    1) source "$SCRIPT_DIR/config/dev.conf" ;;
    2) source "$SCRIPT_DIR/config/prod.conf" ;;
    *) die "Invalid profile selection." ;;
esac

read -r -p "Control Center URL (blank to configure later): " CONTROL_CENTER_URL
validate_url "$CONTROL_CENTER_URL"

REGISTRATION_TOKEN=""
VERIFY_CONTROL_CENTER_TLS="true"

if [[ -n "$CONTROL_CENTER_URL" ]]; then
    read -r -s -p "One-time registration token: " REGISTRATION_TOKEN
    echo
    if confirm "Verify the Control Center TLS certificate?" "Y"; then
        VERIFY_CONTROL_CENTER_TLS="true"
    else
        VERIFY_CONTROL_CENTER_TLS="false"
        warn "TLS verification is disabled. Use only during controlled development."
    fi
fi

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
    if confirm "Install ${label,,}? Profile default: $current" "$(
        [[ "$current" == "true" ]] && echo Y || echo N
    )"; then
        printf -v "$setting" '%s' "true"
    else
        printf -v "$setting" '%s' "false"
    fi
done

cat <<EOF

Configuration
-------------
Hostname:           $SERVER_NAME
Profile:            $PROFILE
Admin user:         $ATLAS_USER
Atlas root:         $ATLAS_ROOT
Docker root:        $DOCKER_ROOT
Timezone:           $TIMEZONE
Control Center:     ${CONTROL_CENTER_URL:-configure later}
TLS verification:   $VERIFY_CONTROL_CENTER_TLS
Portainer:          $INSTALL_PORTAINER
Infisical staged:   $INSTALL_INFISICAL
Uptime Kuma:        $INSTALL_UPTIME_KUMA
Dozzle:             $INSTALL_DOZZLE
Dockge:             $INSTALL_DOCKGE
Homepage:           $INSTALL_HOMEPAGE

EOF

confirm "Proceed with installation?" "N" || die "Installation cancelled."

log "Setting hostname and timezone"
hostnamectl set-hostname "$SERVER_NAME"
timedatectl set-timezone "$TIMEZONE"

backup_file /etc/hosts
if grep -qE '^127\.0\.1\.1[[:space:]]' /etc/hosts; then
    sed -i -E "s/^127\.0\.1\.1[[:space:]].*/127.0.1.1 ${SERVER_NAME}/" /etc/hosts
else
    printf "127.0.1.1 %s\n" "$SERVER_NAME" >> /etc/hosts
fi

run_step base-packages install_base_packages
run_step atlas-user create_atlas_user
run_step guest-tools install_guest_tools
run_step storage-layout configure_storage_layout
run_step docker install_docker
run_step maintenance install_maintenance
run_step optional-apps install_optional_apps
run_step atlas-agent install_atlas_agent

cat > "$ATLAS_ROOT/config/host-manifest.yml" <<EOF
version: 1
atlas_id: pending-registration
hostname: $SERVER_NAME
profile: $PROFILE
bootstrap_version: $ATLAS_VERSION
admin_user: $ATLAS_USER
virtualization: ${ATLAS_VIRTUALIZATION_TYPE:-unknown}
control_center: ${CONTROL_CENTER_URL:-unconfigured}
storage:
  platform: $ATLAS_ROOT/platform
  client: $ATLAS_ROOT/client-data
  backup: $ATLAS_ROOT/backups
  ai: $ATLAS_ROOT/ai-data
docker:
  root: $DOCKER_ROOT
applications:
  portainer: $INSTALL_PORTAINER
  infisical_staged: $INSTALL_INFISICAL
  uptime_kuma: $INSTALL_UPTIME_KUMA
  dozzle: $INSTALL_DOZZLE
  dockge: $INSTALL_DOCKGE
  homepage: $INSTALL_HOMEPAGE
EOF

chown "$ATLAS_USER:$ATLAS_USER" "$ATLAS_ROOT/config/host-manifest.yml"
chmod 0640 "$ATLAS_ROOT/config/host-manifest.yml"

final_validation

"$ATLAS_ROOT/scripts/health.sh"

REBOOT_REQUIRED="no"
[[ -f /var/run/reboot-required ]] && REBOOT_REQUIRED="yes"

cat <<EOF

============================================================
 Atlas Platform bootstrap completed successfully
============================================================

Hostname:          $SERVER_NAME
Profile:           $PROFILE
Admin user:        $ATLAS_USER
Temporary passwd:  $ATLAS_INITIAL_PASSWORD
Docker root:       $DOCKER_ROOT
Manifest:          $ATLAS_ROOT/config/host-manifest.yml
Bootstrap log:     $ATLAS_LOG_FILE
Agent config:      /etc/atlas-agent/config.json
Agent service:     $(systemctl is-enabled atlas-agent 2>/dev/null || true)
Reboot required:   $REBOOT_REQUIRED

Immediate actions:
  1. Change the local atlas password:
       passwd atlas

  2. Log out and back in before using Docker as atlas.

  3. Check the agent:
       systemctl status atlas-agent --no-pager
       journalctl -u atlas-agent -n 100 --no-pager

  4. Run the host health report:
       $ATLAS_ROOT/scripts/health.sh

EOF
