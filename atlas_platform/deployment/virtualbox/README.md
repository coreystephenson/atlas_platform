# First VirtualBox Deployment

This guide deploys:

- Atlas Control Center on the Windows host through Docker Desktop
- one Ubuntu Server 26.04 VirtualBox VM
- Atlas Bootstrap and Atlas Agent inside the VM
- agent registration with Atlas Control Center

## Network recommendation

Use a VirtualBox **Bridged Adapter** for the first deployment.

That gives the Ubuntu VM its own LAN IP and lets it reach the Windows-hosted
Control Center using the Windows machine's LAN IP.

## Windows prerequisites

- Docker Desktop running
- Git
- PowerShell 7 or Windows PowerShell 5.1
- VirtualBox
- Ubuntu Server 26.04 ISO
- repository cloned locally

## Step 1 — Start Atlas Control Center

From the repository root:

```powershell
Set-ExecutionPolicy -Scope Process Bypass

.\deployment\virtualbox\setup-control-center.ps1
```

The script:

- creates `.env` if it does not exist
- generates strong secrets
- builds and starts PostgreSQL, API, and frontend
- waits for the Control Center health endpoint
- determines the Windows LAN IP
- creates a one-time agent registration token
- prints the exact values needed by Bootstrap

## Step 2 — Create the VirtualBox VM

Recommended MVP VM:

- Name: `atlas-dev`
- Type: Linux
- Version: Ubuntu (64-bit)
- CPUs: 2
- RAM: 4096 MB
- Disk: 40 GB dynamically allocated
- Network: Bridged Adapter
- OS: Ubuntu Server 26.04

During Ubuntu installation, install OpenSSH Server.

## Step 3 — Copy or clone Atlas Platform in the VM

```bash
git clone https://github.com/coreystephenson/atlas_platform.git
cd atlas_platform/bootstrap
chmod +x bootstrap.sh
sudo ./bootstrap.sh
```

Use the Control Center URL and registration token printed by the PowerShell setup.

For the first internal HTTP test, answer **No** to TLS verification.

## Step 4 — Verify

On Windows:

```text
http://WINDOWS-LAN-IP:8088
```

On Ubuntu:

```bash
systemctl status atlas-agent --no-pager
journalctl -u atlas-agent -n 100 --no-pager
```

Within approximately one minute, `atlas-dev` should appear in the Control Center.
