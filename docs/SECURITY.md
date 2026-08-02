# Security Architecture

- Internal website is authenticated
- API uses explicit authorization
- Agents use unique identities
- Commands are signed and auditable
- Secrets are stored outside Git
- Client data is isolated from platform data
- Docker socket access is treated as privileged
- Production updates require explicit approval
- Every management action records actor, target, result, and timestamp
