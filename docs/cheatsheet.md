# restic cheat sheet

Set once per shell (or use `make` targets, which load `.env`):

```bash
export RESTIC_REPOSITORY=s3:http://localhost:9000/restic-backups
export RESTIC_PASSWORD='your-password'          # or: --password-file /path/file
export AWS_ACCESS_KEY_ID=rustfsadmin
export AWS_SECRET_ACCESS_KEY=...
```

| Task | Command |
|---|---|
| Create repository | `restic init` |
| Back up dir/files | `restic backup /path/dir /path/file` |
| Back up with tag/exclude | `restic backup --tag docs --exclude '*.tmp' /path` |
| List snapshots | `restic snapshots` |
| List files in snapshot | `restic ls <id>` |
| Restore everything | `restic restore <id> --target /tmp/restore` |
| Restore latest | `restic restore latest --target /tmp/restore` |
| Partial restore | `restic restore <id> --target /tmp/r --include /path/file` |
| Browse as filesystem | `restic mount /mnt/restic` (not on all platforms) |
| Find a file | `restic find cool_file1` |
| Remove one snapshot | `restic forget <id>` |
| Retention + free space | `restic forget --prune --keep-daily 7 --keep-weekly 4 --keep-monthly 6` |
| Verify repository | `restic check` (add `--read-data-subset=10%` for deeper) |
| Repo size/stats | `restic stats` |
| Compare snapshots | `restic diff <id1> <id2>` |
| Unlock stale lock | `restic unlock` |
| Update restic | `restic self-update` |

## Notes
- `forget` only removes snapshot references; add `--prune` to actually free space.
- The repository password cannot be recovered. Store it in a password manager.
- Deduplication: identical content is stored once across all snapshots.
- Use `--dry-run` with `forget` to preview what would be deleted.
