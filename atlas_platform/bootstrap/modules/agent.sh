#!/usr/bin/env bash

install_atlas_agent() {
    log "Installing Atlas Agent"

    local agent_source="$REPO_ROOT/agent"
    [[ -d "$agent_source" ]] || die "Agent source directory is missing."

    apt-get install -y golang-go

    (
        cd "$agent_source"
        go build -trimpath -ldflags="-s -w" \
            -o /usr/local/bin/atlas-agent \
            ./cmd/atlas-agent
    )

    chmod 0755 /usr/local/bin/atlas-agent
    install -d -m 0700 /etc/atlas-agent
    install -d -m 0750 /var/lib/atlas-agent

    cat > /etc/atlas-agent/config.json <<EOF
{
  "controlCenterUrl": "${CONTROL_CENTER_URL}",
  "registrationToken": "${REGISTRATION_TOKEN}",
  "heartbeatIntervalSeconds": 60,
  "inventoryIntervalSeconds": 21600,
  "verifyTls": ${VERIFY_CONTROL_CENTER_TLS},
  "hostname": "${SERVER_NAME}",
  "profile": "${PROFILE}",
  "virtualizationType": "${ATLAS_VIRTUALIZATION_TYPE:-unknown}"
}
EOF

    chmod 0600 /etc/atlas-agent/config.json

    cp "$agent_source/systemd/atlas-agent.service" \
        /etc/systemd/system/atlas-agent.service

    systemctl daemon-reload
    systemctl enable atlas-agent

    if [[ -n "$CONTROL_CENTER_URL" && -n "$REGISTRATION_TOKEN" ]]; then
        systemctl restart atlas-agent
        ok "Atlas Agent enabled and started"
    else
        warn "Atlas Agent installed but not started because registration settings are blank."
        warn "Edit /etc/atlas-agent/config.json, then run: systemctl start atlas-agent"
    fi
}
