# Modules

## Boundaries between modules

Each module exposes its public contract at its root.
Other modules must import from that root and treat internal files as private.
For each new backend module, copy the `protected` contract for `example` in `apps/backend/pyproject.toml` and replace `example` with the module name.

Run `mise run //apps/...:modules-lint` to check the configured import rules.
Review new boundaries explicitly and add a rule when the existing checks do not cover them.
