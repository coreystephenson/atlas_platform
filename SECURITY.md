# Security Policy

## Secrets

Never commit:

- `.env` files containing real secrets
- SSH private keys
- TLS private keys
- API tokens
- database passwords
- client data
- production inventories

Use Infisical or another approved secrets provider.

## Bootstrap credentials

The bootstrap can create the account:

- Username: `atlas`
- Temporary password: `atlas`

This password is intentionally a bootstrap-only default and must be changed
immediately after the first login.

## Docker group warning

Membership in the `docker` group is effectively root-equivalent access.

## Reporting

Do not open public issues containing passwords, private keys, client data,
internal infrastructure details, or exploitable security findings.
