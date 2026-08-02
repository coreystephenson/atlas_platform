#!/usr/bin/env bash

create_atlas_user() {
    log "Configuring Atlas administrator account"

    if ! id "$ATLAS_USER" >/dev/null 2>&1; then
        useradd -m -s /bin/bash "$ATLAS_USER"
        echo "${ATLAS_USER}:${ATLAS_INITIAL_PASSWORD}" | chpasswd
        ok "Created user '$ATLAS_USER'"
    else
        ok "User '$ATLAS_USER' already exists"
    fi

    groupadd -f docker
    usermod -aG sudo,docker "$ATLAS_USER"

    install -d -m 0700 -o "$ATLAS_USER" -g "$ATLAS_USER" \
        "/home/${ATLAS_USER}/.ssh"

    warn "The temporary password is '${ATLAS_INITIAL_PASSWORD}'. Change it immediately."
    warn "Docker group membership grants root-equivalent access."
}
