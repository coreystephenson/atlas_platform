# Installation

## Bootstrap a managed Ubuntu server

```bash
cd bootstrap
chmod +x bootstrap.sh
sudo ./bootstrap.sh
```

The installer asks for:

- hostname
- development or production profile
- optional applications

It creates:

- `atlas` user
- temporary password `atlas`
- sudo and Docker group membership
- Atlas storage mount points
- Docker host configuration
- maintenance timers
- host manifest
