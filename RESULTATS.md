# Results

## Context

- Environment: one local macOS Codex Desktop setup.
- Scope: local `~/.codex` size, SQLite logs, WAL files, and archived JSONL sessions.
- Public package: sanitized script, LaunchAgent template, and rounded measurements.
- Exclusions: no raw logs, session files, database contents, usernames, absolute home
  paths, hostnames, or tokens.

## Question Tested

> Can local Codex state bloat be reduced cautiously without deleting active history
> directly?

## Method

- A local cleanup was performed before this repository was extracted.
- The script logic was anonymized and parameterized for public sharing.
- The LaunchAgent was converted from a machine-specific plist to a template.
- The public script keeps the original flow: timestamped backup, SQLite cleanup, state
  compaction, and quarantine of old archived sessions.
- No credentials, tokens, private session files, or local Codex databases are included.

## Measurements From The Local Cleanup

Before cleanup:

- `~/.codex`: about `18 GB`
- `logs_2.sqlite`: `2.1 GB`
- `logs_2.sqlite-wal`: up to `301 MB`, then `1.3 GB` during early operations
- `archived_sessions`: `5.4 GB`
- `sessions`: `6.8 GB`
- `.codex-global-state.json`: `252 KB`
- broad aggregation over `logs_2.sqlite`: `13.96s`

After cleanup:

- `~/.codex`: `9.3 GB`
- `archived_sessions`: `894 MB`
- `logs_2.sqlite` plus WAL: about `595 MB`
- `logs_2.sqlite-wal`: about `9 MB`
- quarantined archived sessions: `1,259` files, about `4.5 GB`
- broad aggregation over `logs_2.sqlite`: `0.09s`

## What This Shows

- The cleanup removed about `8.7 GB` from the local Codex directory in this environment.
- The largest visible wins came from old archived sessions and SQLite log/WAL size.
- Moving old sessions to quarantine gave a safer rollback path than direct deletion.

## What This Does Not Prove

- Running the public template on another Mac.
- Recovery from every possible Codex database shape.
- Long-term recurring LaunchAgent behavior across many logins.
- Whether this improves every form of perceived Codex latency.

## Decision

The local cleanup removed a measurable amount of disk bloat and reduced one broad log
aggregation from `13.96s` to `0.09s` in this environment. The helper is a cautious
maintenance pattern, not a universal Codex performance fix.

## Final Public Resource State

No public runtime resource is opened by this repository.
