"""Offline, read-only production evidence. Run a reviewed copy with python3 -I."""
import fcntl
import hashlib
import os
from pathlib import Path
import re
import stat
import sys

# Installed scripts are compared with the pre-release baseline 46ccefd.
BASELINE = {
    "backup-database": "a090ce52d1c136fb2f64e2e3c3f829a474a124c5f78052ad145846fccaccebaf",
    "collect-backup-metrics": "93dc893de9d7e614e2da9ac36418afb05a0c89cf0229e7838ee1062df2ddaafa",
    "verify-database-backup": "9a76c26397540aa2bbaf75c8e4c7f0edb6832ea542de736d81cbaad933c6cbb4",
    "write-backup-metrics": "2da51a40725e1ad375caed8edcdded45f66576139e7e520dea5440f69d7b834a",
}


def require(path, mode, owner):
    info = path.lstat()
    if (info.st_uid, info.st_gid) != owner or info.st_mode != mode:
        raise ValueError("unsafe ownership, type or permissions")
    if stat.S_ISREG(mode) and (info.st_nlink != 1 or not info.st_size):
        raise ValueError("linked or empty file")


def digest(path):
    result = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            result.update(block)
    return result.hexdigest()


def audit(directory, owner=(0, 0)):
    require(directory, stat.S_IFDIR | 0o700, owner)
    # Never create the lock or wait while another operation is running.
    lock = directory / ".backup.lock"
    if not stat.S_ISREG(lock.lstat().st_mode):
        raise ValueError("invalid lock")
    with lock.open("rb") as stream:
        fcntl.flock(stream, fcntl.LOCK_SH | fcntl.LOCK_NB)
        archives = sorted(directory.glob("labmanager-*"))
        if not archives:
            raise ValueError("no archives")
        for archive in archives:
            if not re.fullmatch(r"labmanager-[0-9]{8}T[0-9]{6}Z", archive.name):
                raise ValueError("unexpected archive name")
            require(archive, stat.S_IFDIR | 0o700, owner)
            for name in ("database.dump", "archive-list.txt", "SHA256SUMS"):
                require(archive / name, stat.S_IFREG | 0o600, owner)
            expected = digest(archive / "database.dump") + "  database.dump\n"
            with (archive / "SHA256SUMS").open("rb") as manifest:
                if manifest.read(len(expected) + 1) != expected.encode("ascii"):
                    raise ValueError("invalid manifest or corrupt dump")
        return len(archives), archives[-1].name


def main():
    if os.geteuid() != 0:
        sys.exit("Root required for the protected archive directory")
    try:
        count, latest = audit(Path("/var/backups/labmanager/database"))
        print("Verified archives:", count, "latest:", latest)
        for name, expected in BASELINE.items():
            path = Path("/usr/local/sbin") / ("labmanager-" + name)
            require(path, stat.S_IFREG | 0o750, (0, 0))
            if digest(path) != expected:
                sys.exit("Baseline mismatch: " + name)
        print("Installed scripts match 46ccefd")
    except BlockingIOError:
        sys.exit("Backup lock busy. Retry outside the backup window.")
    except OSError as error:
        sys.exit(f"Filesystem error {error.errno}")
    except ValueError as error:
        sys.exit(str(error))


if __name__ == "__main__":
    main()
