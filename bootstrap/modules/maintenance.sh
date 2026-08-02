#!/usr/bin/env bash

install_maintenance() {
    log "Installing maintenance utilities and timers"

    cat > "$ATLAS_ROOT/scripts/health.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail

echo "=== HOST ==="
hostnamectl
echo

echo "=== UPTIME ==="
uptime
echo

echo "=== FILESYSTEMS ==="
df -hT
echo

echo "=== MEMORY ==="
free -h
echo

echo "=== FAILED SYSTEMD UNITS ==="
systemctl --failed --no-pager || true
echo

echo "=== DOCKER ==="
systemctl is-active docker
docker version --format '{{.Server.Version}}'
docker compose version --short
echo

echo "=== CONTAINERS ==="
docker ps -a --format \
'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
echo

echo "=== DOCKER DISK USAGE ==="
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
destination="${ATLAS_ROOT}/backups/platform-\${stamp}.tar.gz"

tar -czf "\$destination" \
    "${ATLAS_ROOT}/config" \
    "${DOCKER_ROOT}/stacks" \
    /etc/docker \
    /etc/atlas-agent 2>/dev/null || true

find "${ATLAS_ROOT}/backups" \
    -type f \
    -name 'platform-*.tar.gz' \
    -mtime +${BACKUP_RETENTION_DAYS} \
    -delete

echo "Created \$destination"
EOF

    chmod 0755 "$ATLAS_ROOT/scripts/"*.sh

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
RandomizedDelaySec=20m

[Install]
WantedBy=timers.target
EOF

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
RandomizedDelaySec=15m

[Install]
WantedBy=timers.target
EOF

    systemctl daemon-reload

    [[ "$ENABLE_WEEKLY_CLEANUP" == "true" ]] && \
        systemctl enable --now atlas-docker-cleanup.timer

    [[ "$ENABLE_DAILY_BACKUP" == "true" ]] && \
        systemctl enable --now atlas-platform-backup.timer

    ok "Maintenance utilities installed"
}
