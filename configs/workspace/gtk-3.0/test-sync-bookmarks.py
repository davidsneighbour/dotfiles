"""Regression checks for local GTK bookmark ownership."""

import importlib.util
from datetime import date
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

    def test_accounting_month_and_year_rollover(self):
        home = Path("/home/patrick")
        base = home / "GoogleDrive/pkollitsch/Drive/Accounting/Accountant Share"
        self.assertEqual(module.accounting_folder(home, date(2026, 12, 22)), base / "2026/12-December")
        self.assertEqual(module.accounting_folder(home, date(2027, 1, 1)), base / "2027/01-January")

    def test_accounting_replaces_old_and_duplicate_bookmarks(self):
        self.live.write_bytes(b"file:///github GitHub\nfile:///old Accounting\nfile:///gitlab GitLab\nfile:///duplicate Accounting\n")
        target = module.accounting_folder(Path("/home/patrick"), date(2027, 1, 1))
        module.sync_bookmarks(self.live, self.saved, target)
        expected = (
            b"file:///github GitHub\n"
            b"file:///home/patrick/GoogleDrive/pkollitsch/Drive/Accounting/Accountant%20Share/2027/01-January Accounting\n"
            b"file:///gitlab GitLab\n"
        )
        self.assertEqual(self.live.read_bytes(), expected)
        self.assertEqual(self.saved.read_bytes(), expected)
        first_stat = self.live.stat()
        module.sync_bookmarks(self.live, self.saved, target)
        self.assertEqual(self.live.stat().st_mtime_ns, first_stat.st_mtime_ns)

    def test_identical_bookmarks_are_reduced_to_the_first(self):
        # Cryptomator writes no newline after the last bookmark.
        self.live.write_bytes(b"file:///vault protected\nfile:///github GitHub\nfile:///vault protected\nfile:///vault other\nfile:///vault protected")
        module.sync_bookmarks(self.live, self.saved)
        expected = b"file:///vault protected\nfile:///github GitHub\nfile:///vault other\n"
        self.assertEqual(self.live.read_bytes(), expected)
        self.assertEqual(self.saved.read_bytes(), expected)

    def test_accounting_is_recreated_after_removal(self):
        target = module.accounting_folder(Path("/home/patrick"), date(2026, 12, 22))
        self.live.write_bytes(b"file:///github GitHub")
        module.sync_bookmarks(self.live, self.saved, target)
        self.assertTrue(self.live.read_bytes().startswith(b"file:///github GitHub\n"))
        self.live.write_bytes(b"")
        module.sync_bookmarks(self.live, self.saved, target)
        self.assertEqual(self.live.read_bytes(), f"{target.as_uri()} Accounting\n".encode())


if __name__ == "__main__":
    unittest.main()
