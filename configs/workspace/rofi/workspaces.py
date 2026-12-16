#!/usr/bin/python3
"""Choose a local project or VS Code workspace."""
import argparse
import ast
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

SCHEMA = 'org.gnome.settings-daemon.plugins.media-keys'
CUSTOM = SCHEMA + '.custom-keybinding'
BASE = '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/'
RECENT_LIMIT = 20


def history_path():
    return Path(os.environ.get('XDG_STATE_HOME') or Path.home() / '.local/state') / 'dotfiles/workspaces-recent.json'


def load_recent(path):
    try:
        recent = json.loads(path.read_text(encoding='utf-8'))
        if not isinstance(recent, list) or not all(isinstance(item, str) for item in recent):
            raise ValueError('Expected a list of project paths')
        return list(dict.fromkeys(recent))[:RECENT_LIMIT]
    except FileNotFoundError:
        return []
    except (OSError, ValueError) as error:
        print(f'Workspace picker: Could not read recent projects: {error}', file=sys.stderr)
        return []


def recent_first(entries, recent):
    ranks = {target: index for index, target in enumerate(recent)}
    return sorted(entries, key=lambda item: (ranks.get(str(item[1]), len(ranks)), item[0].casefold()))


def save_recent(path, target, recent):
    temporary = None
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        updated = list(dict.fromkeys([str(target), *recent]))[:RECENT_LIMIT]
        with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', dir=path.parent, delete=False) as stream:
            temporary = Path(stream.name)
            json.dump(updated, stream)
            stream.write('\n')
        temporary.replace(path)
    except OSError as error:
        print(f'Workspace picker: Could not save recent projects: {error}', file=sys.stderr)
    finally:
        if temporary is not None:
            temporary.unlink(missing_ok=True)


def gsettings(*args):
    return subprocess.run(['gsettings', *args], check=True, text=True, capture_output=True).stdout.strip()


def install_shortcut(name="VS Code workspaces", command=None, binding="<Primary><Shift>w", slug="dotfiles-vscode-workspaces"):
    value = gsettings('get', SCHEMA, 'custom-keybindings')
    paths = ast.literal_eval(value.removeprefix('@as '))
    command = command or str(Path(__file__).resolve())
    for path in paths:
        schema = f'{CUSTOM}:{path}'
        existing = ast.literal_eval(gsettings('get', schema, 'binding'))
        old_command = ast.literal_eval(gsettings('get', schema, 'command'))
        normalised = existing.lower().replace('<control>', '<primary>')
        modifiers = lambda value: sorted(value.replace('<control>', '<primary>').replace('>', '').split('<'))
        if modifiers(normalised) == modifiers(binding.lower()) and old_command != command:
            raise RuntimeError(f'{binding} is already assigned to another custom shortcut')
    path = BASE + slug + '/'
    schema = f'{CUSTOM}:{path}'
    for key, value in [('name', name), ('command', command), ('binding', binding)]:
        gsettings('set', schema, key, value)
    if path not in paths:
        paths.append(path)
        gsettings('set', SCHEMA, 'custom-keybindings', str(paths))


def projects(home):
    result = []
    for host in ('github.com', 'gitlab.com'):
        root = home / host
        if not root.is_dir():
            continue
        for owner in sorted(root.iterdir()):
            if not owner.is_dir():
                continue
            for project in sorted(owner.iterdir()):
                if not project.is_dir() or project.name.startswith('.'):
                    continue
                workspaces = sorted(project.glob('*.code-workspace'))
                target = workspaces[0] if workspaces else project
                result.append((f'{project.name}  ({host}/{owner.name})', target))
    return sorted(result, key=lambda item: item[0].casefold())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--install-shortcut', action='store_true', help='Register the GNOME keyboard shortcut')
    args = parser.parse_args()
    if args.install_shortcut:
        install_shortcut()
        return 0
    path = history_path()
    recent = load_recent(path)
    entries = recent_first(projects(Path.home()), recent)
    if not entries:
        raise RuntimeError('No projects found in ~/github.com or ~/gitlab.com')
    theme = Path(__file__).resolve().with_name('theme.rasi')
    result = subprocess.run(['rofi', '-x11', '-normal-window', '-steal-focus', '-click-to-exit', '-hover-select', '-me-select-entry', '', '-me-accept-entry', 'MousePrimary', '-theme', str(theme), '-dmenu', '-i', '-no-sort', '-format', 'i', '-p', 'Select project'], input='\n'.join(label for label, _ in entries) + '\n', text=True, capture_output=True)
    if result.returncode == 1:
        return 0
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or 'Rofi failed')
    index = int(result.stdout.strip())
    if not 0 <= index < len(entries):
        raise RuntimeError('Rofi returned an invalid selection')
    subprocess.Popen(['code', '--new-window', str(entries[index][1])], start_new_session=True)
    save_recent(path, entries[index][1], recent)
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f'Workspace picker: {error}', file=sys.stderr)
        sys.exit(1)
