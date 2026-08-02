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

    cat > "/home/${ATLAS_USER}/.profile.docker-note" <<'EOF'
The atlas account belongs to the docker group. Docker group membership provides
root-equivalent access to this host.
EOF

    chown "$ATLAS_USER:$ATLAS_USER" \
        "/home/${ATLAS_USER}/.profile.docker-note"
    chmod 0600 "/home/${ATLAS_USER}/.profile.docker-note"

    warn "Temporary local password: '${ATLAS_INITIAL_PASSWORD}'"
    warn "Change it immediately after first login with: passwd ${ATLAS_USER}"
}
