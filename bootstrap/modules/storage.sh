#!/usr/bin/env bash

configure_storage_layout() {
    log "Creating Atlas storage layout"

    install -d -m 0755 \
        "$ATLAS_ROOT" \
        "$ATLAS_ROOT/platform" \
        "$ATLAS_ROOT/client-data" \
        "$ATLAS_ROOT/backups" \
        "$ATLAS_ROOT/ai-data" \
        "$ATLAS_ROOT/logs" \
        "$ATLAS_ROOT/config" \
        "$ATLAS_ROOT/scripts" \
        "$DOCKER_ROOT" \
        "$DOCKER_ROOT/data" \
        "$DOCKER_ROOT/stacks"

    cat > "$ATLAS_ROOT/config/storage-layout.yml" <<EOF
version: 1
storage_classes:
  platform:
    mount: ${ATLAS_ROOT}/platform
    purpose: platform-state
  client:
    mount: ${ATLAS_ROOT}/client-data
    purpose: client-owned-data
  backup:
    mount: ${ATLAS_ROOT}/backups
    purpose: backups-and-archives
  ai:
    mount: ${ATLAS_ROOT}/ai-data
    purpose: models-datasets-and-cache
EOF

    chown -R "$ATLAS_USER:$ATLAS_USER" \
        "$ATLAS_ROOT/config" \
        "$DOCKER_ROOT/stacks"

    warn "Client data mount points are created but not populated."
    warn "Attach centralized NAS, SAN, NFS, SMB, or object storage separately."
}
