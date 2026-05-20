# Resultats

## Status

`sanitized-summary`

This repository packages a local maintenance script and a macOS LaunchAgent template.
It does not create tunnels, DNS records, cloud resources, containers, or public runtime
surfaces.

All measurements below are rounded investigation notes. No raw logs, session files,
database contents, usernames, absolute home paths, hostnames, or tokens are included.

## What Was Tested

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

## What Was Not Tested

- Running the public template on another Mac.
- Recovery from every possible Codex database shape.
- Long-term recurring LaunchAgent behavior across many logins.
- Whether this improves every form of perceived Codex latency.

## Allowed Conclusion

The local cleanup removed a measurable amount of disk bloat and reduced one broad log
aggregation from `13.96s` to `0.09s` in this environment. The helper is a cautious
maintenance pattern, not a universal Codex performance fix.

## Public Repo Review

- Public GitHub repo creation requires a final secret/path scan before push.
- A review pass flagged that result notes should stay sanitized, not copied from raw
  machine output.
- This file is therefore a rounded summary, not a terminal log or complete local
  evidence dump.

## Final Public Resource State

No public runtime resource is opened by this repository.
