"""Test registration without changing GNOME settings."""
import ast
import unittest
from unittest.mock import patch

import install_shortcut as gradia
import workspaces


class ShortcutTest(unittest.TestCase):
    def setUp(self):
        self.other = gradia.BASE + 'other/'
        self.path = gradia.BASE + gradia.SLUG + '/'
        self.settings = {
            (gradia.SCHEMA, 'custom-keybindings'): [self.other],
            (f'{gradia.CUSTOM}:{self.other}', 'binding'): '<Primary>F9',
            (f'{gradia.CUSTOM}:{self.other}', 'command'): 'another-app',
        }
        self.addCleanup(patch.stopall)
        patch.object(workspaces, 'gsettings', self.gsettings).start()
        patch.object(gradia, 'gsettings', self.gsettings).start()

    def gsettings(self, action, schema, key, value=None):
        if action == 'get':
            return repr(self.settings[schema, key])
        self.settings[schema, key] = ast.literal_eval(value) if key == 'custom-keybindings' else value
        return ''

    def test_register_twice_preserves_other_shortcut(self):
        gradia.register()
        gradia.register()
        self.assertEqual(self.settings[gradia.SCHEMA, 'custom-keybindings'], [self.other, self.path])
        self.assertEqual(self.settings[f'{gradia.CUSTOM}:{self.path}', 'binding'], gradia.BINDING)
        self.assertEqual(self.settings[f'{gradia.CUSTOM}:{self.path}', 'command'], gradia.COMMAND)

    def test_conflict_is_not_overwritten(self):
        self.settings[f'{gradia.CUSTOM}:{self.other}', 'binding'] = '<Control>Print'
        with self.assertRaisesRegex(RuntimeError, 'already assigned'):
            gradia.register()
        self.assertEqual(self.settings[gradia.SCHEMA, 'custom-keybindings'], [self.other])

    def test_unpersisted_path_fails(self):
        with patch.object(gradia, 'install_shortcut'):
            with self.assertRaisesRegex(RuntimeError, 'did not save'):
                gradia.register()


if __name__ == '__main__':
    unittest.main()
