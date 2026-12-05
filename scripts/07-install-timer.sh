#!/usr/bin/env bash
# Install the systemd timer. Run with sudo. Installs project to /opt and env to /etc.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run as root: sudo $0"; exit 1; }
SRC="$(cd "$(dirname "$0")/.." && pwd)"
DEST=/opt/restic-rustfs-backup
ENVDIR=/etc/restic-rustfs

mkdir -p "$DEST" "$ENVDIR"
cp -r "$SRC/scripts" "$DEST/"
chmod +x "$DEST"/scripts/*.sh

if [ ! -f "$ENVDIR/restic.env" ]; then
  cp "$SRC/.env" "$ENVDIR/restic.env"
  echo "Created $ENVDIR/restic.env  (edit BACKUP_PATHS to ABSOLUTE paths!)"
fi
chmod 600 "$ENVDIR/restic.env"

cp "$SRC/systemd/restic-backup.service" "$SRC/systemd/restic-backup.timer" /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now restic-backup.timer
systemctl list-timers restic-backup.timer --no-pager
