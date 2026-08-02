# First VirtualBox Deployment Acceptance Test

The first deployment is successful when all checks below pass.

## Control Center

- Docker Compose starts PostgreSQL, API, and frontend
- `/health/live` returns HTTP 200
- dashboard opens from another LAN system
- one-time registration token can be created

## Ubuntu VM

- hostname is `atlas-dev`
- `atlas` account exists
- `atlas` belongs to `sudo` and `docker`
- Docker service is active
- VirtualBox Guest Utilities are active
- Atlas Agent is enabled and active
- Agent credential exists in `/var/lib/atlas-agent/credential.json`

## End-to-end

- `atlas-dev` appears in the dashboard within 60 seconds
- IP address is displayed
- Ubuntu version is displayed
- Docker and Compose versions are displayed
- memory and disk utilization are displayed
- last-seen value updates
- stopping the Agent causes the node to become offline after three minutes
- restarting the Agent returns the node to online
