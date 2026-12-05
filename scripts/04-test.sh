#!/usr/bin/env bash
# End-to-end test: init -> backup -> change -> backup -> list -> restore -> verify -> forget -> check
source "$(dirname "$0")/lib.sh"
S="$ROOT_DIR/scripts"
SRC="$(mktemp -d)"; OUT="$(mktemp -d)"
trap 'rm -rf "$SRC" "$OUT"' EXIT

"$S/01-init.sh"

log "== Backup 1 =="
mkdir -p "$SRC/cool_directory"
echo "hello restic" > "$SRC/cool_directory/cool_file1"
echo "second file"  > "$SRC/cool_directory/cool_file2"
BACKUP_TAG=test "$S/02-backup.sh" "$SRC/cool_directory"

log "== Backup 2 (modified) =="
echo "changed" >> "$SRC/cool_directory/cool_file1"
BACKUP_TAG=test "$S/02-backup.sh" "$SRC/cool_directory"

log "== Snapshots =="
restic snapshots --tag test

log "== Find =="
restic find cool_file1 | head -n 5

log "== Restore latest =="
"$S/03-restore.sh" latest "$OUT"
if diff -r "$SRC/cool_directory" "$OUT$SRC/cool_directory" >/dev/null; then
  log "PASS: restored data matches original"
else
  die "FAIL: restored data differs"
fi

log "== Partial restore (--include) =="
OUT2="$(mktemp -d)"
"$S/03-restore.sh" latest "$OUT2" --include "$SRC/cool_directory/cool_file2"
[ -f "$OUT2$SRC/cool_directory/cool_file2" ] && [ ! -f "$OUT2$SRC/cool_directory/cool_file1" ] \
  && log "PASS: partial restore OK" || die "FAIL: partial restore"
rm -rf "$OUT2"

log "== Forget test snapshots (keep last 1) + prune =="
restic forget --tag test --keep-last 1 --prune

log "== Integrity check =="
restic check
log "ALL TESTS PASSED"
