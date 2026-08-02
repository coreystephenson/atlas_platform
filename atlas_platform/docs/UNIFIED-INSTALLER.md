# Atlas Unified Installer

The repository root now contains the official Ubuntu entry point:

```bash
sudo ./install.sh
```

## Roles

### Atlas Control Center

Installs:

- Docker Engine
- PostgreSQL container
- Atlas API
- Atlas Dashboard
- persistent deployment secrets
- VirtualBox, VMware, or QEMU guest utilities when detected
- initial one-time managed-node registration token

### Managed Server

Runs the existing Atlas Bootstrap and installs:

- Atlas administrator
- Docker Engine
- Atlas Agent
- storage mount targets
- maintenance utilities
- Control Center registration

## Control Center installation

```bash
cd ~/atlas_platform
chmod +x install.sh
sudo ./install.sh
```

Select:

```text
1) Install Atlas Control Center
```

The installer prints the dashboard URL and first registration token.

## Persistent configuration

```text
/etc/atlas-control/control-center.env
/etc/atlas-control/install.conf
/opt/atlas-platform
```

## Status

```bash
sudo /opt/atlas-platform/deployment/control-center/status.sh
```

## Update from a fresh Git pull

```bash
cd ~/atlas_platform
git pull
sudo ./deployment/control-center/update.sh "$PWD"
```
