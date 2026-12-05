# restic-rustfs-backup

Encrypted, deduplicated backups with [restic](https://restic.net) stored on a
self-hosted **RustFS** (S3-compatible) server. Based on George Vasilakis's article
*"Secure cloud backups using restic"*, extended with S3 storage, a test suite,
retention, and a systemd timer.

```
restic (AES-256 client-side encryption)  --S3-->  RustFS :9000  -->  volume
```

## What gets backed up

Only the paths listed in `BACKUP_PATHS` in `.env`. By default that is `./sample-data`, a demo folder. Change it to your real data:

```bash
BACKUP_PATHS="/etc /home/ubuntu/docs /var/www"
```

- **Use absolute paths** for the systemd timer, because it runs from a different directory.
- **Excluded files:** patterns in `BACKUP_EXCLUDES` are skipped (default `*.tmp` and `*.cache`).
- **Not backed up:** anything outside `BACKUP_PATHS`, the RustFS server itself, and your `.env`. Keep the `.env` passwords somewhere safe, separately from the backups.
- **Databases:** dump them to a file first (`pg_dump`, `mysqldump`) and add the dump folder to `BACKUP_PATHS`. Copying live database files can give an inconsistent backup.

## How it works

1. **Snapshot:** each `make backup` creates a snapshot, a point-in-time view of all the paths.
2. **Chunking and deduplication:** restic splits files into chunks and stores each unique chunk once. Unchanged files cost almost nothing on later runs, and duplicate files (such as `doc1.txt` and `doc1-copy.txt`) share storage.
3. **Encryption:** data is encrypted with AES-256 on your machine before it leaves it, using `RESTIC_PASSWORD`. RustFS only ever sees encrypted data.
4. **Storage:** the encrypted chunks and snapshot metadata go to the `restic-backups` bucket on RustFS over the S3 API.
5. **Tags:** manual runs are tagged `manual`, timer runs `scheduled` and test runs `test`. Filter with `restic snapshots --tag scheduled`.

Backups are incremental, but every snapshot restores as a complete copy of the data.

## Retention (what gets deleted)

After each scheduled backup, `forget --prune` keeps:

| Setting | Default | Meaning |
|---|---|---|
| `KEEP_DAILY` | 7 | the latest snapshot of each of the last 7 days |
| `KEEP_WEEKLY` | 4 | the latest of each of the last 4 weeks |
| `KEEP_MONTHLY` | 6 | the latest of each of the last 6 months |
| `KEEP_YEARLY` | 1 | the latest of the last year |

All other snapshots are removed, and data no snapshot uses anymore is deleted to free space. Preview with:
`restic forget --dry-run --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --keep-yearly 1`

## What is stored on RustFS

A restic repository, not your original files. You cannot browse `doc1.txt` in the RustFS console. It shows folders such as `data/`, `index/`, `keys/`, `snapshots/` and a `config` file. Use `make restore` or `make mount` to get files back.

## RustFS console login

Open `http://localhost:9001` (from another machine use an SSH tunnel: `ssh -L 9001:localhost:9001 user@server`), stay on **Key Login**, and use `RUSTFS_ACCESS_KEY` as Account and `RUSTFS_SECRET_KEY` as Key. If login fails after editing `.env`, run `make down && make up`.

## Restore

```bash
make snapshots
make restore SNAP=latest TARGET=./restore
make ls SNAP=<id>                       # list files in a snapshot
./scripts/03-restore.sh latest ./restore --include /full/path/to/file   # one file
make mount                              # browse snapshots at ./mnt (needs fuse)
```

restic recreates the original full path inside the target folder. For example, `/etc/nginx` is restored to `./restore/etc/nginx`. On a new machine, create `.env` with the same repository, password and keys, skip `make init`, and run the commands above. Restoring to `TARGET=/` overwrites existing files, so use it carefully.

## Layout

```
.
├── compose.yaml            # RustFS server
├── .env.example            # all settings
├── Makefile
├── scripts/
│   ├── 00-install-restic.sh
│   ├── 01-init.sh          # restic init
│   ├── 02-backup.sh        # restic backup
│   ├── 03-restore.sh       # restic restore
│   ├── 04-test.sh          # end-to-end test
│   ├── 05-forget.sh        # forget --prune (retention)
│   ├── 06-scheduled.sh     # backup + retention + check (used by timer)
│   └── 07-install-timer.sh # installs systemd timer
├── systemd/                # restic-backup.service / .timer
├── docs/cheatsheet.md
└── sample-data/
```

## Quick start

```bash
cp .env.example .env        # edit passwords/keys (RUSTFS_* and AWS_* must match; quote values with spaces)
make install-restic         # if restic is not installed
make up                     # start RustFS (console: http://localhost:9001)
make init                   # create bucket + encrypted repository
make backup                 # back up ./sample-data
make snapshots
make test                   # full end-to-end test
```

For Podman: `make up COMPOSE="podman compose"` (or `podman-compose`).

## Restore

```bash
make snapshots
make restore SNAP=<id> TARGET=./restore     # or SNAP=latest
make ls SNAP=<id>
make find NAME=doc1.txt
```

## Automated backups (systemd timer)

1. Edit `.env` and set `BACKUP_PATHS` to **absolute** paths (e.g. `/etc /home/me/docs`).
2. Install:
   ```bash
   sudo make timer-install
   ```
   This copies scripts to `/opt/restic-rustfs-backup`, your env to
   `/etc/restic-rustfs/restic.env` (mode 600) and enables `restic-backup.timer`
   (daily 02:00, random delay 15 min, `Persistent=true` catches up missed runs).
3. Check:
   ```bash
   make timer-status
   make timer-logs
   sudo systemctl start restic-backup.service   # run now
   ```

Each run: `backup` -> `forget --prune` (keep 7 daily / 4 weekly / 6 monthly / 1 yearly,
configurable in env) -> `restic check`.

Cron alternative: `0 2 * * * ENV_FILE=/etc/restic-rustfs/restic.env /opt/restic-rustfs-backup/scripts/06-scheduled.sh >> /var/log/restic.log 2>&1`

## Security notes

- `RESTIC_PASSWORD` encrypts everything. **Lose it = lose the backups.**
- `.env` holds secrets: keep it out of git (`chmod 600 .env`).
- Change the default RustFS keys. For remote use, put RustFS behind TLS and use `https://` in `RESTIC_REPOSITORY`.
- Follow 3-2-1: also copy the repo to a second location (`rclone sync` or a second restic repo with `restic copy`).
- Pin `RUSTFS_IMAGE` to a tested version tag.

## Troubleshooting

| Problem | Fix |
|---|---|
| `Fatal: unable to open config file` | run `make init` |
| `AccessDenied` / `InvalidAccessKeyId` | `AWS_*` must equal `RUSTFS_ACCESS_KEY/SECRET_KEY` |
| Connection refused | `make up`, then `docker ps`; check port 9000 |
| Stale lock | `restic unlock` |
| Slow/odd S3 behaviour | add `-o s3.region=us-east-1` or check RustFS logs: `make logs` |

See `docs/cheatsheet.md` for the command reference.
