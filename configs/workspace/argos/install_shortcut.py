#!/usr/bin/python3
"""Register the GNOME keyboard shortcut that opens the Clockify form."""
from pathlib import Path
import shlex
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'rofi'))
from workspaces import install_shortcut  # noqa: E402

PLUGIN = Path(__file__).resolve().with_name('clockify.r.30s+.sh')

if __name__ == '__main__':
    try:
        install_shortcut('Clockify form', f'{shlex.quote(str(PLUGIN))} --open-form',
                         '<Primary><Shift><Alt>t', 'dotfiles-clockify-form')
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f'Clockify shortcut: {error}', file=sys.stderr)
        sys.exit(1)
