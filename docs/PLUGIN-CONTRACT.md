# Atlas Plugin Contract v1

Plugins extend discovery, version detection, health checks, backup metadata, and
catalog behavior.

## Manifest

```yaml
apiVersion: atlas.platform/v1
kind: Plugin
metadata:
  id: docker
  name: Docker
spec:
  capabilities:
    - inventory.software
    - inventory.containers
    - health.service
  supportedPlatforms:
    - linux/amd64
    - linux/arm64
  executable: atlas-plugin-docker
  protocolVersion: 1
```

## Rules

- Plugins communicate with the Agent through a versioned local protocol.
- Plugins never write directly to the Control Center database.
- Plugins run with least privilege.
- Plugin output is schema validated.
- Secrets are supplied through references or scoped environment injection.
- Plugins declare required files, sockets, commands, and privileges.
- A plugin failure must not stop the core Agent heartbeat.
