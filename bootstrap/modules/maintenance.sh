#!/usr/bin/env bash

install_maintenance() {
    log "Installing health, cleanup, and backup utilities"

    cat > "$ATLAS_ROOT/scripts/health.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
hostnamectl
echo
uptime
echo
df -hT
echo
free -h
echo
systemctl --failed --no-pager || true
echo
docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
echo
docker system df
EOF

    cat > "$ATLAS_ROOT/scripts/docker-cleanup.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
docker container prune -f
docker network prune -f
docker image prune -f
docker builder prune -f --filter "until=168h"
EOF

    cat > "$ATLAS_ROOT/scripts/platform-backup.sh" <<EOF
#!/usr/bin/env bash
set -Eeuo pipefail
stamp="\$(date +%Y-%m-%d_%H-%M-%S)"
dest="${ATLAS_ROOT}/backups/platform-\${stamp}.tar.gz"
tar -czf "\$dest" \
    "${ATLAS_ROOT}/config" \
    "${DOCKER_ROOT}/stacks" \
    /etc/docker
find "${ATLAS_ROOT}/backups" -type f -name 'platform-*.tar.gz' \
    -mtime +${BACKUP_RETENTION_DAYS} -delete
echo "Created \$dest"
EOF

    chmod 0755 "$ATLAS_ROOT/scripts/"*.sh

    if [[ "$ENABLE_WEEKLY_CLEANUP" == "true" ]]; then
        cat > /etc/systemd/system/atlas-docker-cleanup.service <<EOF
[Unit]
Description=Atlas Docker cleanup
After=docker.service
Requires=docker.service

[Service]
Type=oneshot
ExecStart=${ATLAS_ROOT}/scripts/docker-cleanup.sh
EOF

        cat > /etc/systemd/system/atlas-docker-cleanup.timer <<'EOF'
[Unit]
Description=Run Atlas Docker cleanup weekly

[Timer]
OnCalendar=Sun *-*-* 04:15:00
Persistent=true

[Install]
WantedBy=timers.target
EOF
        systemctl enable --now atlas-docker-cleanup.timer
    fi

    if [[ "$ENABLE_DAILY_BACKUP" == "true" ]]; then
        cat > /etc/systemd/system/atlas-platform-backup.service <<EOF
[Unit]
Description=Atlas platform configuration backup

[Service]
Type=oneshot
ExecStart=${ATLAS_ROOT}/scripts/platform-backup.sh
EOF

        cat > /etc/systemd/system/atlas-platform-backup.timer <<'EOF'
[Unit]
Description=Run Atlas platform backup daily

[Timer]
OnCalendar=*-*-* 02:30:00
Persistent=true

[Install]
WantedBy=timers.target
EOF
        systemctl enable --now atlas-platform-backup.timer
    fi

    systemctl daemon-reload
}
