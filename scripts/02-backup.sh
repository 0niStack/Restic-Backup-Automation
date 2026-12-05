#!/usr/bin/env bash
# Back up BACKUP_PATHS (or paths passed as arguments) as a new snapshot.
source "$(dirname "$0")/lib.sh"
repo_exists || die "Repository not initialised. Run: make init"

if [ "$#" -gt 0 ]; then PATHS=("$@"); else read -r -a PATHS <<< "${BACKUP_PATHS:?BACKUP_PATHS not set}"; fi
for p in "${PATHS[@]}"; do [ -e "$p" ] || die "Path does not exist: $p"; done

set -f   # no glob expansion of patterns like *.tmp
read -r -a EXCLUDES <<< "${BACKUP_EXCLUDES:-}"
set +f

log "Backing up: ${PATHS[*]}"
restic backup --tag "${BACKUP_TAG:-manual}" "${EXCLUDES[@]}" "${PATHS[@]}"
log "Backup finished"
