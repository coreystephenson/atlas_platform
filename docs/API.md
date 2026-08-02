# Atlas Control API v1

Base path:

```text
/api/v1
```

## Authentication

- Human users: secure session or OIDC bearer token
- Agents: bearer token issued during registration
- Registration: short-lived, one-time registration token

## MVP endpoints

### Registration

`POST /agents/register`

Creates or claims a managed node and issues its permanent agent token.

### Heartbeat

`POST /agents/{nodeId}/heartbeat`

Updates last-seen status and stores current utilization.

### Inventory

`PUT /agents/{nodeId}/inventory/system`

Replaces current host inventory.

`PUT /agents/{nodeId}/inventory/software`

Reconciles software inventory.

`PUT /agents/{nodeId}/inventory/containers`

Reconciles Docker container inventory.

### Node queries

`GET /nodes`

Lists managed nodes.

`GET /nodes/{nodeId}`

Returns node details.

`GET /nodes/{nodeId}/software`

Returns software inventory.

`GET /nodes/{nodeId}/containers`

Returns current containers.

`GET /nodes/{nodeId}/heartbeats`

Returns recent heartbeat history.

### Health

`GET /health/live`

Process liveness.

`GET /health/ready`

Database and required dependency readiness.

## Error contract

```json
{
  "type": "https://atlas.local/problems/validation",
  "title": "Request validation failed",
  "status": 400,
  "traceId": "00-...",
  "errors": {
    "hostname": ["Hostname is required."]
  }
}
```

## Versioning rules

- Breaking changes require a new URL version.
- Additive response fields are non-breaking.
- Unknown JSON fields must be ignored by agents.
- Agents report their protocol and software versions.
