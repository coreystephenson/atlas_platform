# ADR 0004: Resource Identity Model

## Status

Accepted

## Decision

Every managed object has an immutable UUID and a human-readable resource code.
Hostnames and display names may change without changing identity.

Initial code families:

- `ATL-SRV-######`
- `ATL-APP-######`
- `ATL-STO-######`
- `ATL-PRJ-######`
- `ATL-TEN-######`
