#!/usr/bin/env bash
# Tests for new-files.sh.
#
# Usage: scripts/test-new-files.sh
#
# Works in a temporary folder and removes it. All names and data are made up.
# Exits 1 if any test fails.

set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/new-files-test.XXXXXX")" || exit 1
trap 'find "$work" -delete' EXIT
work="$(cd "$work" && pwd -P)"

passed=0
failed=0
out=""
code=0
n=0

ok() { passed=$((passed + 1)); }
bad() {
  failed=$((failed + 1))
  echo "FAILED: $1"
  printf '%s\n' "$out" | sed 's/^/    /'
}

# fresh: an archive with two files in $box, and a place for the list in $list
fresh() {
  n=$((n + 1))
  box="$work/case$n/text-drops"
  list="$work/case$n/scout.list"
  mkdir -p "$box"
  echo "rules" > "$box/PROTOCOL.md"
  echo "a stall" > "$box/drop_20260105_091500.md"
}

look() { out="$("$here/new-files.sh" "$box" "$list" 2>&1)"; code=$?; }
finish() { out="$("$here/new-files.sh" --done "$list" 2>&1)"; code=$?; }

# expect <what> <exit code> <text that must appear>
expect() {
  if [ "$code" -ne "$2" ]; then bad "$1 (exit $code, wanted $2)"; return; fi
  if ! grep -qF -- "$3" <<< "$out"; then bad "$1 (no '$3')"; return; fi
  ok
}
# exactly <what> <exit code> <all of the output>
exactly() { if [ "$code" -eq "$2" ] && [ "$out" = "$3" ]; then ok; else bad "$1"; fi; }
refute() { if grep -qF -- "$2" <<< "$out"; then bad "$1"; else ok; fi; }

out="$("$here/new-files.sh" 2>&1)"; code=$?
expect "no arguments shows how to use it" 1 "Usage:"

# --- the normal round --------------------------------------------------------------

fresh; look
exactly "the first look shows every file" 0 "NEW      PROTOCOL.md
NEW      drop_20260105_091500.md"
look
expect "looking twice without --done shows them again" 0 "NEW      PROTOCOL.md"
finish
expect "--done says how many files are on the list" 0 "2 files"
look
exactly "after --done there is nothing new" 0 "No new or changed files."

# --- the late file: the reason this script exists ----------------------------------

echo "sent before your last run, arrived after it" > "$box/scribe_drop_20250101_075900.md"; look
exactly "a file with an old time in its name is still new" 0 "NEW      scribe_drop_20250101_075900.md"
touch -t 202001010000 "$box/scribe_drop_20250101_075900.md"; look
expect "an old change time does not hide it" 0 "NEW      scribe_drop_20250101_075900.md"

fresh; look; echo "arrived while you were reading" > "$box/scribe_drop_20260105_103000.md"; finish; look
exactly "a file that lands between the look and --done stays new" 0 "NEW      scribe_drop_20260105_103000.md"

fresh; look; echo "more" >> "$box/drop_20260105_091500.md"; finish; look
exactly "a change between the look and --done is shown" 0 "CHANGED  drop_20260105_091500.md"

# --- changed and gone --------------------------------------------------------------

fresh; : > "$box/scribe_drop_20260105_103000.md"; look; finish; echo "text" > "$box/scribe_drop_20260105_103000.md"; look
exactly "an empty file that gets its text later is shown" 0 "CHANGED  scribe_drop_20260105_103000.md"

fresh; look; finish; touch "$box/PROTOCOL.md"; look
exactly "a new change time with the same text is nothing" 0 "No new or changed files."

fresh; look; finish; mv "$box/drop_20260105_091500.md" "$box/drop_20260105_091501.md"; look
exactly "a renamed file is gone and new" 0 "GONE     drop_20260105_091500.md
NEW      drop_20260105_091501.md"
finish; look
exactly "a file that is gone is told once" 0 "No new or changed files."

# --- what it looks at --------------------------------------------------------------

fresh; mkdir -p "$box/retired/2026-01" "$box/2026-01" "$box/.git" "$box/work/retired"
for f in retired/2026-01/ABOUTME_scout_20260105.md 2026-01/a.md .git/x .hidden work/retired/b.md; do echo x > "$box/$f"; done
ln -s "$work" "$box/link"; look
expect "it looks in subfolders" 0 "NEW      2026-01/a.md"
expect "only the top retired/ folder is skipped" 0 "NEW      work/retired/b.md"
for f in retired/2026-01 .git .hidden link; do refute "it skips $f" "NEW      $f"; done

fresh; look; finish
mv "$box/drop_20260105_091500.md" "$box/.drop_20260105_091500.md.icloud"; echo x > "$box/.new%.md.icloud"; look
exactly "a file that iCloud has not downloaded is told, and is not gone" 1 "UNREAD   drop_20260105_091500.md
UNREAD   new%25.md"
finish; echo "text" > "$box/new%.md"; unlink "$box/.new%.md.icloud"; look
expect "and it is new when it arrives" 1 "NEW      new%25.md"

for name in 'drops [x]' 'dr\ops' 'd*'; do
  fresh; mkdir -p "$work/case$n/$name/retired" "$work/case$n/$name/work/retired"; box="$work/case$n/$name"
  echo x > "$box/retired/old.md"; echo x > "$box/work/retired/new.md"; look
  exactly "a folder named $name is fine" 0 "NEW      work/retired/new.md"
