#!/usr/bin/env bash
# Apply retention policy and prune unreferenced data.
source "$(dirname "$0")/lib.sh"
log "Applying retention: daily=$KEEP_DAILY weekly=$KEEP_WEEKLY monthly=$KEEP_MONTHLY yearly=$KEEP_YEARLY"
restic forget --prune \
  --keep-daily   "${KEEP_DAILY:-7}" \
  --keep-weekly  "${KEEP_WEEKLY:-4}" \
  --keep-monthly "${KEEP_MONTHLY:-6}" \
  --keep-yearly  "${KEEP_YEARLY:-1}"
