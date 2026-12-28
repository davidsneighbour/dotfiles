#!/usr/bin/python3
"""Register the GNOME keyboard shortcut for Gradia screenshots."""
import argparse
import ast
from pathlib import Path
import shutil
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'rofi'))
from workspaces import BASE, CUSTOM, SCHEMA, gsettings, install_shortcut  # noqa: E402

APP_ID = 'be.alexandervanhee.gradia'
NAME = 'Gradia screenshot'
COMMAND = f'flatpak run --user {APP_ID} --screenshot=INTERACTIVE'
BINDING = '<Primary>Print'
SLUG = 'dotfiles-gradia'


def register():
    install_shortcut(NAME, COMMAND, BINDING, SLUG)
    path = BASE + SLUG + '/'
    paths = ast.literal_eval(gsettings('get', SCHEMA, 'custom-keybindings').removeprefix('@as '))
    if paths.count(path) != 1:
        raise RuntimeError('GNOME did not save the shortcut path')
    schema = f'{CUSTOM}:{path}'
    for key, expected in [('name', NAME), ('command', COMMAND), ('binding', BINDING)]:
        if ast.literal_eval(gsettings('get', schema, key)) != expected:
            raise RuntimeError(f'GNOME did not save the shortcut {key}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--if-installed', action='store_true', help='Skip if the user Flatpak is not installed')
    args = parser.parse_args()
    if args.if_installed:
        if not shutil.which('flatpak'):
            return 0
        apps = subprocess.run(['flatpak', 'list', '--user', '--app', '--columns=application'],
                              check=True, text=True, capture_output=True).stdout.splitlines()
        if APP_ID not in apps:
            return 0
    register()
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f'Gradia shortcut: {error}', file=sys.stderr)
        sys.exit(1)
