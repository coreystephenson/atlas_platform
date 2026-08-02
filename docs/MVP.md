# Atlas Platform MVP

## Objective

A freshly bootstrapped Ubuntu server appears in the internal Atlas Control Center
within 60 seconds and displays useful operational inventory.

## Required functions

- deploy Control Center through Docker Compose
- initialize PostgreSQL through migrations
- create first administrative user
- create one-time registration token
- install Atlas Agent through Bootstrap
- register development and production nodes
- report heartbeat
- report system inventory
- report installed software versions
- report Docker and Compose versions
- report running and stopped containers
- display CPU, memory, disk, uptime, and last check-in
- display node online/offline state
- retain an audit event for registration and authentication changes
- register centralized storage providers without storing client files in Atlas

## Acceptance test

1. Deploy Control Center.
2. Create a registration token.
3. Run Bootstrap on `atlas-dev`.
4. The server appears online in under 60 seconds.
5. Restart `atlas-dev`.
6. The server returns online automatically.
7. Disconnect the agent for more than three minutes.
8. The website marks the server offline.
9. Restore connectivity.
10. The server returns online without manual repair.
11. Repeat registration for `atlas-prod`.
12. Both nodes show distinct identities and inventories.

## Deferred

- remote command execution
- automated updates
- backup execution
- application installation from Catalog
- SSO
- advanced metrics
- high availability
- customer self-service
