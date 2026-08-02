# ADR 0006: Centralized Client Data Storage

## Status

Accepted

## Decision

Client data is stored in centralized, registered storage providers and remains
separate from Atlas application and infrastructure data.

Atlas Platform records provider, allocation, ownership, policy, capacity, and health
metadata. It does not use its platform PostgreSQL database as general client storage.
