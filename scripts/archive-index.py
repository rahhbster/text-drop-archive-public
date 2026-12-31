#!/usr/bin/env python3
"""Search an archive, or write a table of its files. For the owner. Optional.

Usage:
  python3 scripts/archive-index.py search <folder> <word> [more words]
  python3 scripts/archive-index.py table <folder> <table-file>

search   Shows the notes with these words, best match first. It reads the files,
         builds a search table in memory (SQLite FTS5, part of Python) and
         forgets it. So there is no database file to sync, leak or go out of
         date. If no note has every word, it shows notes with some of them.
         Leaves out old copies in retired/ unless you add --retired. See also
         --author and --limit.

table    Writes one line for each file, with a tab between columns, to a file
         outside the archive. Open it in a spreadsheet. Delete it at any time
         and make it again. Columns:
           file        the name
           kind        protocol, aboutme, drop, log, retired or other
           author      who the name says wrote it. A claim, not proof.
           date        the time in the name
           bytes       the size
           sha256      a fingerprint of the content
           src         how many lines have a "src:"
           unverified  how many lines say "unverified"
           to          who it writes to with "@name question:", "check:",
                       "fyi:" or "proposal:" at the start of a line
         A "-" means none. It holds no other text from your notes. File names
         can be private too, so keep the table where only you look.

The files stay the source of truth. This script only reads them. It skips
hidden files and links, and refuses a private drops folder. In a name, a
character that does not print, a %, a " or a first = + - @ is shown as % and two
hex digits, so a name can never run as a formula in a spreadsheet.

Exits 0 if all is well, 1 if a search found nothing or a file could not be
opened, 2 on an error.
"""

import argparse
import hashlib
import os
import re
import sqlite3
import sys
import tempfile

PRIVATE = {"private-protocol.md", ".private-protocol.md.icloud"}  # iCloud leaves the second one
COLUMNS = ["file", "kind", "author", "date", "bytes", "sha256", "src", "unverified", "to"]
DROP = re.compile(r"(?:([A-Za-z0-9][A-Za-z0-9-]*)_)?drop_(\d{4})(\d\d)(\d\d)_(\d\d)(\d\d)(\d\d)\.(?:md|txt)")
LOG = re.compile(r"([A-Za-z0-9][A-Za-z0-9-]*)_log_(\d{4})(\d\d)(\d\d)_(\d\d)(\d\d)\.(?:md|txt)")
ABOUT = re.compile(r"ABOUTME_([A-Za-z0-9][A-Za-z0-9-]*)\.md")
SOURCE = re.compile(r"(?:^|[^A-Za-z])src:")
MESSAGE = re.compile(r"@([A-Za-z0-9][A-Za-z0-9-]{0,39}) (?:question|check|fyi|proposal):")


class Refused(Exception):
    """A reason to stop, in words for the owner."""


def shown(name):
    def code(char):
        return "".join("%%%02X" % byte for byte in os.fsencode(char))

    safe = "".join(c if c.isprintable() and c not in '%"' else code(c) for c in name)
    return code(safe[0]) + safe[1:] if safe[:1] in ("=", "+", "-", "@") else safe


def read_name(path):
    """The kind, author and date that a file name claims."""
    base = os.path.basename(path)
    if path.startswith("retired" + os.sep):
        return "retired", "-", "-"
    if path == "PROTOCOL.md":
        return "protocol", "owner", "-"
    match = ABOUT.fullmatch(base)
    if match:
        return "aboutme", match[1], "-"
    match = DROP.fullmatch(base)
    if match:
        return "drop", match[1] or "owner", "{}-{}-{} {}:{}:{}".format(*match.groups()[1:])
    match = LOG.fullmatch(base)
    if match:
        return "log", match[1], "{}-{}-{} {}:{}".format(*match.groups()[1:])
    return "other", "-", "-"


def to_text(data):
    """The text in a file, or None if it is not text."""
    if data[:2] in (b"\xff\xfe", b"\xfe\xff"):
        return data.decode("utf-16", "replace")
    if b"\0" in data[:8192]:
        return None
    return data.decode("utf-8-sig", "replace")


def is_private(names):
    return any(name.lower() in PRIVATE for name in names)


def open_folder(given):
    folder = os.path.realpath(given)
    if not given or not os.path.isdir(folder):
        raise Refused(f"not a folder: {given}")
    above = folder
    while True:
        try:
            if is_private(os.listdir(above)):
                raise Refused("this is a private drops folder")
        except PermissionError:
            pass  # a folder above the archive that you may not list
        if above == os.path.dirname(above):
            break
        above = os.path.dirname(above)
    # Look at every folder before any file is opened.
    for _, folders, names in os.walk(folder):
        if is_private(names + folders):
            raise Refused("there is a private drops folder inside this one. Move it out first")
    return folder


class Archive:
    def __init__(self, folder):
        self.folder = folder
        self.unread = 0

    def _unread(self, error):
        self.unread += 1
        print("UNREAD " + shown(os.path.relpath(error.filename, self.folder)), file=sys.stderr)

    def files(self, retired=True):
        """Each file as (path in the archive, content)."""
        for top, folders, names in os.walk(self.folder, onerror=self._unread):
            folders[:] = sorted(name for name in folders if not name.startswith("."))
            if top == self.folder and not retired and "retired" in folders:
                folders.remove("retired")
            for name in sorted(names):
                path = os.path.join(top, name)
                if name.startswith(".") and name.endswith(".icloud"):  # not downloaded
                    self._unread(OSError(0, "", path))
                    continue
                if name.startswith(".") or os.path.islink(path) or not os.path.isfile(path):
                    continue
                try:
                    with open(path, "rb") as file:
                        data = file.read()
                except OSError as error:
                    error.filename = path
                    self._unread(error)
                    continue
                yield os.path.relpath(path, self.folder), data


