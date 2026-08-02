# Infisical

Infisical is included as a managed catalog item but is not started automatically
by the bootstrap until its secrets and environment are generated and reviewed.

The final installer will:

1. create a dedicated stack directory
2. generate cryptographically strong secrets
3. deploy dedicated PostgreSQL and Redis dependencies
4. create persistent volumes
5. perform a health check
6. register the installation in Atlas Control Center

Do not commit the generated `.env` file.
