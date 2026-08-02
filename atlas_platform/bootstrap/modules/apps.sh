#!/usr/bin/env bash

deploy_stack() {
    local name="$1"
    local compose_file="$2"
    local target="$DOCKER_ROOT/stacks/$name"

    install -d -m 0755 "$target"
    cp "$compose_file" "$target/compose.yml"
    chown -R "$ATLAS_USER:$ATLAS_USER" "$target"

    docker compose -f "$target/compose.yml" pull
    docker compose -f "$target/compose.yml" up -d

    ok "Deployed $name"
}

install_optional_apps() {
    local catalog_root
    catalog_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../catalog" && pwd)"

    [[ "$INSTALL_PORTAINER" == "true" ]] && \
        deploy_stack portainer "$catalog_root/portainer/compose.yml"

    [[ "$INSTALL_UPTIME_KUMA" == "true" ]] && \
        deploy_stack uptime-kuma "$catalog_root/uptime-kuma/compose.yml"

    [[ "$INSTALL_DOZZLE" == "true" ]] && \
        deploy_stack dozzle "$catalog_root/dozzle/compose.yml"

    [[ "$INSTALL_DOCKGE" == "true" ]] && \
        deploy_stack dockge "$catalog_root/dockge/compose.yml"

    [[ "$INSTALL_HOMEPAGE" == "true" ]] && \
        deploy_stack homepage "$catalog_root/homepage/compose.yml"

    if [[ "$INSTALL_INFISICAL" == "true" ]]; then
        warn "Infisical is staged but not auto-started until secrets are generated."
        install -d -m 0755 "$DOCKER_ROOT/stacks/infisical"
        cp "$catalog_root/infisical/compose.yml.example" \
            "$DOCKER_ROOT/stacks/infisical/compose.yml"
        cp "$catalog_root/infisical/README.md" \
            "$DOCKER_ROOT/stacks/infisical/README.md"
        chown -R "$ATLAS_USER:$ATLAS_USER" "$DOCKER_ROOT/stacks/infisical"
    fi
}
