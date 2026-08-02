# Storage Architecture

Storage is a first-class Atlas Platform subsystem.

## Storage classes

### Platform data

Owned by Atlas Platform:

- inventory
- configuration
- audit
- job metadata
- users
- policies

### Client data

Owned by a client, tenant, customer, or project:

- documents
- images
- CAD files
- databases
- project assets
- datasets

Client data is not stored inside application images, source repositories, or platform
configuration directories.

### Backup data

Contains:

- backups
- snapshots
- archives
- recovery exports

### AI data

Contains:

- models
- embeddings
- training data
- inference cache

## Centralized storage

Application and infrastructure nodes should mount or access centralized storage
providers through explicit storage-provider definitions.

Supported provider targets include:

- NAS
- SAN
- NFS
- SMB
- MinIO
- S3-compatible object storage

## Isolation

Each client or project receives a distinct logical boundary. Cross-client access is
denied by default and all access changes are audited.
