# Investigation Notes

These notes summarize the local cleanup that motivated the helper script. The figures
are rounded and anonymized. No raw Codex logs, session contents, database rows, machine
hostnames, usernames, or tokens are included.

## Starting Point

Codex Desktop felt slower over time. The first suspects in the local Codex state
directory were:

- `state_5.sqlite`
- `logs_2.sqlite`
- `.codex-global-state.json`

The goal was to check whether local state, logs, archived sessions, or compaction
history had grown enough to affect startup, sidebar behavior, log views, or local
searches.

## Measurements Before Cleanup

- Codex local state directory: about `18 GB`
- `logs_2.sqlite`: `2.1 GB`
- `logs_2.sqlite-wal`: up to `301 MB`, then `1.3 GB` during early operations
- `archived_sessions`: `5.4 GB`
- `sessions`: `6.8 GB`
- `.codex-global-state.json`: `252 KB`
- broad aggregation over `logs_2.sqlite`: `13.96s`

The global JSON file was not the likely source of bloat. The main weight was in SQLite
logs, SQLite WAL, archived JSONL sessions, and possibly large compacted conversations.

## Manual Cleanup Performed

The cleanup was done while Codex was closed:

1. Read-only inspection of file sizes, SQLite tables, row counts, WAL files, and
   session directories.
1. Backup of `logs_2.sqlite*`, `state_5.sqlite*`, and `session_index.jsonl` to a
   timestamped directory outside the Codex local state directory.
1. `wal_checkpoint(TRUNCATE)` on SQLite databases.
1. Deletion of old logs.
1. More aggressive deletion of old `TRACE`, `DEBUG`, and `INFO` logs.
1. `VACUUM`.
1. `PRAGMA optimize`.
1. Move archived sessions older than 14 days to a quarantine directory outside
   the Codex local state directory.

## Measurements After Cleanup

- Codex local state directory: down to `9.3 GB`
- `archived_sessions`: down from `5.4 GB` to `894 MB`
- `logs_2.sqlite` plus WAL: down from about `2.6 GB` to about `595 MB`
- `logs_2.sqlite-wal`: about `9 MB`
- quarantined archived sessions: `1,259` files, about `4.5 GB`
- broad aggregation over `logs_2.sqlite`: down from `13.96s` to `0.09s`

## Limits

- This does not prove that every Codex slowdown came from local bloat.
- It does show a measurable local source of latency and disk growth.
- Retention windows should be adapted to each user.
- Archived sessions are quarantined before deletion so recovery remains possible.
