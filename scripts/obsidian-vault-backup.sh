#!/usr/bin/env bash
# Encrypted restic backup of the Obsidian vault. See docs/runbooks/obsidian-vault-backup.md.
# No action by default. This script never initializes a repository or creates a password.
set -euo pipefail
umask 077
export PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin

case "${1:-help}" in
  preflight|backup|restore-test|retention-preview) ;;
  help|-h|--help)
    echo "Usage: $0 preflight | backup [--skip-retention] | retention-preview | restore-test"
    exit 0
    ;;
  *)
    echo "Usage: $0 preflight | backup [--skip-retention] | retention-preview | restore-test" >&2
    exit 2
    ;;
esac

exec /usr/bin/python3 - "$@" <<'PY'
import datetime
import fcntl
import fnmatch
import hashlib
import json
import os
import re
import shutil
import signal
import stat
import subprocess
import sys
import tempfile
import time

HOME = os.path.expanduser("~")
CONFIG = os.path.join(HOME, ".config", "restic", "obsidian-vault.json")
PASS = os.path.join(HOME, ".config", "restic", "obsidian-vault.pass")
STATE_DIR = os.path.join(HOME, ".local", "state", "obsidian-vault-backup")
STATE = os.path.join(STATE_DIR, "last-success.json")
LOG_DIR = os.path.join(HOME, "Library", "Logs")
LOG = os.path.join(LOG_DIR, "obsidian-vault-backup.log")
TAG = "obsidian-vault"
HOST = "obsidian-vault-primary"

class Failure(Exception):
    pass

def now():
    return datetime.datetime.now().astimezone().isoformat(timespec="seconds")

def log(message):
    line = now() + " " + message
    fd = os.open(LOG, os.O_WRONLY | os.O_CREAT | os.O_APPEND | os.O_NOFOLLOW, 0o600)
    with os.fdopen(fd, "a") as f:
        os.fchmod(f.fileno(), 0o600)
        f.write(line + "\n")
    print(line, flush=True)

def inside(path, root):
    path = os.path.realpath(path)
    root = os.path.realpath(root)
    return path == root or path.startswith(root.rstrip("/") + "/")

def private_file(path, description):
    try:
        st = os.lstat(path)
    except FileNotFoundError:
        raise Failure(description + " is missing")
    if not stat.S_ISREG(st.st_mode):
        raise Failure(description + " must be a regular file, not a symlink")
    if st.st_uid != os.getuid() or stat.S_IMODE(st.st_mode) != 0o600:
        raise Failure(description + " must be owned by the current user and have mode 600")

