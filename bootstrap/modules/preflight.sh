#!/usr/bin/env bash

preflight_checks() {
    log "Running preflight checks"

    [[ -f /etc/os-release ]] || die "/etc/os-release is missing."
    source /etc/os-release

    [[ "${ID:-}" == "ubuntu" ]] || die "Ubuntu Server is required."

    if [[ "${VERSION_ID:-}" != "26.04" ]]; then
        warn "Designed for Ubuntu 26.04; detected ${PRETTY_NAME:-unknown}."
    fi

    command -v systemctl >/dev/null 2>&1 || die "systemd is required."
    command -v hostnamectl >/dev/null 2>&1 || die "hostnamectl is required."
    command -v timedatectl >/dev/null 2>&1 || die "timedatectl is required."

    local available_kb
    available_kb="$(df -Pk / | awk 'NR==2 {print $4}')"
    [[ "$available_kb" -ge 4194304 ]] || \
        die "At least 4 GiB of free root filesystem space is required."

    if ! getent hosts download.docker.com >/dev/null 2>&1; then
        warn "DNS lookup for download.docker.com failed."
    fi

    if ! curl -fsI --connect-timeout 10 https://download.docker.com >/dev/null 2>&1; then
        warn "Docker repository connectivity check failed. Installation may fail."
    fi

    ok "Preflight checks completed"
}

validate_hostname() {
    local value="$1"
    [[ "$value" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$ ]] || \
        die "Invalid hostname '$value'. Use letters, numbers, and hyphens only."
}

validate_url() {
    local value="$1"
    [[ -z "$value" || "$value" =~ ^https?:// ]] || \
        die "Control Center URL must begin with http:// or https://."
}
