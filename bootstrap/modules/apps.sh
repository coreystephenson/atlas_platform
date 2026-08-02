#!/usr/bin/env bash

deploy_stack() {
    local name="$1"
    local compose_file="$2"
    install -d -m 0755 "$DOCKER_ROOT/stacks/$name"
    cp "$compose_file" "$DOCKER_ROOT/stacks/$name/compose.yml"
    docker compose -f "$DOCKER_ROOT/stacks/$name/compose.yml" up -d
}

install_optional_apps() {
    local catalog_root
    catalog_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../catalog" && pwd)"

    [[ "$INSTALL_PORTAINER" == "true" ]] && \
        deploy_stack portainer "$catalog_root/portainer/compose.yml"

    [[ "$INSTALL_INFISICAL" == "true" ]] && \
        warn "Infisical requires generated secrets and a reviewed environment file. See catalog/infisical."

    [[ "$INSTALL_UPTIME_KUMA" == "true" ]] && \
        deploy_stack uptime-kuma "$catalog_root/uptime-kuma/compose.yml"

    [[ "$INSTALL_DOZZLE" == "true" ]] && \
        deploy_stack dozzle "$catalog_root/dozzle/compose.yml"

    [[ "$INSTALL_DOCKGE" == "true" ]] && \
        deploy_stack dockge "$catalog_root/dockge/compose.yml"

    [[ "$INSTALL_HOMEPAGE" == "true" ]] && \
        deploy_stack homepage "$catalog_root/homepage/compose.yml"
}
