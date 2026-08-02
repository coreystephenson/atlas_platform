# ADR 0003: Agent-Driven Management

## Status

Accepted

## Decision

Managed nodes run Atlas Agent. Routine management does not depend on the Control
Center storing SSH credentials.

## Consequences

- better identity and authorization boundaries
- signed command execution
- reliable inventory collection
- reduced credential concentration
- support for disconnected or intermittently connected nodes
