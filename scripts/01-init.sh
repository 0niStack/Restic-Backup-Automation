#!/usr/bin/env bash
# Initialise the restic repository (creates the bucket on RustFS if missing).
source "$(dirname "$0")/lib.sh"
if repo_exists; then
  log "Repository already initialised: $RESTIC_REPOSITORY"
else
  log "Initialising repository: $RESTIC_REPOSITORY"
  restic init
fi
