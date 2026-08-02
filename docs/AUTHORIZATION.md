# Authentication and Authorization

## MVP roles

### Platform Administrator

- manage registration tokens
- view all nodes
- view software and containers
- manage users
- configure storage providers
- view audit history

### Platform Operator

- view nodes
- view inventory and health
- acknowledge alerts

### Auditor

- read-only access to inventory and audit history

## Agent permissions

An agent credential is scoped to exactly one managed node.

It may:

- send that node's heartbeat
- replace that node's inventory
- retrieve approved work for that node
- submit results for that node

It may not:

- query other nodes
- create users
- create registration tokens
- read client data
- alter storage ownership

## Bootstrap account

The local Ubuntu `atlas` account is an operating-system administrator and Docker
administrator. It is not automatically a Control Center user.

The initial local password `atlas` must be changed after installation.
