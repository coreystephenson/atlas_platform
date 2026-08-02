# ADR 0002: Central Platform Database

## Status

Accepted

## Decision

Atlas Control Center uses a centralized PostgreSQL database for platform inventory,
configuration, jobs, audit, users, and relationships.

High-frequency metrics are stored separately. Application operational databases are
not forced into the Atlas platform database.

## Consequences

- a single source of truth for management data
- reduced duplication across agents
- controlled schema migrations
- application failure domains remain separate