def mounted(cfg):
    result = subprocess.run(["/sbin/mount"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    if result.returncode != 0:
        return False
    expected = "//" + cfg["smb_user"] + "@" + cfg["nas_address"] + "/" + cfg["smb_share"] + " on " + cfg["mount_point"] + " (smbfs"
    for line in result.stdout.splitlines():
        if line.startswith(expected) and line[len(expected):len(expected)+1] in (",", ")"):
            return True
    return False

def require_mount(cfg, wait=0):
    deadline = time.monotonic() + wait
    while not mounted(cfg):
        if time.monotonic() >= deadline:
            raise Failure("expected NAS SMB share is not mounted; stopping without writing to the destination")
        time.sleep(5)
    mount = cfg["mount_point"]
    if os.path.islink(mount) or not os.path.ismount(mount):
        raise Failure("NAS mount point check failed")
    if not os.path.isdir(cfg["repository"]) or os.path.islink(cfg["repository"]):
        raise Failure("restic repository directory is missing or is a symlink; initialize it separately after approval")
    if not inside(cfg["repository"], mount):
        raise Failure("restic repository resolves outside the NAS mount")
    if not os.path.isfile(os.path.join(cfg["repository"], "config")):
        raise Failure("restic repository config is missing; this script will not initialize it")
    if os.stat(cfg["repository"]).st_dev != os.stat(mount).st_dev:
        raise Failure("restic repository is not on the NAS filesystem")

def load():
    private_file(CONFIG, "local configuration")
    private_file(PASS, "password file")
    parent = os.lstat(os.path.dirname(PASS))
    if not stat.S_ISDIR(parent.st_mode) or parent.st_uid != os.getuid() or stat.S_IMODE(parent.st_mode) != 0o700:
        raise Failure("password directory must be owned by the current user and have mode 700")
    if os.path.getsize(PASS) == 0:
        raise Failure("password file is empty")
    with open(CONFIG, encoding="utf-8") as f:
        cfg = json.load(f)
    keys = ["vault", "mount_point", "repository", "nas_address", "smb_user", "smb_share"]
    if not isinstance(cfg, dict) or set(cfg) != set(keys + ["excludes", "retention"]):
        raise Failure("local configuration does not match the example")
    for k in keys:
        value = cfg[k]
        if not isinstance(value, str) or not value or "YOUR_" in value or "YourVault" in value or "\n" in value:
            raise Failure("local configuration contains an empty or placeholder value")
        if value.startswith("~/"):
            value = os.path.join(HOME, value[2:])
        cfg[k] = value
    for k in ["vault", "mount_point", "repository"]:
        p = cfg[k]
        if not os.path.isabs(p) or os.path.normpath(p) != p or p == "/":
            raise Failure("configured paths must be normalized absolute paths")
    if not cfg["repository"].startswith(cfg["mount_point"] + "/"):
        raise Failure("repository must be below the mount point")
    v = cfg["vault"]
    if os.path.islink(v) or not os.path.isdir(v) or not os.path.isdir(os.path.join(v, ".obsidian")):
        raise Failure("vault is missing, is a symlink, or has no .obsidian directory")
    if os.path.realpath(v) != v:
        raise Failure("vault path must be canonical")
    if re.search(r"[*?\[\\$]", v):
        raise Failure("vault path contains characters that restic would treat as a pattern")
    if inside(cfg["repository"], v) or inside(v, cfg["repository"]):
        raise Failure("vault and repository must be separate")
    for p in [CONFIG, PASS, STATE_DIR, LOG_DIR]:
        if inside(p, v) or inside(p, cfg["repository"]):
            raise Failure("local secrets, state and logs must stay outside the vault and repository")
    ex = cfg["excludes"]
    if not isinstance(ex, list) or any(not isinstance(e, str) or not e or e.startswith("/") or ".." in e.split("/") or "$" in e or "\\" in e or "**" in e or "\n" in e for e in ex):
        raise Failure("excludes must be relative patterns inside the vault or .DS_Store")
    if ex != APPROVED_EXCLUDES:
        # Keep the backup and restore comparison on the same, verified exclusion set.
        raise Failure("excludes do not match the documented backup policy")
    ret = cfg["retention"]
    if not isinstance(ret, dict) or set(ret) != set(["keep_daily", "keep_weekly", "keep_monthly"]) or any(type(n) is not int or n < 1 for n in ret.values()):
        raise Failure("retention must define positive keep_daily, keep_weekly and keep_monthly values")
    ACTIVE_EXCLUDES[:] = ex
    require_mount(cfg, wait=120)
    if not os.access(cfg["repository"], os.R_OK | os.W_OK | os.X_OK):
        raise Failure("restic repository is not readable and writable")
    return cfg

def environment(cfg):
    env = {k: v for k, v in os.environ.items() if not k.startswith("RESTIC_")}
    env["RESTIC_REPOSITORY"] = cfg["repository"]
    env["RESTIC_PASSWORD_FILE"] = PASS
    return env

def restic(cfg, args, label):
    # Never forward raw restic output: errors can contain private file names.
    binary = "/opt/homebrew/bin/restic"
    if not os.access(binary, os.X_OK):
        raise Failure("restic is not installed; run brew install restic")
    require_mount(cfg)
    proc = subprocess.Popen([binary] + args, env=environment(cfg), stdin=subprocess.DEVNULL,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        out, err = proc.communicate()
    except BaseException:
        proc.terminate()
        try:
            proc.communicate(timeout=30)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.communicate()
        raise
    if proc.returncode != 0:
        lowered = err.lower()
        hint = ""
        if b"operation not permitted" in lowered:
            hint = " (operation not permitted; possibly macOS privacy controls)"
        elif b"permission denied" in lowered:
            hint = " (permission denied)"
        elif b"no space left on device" in lowered:
            hint = " (no space left on device)"
        suffix = " (incomplete snapshot; some files were unreadable)" if proc.returncode == 3 else ""
        raise Failure(label + " failed with exit code " + str(proc.returncode) + suffix + hint + "; raw output suppressed for privacy")
    return out

APPROVED_EXCLUDES = [".trash", ".DS_Store", ".obsidian/workspace*", ".obsidian/plugins/*/data.json"]
ACTIVE_EXCLUDES = list(APPROVED_EXCLUDES)

def excluded(rel):
    parts = rel.split("/")
    for pattern in ACTIVE_EXCLUDES:
        if "/" not in pattern:
            if any(fnmatch.fnmatchcase(p, pattern) for p in parts) and pattern != ".trash":
                return True
            if pattern == ".trash" and parts[0] == ".trash":
                return True
        else:
            pp = pattern.split("/")
            if len(parts) == len(pp) and all(fnmatch.fnmatchcase(a, b) for a, b in zip(parts, pp)):
                return True
    return False

def exclude_args(cfg):
    v = cfg["vault"]
    return ["--exclude=" + (e if e == ".DS_Store" else v + "/" + e) for e in cfg["excludes"]]

def retention_args(cfg):
    r = cfg["retention"]
    return ["forget", "--host", HOST, "--tag", TAG, "--group-by", "host,paths",
            "--keep-daily", str(r["keep_daily"]),
            "--keep-weekly", str(r["keep_weekly"]),
            "--keep-monthly", str(r["keep_monthly"])]

def backup(cfg, skip_retention):
    v = cfg["vault"]
    args = ["backup", "--json", "--host", HOST, "--tag", TAG] + exclude_args(cfg) + [v]
    out = restic(cfg, args, "backup")
    summary = None
    for line in out.splitlines():
        item = json.loads(line)
        if item.get("message_type") == "summary":
            summary = item
    sid = str((summary or {}).get("snapshot_id", ""))
    if not re.fullmatch(r"[0-9a-f]{8,64}", sid):
        raise Failure("backup returned no snapshot summary; retention skipped")
    log("backup complete: snapshot={} files={} bytes={} data_added={} data_added_packed={} duration_seconds={:.2f}".format(
        sid, int(summary.get("total_files_processed", 0)), int(summary.get("total_bytes_processed", 0)),
        int(summary.get("data_added", 0)), int(summary.get("data_added_packed", 0)),
        float(summary.get("total_duration", 0))))
    tmp = STATE + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump({"snapshot_id": sid, "completed": now(), "vault": v, "repository": cfg["repository"]}, f)
        f.write("\n")
    os.replace(tmp, STATE)

    if skip_retention:
        log("retention skipped for this run")
    else:
        restic(cfg, retention_args(cfg) + ["--prune", "--json"], "retention")
        r = cfg["retention"]
        log("retention complete: keep-daily={} keep-weekly={} keep-monthly={}".format(
            r["keep_daily"], r["keep_weekly"], r["keep_monthly"]))
    restic(cfg, ["check"], "check")
    log("check complete")

def retention_preview(cfg):
    out = restic(cfg, retention_args(cfg) + ["--dry-run", "--json"], "retention preview")
    groups = json.loads(out) or []
    keep = sum(len(g.get("keep") or []) for g in groups)
    remove = sum(len(g.get("remove") or []) for g in groups)
    log("retention preview: keep={} remove={}".format(keep, remove))

def digest(path, st):
    if stat.S_ISLNK(st.st_mode):
        data = os.readlink(path).encode("utf-8", "surrogateescape")
        return ("link", len(data), hashlib.sha256(data).hexdigest())
    if stat.S_ISDIR(st.st_mode):
        return ("dir", 0, "")
    if not stat.S_ISREG(st.st_mode):
        raise Failure("unsupported file type during restore comparison")
    h = hashlib.sha256()
    size = 0
    fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW)
    with os.fdopen(fd, "rb") as f:
        while True:
            chunk = f.read(1024 * 1024)
            if not chunk:
                break
            size += len(chunk)
            h.update(chunk)
    return ("file", size, h.hexdigest())

def manifest(root):
    if not os.path.isdir(root) or os.path.islink(root):
        raise Failure("comparison root is missing")
    result = {}
    errors = [0]
    def onerror(_):
        errors[0] += 1
    for base, dirs, files in os.walk(root, topdown=True, followlinks=False, onerror=onerror):
        relative = os.path.relpath(base, root)
        for name in sorted(dirs + files):
            rel = name if relative == "." else relative + "/" + name
            path = os.path.join(base, name)
            if excluded(rel):
                if name in dirs:
                    dirs.remove(name)
                continue
            try:
                result[rel] = digest(path, os.lstat(path))
            except (OSError, Failure):
                errors[0] += 1
    return result, errors[0]

def totals(m):
    files = [x for x in m.values() if x[0] in ("file", "link")]
    return len(files), sum(x[1] for x in files), sum(1 for x in m.values() if x[0] == "dir")

def remove_tree(path):
    if not path or os.path.dirname(path) != "/tmp" or not os.path.basename(path).startswith("obsidian-vault-restore-test-"):
        raise Failure("refusing to remove unexpected temporary path")
    for base, dirs, files in os.walk(path, topdown=True, followlinks=False):
        try:
            os.chmod(base, 0o700)
        except OSError:
            pass
    shutil.rmtree(path)

def restore_test(cfg):
    if not os.path.isfile(STATE):
        raise Failure("no successful backup is recorded locally")
    with open(STATE, encoding="utf-8") as f:
        state = json.load(f)
    sid = state.get("snapshot_id", "")
    if state.get("vault") != cfg["vault"] or state.get("repository") != cfg["repository"] or not re.fullmatch(r"[0-9a-f]{8,64}", sid):
        raise Failure("recorded snapshot does not match this configuration")

    needed = 0
    for base, dirs, files in os.walk(cfg["vault"], followlinks=False):
        for name in files:
            p = os.path.join(base, name)
            if not excluded(os.path.relpath(p, cfg["vault"])):
                needed += os.lstat(p).st_size
    if shutil.disk_usage("/tmp").free < needed + 1024 ** 3:
        raise Failure("insufficient free space in /tmp for the restore test")

    temp = tempfile.mkdtemp(prefix="obsidian-vault-restore-test-", dir="/tmp")
    try:
        log("restore test started: snapshot=" + sid)
        restic(cfg, ["restore", sid, "--target", temp, "--verify"], "restore")
        restored = os.path.join(temp, cfg["vault"].lstrip("/"))
        source, source_errors = manifest(cfg["vault"])
        target, target_errors = manifest(restored)
        sc, sb, sd = totals(source)
        tc, tb, td = totals(target)
        missing = len(source.keys() - target.keys())
        extra = len(target.keys() - source.keys())
        different = sum(1 for k in source.keys() & target.keys() if source[k] != target[k])
        log("source: files={} bytes={} directories={}".format(sc, sb, sd))
        log("restored: files={} bytes={} directories={}".format(tc, tb, td))
        log("comparison: missing={} extra={} different={} read_errors={}".format(
            missing, extra, different, source_errors + target_errors))
        if missing or extra or different or source_errors or target_errors or sc != tc or sb != tb:
            raise Failure("RESTORE_TEST_FAIL")
        log("RESTORE_TEST_PASS")
    finally:
        remove_tree(temp)
        log("temporary restore directory removed")

def stop(signum, frame):
    raise Failure("interrupted by signal " + str(signum))

def main():
    action = sys.argv[1]
    valid = len(sys.argv) == 2 or (len(sys.argv) == 3 and action == "backup" and sys.argv[2] == "--skip-retention")
    if not valid:
        print("Invalid arguments. Use --help.", file=sys.stderr)
        return 2
    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    signal.signal(signal.SIGHUP, stop)
    os.makedirs(LOG_DIR, mode=0o700, exist_ok=True)
    os.makedirs(STATE_DIR, mode=0o700, exist_ok=True)
    lock = os.open(os.path.join(STATE_DIR, "lock"), os.O_WRONLY | os.O_CREAT | os.O_NOFOLLOW, 0o600)
    inhibitor = None
    try:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise Failure("another vault backup or restore test is running")
        if os.path.exists(LOG) and os.path.getsize(LOG) > 5 * 1024 * 1024:
            os.replace(LOG, LOG + ".1")
        cfg = load()
        if not os.access("/opt/homebrew/bin/restic", os.X_OK):
            raise Failure("restic is not installed; run brew install restic")
        log(action + " started")
        inhibitor = subprocess.Popen(["/usr/bin/caffeinate", "-i", "-w", str(os.getpid())],
                                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if action == "preflight":
            restic(cfg, ["cat", "config"], "preflight")
        elif action == "backup":
            backup(cfg, len(sys.argv) == 3)
        elif action == "retention-preview":
            retention_preview(cfg)
        elif action == "restore-test":
            restore_test(cfg)
        log(action + " finished successfully")
        return 0
    except Failure as e:
        log("ERROR: " + str(e))
        return 1
    except BaseException as e:
        log("ERROR: unexpected " + type(e).__name__ + "; details suppressed for privacy")
        return 1
    finally:
        if inhibitor is not None:
            inhibitor.terminate()
            try:
                inhibitor.wait(timeout=5)
            except subprocess.TimeoutExpired:
                inhibitor.kill()
        os.close(lock)

if __name__ == "__main__":
    sys.exit(main())
PY
