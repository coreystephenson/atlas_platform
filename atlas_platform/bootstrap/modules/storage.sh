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
    ownership: atlas-platform
  client:
    mount: ${ATLAS_ROOT}/client-data
    purpose: client-owned-data
    ownership: external
    expected_provider: centralized-storage
  backup:
    mount: ${ATLAS_ROOT}/backups
    purpose: backups-and-archives
    ownership: backup-system
  ai:
    mount: ${ATLAS_ROOT}/ai-data
    purpose: models-datasets-and-cache
    ownership: ai-platform
EOF

    cat > "$ATLAS_ROOT/config/storage-provider.example.yml" <<'EOF'
version: 1
provider:
  id: replace-me
  name: Central Client Storage
  type: nfs
  endpoint: storage.internal:/client-data
  mount_point: /atlas/client-data
  encryption: true
  credential_reference: infisical://storage/client-data
EOF

    chown -R "$ATLAS_USER:$ATLAS_USER" \
        "$ATLAS_ROOT/config" \
        "$DOCKER_ROOT/stacks"

    warn "Client data storage is intentionally not provisioned on this host."
    warn "Mount centralized storage at ${ATLAS_ROOT}/client-data when ready."
}