done
fresh; echo x > "$box/retired"; look
expect "a file named retired is shown" 0 "NEW      retired"

fresh
strange="$box/a b"$'\t'"c"$'\n'"NEW      fake%0A"$'\033'"[31m\\é.md"
echo x > "$strange"; echo x > "$box/caf"$'\351'".md" 2>/dev/null; echo x > "$box/-rf.md"; echo x > "$box/it's \"\$(touch pwned)\`.md"; look
expect "a strange name takes one line" 0 "NEW      a b%09c%0ANEW      fake%250A%1B[31m\\é.md"
refute "no control character is printed" $'\033'
expect "a name that starts with a dash is fine" 0 "NEW      -rf.md"
expect "quotes and a dollar sign are only text" 0 "it's \"\$(touch pwned)\`.md"
finish; look
exactly "strange names are remembered" 0 "No new or changed files."
echo y > "$strange"; look
expect "a change in one is seen" 0 "CHANGED  a b%09c"

# --- the list ----------------------------------------------------------------------

fresh; list="$box/scout.list"; look
expect "the list cannot be in the archive" 1 "outside the archive"
if [ -e "$list" ] || [ -e "$list.next" ]; then bad "and nothing is written there"; else ok; fi
fresh; ln -s "$box" "$work/case$n/shortcut"; list="$work/case$n/shortcut/scout.list"; look
expect "a link does not hide that" 1 "outside the archive"

fresh; mkdir "$box/2026-01"; echo x > "$box/2026-01/a.md"; list="$box/scout.list"; box="$box/2026-01"; look
expect "nor in the archive around the folder you give" 1 "outside the archive"
fresh; echo x > "$box/UNREAD   x.md"; look
expect "a name with UNREAD in it is only a name" 0 "NEW      UNREAD   x.md"

fresh; echo "my own notes" > "$list"; look
expect "a file that is not a list is left alone" 1 "not a list"
if [ "$(cat "$list")" = "my own notes" ]; then ok; else bad "its text is still there"; fi

fresh; finish
expect "--done with no look first fails" 1 "nothing to finish"

fresh; look; finish; echo x > "$box/late.md"; look; full="$box"
mkdir "$work/case$n/empty"; box="$work/case$n/empty"; look
expect "an empty folder is an error, not 'all gone'" 1 "No files"
finish
expect "and it leaves nothing to finish" 1 "nothing to finish"
box="$full"; look; box="$work/not there"; look
expect "a folder that is not there is an error" 1 "Is the drive connected?"
finish
expect "and an older look cannot be finished after it" 1 "nothing to finish"
box="$full"; look
exactly "so the late file is still new" 0 "NEW      late.md"

# A tool that fails must not look like "nothing new".
for tool in awk find sort; do
  fresh; look; finish; echo x > "$box/late.md"; look
  mkdir -p "$work/stub-$tool"; printf '#!/bin/sh\nexit 2\n' > "$work/stub-$tool/$tool"; chmod +x "$work/stub-$tool/$tool"
  out="$(PATH="$work/stub-$tool:$PATH" "$here/new-files.sh" "$box" "$list" 2>&1)"; code=$?
  expect "a failing $tool is an error" 1 "Nothing was remembered"
  finish
  expect "and leaves nothing to finish: $tool" 1 "nothing to finish"
done

fresh; look; : > "$list.next"; finish
expect "--done refuses an empty look" 1 "not from this script"
fresh; look; echo "my own notes" > "$list"; finish
expect "--done never replaces another file" 1 "not a list"
if [ "$(cat "$list")" = "my own notes" ]; then ok; else bad "the other file is unchanged"; fi
fresh; echo "my own notes" > "$list.next"; look
expect "a look never replaces another file" 1 "not from this script"

fresh; look; if [ -z "$(find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'new-files.??????' -user "$(id -u)" -newer "$box/PROTOCOL.md" 2>/dev/null)" ]; then ok; else bad "no temporary files stay behind"; fi

fresh; look; finish; cp "$list" "$work/before"; look; look
if cmp -s "$list" "$work/before"; then ok; else bad "a look does not change the list"; fi

fresh; list="$work/case$n/no such folder/scout.list"; look
expect "a list in a folder that is not there is an error" 1 "not found"

fresh; list="$work/case$n/my lists/scout list"; mkdir "$work/case$n/my lists"; look; finish; look
exactly "spaces in the path are fine" 0 "No new or changed files."

if [ "$(id -u)" -ne 0 ]; then
  fresh; chmod 000 "$box/drop_20260105_091500.md"; look
  expect "a file it cannot open is told" 1 "UNREAD   drop_20260105_091500.md"
  finish; chmod 600 "$box/drop_20260105_091500.md"; look
  expect "and it is new when it opens" 0 "NEW      drop_20260105_091500.md"

  fresh; mkdir "$box/2026-01"; echo x > "$box/2026-01/a.md"; look; finish; chmod 000 "$box/2026-01"; look
  expect "a folder it cannot open stops the look" 1 "Nothing was remembered"
  chmod 700 "$box/2026-01"
fi

fresh; before="$(cd "$box" && find . -type f -exec cksum {} \; | sort)"; look; finish
after="$(cd "$box" && find . -type f -exec cksum {} \; | sort)"
if [ "$before" = "$after" ]; then ok; else bad "the archive does not change"; fi

[ "$(id -u)" -ne 0 ] || echo "Skipped the tests for files that cannot be opened, because root can open every file."
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
