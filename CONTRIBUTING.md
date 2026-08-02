# Contributing

## Branching

- `main` is the stable branch
- feature work uses `feature/<name>`
- fixes use `fix/<name>`
- releases use semantic version tags

## Requirements

- Shell scripts must pass `bash -n`
- Prefer ShellCheck-compatible Bash
- Configuration must be separated from secrets
- New managed applications must include:
  - manifest
  - compose template
  - health definition
  - backup definition
  - version source
  - documentation

## Pull requests

Describe:

- problem
- design
- security impact
- storage impact
- rollback plan
- tests performed
