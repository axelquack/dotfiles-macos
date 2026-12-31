# Obsidian vault restic backup

Status: installed on the primary Mac on 2026-12-31 with restic 0.20.0. The first backup, `restic check`, and a restore test succeeded. The first scheduled launchd run has not happened yet and is **unverified**.

This is a public repository. Real paths, the NAS address and the SMB user live only in the local configuration.

## Overview

- Source: the working Obsidian vault on the primary Mac, filled in as `vault` in `~/.config/restic/obsidian-vault.json`.
- Destination: a dedicated restic repository on the NAS backups share, filled in as `repository`. The Mac reaches it through the existing SMB mount maintained by AutoMounter. See [SMB mounts](../smb-unifi-nas.md).
- Script: `scripts/obsidian-vault-backup.sh`, installed at `~/.local/libexec/obsidian-vault-backup.sh`.
- Schedule (approved 2026-12-31): daily at 03:30 Mac local time (Europe/Berlin), via `templates/de.axelquack.obsidian-vault-backup.plist`.
- Retention (approved 2026-12-31): `--keep-daily 14 --keep-weekly 8 --keep-monthly 12`.
- Log: `~/Library/Logs/obsidian-vault-backup.log` (mode 600, rotated to `.1` above 5 MiB). Launch-time errors also go to `~/Library/Logs/obsidian-vault-backup-launchd.log`.

The backup includes the whole vault, including private folders. Only the backup and comparison tools process those files. Do not list, display or diff restored contents as an agent. The script suppresses raw restic output because it can contain private file names, and logs only statuses, exit codes, snapshot IDs and totals.

Excluded:

- The vault's top-level `.trash`.
- `.DS_Store` anywhere.
- `.obsidian/workspace*`: disposable window layout that records recently opened notes.
- `.obsidian/plugins/*/data.json`: plugin-local data, which can contain tokens or other secrets. After recovering on a new Mac, reconfigure these plugins.

All other `.obsidian` settings and plugins are included. The local configuration records these exclusions and the retention policy. Obsidian Sync is not a substitute for versioned backups.

## Approval gates

Every backup, snapshot and deletion needs Axel's fresh explicit approval immediately before it happens. Get that approval before initializing the repository and before the first backup. Before loading the LaunchAgent, Axel must also explicitly approve recurring daily backups **and** recurring retention deletions. This script does not enforce those approvals itself.

On 2026-12-31 at 15:53 Europe/Berlin, Axel approved the initial backup and the daily schedule with automatic pruning. Additional manual backups still need a fresh go.

## Setup

Run as the normal Mac user, not root.

1. Install and check restic, after approval:

   ```bash
   brew install restic
   restic version
   ```

2. Create the local configuration from `templates/obsidian-vault-backup.json.example`. The NAS address, SMB user and share come from the gitignored `scripts/smb-hosts.local`. JSON is data; the script never sources this file as shell code.

   ```bash
   umask 077
   mkdir -p "$HOME/.config/restic"
   chmod 700 "$HOME/.config/restic"
   cp templates/obsidian-vault-backup.json.example "$HOME/.config/restic/obsidian-vault.json"
   chmod 600 "$HOME/.config/restic/obsidian-vault.json"
   # Fill in the copied file locally.
   ```

3. Password: generate a new, unique restic password locally without printing it. Do this only for a new repository; never replace the password file of an existing one.

```bash
/bin/bash <<'BASH'
set -euo pipefail
umask 077
set -C
openssl rand -base64 48 | tr -d '\n' > "$HOME/.config/restic/obsidian-vault.pass"
chmod 600 "$HOME/.config/restic/obsidian-vault.pass"
stat -f '%Sp %Su bytes=%z' "$HOME/.config/restic/obsidian-vault.pass"
BASH
```

Axel then copies it into Proton Pass himself:

```bash
pbcopy < "$HOME/.config/restic/obsidian-vault.pass"
# Paste into a new Proton Pass item, then clear the clipboard:
printf '' | pbcopy
```

On a replacement Mac, Axel writes the password from Proton Pass back into this file with mode 600.

Proton Pass is the recovery copy. `~/.config/restic/obsidian-vault.pass` (owned by Axel, mode 600) is the only copy on disk. Never put it in the vault, the repository, Git, logs, chat or a LaunchAgent. Losing the password makes the backup unreadable. Do not reuse another backup's password.

4. Confirm the mount points to the expected NAS and share:

   ```bash
   mount | grep ' on /Volumes/'
   ./scripts/mount-unifi-smb.sh status
   ```

   If it is not mounted, use AutoMounter or `./scripts/mount-unifi-smb.sh mount`. The backup script waits up to two minutes for AutoMounter and then fails. It never creates a fallback directory on local disk.