def search(options):
    archive = Archive(open_folder(options.folder))
    notes = sqlite3.connect(":memory:")
    notes.execute(
        "CREATE VIRTUAL TABLE notes USING fts5(file, text, author UNINDEXED, date UNINDEXED, "
        "tokenize = 'porter unicode61 remove_diacritics 2')"
    )
    for path, data in archive.files(options.retired):
        text = to_text(data)
        if text is not None:
            _, author, date = read_name(path)
            notes.execute("INSERT INTO notes VALUES (?, ?, ?, ?)", (shown(path), text, author, date))

    # In quotes, FTS5 reads a word as plain text and never as a command.
    words = [word.replace('"', '""') for word in " ".join(options.words).split() if re.search(r"[^\W_]", word)]
    hits = []
    for joiner in (" AND ", " OR "):
        if words and not hits:
            hits = notes.execute(
                "SELECT file, author, date, snippet(notes, 1, '[', ']', ' ... ', 24) FROM notes "
                "WHERE notes MATCH ? AND (? IS NULL OR lower(author) = lower(?)) ORDER BY rank, file LIMIT ?",
                (joiner.join(f'"{word}"' for word in words), options.author, options.author, options.limit + 1),
            ).fetchall()
            if hits and joiner == " OR " and len(words) > 1:
                print("No note has every word. These have some of them:")
    if not hits:
        print("Nothing found. Try other words, or open the newest files.")
        return 1
    for file, author, date, text in hits[: options.limit]:
        print(f"{file}  ({author}, {date})")
        print("    " + "".join(c if c.isprintable() else " " for c in text[:400]).strip())
    if len(hits) > options.limit:
        print(f"More notes match. To see more, add --limit {options.limit * 5}.")
    return 1 if archive.unread else 0


def table(options):
    folder = open_folder(options.folder)
    target = os.path.realpath(options.table_file)
    place = above = os.path.dirname(target)
    if not os.path.isdir(place):
        raise Refused(f"not a folder: {place}")
    while True:  # compare folders, not text: a Mac treats Text-Drops and text-drops as one
        if os.path.samefile(above, folder) or os.path.exists(os.path.join(above, "PROTOCOL.md")):
            raise Refused("keep the table outside the archive, so it does not sync and no agent takes it for a note")
        if above == os.path.dirname(above):
            break
        above = os.path.dirname(above)
    head = "\t".join(COLUMNS)
    if os.path.lexists(target):
        if not os.path.isfile(target):
            raise Refused(f"{target} is not a table from this script. Nothing was changed")
        with open(target, encoding="utf-8", errors="replace") as file:
            if file.readline().rstrip("\n") != head:
                raise Refused(f"{target} is not a table from this script. Nothing was changed")

    archive = Archive(folder)
    rows = []
    for path, data in archive.files():
        kind, author, date = read_name(path)
        src = unverified = to = "-"
        text = to_text(data)
        if text is not None and kind != "protocol":  # the rules only hold examples
            lines = text.splitlines()
            src = sum(1 for line in lines if SOURCE.search(line))
            unverified = sum(1 for line in lines if "unverified" in line.lower())
            names = [match[1] for match in map(MESSAGE.match, lines) if match]
            to = ",".join(dict.fromkeys(names)) or "-"
        digest = hashlib.sha256(data).hexdigest()
        rows.append([shown(path), kind, author, date, len(data), digest, src, unverified, to])
    if not rows:
        raise Refused(f"no files found in {folder}. Nothing was changed")

    handle, new = tempfile.mkstemp(prefix=".archive-table.", dir=place)  # only you can open it
    try:
        with open(handle, "w", encoding="utf-8", newline="\n") as file:
            for row in [COLUMNS] + rows:
                file.write("\t".join(str(cell) for cell in row) + "\n")
        os.replace(new, target)
    except BaseException:
        os.unlink(new)
        raise
    print(f"Listed {len(rows)} files in {target}")
    return 1 if archive.unread else 0


def count(text):
    number = int(text)
    if not 1 <= number <= 100000:
        raise ValueError
    return number


def main():
    parser = argparse.ArgumentParser(description="Search an archive, or write a table of its files.")
    commands = parser.add_subparsers(dest="command", required=True)
    command = commands.add_parser("search", help="show the notes with these words, best match first")
    command.add_argument("folder")
    command.add_argument("words", nargs="+", metavar="word")
    command.add_argument("--author", help="only notes whose name says this agent wrote them ('owner' for you)")
    command.add_argument("--retired", action="store_true", help="also search the old copies in retired/")
    command.add_argument("--limit", type=count, default=10, help="how many notes to show (10)")
    command.set_defaults(run=search)
    command = commands.add_parser("table", help="write one line for each file, for a spreadsheet")
    command.add_argument("folder")
    command.add_argument("table_file", metavar="table-file")
    command.set_defaults(run=table)
    options = parser.parse_args()

    sys.stdout.reconfigure(errors="backslashreplace")
    sys.stderr.reconfigure(errors="backslashreplace")
    try:
        return options.run(options)
    except (Refused, OSError, sqlite3.Error, UnicodeError) as error:
        print(f"Stopped: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
