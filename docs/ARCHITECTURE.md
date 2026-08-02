# Atlas Platform Architecture

## Control plane

Atlas Control Center provides:

- internal web UI
- management API
- job scheduler
- inventory
- software version tracking
- audit history
- storage management
- desired-state processing

## Managed nodes

Atlas Agent runs on each managed node and:

- gathers inventory
- reports versions and health
- executes signed jobs
- returns job results
- discovers supported plugins

Agents initiate or maintain authenticated communication with the Control Center.
The architecture avoids routine SSH-based management.

## Data services

### PostgreSQL

Stores platform state:

- managed resources
- relationships
- software inventory
- configuration
- users and permissions
- jobs
- audit history
- backup metadata

### Metrics store

Stores high-frequency time-series metrics separately from PostgreSQL.

### Object storage

Stores reports, exports, backup artifacts, and other large objects.

## Application databases

Applications may use dedicated databases. They must not share a single schema or
credential merely because they run on the same platform.

## API boundary

The frontend never accesses databases directly. All operations pass through the API.
