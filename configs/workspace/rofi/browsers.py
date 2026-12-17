#!/usr/bin/python3
"""Choose an existing Google Chrome profile."""
import argparse
import html
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

from workspaces import install_shortcut


def profiles():
    base = Path(os.environ.get('XDG_CONFIG_HOME', Path.home() / '.config')) / 'google-chrome'
    with (base / 'Local State').open(encoding='utf-8') as stream:
        state = json.load(stream)
    cache = state.get('profile', {}).get('info_cache', {})
    order = state.get('profile', {}).get('profiles_order', [])
    names = list(dict.fromkeys([*order, *cache]))
    return by_number([(folder, cache[folder].get('name', folder)) for folder in names
                      if folder in cache and Path(folder).name == folder and (base / folder).is_dir()])


def by_number(entries):
    """Sort profiles by the number at the start of their name; unnumbered ones follow in Chrome's order."""
    def key(entry):
        match = re.match(r'\s*(\d+)', entry[1])
        return (0, int(match.group(1))) if match else (1, 0)
    return sorted(entries, key=key)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--install-shortcut', action='store_true', help='Register the GNOME keyboard shortcut')
    args = parser.parse_args()
    if args.install_shortcut:
        install_shortcut('Chrome profiles', str(Path(__file__).resolve()), '<Primary><Shift><Alt>b', 'dotfiles-chrome-profiles')
        return 0
    entries = profiles()
    if not entries:
        raise RuntimeError('No existing Chrome profiles found')
    chrome = shutil.which('google-chrome-stable') or shutil.which('google-chrome')
    if not chrome:
        raise RuntimeError('Google Chrome is not installed')
    theme = Path(__file__).resolve().with_name('theme.rasi')
    keys = '1234567890'
    rows = [f"<b>{keys[i] if i < len(keys) else '•'}</b>  {html.escape(name)}" for i, (_, name) in enumerate(entries)]
    argv = ['rofi', '-x11', '-normal-window', '-steal-focus', '-click-to-exit', '-hover-select', '-me-select-entry', '', '-me-accept-entry', 'MousePrimary', '-theme', str(theme), '-dmenu', '-i', '-no-custom', '-markup-rows', '-format', 'i', '-p', 'Chrome profile']
    for index, key in enumerate(keys):
        argv.extend([f'-kb-select-{index + 1}', key])
    result = subprocess.run(argv, input='\n'.join(rows) + '\n', text=True, capture_output=True)
    if result.returncode == 1:
        return 0
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or 'Rofi failed')
    index = int(result.stdout.strip())
    if not 0 <= index < len(entries):
        raise RuntimeError('Rofi returned an invalid selection')
    subprocess.Popen([chrome, f'--profile-directory={entries[index][0]}', '--new-window'], start_new_session=True)
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f'Browser picker: {error}', file=sys.stderr)
        sys.exit(1)
