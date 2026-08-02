# Deployment Model

## MVP topology

```mermaid
flowchart TB
    User[Internal User] -->|HTTPS| Proxy[Reverse Proxy / TLS]
    Proxy --> Web[Atlas Control Web/API]
    Web --> PG[(PostgreSQL)]
    Dev[atlas-dev Agent] -->|HTTPS| Proxy
    Prod[atlas-prod Agent] -->|HTTPS| Proxy
    ClientStorage[(Central Client Storage)] -. registered provider .-> Web
```

## Control Center host

The Control Center is deployed to a dedicated internal system or VM.

Required services:

- Atlas web/API
- PostgreSQL
- reverse proxy with TLS

Optional after MVP:

- background worker
- Redis
- object storage
- dedicated metrics database

## Data placement

- application image and code: reproducible deployment
- platform state: PostgreSQL
- platform configuration: Git and protected environment configuration
- client data: centralized storage provider
- backup data: dedicated backup storage
- AI data: dedicated AI storage

## Failure behavior

Managed systems continue operating if the Control Center is unavailable. Inventory
and management visibility are temporarily unavailable, but application workloads do
not depend on the Control Center database for normal operation.
