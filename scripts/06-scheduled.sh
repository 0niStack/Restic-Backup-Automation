#!/usr/bin/env bash
# Used by the systemd timer: backup -> retention (forget --prune) -> light integrity check.
source "$(dirname "$0")/lib.sh"
S="$ROOT_DIR/scripts"
"$S/01-init.sh"
BACKUP_TAG=scheduled "$S/02-backup.sh"
"$S/05-forget.sh"
log "Checking repository structure"
restic check
log "Scheduled run complete"
