# Atlas Platform

Atlas Platform is a self-hosted infrastructure management platform for provisioning,
inventory, software version tracking, storage management, automation, monitoring,
backup orchestration, and lifecycle management across distributed systems.

This repository is the canonical source for:

- Atlas Bootstrap
- Atlas Agent
- Atlas Control Center
- Atlas Application Catalog
- Atlas Storage Architecture
- Deployment templates
- Architecture and operating documentation

## Status

**Version:** 0.1.0 foundation  
**Milestone:** Sprint 1 — Repository, architecture, bootstrap, and skeleton services

## Core design decisions

- Internal web-based management platform
- Agent-driven management rather than SSH-driven control
- Central PostgreSQL database for platform state
- Separate metrics storage
- Separate object storage
- Strict separation of platform, client, backup, and AI data
- API-first and plugin-first architecture
- Configuration-driven, auditable, idempotent operations

## Quick start

For a fresh Ubuntu Server host:

```bash
cd bootstrap
chmod +x bootstrap.sh
sudo ./bootstrap.sh
```

The installer prompts for the server hostname and profile, creates the `atlas`
administrator, installs Docker, detects the virtualization platform, installs guest
tools, creates the storage layout, and optionally installs supported applications.

> The default bootstrap password is `atlas`. Change it immediately after first login.

## Repository layout

```text
bootstrap/        Server provisioning
agent/            Managed-node agent
control-center/   Internal website, API, worker, and migrations
catalog/          Managed application definitions
storage/          Storage providers, classes, and policies
deployment/       Development and production deployment assets
docs/             Architecture, security, operations, and ADRs
tests/            Automated tests
```

## Current installation scope

- Ubuntu Server 26.04 validation
- Interactive hostname and profile selection
- `atlas` account creation
- `atlas` membership in `sudo` and `docker`
- Docker Engine, Compose, and Buildx
- VirtualBox, VMware, and QEMU guest-tool detection
- Docker and Atlas directory structure
- Platform/client/backup/AI storage mount points
- Optional Portainer
- Optional Infisical
- Optional Uptime Kuma
- Optional Dozzle
- Optional Dockge
- Optional Homepage
- Security updates, health scripts, cleanup, and backup timers