5. Initialize once, only after approval. Set the shell variables below to the values from the local configuration. Stop if the destination already exists.

   ```bash
   (
     set -euo pipefail
     umask 077
     repo='REPLACE_WITH_REPOSITORY_PATH'
     mountpoint='REPLACE_WITH_MOUNT_POINT'
     mount | grep -F " on $mountpoint (smbfs" >/dev/null
     test -d "$(dirname "$repo")"
     test ! -e "$repo"
     mkdir "$repo"
     chmod 700 "$repo"
     unset RESTIC_PASSWORD RESTIC_PASSWORD_COMMAND RESTIC_REPOSITORY_FILE
     RESTIC_PASSWORD_FILE="$HOME/.config/restic/obsidian-vault.pass" restic -r "$repo" init
   )
   ```

   Do not reuse the existing older Obsidian backup directory.

6. Install the script and run preflight. Preflight checks the mount, permissions and access to the repository; it does not take a backup.

   ```bash
   mkdir -p "$HOME/.local/libexec" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
   install -m 700 scripts/obsidian-vault-backup.sh "$HOME/.local/libexec/obsidian-vault-backup.sh"
   "$HOME/.local/libexec/obsidian-vault-backup.sh" preflight
   ```

7. After a fresh go, run the first backup without retention:

   ```bash
   "$HOME/.local/libexec/obsidian-vault-backup.sh" backup --skip-retention
   "$HOME/.local/libexec/obsidian-vault-backup.sh" restore-test
   "$HOME/.local/libexec/obsidian-vault-backup.sh" retention-preview
   ```

8. After Axel approves the recurring schedule and retention, render and load the LaunchAgent:

```bash
/usr/bin/python3 - <<'PY'
import os, plistlib
home = os.path.expanduser("~")
name = "de.axelquack.obsidian-vault-backup.plist"
with open(os.path.join("templates", name), encoding="utf-8") as f:
    data = f.read().replace("__HOME__", home)
plistlib.loads(data.encode())
dest = os.path.join(home, "Library", "LaunchAgents", name)
fd = os.open(dest, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
with os.fdopen(fd, "w", encoding="utf-8") as f:
    os.fchmod(f.fileno(), 0o644)
    f.write(data)
PY
errlog="$HOME/Library/Logs/obsidian-vault-backup-launchd.log"
(umask 077; touch "$errlog")
chmod 600 "$errlog"
plutil -lint "$HOME/Library/LaunchAgents/de.axelquack.obsidian-vault-backup.plist"
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/de.axelquack.obsidian-vault-backup.plist"
launchctl print "gui/$(id -u)/de.axelquack.obsidian-vault-backup" | grep -E 'state =|runs =|last exit code|Hour|Minute'
```

The agent does not run when loaded. Check the log after the next scheduled run.

## Operation

Normal command: `~/.local/libexec/obsidian-vault-backup.sh backup`. It runs backup, then scoped `forget --prune`, then `check`. Any nonzero backup result stops the sequence before retention. This includes restic exit 3, which means the snapshot is incomplete.

Retention selects only this vault's fixed host label and tag, in a dedicated repository. Pruning permanently removes unreferenced data.

A local lock prevents overlapping backup, retention and restore-test runs. The script uses `caffeinate` to prevent idle sleep while it runs.

The LaunchAgent runs only while the user is logged in. If the Mac is asleep at 03:30, launchd runs the missed calendar job after waking. If the Mac is powered off, launchd does not guarantee a catch-up. After a wake, AutoMounter may need time to reconnect; if it does not, the job fails and the log records it.

macOS privacy controls may block a background job from reading the vault or accessing network volumes. Start by checking the log. In the launchd preflight on 2026-12-31, the vault was readable and the backup script successfully opened the repository. The system Python process could not list the NAS directories directly, but the script and restic do not depend on that listing.

Do not run or share unfiltered `launchctl print` output: it can show inherited environment variables containing secrets.

If a scheduled run logs "operation not permitted", Axel can grant access on the Mac in System Settings > Privacy & Security > Full Disk Access (press + and, in the file dialog, use Command-Shift-G to enter the path). Grant only what is needed: `/opt/homebrew/bin/restic` resolves to the versioned Homebrew binary, and the chain also uses `/bin/bash` and system Python. Homebrew upgrades can change the restic path. Network volume access is also listed under Files & Folders. Do not grant broad access automatically.

The daily `restic check` checks repository structure. Periodically, after approval, run a full data check manually:

