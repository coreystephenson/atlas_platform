# Atlas Agent Protocol v1

## Identity lifecycle

1. Bootstrap receives a one-time registration token.
2. Agent submits node identity and host characteristics.
3. Control Center creates a node UUID and `ATL-SRV-######` resource code.
4. Control Center returns a permanent random agent token.
5. Agent writes the token to `/etc/atlas-agent/credential` with mode `0600`.
6. Server stores only a salted hash of the token.
7. Token rotation issues a replacement before revoking the previous token.

## Heartbeat

Default interval: 60 seconds.

A node is:

- online: last heartbeat under 120 seconds
- degraded: heartbeat received but a required check failed
- offline: last heartbeat older than 180 seconds
- unknown: registered but no successful heartbeat

## Inventory cadence

- system inventory: startup and every 6 hours
- software inventory: startup and every 6 hours
- Docker inventory: startup and every 60 seconds
- heartbeat/utilization: every 60 seconds

## Offline behavior

The agent:

- continues collecting the latest inventory
- retains the latest unsent payload
- retries with bounded exponential backoff
- does not create an unbounded local queue
- resumes normal cadence after connectivity returns

## Job security

MVP is report-only. Remote jobs are deferred until:

- signed job envelopes
- replay protection
- per-job authorization
- approval policy
- complete audit recording
- safe command allow-list

are implemented.
