"""Regression tests for project picker history (no desktop required)."""
import contextlib
import io
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import workspaces


class RecentProjectsTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.path = Path(self.directory.name) / 'state/recent.json'
        self.entries = [('Alpha', Path('/alpha')), ('Beta', Path('/beta')), ('Zulu', Path('/zulu'))]

    def test_recent_first_with_alphabetical_remainder_and_missing_projects(self):
        ordered = workspaces.recent_first(self.entries, ['/missing', '/zulu', '/beta'])
        self.assertEqual([label for label, _ in ordered], ['Zulu', 'Beta', 'Alpha'])
        self.assertEqual(workspaces.recent_first(self.entries[::-1], []), self.entries)

    def test_history_persists_promotes_deduplicates_and_limits(self):
        recent = [f'/project-{index}' for index in range(30)]
        workspaces.save_recent(self.path, Path('/project-5'), recent)
        loaded = workspaces.load_recent(self.path)
        self.assertEqual(loaded[0], '/project-5')
        self.assertEqual(len(loaded), workspaces.RECENT_LIMIT)
        self.assertEqual(len(set(loaded)), len(loaded))
        self.assertEqual(loaded[1], '/project-0')
        self.assertEqual(list(self.path.parent.iterdir()), [self.path])

    def test_missing_or_invalid_history_does_not_block_picker(self):
        self.assertEqual(workspaces.load_recent(self.path), [])
        self.path.parent.mkdir()
        for contents in ('{', '{}', '[1]', '["/alpha", null]'):
            with self.subTest(contents=contents):
                self.path.write_text(contents)
                with contextlib.redirect_stderr(io.StringIO()) as output:
                    self.assertEqual(workspaces.load_recent(self.path), [])
                self.assertIn('Could not read recent projects', output.getvalue())

    def test_state_home(self):
        with patch.dict(os.environ, {'XDG_STATE_HOME': self.directory.name}):
            self.assertEqual(workspaces.history_path(), Path(self.directory.name) / 'dotfiles/workspaces-recent.json')

    def test_selection_uses_display_order_and_cancel_preserves_history(self):
        workspaces.save_recent(self.path, Path('/zulu'), [])
        with patch.object(workspaces, 'history_path', return_value=self.path), \
                patch.object(workspaces, 'projects', return_value=self.entries), \
                patch('sys.argv', ['workspaces.py']), \
                patch.object(workspaces.subprocess, 'run') as run, \
                patch.object(workspaces.subprocess, 'Popen') as launch:
            run.return_value = subprocess.CompletedProcess([], 0, '1\n', '')
            self.assertEqual(workspaces.main(), 0)
            self.assertEqual(run.call_args.kwargs['input'], 'Zulu\nAlpha\nBeta\n')
            self.assertIn('-no-sort', run.call_args.args[0])
            launch.assert_called_once_with(['code', '--new-window', '/alpha'], start_new_session=True)
            self.assertEqual(workspaces.load_recent(self.path), ['/alpha', '/zulu'])
            before = self.path.read_bytes()
            launch.reset_mock()
            run.return_value = subprocess.CompletedProcess([], 1, '', '')
            self.assertEqual(workspaces.main(), 0)
            launch.assert_not_called()
            self.assertEqual(self.path.read_bytes(), before)

    def test_failed_launch_does_not_record_selection(self):
        with patch.object(workspaces, 'history_path', return_value=self.path), \
                patch.object(workspaces, 'projects', return_value=self.entries), \
                patch('sys.argv', ['workspaces.py']), \
                patch.object(workspaces.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, '0\n', '')), \
                patch.object(workspaces.subprocess, 'Popen', side_effect=FileNotFoundError('code')):
            with self.assertRaises(FileNotFoundError):
                workspaces.main()
            self.assertFalse(self.path.exists())

    def test_unwritable_history_warns(self):
        self.path.parent.parent.joinpath('state').write_text('blocked')
        with contextlib.redirect_stderr(io.StringIO()) as output:
            workspaces.save_recent(self.path, Path('/alpha'), [])
        self.assertIn('Could not save recent projects', output.getvalue())


if __name__ == '__main__':
    unittest.main()
