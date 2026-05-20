# Codex Local Maintenance

Small macOS maintenance helper for local Codex Desktop state.

It checkpoints and compacts Codex SQLite databases, moves old archived session JSONL
files to a quarantine directory, and can be run at login through a LaunchAgent.

This repository is intentionally small and local-first. It does not contain credentials,
tokens, private Codex data, or machine-specific paths.

## Related Article

Project Pezzos keeps the context for this investigation in
[Quand Codex ralentit, regarder d'abord ~/.codex](https://projectpezzoscom.pages.dev/journal/codex-local-maintenance/).
The article explains the local measurements, cleanup sequence, and caveats behind this
helper.

## What It Does

- Skips the run when Codex appears to be active.
- Uses a lock directory so two maintenance runs do not overlap.
- Backs up `logs_2.sqlite*`, `state_5.sqlite*`, and `session_index.jsonl` before
  mutating local Codex state.
- Runs SQLite checkpoint, retention cleanup, `VACUUM`, and `PRAGMA optimize` on
  `logs_2.sqlite`.
- Runs checkpoint, `VACUUM`, and `PRAGMA optimize` on `state_5.sqlite`.
- Moves archived `*.jsonl` sessions older than the configured retention window to a
  quarantine directory.
- Deletes old maintenance logs and old quarantine batches after their retention window.

## Defaults

| Setting | Default |
| --- | --- |
| `CODEX_HOME` | `$HOME/.codex` |
| `CODEX_MAINTENANCE_LOG_DIR` | `$HOME/Library/Logs/CodexMaintenance` |
| `CODEX_BACKUP_ROOT` | `$HOME/Documents/Codex/codex-maintenance-backups` |
| `CODEX_QUARANTINE_ROOT` | `$HOME/Documents/Codex/codex-archived-sessions-quarantine` |
| `CODEX_KEEP_DAYS` | `14` |
| `CODEX_LOG_RETENTION_DAYS` | `14` |
| `CODEX_VERBOSE_LOG_RETENTION_DAYS` | `3` |
| `CODEX_ARCHIVED_SESSION_RETENTION_DAYS` | `14` |
| `CODEX_QUARANTINE_RETENTION_DAYS` | `30` |
| `CODEX_MAINTENANCE_LOG_RETENTION_DAYS` | `30` |

Override any default by exporting the environment variable before running the script.

## Manual Run

Preview the targets first:

```sh
chmod +x bin/codex-maintenance.sh
./bin/codex-maintenance.sh --dry-run
```

Apply the maintenance only after reviewing the log:

```sh
chmod +x bin/codex-maintenance.sh
./bin/codex-maintenance.sh
```

The script writes timestamped logs to `CODEX_MAINTENANCE_LOG_DIR`.

## Install As A macOS LaunchAgent

1. Copy the script somewhere stable:

   ```sh
   mkdir -p "$HOME/bin"
   cp bin/codex-maintenance.sh "$HOME/bin/codex-maintenance.sh"
   chmod +x "$HOME/bin/codex-maintenance.sh"
   ```

2. Copy and edit the LaunchAgent template:

   ```sh
   cp launchagents/com.example.codex-maintenance.plist.template \
     "$HOME/Library/LaunchAgents/com.example.codex-maintenance.plist"
   ```

3. Replace these placeholders in the copied plist:

   - `__HOME__`
   - `com.example.codex-maintenance`

4. Load it:

   ```sh
   launchctl bootstrap "gui/$(id -u)" \
     "$HOME/Library/LaunchAgents/com.example.codex-maintenance.plist"
   launchctl enable "gui/$(id -u)/com.example.codex-maintenance"
   ```

5. Run once through launchd if you want to test it immediately:

   ```sh
   launchctl kickstart -k "gui/$(id -u)/com.example.codex-maintenance"
   ```

## Uninstall

```sh
launchctl bootout "gui/$(id -u)" \
  "$HOME/Library/LaunchAgents/com.example.codex-maintenance.plist"
rm "$HOME/Library/LaunchAgents/com.example.codex-maintenance.plist"
```

The uninstall command does not delete quarantined sessions or maintenance logs.

## Safety Notes

- Close Codex before running maintenance. The script has a process guard, but it is
  still better to run it when Codex is not active.
- Run `./bin/codex-maintenance.sh --dry-run` first to inspect target files and archived
  session counts without modifying Codex state.
- Archived sessions are moved to quarantine first, not deleted immediately.
- SQLite state and the session index are copied to `CODEX_BACKUP_ROOT` before cleanup.
- Review the retention windows before installing the LaunchAgent.
- Keep a backup if local Codex history is important to you.
- Inspect `CODEX_QUARANTINE_ROOT` before deleting old quarantine batches manually.

## Investigation Notes

See `docs/investigation-notes.md` for the measurements that motivated this helper.
See `RESULTATS.md` for the bounded evidence and caveats behind the public package.

## Limits

- The public script has not been validated across every Codex Desktop state shape.
- The LaunchAgent install remains manual; an installer/uninstaller wrapper would make
  this easier to use.
- The local measurements show one concrete cleanup result, not a universal performance
  guarantee.

## Public Repo Check

Before pushing this repository publicly, run:

```sh
./scripts/credential-scan.sh
```
