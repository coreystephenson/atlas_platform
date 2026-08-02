#!/usr/bin/env bash

ATLAS_LOG_FILE="${ATLAS_LOG_FILE:-/var/log/atlas-bootstrap.log}"
ATLAS_STATE_DIR="${ATLAS_STATE_DIR:-/var/lib/atlas-bootstrap}"
ATLAS_STATE_FILE="${ATLAS_STATE_DIR}/state"

mkdir -p "$(dirname "$ATLAS_LOG_FILE")" "$ATLAS_STATE_DIR"
touch "$ATLAS_LOG_FILE"
chmod 0600 "$ATLAS_LOG_FILE"

log() {
    local message="$*"
    printf '\n\033[1;34m==>\033[0m %s\n' "$message"
    printf '%s INFO %s\n' "$(date --iso-8601=seconds)" "$message" >> "$ATLAS_LOG_FILE"
}

ok() {
    local message="$*"
    printf '\033[1;32m[OK]\033[0m %s\n' "$message"
    printf '%s OK %s\n' "$(date --iso-8601=seconds)" "$message" >> "$ATLAS_LOG_FILE"
}

warn() {
    local message="$*"
    printf '\033[1;33m[WARN]\033[0m %s\n' "$message" >&2
    printf '%s WARN %s\n' "$(date --iso-8601=seconds)" "$message" >> "$ATLAS_LOG_FILE"
}

die() {
    local message="$*"
    printf '\033[1;31m[ERROR]\033[0m %s\n' "$message" >&2
    printf '%s ERROR %s\n' "$(date --iso-8601=seconds)" "$message" >> "$ATLAS_LOG_FILE"
    exit 1
}

require_root() {
    [[ $EUID -eq 0 ]] || die "Run this script with sudo or as root."
}

confirm() {
    local prompt="$1"
    local default="${2:-N}"
    local reply

    if [[ "$default" == "Y" ]]; then
        read -r -p "$prompt [Y/n]: " reply
        [[ -z "$reply" || "$reply" =~ ^[Yy]$ ]]
    else
        read -r -p "$prompt [y/N]: " reply
        [[ "$reply" =~ ^[Yy]$ ]]
    fi
}

ask_required() {
    local prompt="$1"
    local value=""
    while [[ -z "$value" ]]; do
        read -r -p "$prompt: " value
    done
    printf '%s' "$value"
}

backup_file() {
    local file="$1"
    if [[ -f "$file" ]]; then
        local backup="${file}.atlas-backup.$(date +%Y%m%d-%H%M%S)"
        cp -a "$file" "$backup"
        ok "Backed up $file to $backup"
    fi
}

mark_step() {
    local step="$1"
    grep -qxF "$step" "$ATLAS_STATE_FILE" 2>/dev/null || \
        printf '%s\n' "$step" >> "$ATLAS_STATE_FILE"
}

step_done() {
    local step="$1"
    grep -qxF "$step" "$ATLAS_STATE_FILE" 2>/dev/null
}

run_step() {
    local step="$1"
    shift

    if step_done "$step"; then
        ok "Skipping completed step: $step"
        return 0
    fi

    "$@"
    mark_step "$step"
}
