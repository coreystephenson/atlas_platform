# ADR 0005: MVP Agent Is Report-Only

## Status

Accepted

## Decision

The MVP Agent reports inventory and health but does not execute remote management
commands.

## Reason

Remote execution requires signed jobs, replay protection, authorization, approval,
auditing, and safe execution boundaries. Deferring it shortens the path to a usable
and secure MVP.
