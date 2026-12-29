#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["pypdf", "rmdocs==3.5.3", "rmscene==0.8.0"]
#
# [tool.uv]
# exclude-newer = "2026-12-01T00:00:00Z"
# ///
"""Convert the handwriting in a .rmdoc archive to a PDF.

rmdocs draws the pages. This script corrects its highlighter, and it reads the
archive itself, so that document names in it cannot select the output path.
"""

import argparse
import json
import logging
import re
import sys
import tempfile
import zipfile
from pathlib import Path

from pypdf import PdfReader
from rmdocs.compile.brush import RM_PALETTE, Highlighter
from rmdocs.export import export
from rmdocs.io import LocalPath
from rmdocs.parse import PageVersion, list_files
from rmscene.scene_items import PenColor

UUID = r"[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}"
MEMBER = re.compile(rf"({UUID})(?:\.(?:content|metadata|pdf)|/{UUID}\.rm)")


class NotesError(Exception):
    """A problem that the user can understand and solve."""


def highlighter_color(self, *_):
    """Use a transparent colour: rmdocs hides the text below the marker."""
    red, green, blue = self.base_color[:3]
    return f"rgba({red}, {green}, {blue}, 0.5)"


def extract(archive: Path, folder: Path) -> str:
    """Extract the known files and return the document identifier."""
    with zipfile.ZipFile(archive) as source:
        names = [name for name in source.namelist() if MEMBER.fullmatch(name)]
        ids = {MEMBER.fullmatch(name).group(1) for name in names}
        if len(ids) != 1:
            raise NotesError("not a reMarkable document archive")
        for name in names:
            source.extract(name, folder)
    return ids.pop()


def complete_content(folder: Path, uuid: str) -> None:
    """Add the page list if the tablet has not written it yet."""
    path = folder / f"{uuid}.content"
    content = json.loads(path.read_text())
    if content.get("pages") or content.get("cPages", {}).get("pages"):
        return
    strokes = list((folder / uuid).glob("*.rm"))
    background = folder / f"{uuid}.pdf"
    pages = 1
    if background.exists():
        pages = len(PdfReader(background).pages)
    if len(strokes) != 1 or pages != 1:
        raise NotesError(
            "the tablet has not saved the page list yet; "
            "close the document on the tablet and sync again"
        )
    content["formatVersion"] = 2
    content["cPages"] = {"pages": [{"id": strokes[0].stem, "redir": {"value": 0}}]}
    path.write_text(json.dumps(content))


def convert(archive: Path, output: Path) -> None:
    Highlighter.get_segment_color = highlighter_color
    Highlighter.get_segment_opacity = lambda *_: 1
    RM_PALETTE[PenColor.PINK] = (255, 85, 207)
    with tempfile.TemporaryDirectory(prefix="remarkable-sync-") as name:
        folder = Path(name)
        uuid = extract(archive, folder)
        complete_content(folder, uuid)
        document = list_files(LocalPath(folder)).get(uuid)
        if document is None:
            raise NotesError("the document format is not supported")
        old = [p for p in document.pages if p.version not in (None, PageVersion.V6)]
        if old:
            raise NotesError(
                f"{len(old)} page(s) use an old format; "
                "draw and remove a stroke on each page to update it"
            )
        export(output, document)
    if not output.exists():
        raise NotesError("the document has no pages")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--input", type=Path, required=True, help="the .rmdoc archive")
    parser.add_argument("--output", type=Path, required=True, help="the PDF to write")
    parser.add_argument("--verbose", action="store_true", help="show converter messages")
    arguments = parser.parse_args()
    logging.basicConfig(level=logging.INFO if arguments.verbose else logging.ERROR)
    logging.getLogger("rmscene").setLevel(logging.CRITICAL)
    try:
        convert(arguments.input, arguments.output)
    except (NotesError, OSError, ValueError, zipfile.BadZipFile) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
