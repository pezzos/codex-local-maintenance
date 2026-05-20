#!/bin/zsh
set -u

CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
LOG_DIR="${CODEX_MAINTENANCE_LOG_DIR:-$HOME/Library/Logs/CodexMaintenance}"
BACKUP_ROOT="${CODEX_BACKUP_ROOT:-$HOME/Documents/Codex/codex-maintenance-backups}"
QUARANTINE_ROOT="${CODEX_QUARANTINE_ROOT:-$HOME/Documents/Codex/codex-archived-sessions-quarantine}"
LOCK_DIR="${TMPDIR:-/tmp}/codex-maintenance.lock"
RUN_ID="$(date +%Y-%m-%d-%H%M%S)"
LOG_FILE="$LOG_DIR/$RUN_ID.log"
BACKUP_DIR="$BACKUP_ROOT/$RUN_ID"

KEEP_DAYS="${CODEX_KEEP_DAYS:-${KEEP_DAYS:-14}}"
LOG_RETENTION_DAYS="${CODEX_LOG_RETENTION_DAYS:-$KEEP_DAYS}"
VERBOSE_LOG_RETENTION_DAYS="${CODEX_VERBOSE_LOG_RETENTION_DAYS:-3}"
ARCHIVED_SESSION_RETENTION_DAYS="${CODEX_ARCHIVED_SESSION_RETENTION_DAYS:-$KEEP_DAYS}"
QUARANTINE_RETENTION_DAYS="${CODEX_QUARANTINE_RETENTION_DAYS:-30}"
MAINTENANCE_LOG_RETENTION_DAYS="${CODEX_MAINTENANCE_LOG_RETENTION_DAYS:-30}"
DRY_RUN=0

usage() {
  cat <<'USAGE'
Usage: codex-maintenance.sh [--dry-run]

Options:
  --dry-run   Inspect what would be targeted without modifying Codex files.
  -h, --help  Show this help.
USAGE
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

mkdir -p "$LOG_DIR" "$QUARANTINE_ROOT"

log() {
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG_FILE"
}

if ! mkdir "$LOCK_DIR" 2>/dev/null; then
  log "Another maintenance run is already active; exiting."
  exit 0
fi
trap 'rmdir "$LOCK_DIR" 2>/dev/null || true' EXIT

if ps ax -o args= | grep -E '/Applications/Codex\.app/Contents/(MacOS/Codex|Resources/codex|Frameworks/Codex Helper|Resources/node_repl)' | grep -v grep >/dev/null 2>&1; then
  log "Codex is running; maintenance skipped."
  exit 0
fi

if [ ! -d "$CODEX_HOME" ]; then
  log "CODEX_HOME does not exist: $CODEX_HOME"
  exit 0
fi

log "Starting Codex maintenance for $CODEX_HOME"

if [ "$DRY_RUN" -eq 1 ]; then
  log "Dry run enabled; no SQLite maintenance, backups, moves, or deletions will run."
  du -sh "$CODEX_HOME" >> "$LOG_FILE" 2>&1 || true
  for db in logs_2.sqlite state_5.sqlite; do
    if [ -f "$CODEX_HOME/$db" ]; then
      ls -lh "$CODEX_HOME"/"$db"* >> "$LOG_FILE" 2>&1 || true
    else
      log "$db not found"
    fi
  done
  if [ -d "$CODEX_HOME/archived_sessions" ]; then
    archived_count=$(find "$CODEX_HOME/archived_sessions" -type f -name '*.jsonl' -mtime +"$ARCHIVED_SESSION_RETENTION_DAYS" | wc -l | tr -d ' ')
    log "Would quarantine $archived_count archived session(s) older than $ARCHIVED_SESSION_RETENTION_DAYS days."
  else
    log "archived_sessions directory not found"
  fi
  log "Dry run finished."
  exit 0
fi

mkdir -p "$BACKUP_DIR"
for file in "$CODEX_HOME"/logs_2.sqlite*(N) "$CODEX_HOME"/state_5.sqlite*(N); do
  cp "$file" "$BACKUP_DIR/" 2>/dev/null || log "Could not back up: $file"
done
if [ -f "$CODEX_HOME/session_index.jsonl" ]; then
  cp "$CODEX_HOME/session_index.jsonl" "$BACKUP_DIR/" 2>/dev/null || log "Could not back up session_index.jsonl"
fi
log "Backed up SQLite state and session index to $BACKUP_DIR"

if [ -f "$CODEX_HOME/logs_2.sqlite" ]; then
  log "Maintaining logs_2.sqlite"
  sqlite3 "$CODEX_HOME/logs_2.sqlite" "
PRAGMA wal_checkpoint(TRUNCATE);
DELETE FROM logs
WHERE ts < strftime('%s','now','-$LOG_RETENTION_DAYS days');
DELETE FROM logs
WHERE level IN ('TRACE','DEBUG','INFO')
  AND ts < strftime('%s','now','-$VERBOSE_LOG_RETENTION_DAYS days');
VACUUM;
PRAGMA wal_checkpoint(TRUNCATE);
PRAGMA optimize;
" >> "$LOG_FILE" 2>&1 || log "logs_2.sqlite maintenance failed"
else
  log "logs_2.sqlite not found"
fi

if [ -f "$CODEX_HOME/state_5.sqlite" ]; then
  log "Maintaining state_5.sqlite"
  sqlite3 "$CODEX_HOME/state_5.sqlite" "
PRAGMA wal_checkpoint(TRUNCATE);
VACUUM;
PRAGMA wal_checkpoint(TRUNCATE);
PRAGMA optimize;
" >> "$LOG_FILE" 2>&1 || log "state_5.sqlite maintenance failed"
else
  log "state_5.sqlite not found"
fi

if [ -d "$CODEX_HOME/archived_sessions" ]; then
  QUARANTINE_DIR="$QUARANTINE_ROOT/$RUN_ID/archived_sessions"
  mkdir -p "$QUARANTINE_DIR"
  moved_count=0

  while IFS= read -r -d '' file; do
    base="$(basename "$file")"
    if mv -n "$file" "$QUARANTINE_DIR/$base"; then
      moved_count=$((moved_count + 1))
    else
      log "Could not move archived session: $file"
    fi
  done < <(find "$CODEX_HOME/archived_sessions" -type f -name '*.jsonl' -mtime +"$ARCHIVED_SESSION_RETENTION_DAYS" -print0)

  if [ "$moved_count" -eq 0 ]; then
    rmdir "$QUARANTINE_DIR" 2>/dev/null || true
    rmdir "$QUARANTINE_ROOT/$RUN_ID" 2>/dev/null || true
  fi

  log "Moved $moved_count archived session(s) older than $ARCHIVED_SESSION_RETENTION_DAYS days to quarantine."
else
  log "archived_sessions directory not found"
fi

find "$QUARANTINE_ROOT" -mindepth 1 -maxdepth 1 -type d -mtime +"$QUARANTINE_RETENTION_DAYS" -exec rm -rf {} + 2>> "$LOG_FILE" || true
find "$LOG_DIR" -type f -name '*.log' -mtime +"$MAINTENANCE_LOG_RETENTION_DAYS" -delete 2>/dev/null || true

du -sh "$CODEX_HOME" >> "$LOG_FILE" 2>&1 || true
log "Codex maintenance finished."
