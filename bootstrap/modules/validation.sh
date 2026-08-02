#!/usr/bin/env bash

final_validation() {
    log "Running final validation"

    local failures=0

    id "$ATLAS_USER" >/dev/null 2>&1 || {
        warn "Atlas user validation failed"
        failures=$((failures + 1))
    }

    id -nG "$ATLAS_USER" | grep -qw sudo || {
        warn "Atlas sudo membership validation failed"
        failures=$((failures + 1))
    }

    id -nG "$ATLAS_USER" | grep -qw docker || {
        warn "Atlas Docker membership validation failed"
        failures=$((failures + 1))
    }

    systemctl is-active --quiet docker || {
        warn "Docker service validation failed"
        failures=$((failures + 1))
    }

    docker info >/dev/null 2>&1 || {
        warn "Docker daemon validation failed"
        failures=$((failures + 1))
    }

    [[ -x /usr/local/bin/atlas-agent ]] || {
        warn "Atlas Agent binary validation failed"
        failures=$((failures + 1))
    }

    [[ -f /etc/atlas-agent/config.json ]] || {
        warn "Atlas Agent configuration validation failed"
        failures=$((failures + 1))
    }

    if [[ -n "$CONTROL_CENTER_URL" && -n "$REGISTRATION_TOKEN" ]]; then
        systemctl is-enabled --quiet atlas-agent || {
            warn "Atlas Agent service enablement validation failed"
            failures=$((failures + 1))
        }
    fi

    if [[ "$failures" -gt 0 ]]; then
        die "Final validation failed with $failures issue(s)."
    fi

    ok "All bootstrap validations passed"
}