```bash
RESTIC_PASSWORD_FILE="$HOME/.config/restic/obsidian-vault.pass" \
  restic -r 'REPLACE_WITH_REPOSITORY_PATH' check --read-data
```

There is no push notification for failures. Check the log and launchd's last exit status during routine maintenance.

## Troubleshooting

- **SMB share missing:** reconnect it with AutoMounter or the mount helper. If macOS mounted it as `/Volumes/<share>-1`, fix the stale mount using [SMB mounts](../smb-unifi-nas.md).
- **Password file permissions:** correct ownership or mode without displaying the file.
- **Exit 3:** some files could not be read, possibly because of macOS permissions. Earlier snapshots remain because retention did not run.
- **Repository locked:** first confirm no backup or restore is running. Removing a restic lock requires approval; do not unlock automatically.
- **Interrupted job:** check the log. The local process lock is released by the operating system when the process ends.

For further diagnosis, do not send raw restic errors to an agent or paste them into tickets. Axel can inspect them privately.

## Restore test

Run immediately after a successful backup, preferably with Obsidian closed so neither editing nor syncing changes the vault.

```bash
~/.local/libexec/obsidian-vault-backup.sh restore-test
```

The test:

1. Selects the last completely successful snapshot recorded in `~/.local/state/obsidian-vault-backup/last-success.json`. This avoids selecting a later incomplete snapshot.
2. Checks free disk space and creates a private directory `/tmp/obsidian-vault-restore-test-*` with mode 700.
3. Restores that snapshot there with `restic restore --verify`.
4. Walks the source and the restored copy internally, applying the same exclusions to both. It compares file counts, byte totals, directories, and a SHA-256 checksum for every file.
5. Prints only counts and mismatch totals: missing, extra, different and read errors. It prints no vault file names, contents or individual checksums.
6. Deletes only its own temporary directory on success, failure, or a handled interrupt (INT, TERM, HUP).

Success ends with `RESTORE_TEST_PASS`. On a mismatch, check whether the vault changed during or since the backup. A new backup for another test needs a new approval.

If the process is killed with SIGKILL or the Mac loses power, cleanup cannot run. Any leftover `/tmp/obsidian-vault-restore-test-*` directory contains private data. Axel should remove that exact leftover directory after confirming the test is no longer running.

## Restore for real

1. Mount the NAS backups share. On a replacement Mac, Axel recreates the local password file from Proton Pass with the same permissions.
2. List snapshot summaries without listing their files:

   ```bash
   export_repo='REPLACE_WITH_REPOSITORY_PATH'
   unset RESTIC_PASSWORD RESTIC_PASSWORD_COMMAND RESTIC_REPOSITORY_FILE
   RESTIC_PASSWORD_FILE="$HOME/.config/restic/obsidian-vault.pass" \
     restic -r "$export_repo" snapshots --host obsidian-vault-primary --tag obsidian-vault --compact
   ```

3. Restore into a new private temporary directory, never directly over the working vault:

   ```bash
   (
     set -euo pipefail
     umask 077
     unset RESTIC_PASSWORD RESTIC_PASSWORD_COMMAND RESTIC_REPOSITORY_FILE
     target=$(mktemp -d /tmp/obsidian-vault-recovery.XXXXXX)
     RESTIC_PASSWORD_FILE="$HOME/.config/restic/obsidian-vault.pass" \
       restic -r 'REPLACE_WITH_REPOSITORY_PATH' restore 'REPLACE_WITH_SNAPSHOT_ID' \
       --target "$target" --verify >/dev/null 2>&1
     printf 'Restored into %s\n' "$target"
   )
   ```

   The vault is under `$target` followed by its original absolute path. Axel verifies the recovery and decides what to copy back. If reverting the whole vault, close Obsidian and consider Obsidian Sync first, because changes to the working vault propagate to other devices. Overwriting or moving the working vault needs Axel's explicit approval.

4. After recovery, Axel deletes the exact temporary recovery directory.

## Rollback

1. Unload and remove the schedule:

   ```bash
   launchctl bootout "gui/$(id -u)/de.axelquack.obsidian-vault-backup"
   rm "$HOME/Library/LaunchAgents/de.axelquack.obsidian-vault-backup.plist"
   ```

2. Remove the installed script if it is no longer needed:

   ```bash
   rm "$HOME/.local/libexec/obsidian-vault-backup.sh"
   ```

3. Leave the restic repository on the NAS and the password in Proton Pass in place. Keep the local password too if recovery from this Mac is still needed. Deleting the NAS repository or any remaining password copy requires a separate explicit go.

Rollback does not unmount the SMB share and does not change the vault.
