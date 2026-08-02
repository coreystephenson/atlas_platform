# ADR 0001: Separate Platform and Client Data

## Status

Accepted

## Decision

Atlas Platform separates:

- platform data
- client data
- backup data
- AI data

Client data must not be embedded in application containers, source repositories, or
platform configuration.

## Consequences

- applications can be redeployed independently
- client storage can scale independently
- backup policies can differ by data class
- tenant isolation can be enforced
- migrations and disaster recovery are clearer
