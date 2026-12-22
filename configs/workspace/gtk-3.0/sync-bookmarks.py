"""Keep the editable GTK bookmarks file local and save a repository copy."""

import argparse
import fcntl
import os
from pathlib import Path
import sys
import tempfile


def atomic_copy(destination, content, mode):
    destination.parent.mkdir(parents=True, exist_ok=True)
    descriptor, temporary = tempfile.mkstemp(
        prefix=f".{destination.name}.", dir=destination.parent
    )
    try:
        with os.fdopen(descriptor, "wb") as output:
            output.write(content)
            output.flush()
            os.fsync(output.fileno())
            os.fchmod(output.fileno(), mode)
        os.replace(temporary, destination)
    finally:
        Path(temporary).unlink(missing_ok=True)


def sync_bookmarks(live, saved):
    # The desktop owns the live file, including intentional empty contents.
    # Read it before replacing an old managed symlink.
    if live.is_symlink() or live.exists():
        content = live.read_bytes()
    else:
        content = saved.read_bytes()
        atomic_copy(live, content, 0o600)
        print("Restored missing GTK bookmarks from the repository copy.", file=sys.stderr)

    if live.is_symlink():
        atomic_copy(live, content, 0o600)
        print("Converted GTK bookmarks to a local regular file.", file=sys.stderr)

    if not saved.exists() or saved.read_bytes() != content:
        atomic_copy(saved, content, 0o644)
        print("Updated the repository copy of GTK bookmarks.", file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="preserve local bookmarks and refresh the repository copy")
    parser.add_argument("--verbose", action="store_true", help="report completion even if bookmarks are unchanged")
    args = parser.parse_args()
    if not args.apply:
        parser.print_help()
        return 0

    config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    cache = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
    lock = cache / "dotfiles" / "gtk-bookmarks.lock"
    try:
        lock.parent.mkdir(parents=True, exist_ok=True)
        with lock.open("a") as handle:
            fcntl.flock(handle, fcntl.LOCK_EX)
            sync_bookmarks(config / "gtk-3.0" / "bookmarks", Path(__file__).with_name("bookmarks"))
        if args.verbose:
            print("GTK bookmarks and the repository copy are current.", file=sys.stderr)
    except OSError as error:
        print(f"Cannot copy GTK bookmarks: {error}. Check the paths and permissions, then run dotfiles again.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
