"""Keep the editable GTK bookmarks file local and save a repository copy."""

import argparse
from datetime import date
import fcntl
import os
from pathlib import Path
import sys
import tempfile


def accounting_folder(home, today):
    # Folder names use English month names regardless of the desktop locale.
    months = (
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December",
    )
    return (
        home / "GoogleDrive/pkollitsch/Drive/Accounting/Accountant Share"
        / str(today.year) / f"{today.month:02d}-{months[today.month - 1]}"
    )


def update_accounting_bookmark(content, target):
    bookmark = f"{target.as_uri()} Accounting\n".encode()
    lines = []
    found = False
    for line in content.splitlines(keepends=True):
        if line.rstrip(b"\r\n").partition(b" ")[2] == b"Accounting":
            if not found:
                lines.append(bookmark)
            found = True
        else:
            lines.append(line)
    if not found:
        if lines and not lines[-1].endswith(b"\n"):
            lines[-1] += b"\n"
        lines.append(bookmark)
    return b"".join(lines)


def remove_duplicate_bookmarks(content):
    # Cryptomator appends its bookmark at each unlock without checking for an
    # existing one. Keep the first of each identical line and its position.
    seen = set()
    lines = []
    for line in content.splitlines(keepends=True):
        bookmark = line.rstrip(b"\r\n")
        if bookmark and bookmark in seen:
            continue
        seen.add(bookmark)
        lines.append(line)
    return b"".join(lines)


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


def sync_bookmarks(live, saved, accounting=None):
    # The desktop owns the live file, including intentional empty contents.
    # Read it before replacing an old managed symlink.
    was_symlink = live.is_symlink()
    exists = was_symlink or live.exists()
    if exists:
        content = live.read_bytes()
    else:
        content = saved.read_bytes()
        print("Restored missing GTK bookmarks from the repository copy.", file=sys.stderr)

    original = content
    content = remove_duplicate_bookmarks(content)
    deduplicated = content
    if accounting is not None:
        content = update_accounting_bookmark(content, accounting)
    if was_symlink or not exists or content != original:
        mode = live.stat().st_mode & 0o777 if exists and not was_symlink else 0o600
        atomic_copy(live, content, mode)
    if deduplicated != original:
        print("Removed duplicate GTK bookmarks.", file=sys.stderr)
    if content != deduplicated:
        print(f"Updated Accounting bookmark to {accounting}.", file=sys.stderr)
    if was_symlink:
        print("Converted GTK bookmarks to a local regular file.", file=sys.stderr)

    if not saved.exists() or saved.read_bytes() != content:
        atomic_copy(saved, content, 0o644)
        print("Updated the repository copy of GTK bookmarks.", file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="update the current Accounting bookmark, remove duplicates, preserve local bookmarks, and refresh the repository copy")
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
            sync_bookmarks(
                config / "gtk-3.0" / "bookmarks",
                Path(__file__).with_name("bookmarks"),
                accounting_folder(Path.home(), date.today()),
            )
        if args.verbose:
            print("GTK bookmarks and the repository copy are current.", file=sys.stderr)
    except OSError as error:
        print(f"Cannot copy GTK bookmarks: {error}. Check the paths and permissions, then run dotfiles again.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
