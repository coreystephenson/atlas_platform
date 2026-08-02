# Atlas Platform Data Model v1.0

## Entity model

```mermaid
erDiagram
    TENANT ||--o{ PROJECT : owns
    TENANT ||--o{ RESOURCE : owns
    PROJECT ||--o{ RESOURCE : groups
    RESOURCE ||--o| MANAGED_NODE : specializes
    MANAGED_NODE ||--o{ HEARTBEAT : reports
    MANAGED_NODE ||--o{ SOFTWARE_INSTALLATION : has
    MANAGED_NODE ||--o{ CONTAINER_INSTANCE : runs
    MANAGED_NODE ||--o{ AGENT_CREDENTIAL : authenticates
    STORAGE_PROVIDER ||--o{ STORAGE_POOL : exposes
    STORAGE_POOL ||--o{ STORAGE_ALLOCATION : allocates
    TENANT ||--o{ STORAGE_ALLOCATION : owns
    PROJECT ||--o{ STORAGE_ALLOCATION : uses
    MANAGED_NODE ||--o{ JOB : targets
    JOB ||--o{ JOB_EVENT : produces
    RESOURCE ||--o{ AUDIT_EVENT : affects
```

## Required MVP tables

### resources

Canonical identity for every managed object.

- `id` UUID primary key
- `resource_code` unique human-readable ID
- `resource_type`
- `name`
- `tenant_id` nullable
- `project_id` nullable
- `lifecycle_state`
- `created_at`
- `updated_at`

### managed_nodes

- `resource_id` UUID primary/foreign key
- `hostname`
- `fqdn` nullable
- `primary_ip`
- `profile`
- `os_name`
- `os_version`
- `kernel_version`
- `architecture`
- `virtualization_type`
- `agent_version`
- `last_seen_at`
- `status`

### agent_credentials

- `id` UUID
- `node_id`
- `token_hash`
- `issued_at`
- `expires_at` nullable
- `revoked_at` nullable
- `last_used_at`

Raw agent tokens are never stored.

### heartbeats

- `id` UUID
- `node_id`
- `recorded_at`
- `cpu_percent`
- `memory_used_bytes`
- `memory_total_bytes`
- `disk_used_bytes`
- `disk_total_bytes`
- `uptime_seconds`

### software_installations

- `id` UUID
- `node_id`
- `name`
- `publisher` nullable
- `installed_version`
- `source`
- `architecture` nullable
- `discovered_at`
- unique `(node_id, name, source, architecture)`

### container_instances

- `id` UUID
- `node_id`
- `docker_id`
- `name`
- `image`
- `image_digest` nullable
- `state`
- `health` nullable
- `restart_count`
- `ports_json`
- `discovered_at`

### storage_providers

- `id` UUID
- `resource_id`
- `provider_type`
- `endpoint`
- `configuration_json`
- `credential_reference`
- `status`

Credentials are referenced through a secrets provider and are not stored in the
provider configuration.

### storage_pools

- `id` UUID
- `provider_id`
- `name`
- `storage_class`
- `capacity_bytes`
- `available_bytes`
- `encryption_enabled`
- `immutability_enabled`

### jobs

- `id` UUID
- `node_id`
- `job_type`
- `payload_json`
- `status`
- `requested_by`
- `approved_by` nullable
- `created_at`
- `started_at` nullable
- `completed_at` nullable

### audit_events

- `id` UUID
- `actor_type`
- `actor_id`
- `action`
- `resource_id` nullable
- `result`
- `source_ip`
- `details_json`
- `recorded_at`

## Data ownership

- Platform tables belong to Atlas Platform.
- Client data remains in registered storage providers.
- Atlas stores client-data metadata and references, not arbitrary client files.
- Backup artifacts remain in backup storage.
- Metrics may move to a dedicated time-series database after the MVP.
