#!/usr/bin/env bash

install_docker() {
    log "Installing Docker Engine"

    for pkg in docker.io docker-doc docker-compose docker-compose-v2 \
               podman-docker containerd runc; do
        apt-get remove -y "$pkg" >/dev/null 2>&1 || true
    done

    install -m 0755 -d /etc/apt/keyrings

    if [[ ! -s /etc/apt/keyrings/docker.asc ]]; then
        curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
            -o /etc/apt/keyrings/docker.asc
    fi
    chmod a+r /etc/apt/keyrings/docker.asc

    local arch codename
    arch="$(dpkg --print-architecture)"
    codename="${UBUNTU_CODENAME:-${VERSION_CODENAME}}"

    cat > /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${codename}
Components: stable
Architectures: ${arch}
Signed-By: /etc/apt/keyrings/docker.asc
EOF

    apt-get update
    apt-get install -y \
        containerd.io \
        docker-buildx-plugin \
        docker-ce \
        docker-ce-cli \
        docker-compose-plugin

    install -d -m 0755 /etc/docker "$DOCKER_ROOT/data" "$DOCKER_ROOT/stacks"

    backup_file /etc/docker/daemon.json

    cat > /etc/docker/daemon.json <<EOF
{
  "data-root": "${DOCKER_ROOT}/data",
  "log-driver": "local",
  "log-opts": {
    "max-size": "20m",
    "max-file": "5",
    "compress": "true"
  },
  "live-restore": true,
  "userland-proxy": false,
  "no-new-privileges": true
}
EOF

    dockerd --validate --config-file=/etc/docker/daemon.json

    systemctl daemon-reload
    systemctl enable --now docker
    systemctl restart docker

    docker version >/dev/null
    docker compose version >/dev/null
    ok "Docker Engine and Compose are ready"
}
