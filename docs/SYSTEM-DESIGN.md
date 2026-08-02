# Atlas Platform System Design v1.0

## Status

Architecture complete for MVP implementation.

## Product boundary

Atlas Platform is an internally hosted infrastructure management platform. It
provides centralized inventory, software-version visibility, node health,
storage-provider registration, audit history, and agent-driven management.

The MVP manages Ubuntu Docker hosts. The architecture allows additional resource
types later without changing the core identity, authorization, or audit model.

## Components

### Atlas Control Center

Internal web application consisting of:

- React/TypeScript frontend
- ASP.NET Core API
- background worker
- PostgreSQL platform database

### Atlas Agent

A Go system service installed on every managed node. The agent:

- registers a node
- gathers host inventory
- gathers software inventory
- gathers Docker inventory
- sends heartbeats and resource utilization
- receives approved jobs
- reports job results

### Atlas Bootstrap

Interactive Ubuntu installer that:

- asks for hostname and profile
- creates the `atlas` account
- adds `atlas` to `sudo` and `docker`
- installs Docker and guest utilities
- installs Atlas Agent
- creates storage mount targets
- registers the node with Atlas Control Center

### Atlas Catalog

Versioned definitions for supported software and managed applications.

### Atlas Storage

Provider-neutral registry for platform, client, backup, and AI storage classes.

## Communication model

```mermaid
flowchart LR
    Browser[Internal Browser] -->|HTTPS| API[Atlas Control API]
    API --> DB[(PostgreSQL)]
    API --> Queue[Background Job Queue]
    Worker[Atlas Worker] --> Queue
    Agent[Atlas Agent] -->|HTTPS + Agent Token| API
    API --> Agent
```

Agents initiate outbound HTTPS communication. Routine management does not require
the Control Center to retain SSH passwords or private keys.

## MVP use case

1. An administrator deploys Atlas Control Center.
2. The administrator creates a one-time registration token.
3. Atlas Bootstrap installs Atlas Agent on an Ubuntu node.
4. The agent exchanges the registration token for a permanent node credential.
5. The agent sends inventory and a heartbeat.
6. The internal website displays the node, versions, utilization, and containers.
7. A stale heartbeat changes the node status to offline.

## Non-goals for MVP

- Kubernetes orchestration
- automatic application upgrades
- remote interactive shell
- multi-region high availability
- billing
- customer self-service
- advanced metrics retention
- desired-state reconciliation
- printer or AI workload management
