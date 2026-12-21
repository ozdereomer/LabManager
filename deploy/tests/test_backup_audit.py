import fcntl
import hashlib
import os
import runpy
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

audit = runpy.run_path(str(Path(__file__).parents[1] / "scripts/audit-backups.py"))["audit"]


class ArchiveChecks(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.owner = (os.getuid(), os.getgid())
        self.lock = self.root / ".backup.lock"
        self.lock.touch()
        self.archive = self.root / "labmanager-20261221T000000Z"
        self.archive.mkdir(mode=0o700)
        self.dump = self.archive / "database.dump"
        self.dump.write_bytes(b"synthetic")
        self.manifest = self.archive / "SHA256SUMS"
        self.manifest.write_text(hashlib.sha256(b"synthetic").hexdigest() + "  database.dump\n")
        (self.archive / "archive-list.txt").write_text("table")
        for path in self.archive.iterdir():
            path.chmod(0o600)

    def test_valid(self):
        self.assertEqual(audit(self.root, self.owner), (1, self.archive.name))

    def test_corruption(self):
        self.dump.write_bytes(b"changed")
        self.assertRaises(ValueError, audit, self.root, self.owner)

    def test_extra_target(self):
        with self.manifest.open("a") as stream:
            stream.write("0" * 64 + "  ../other\n")
        self.assertRaises(ValueError, audit, self.root, self.owner)

    def test_symlink(self):
        self.dump.unlink()
        self.dump.symlink_to(self.manifest)
        self.assertRaises(ValueError, audit, self.root, self.owner)

    def test_overpermissive(self):
        self.dump.chmod(0o640)
        self.assertRaises(ValueError, audit, self.root, self.owner)

    def test_busy(self):
        with self.lock.open("rb") as stream:
            fcntl.flock(stream, fcntl.LOCK_EX)
            self.assertRaises(BlockingIOError, audit, self.root, self.owner)
