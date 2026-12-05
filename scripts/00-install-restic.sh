#!/usr/bin/env bash
# Install restic (Debian/Ubuntu apt, RHEL-family dnf, Arch pacman).
set -euo pipefail
if command -v restic >/dev/null 2>&1; then restic version; exit 0; fi
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"
if   command -v apt-get >/dev/null; then $SUDO apt-get update -y && $SUDO apt-get install -y restic
elif command -v dnf     >/dev/null; then $SUDO dnf install -y restic
elif command -v pacman  >/dev/null; then $SUDO pacman -S --noconfirm restic
else echo "Unsupported OS. See https://restic.net"; exit 1; fi
restic version
