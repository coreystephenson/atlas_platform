# Atlas Bootstrap v0.2.0

The bootstrap provisions an Ubuntu Server as an Atlas-managed Docker host.

## Run

```bash
cd bootstrap
chmod +x bootstrap.sh
sudo ./bootstrap.sh
```

## It performs

- Ubuntu and capacity preflight checks
- hostname and timezone configuration
- development or production profile selection
- `atlas` account creation
- `sudo` and `docker` membership
- Docker Engine, Compose, and Buildx installation
- virtualization detection and guest utilities
- Atlas storage mount-target creation
- security update configuration
- maintenance scripts and timers
- optional application deployment
- Atlas Agent build, installation, configuration, and systemd service
- Control Center registration configuration
- final validation and readiness report

## Idempotency

Completed steps are recorded in:

```text
/var/lib/atlas-bootstrap/state
```

Rerunning the script skips completed steps. Remove an individual step from the
state file only when intentionally rerunning that step.

## Logs

```text
/var/log/atlas-bootstrap.log
```

## Agent registration

The installer asks for:

- Control Center URL
- one-time registration token
- TLS verification preference

The URL and registration token are written to `/etc/atlas-agent/config.json`,
which is protected with mode `0600`.

After successful registration, the permanent agent credential is stored at:

```text
/var/lib/atlas-agent/credential.json
```

## Temporary password

The initial local password is `atlas`. Change it immediately:

```bash
passwd atlas
```
