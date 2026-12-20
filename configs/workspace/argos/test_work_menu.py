"""Work menu launcher checks with isolated desktop and service commands."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

PLUGIN = Path(__file__).with_name('clockify.r.30s+.sh')

MOCK = '''#!/usr/bin/python3
import os
from pathlib import Path
import sys

root = Path(os.environ['WORK_MENU_TEST'])
command = Path(sys.argv[0]).name
mode = os.environ.get('WORK_MENU_MODE', 'cold')
ready = root / 'ready'
if command == 'node':
    if sys.argv[1] == '-e':
        print('healthy\\tNo timer running')
    else:
        print('{"data":{"state":"healthy"}}')
elif command == 'curl':
    if not ready.exists():
        sys.exit(22)
    url = sys.argv[-1]
    if url.endswith('/health'):
        print('{"status":"ok"}')
    elif url.endswith('/api/status'):
        print('{"status":"syncing"}')
    else:
        print('<!doctype html><html></html>')
elif command == 'systemctl':
    sys.exit(0 if ready.exists() else 3)
elif command == 'systemd-run':
    with (root / 'starts').open('a') as output:
        output.write('start\\n')
    if mode == 'launch-error':
        print('Simulated service launch error', file=sys.stderr)
        sys.exit(1)
    if mode != 'early-exit':
        ready.touch()
elif command == 'xdg-open':
    with (root / 'opens').open('a') as output:
        output.write(sys.argv[1] + '\\n')
elif command == 'notify-send':
    (root / 'notification').write_text(' '.join(sys.argv[1:]))
'''


class WorkMenuTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        commands = self.root / 'bin'
        commands.mkdir()
        for name in ['curl', 'systemctl', 'systemd-run', 'xdg-open', 'notify-send', 'node']:
            path = commands / name
            path.write_text(MOCK)
            path.chmod(0o755)
        self.env = dict(os.environ, WORK_MENU_TEST=str(self.root),
                        XDG_RUNTIME_DIR=str(self.root), DNB_LOG_DIR=str(self.root / 'logs'),
                        PATH=f'{commands}:{os.environ["PATH"]}')

    def launch(self, mode='cold'):
        return subprocess.run(['bash', str(PLUGIN), '--open-tasks'],
                              env=dict(self.env, WORK_MENU_MODE=mode),
                              capture_output=True, text=True, timeout=15)

    def test_menu_has_sparkles_and_flat_headings(self):
        result = subprocess.run(['bash', str(PLUGIN)], env=self.env,
                                capture_output=True, text=True, timeout=15)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(result.stdout.startswith('\ue412 | font=lucide'))
        lines = result.stdout.splitlines()
        self.assertIn('<b>Clockify</b>', lines)
        self.assertIn('<b>Tasks</b>', lines)
        self.assertLess(lines.index('<b>Clockify</b>'), lines.index('<b>Tasks</b>'))
        self.assertEqual(sum(line.startswith('Track time |') for line in lines), 1)
        self.assertEqual(sum(line.startswith('Open Tasks |') for line in lines), 1)
        self.assertFalse(any(line.startswith('--') and line != '---' for line in lines))

    def test_ready_server_opens_without_starting(self):
        (self.root / 'ready').touch()
        result = self.launch()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse((self.root / 'starts').exists())
        self.assertEqual((self.root / 'opens').read_text(), 'http://127.0.0.1:3070/\n')

    def test_concurrent_clicks_start_one_server(self):
        processes = [subprocess.Popen(['bash', str(PLUGIN), '--open-tasks'],
                                      env=self.env, stdout=subprocess.PIPE,
                                      stderr=subprocess.PIPE, text=True) for _ in range(2)]
        for process in processes:
            _, error = process.communicate(timeout=15)
            self.assertEqual(process.returncode, 0, error)
        self.assertEqual((self.root / 'starts').read_text(), 'start\n')
        self.assertEqual(len((self.root / 'opens').read_text().splitlines()), 2)

    def test_failed_launch_notifies_without_opening_browser(self):
        result = self.launch('launch-error')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('could not start', (self.root / 'notification').read_text())
        self.assertFalse((self.root / 'opens').exists())

    def test_early_exit_notifies_and_next_click_retries(self):
        result = self.launch('early-exit')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('stopped during startup', (self.root / 'notification').read_text())
        self.assertFalse((self.root / 'opens').exists())
        retry = self.launch()
        self.assertEqual(retry.returncode, 0, retry.stderr)
        self.assertEqual((self.root / 'starts').read_text(), 'start\nstart\n')


if __name__ == '__main__':
    unittest.main()
