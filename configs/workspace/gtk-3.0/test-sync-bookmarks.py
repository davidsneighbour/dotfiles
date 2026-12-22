"""Regression checks for local GTK bookmark ownership."""

import importlib.util
from pathlib import Path
import tempfile
import unittest


spec = importlib.util.spec_from_file_location(
    "sync_bookmarks", Path(__file__).with_name("sync-bookmarks.py")
)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class BookmarkTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        root = Path(self.temporary.name)
        self.live = root / "local" / "bookmarks"
        self.live.parent.mkdir()
        self.saved = root / "saved"
        self.saved.write_bytes(b"Documents\n")

    def test_local_additions_survive_repeated_runs(self):
        self.live.write_bytes(b"Documents\nGitHub\nGitLab\n")
        module.sync_bookmarks(self.live, self.saved)
        first_stat = self.saved.stat()
        module.sync_bookmarks(self.live, self.saved)
        self.assertEqual(self.live.read_bytes(), b"Documents\nGitHub\nGitLab\n")
        self.assertEqual(self.saved.read_bytes(), self.live.read_bytes())
        self.assertFalse(self.live.is_symlink())
        self.assertEqual(self.saved.stat().st_mtime_ns, first_stat.st_mtime_ns)

    def test_missing_local_file_is_restored(self):
        module.sync_bookmarks(self.live, self.saved)
        self.assertEqual(self.live.read_bytes(), self.saved.read_bytes())
        self.assertFalse(self.live.is_symlink())

    def test_managed_symlink_becomes_regular_file(self):
        self.live.symlink_to(self.saved)
        module.sync_bookmarks(self.live, self.saved)
        self.assertFalse(self.live.is_symlink())
        self.assertEqual(self.live.read_bytes(), b"Documents\n")

    def test_other_symlink_contents_are_preserved(self):
        target = self.live.parent / "other"
        target.write_bytes(b"GitHub\n")
        self.live.symlink_to(target)
        module.sync_bookmarks(self.live, self.saved)
        self.assertEqual(self.live.read_bytes(), b"GitHub\n")
        self.assertEqual(self.saved.read_bytes(), b"GitHub\n")
        self.assertEqual(target.read_bytes(), b"GitHub\n")

    def test_empty_local_file_preserves_removals(self):
        self.live.touch()
        module.sync_bookmarks(self.live, self.saved)
        self.assertEqual(self.saved.read_bytes(), b"")

    def test_dangling_symlink_fails_without_replacing_snapshot(self):
        self.live.symlink_to(self.live.parent / "missing")
        with self.assertRaises(FileNotFoundError):
            module.sync_bookmarks(self.live, self.saved)
        self.assertTrue(self.live.is_symlink())
        self.assertEqual(self.saved.read_bytes(), b"Documents\n")

    def test_desktop_replacement_is_copied_back(self):
        self.live.write_bytes(b"Documents\n")
        module.sync_bookmarks(self.live, self.saved)
        replacement = self.live.with_name("replacement")
        replacement.write_bytes(b"GitHub\n")
        replacement.replace(self.live)
        module.sync_bookmarks(self.live, self.saved)
        self.assertEqual(self.saved.read_bytes(), b"GitHub\n")


if __name__ == "__main__":
    unittest.main()
