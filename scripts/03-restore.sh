#!/usr/bin/env bash
# Restore a snapshot. Usage: 03-restore.sh [snapshot-id|latest] [target-dir] [--include PATH]
source "$(dirname "$0")/lib.sh"
SNAP="${1:-latest}"
TARGET="${2:-$ROOT_DIR/restore}"
shift $(( $# >= 2 ? 2 : $# )) || true

mkdir -p "$TARGET"
log "Restoring snapshot '$SNAP' to $TARGET"
restic restore "$SNAP" --target "$TARGET" "$@"
log "Restore finished. Files are in: $TARGET"
