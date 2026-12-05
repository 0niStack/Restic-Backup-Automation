#!/usr/bin/env bash
# Shared helpers: loads .env (or $ENV_FILE) and exports restic variables.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${ENV_FILE:-$ROOT_DIR/.env}"

log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*"; }
die() { log "ERROR: $*" >&2; exit 1; }

command -v restic >/dev/null 2>&1 || die "restic not found. Run: make install-restic"
[ -f "$ENV_FILE" ] || die "Env file not found: $ENV_FILE (cp .env.example .env)"

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

cd "$ROOT_DIR"
: "${RESTIC_REPOSITORY:?missing in env}"
: "${RESTIC_PASSWORD:?missing in env}"

# Is the repository initialised? (returns 0 if yes)
repo_exists() { restic cat config >/dev/null 2>&1; }
