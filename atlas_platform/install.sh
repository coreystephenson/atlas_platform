#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_LOG="/var/log/atlas-install.log"

mkdir -p "$(dirname "$INSTALL_LOG")"
touch "$INSTALL_LOG"
chmod 0600 "$INSTALL_LOG"

log() {
    printf '\n\033[1;34m==>\033[0m %s\n' "$*"
    printf '%s INFO %s\n' "$(date --iso-8601=seconds)" "$*" >> "$INSTALL_LOG"
}

ok() {
    printf '\033[1;32m[OK]\033[0m %s\n' "$*"
    printf '%s OK %s\n' "$(date --iso-8601=seconds)" "$*" >> "$INSTALL_LOG"
}

warn() {
    printf '\033[1;33m[WARN]\033[0m %s\n' "$*" >&2
    printf '%s WARN %s\n' "$(date --iso-8601=seconds)" "$*" >> "$INSTALL_LOG"
}

die() {
    printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2
    printf '%s ERROR %s\n' "$(date --iso-8601=seconds)" "$*" >> "$INSTALL_LOG"
    exit 1
}

on_error() {
    local exit_code=$?
    local line="${1:-unknown}"
    warn "Installer failed on line ${line} with exit code ${exit_code}."
    warn "Review ${INSTALL_LOG}."
    exit "$exit_code"
}
trap 'on_error $LINENO' ERR

[[ $EUID -eq 0 ]] || die "Run with sudo: sudo ./install.sh"

source /etc/os-release
[[ "${ID:-}" == "ubuntu" ]] || die "Atlas currently supports Ubuntu Server only."

if [[ "${VERSION_ID:-}" != "26.04" ]]; then
    warn "Designed for Ubuntu Server 26.04; detected ${PRETTY_NAME:-unknown}."
fi

clear 2>/dev/null || true
cat <<'EOF'
============================================================
                 Atlas Platform Installer
============================================================

  1) Install Atlas Control Center
  2) Install or configure a Managed Server
  3) Display installation status
  4) Exit

EOF

read -r -p "Selection [1-4]: " selection

case "$selection" in
    1)
        exec "$SCRIPT_DIR/deployment/control-center/install-control-center.sh"
        ;;
    2)
        exec "$SCRIPT_DIR/bootstrap/bootstrap.sh"
        ;;
    3)
        echo
        echo "Atlas installation status"
        echo "-------------------------"
        echo "Hostname: $(hostnamectl --static 2>/dev/null || hostname)"
        echo "Docker:   $(systemctl is-active docker 2>/dev/null || echo not-installed)"
        echo "Agent:    $(systemctl is-active atlas-agent 2>/dev/null || echo not-installed)"

        if [[ -f /etc/atlas-control/install.conf ]]; then
            echo
            echo "Control Center:"
            cat /etc/atlas-control/install.conf
        fi

        if [[ -f /atlas/config/host-manifest.yml ]]; then
            echo
            echo "Managed host manifest:"
            cat /atlas/config/host-manifest.yml
        fi
        ;;
    4)
        exit 0
        ;;
    *)
        die "Invalid selection."
        ;;
esac
