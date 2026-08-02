# Atlas Control Center

The Control Center is the internal management website and API.

Planned components:

- frontend: React + TypeScript
- API: ASP.NET Core
- worker: background jobs and orchestration
- PostgreSQL: inventory, configuration, audit, users, jobs
- metrics store: time-series data
- object storage: reports, exports, and backups

The website must use the API and never access the database directly.
