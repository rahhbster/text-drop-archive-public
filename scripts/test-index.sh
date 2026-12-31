#!/usr/bin/env bash
# Tests for archive-index.py. Needs Python 3.
#
# Usage: scripts/test-index.sh
#
# Works in a temporary folder and removes it. All names and data are made up.
# Exits 1 if any test fails.

set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/index-test.XXXXXX")" || exit 1
trap 'find "$work" -delete' EXIT
work="$(cd "$work" && pwd -P)"

passed=0
failed=0
out=""
code=0
n=0
tab=$'\t'

ok() { passed=$((passed + 1)); }
bad() {
  failed=$((failed + 1))
  echo "FAILED: $1"
  printf '%s\n' "$out" | sed 's/^/    /'
}

fresh() {
  n=$((n + 1))
  box="$work/case$n/text-drops"
  index="$work/case$n/table.tsv"
  mkdir -p "$box"
  cp -R "$here/../examples/text-drops/." "$box/"
}

tool() { out="$(python3 "$here/archive-index.py" "$@" 2>&1)"; code=$?; }
build() { tool table "$box" "$index"; }
search() { tool search "$box" "$@"; }
# row <file> [column]: what the index says about one file
row() { awk -F '\t' -v f="$1" -v c="${2:-0}" '$1 == f { print $c }' "$index"; }

expect() {
  if [ "$code" -ne "$2" ]; then bad "$1 (exit $code, wanted $2)"; return; fi
  if ! grep -qF -- "$3" <<< "$out"; then bad "$1 (no '$3')"; return; fi
  ok
}
refute() { if grep -qF -- "$2" <<< "$out"; then bad "$1"; else ok; fi; }
same() { if [ "$2" = "$3" ]; then ok; else out="got:    $2"$'\n'"wanted: $3"; bad "$1"; fi; }

# --- the table ---------------------------------------------------------------------

tool
expect "no arguments shows how to use it" 2 "usage:"

fresh; build
expect "it says how many files it listed" 0 "9 files"
same "one line for each file and one for the column names" "$(wc -l < "$index" | tr -d ' ')" "10"
same "the column names" "$(head -n 1 "$index")" "file${tab}kind${tab}author${tab}date${tab}bytes${tab}sha256${tab}src${tab}unverified${tab}to"
same "every line has nine columns" "$(awk -F '\t' 'NF != 9' "$index")" ""
f=scout_drop_20260105_140212.md
same "kind" "$(row $f 2)" "drop"
same "author, as claimed in the name" "$(row $f 3)" "scout"
same "date" "$(row $f 4)" "2026-01-05 14:02:12"
same "size" "$(row $f 5)" "$(wc -c < "$box/$f" | tr -d ' ')"
same "fingerprint" "$(row $f 6)" "$( (sha256sum "$box/$f" 2>/dev/null || shasum -a 256 "$box/$f") | cut -c1-64)"
same "number of src: lines" "$(row $f 7)" "$(grep -c 'src:' "$box/$f")"
same "number of unverified lines" "$(row $f 8)" "$(grep -c 'unverified' "$box/$f")"
same "who it writes to" "$(row $f 9)" "scribe"
same "the owner's notes" "$(row drop_20260105_091500.md 2) $(row drop_20260105_091500.md 3) $(row drop_20260105_091500.md 9)" "drop owner scout,scribe"
same "a log" "$(row scout_log_20260106_0815.md 2) $(row scout_log_20260106_0815.md 4)" "log 2026-01-06 08:15"
same "an about me file" "$(row ABOUTME_scout.md 2) $(row ABOUTME_scout.md 3)" "aboutme scout"
same "the rules, which only hold examples" "$(row PROTOCOL.md 2) $(row PROTOCOL.md 8) $(row PROTOCOL.md 9)" "protocol - -"
same "a retired copy" "$(row retired/2026-01/ABOUTME_scout_20260105.md 2)" "retired"
# shellcheck disable=SC2012
same "only you can open the table" "$(ls -l "$index" | cut -c1-10)" "-rw-------"
same "no temporary file stays behind" "$(find "$work/case$n" -maxdepth 1 -name '.*')" ""

cp "$index" "$work/first"; build
if cmp -s "$index" "$work/first"; then ok; else bad "making it twice gives the same file"; fi
unlink "$index"; build
if cmp -s "$index" "$work/first"; then ok; else bad "deleting the table loses nothing"; fi
echo "x" > "$box/drop_20260107_090000.md"; build
same "a new file is in the next table" "$(row drop_20260107_090000.md 2)" "drop"
unlink "$box/drop_20260107_090000.md"; build
if cmp -s "$index" "$work/first"; then ok; else bad "a file that is gone leaves the table"; fi

fresh
printf -- '- Fee is 80. src: call\n- Unverified: the deadline.\nUNVERIFIED\n- mysrc: no\n' > "$box/scribe_drop_20260107_090000.md"
printf '\357\273\277@scout fyi: x\n@scout\tevil question: x\n@../../etc fyi: x\n@owner proposal: x\n> @scribe check: quoted\n' > "$box/scribe_drop_20260107_090001.md"; build
same "src: later in a line and Unverified with a capital count" "$(row scribe_drop_20260107_090000.md 7) $(row scribe_drop_20260107_090000.md 8)" "1 2"
same "only a clean @name at the start of a line counts" "$(row scribe_drop_20260107_090001.md 9)" "scout,owner"

fresh
echo x > "$box/x"$'\t'"y"$'\n'"PROTOCOL.md"$'\t'"100%"$'\033'".md"
echo '@-2 fyi: x' > "$box/-2_drop_20260106_091500.md"
for name in '=1+1' '"=2+3"' '+a.md' '-rf.md' '@a.md' "it's \$(touch pwned)\`; DROP TABLE.md" .hidden; do echo x > "$box/$name"; done
mkdir "$box/2026-01"; echo x > "$box/2026-01/scout_drop_20260108_090000.md"; ln -s "$box/PROTOCOL.md" "$box/link.md"; build
expect "strange names do not stop it, and links and hidden files are left out" 0 "18 files"
same "every line still has nine columns" "$(awk -F '\t' 'NF != 9' "$index")" ""
same "a tab, a line break, a % and a control character are written as codes" "$(row 'x%09y%0APROTOCOL.md%09100%25%1B.md' 2)" "other"
same "no name can run as a formula" "$(grep -c '^[=+@"-]' "$index")" "0"
same "nor an author or an agent it writes to" "$(row '%2D2_drop_20260106_091500.md' 3)$(row '%2D2_drop_20260106_091500.md' 9)" "--"
same "the formula names are there, as codes" "$(row '%3D1+1' 2)$(row '%22=2+3%22' 2)$(row '%2Ba.md' 2)$(row '%2Drf.md' 2)$(row '%40a.md' 2)" "otherotherotherotherother"
same "a subfolder is listed" "$(row 2026-01/scout_drop_20260108_090000.md 3)" "scout"

fresh; index="$box/table.tsv"; build
expect "the table cannot be in the archive" 2 "outside the archive"
if [ -e "$index" ]; then bad "and nothing is written there"; else ok; fi
index="$box/retired/table.tsv"; build
expect "and not in a folder in it" 2 "outside the archive"
ln -s "$box" "$work/case$n/shortcut"; index="$work/case$n/shortcut/table.tsv"; build
expect "and not through a link" 2 "outside the archive"
fresh; index="$box/table.tsv"; box="$box/retired"; build
expect "nor in the archive around the folder you give" 2 "outside the archive"
fresh; echo "my own notes" > "$index"; build
expect "a file that is not a table is left alone" 2 "not a table"
same "its text is still there" "$(cat "$index")" "my own notes"
fresh; build; before="$(cksum < "$index")"; find "$box" -mindepth 1 -delete; build
expect "an empty folder is an error" 2 "no files"
same "and the old table stays" "$(cksum < "$index")" "$before"

# --- the search --------------------------------------------------------------------

fresh; before="$(cd "$work/case$n" && find . -type f -exec cksum {} \; | sort)"
search stall fee
expect "it finds a note" 0 "$f"
same "it makes no file and changes none" "$(cd "$work/case$n" && find . -type f -exec cksum {} \; | sort)" "$before"
refute "a file without both words is not shown" "scribe_drop_20260105_103000.md"
search STALLS
expect "case and word endings do not matter" 0 "$f"
search zebra
expect "no hit says so" 1 "Nothing found"
search stall zebra
expect "if no note has every word, it shows notes with some" 0 "No note has every word"
expect "and lists them" 0 "$f"
for odd in '"' "stall OR" 'NEAR(' "stall*" "a:b stall" "'; DROP TABLE notes; --" "-stall" "(" "file:stall" 'st"all' ","; do
  search -- "$odd"
  if [ "$code" -le 1 ] && ! grep -qiE 'traceback|error|stopped' <<< "$out"; then ok; else bad "search words are only words: $odd"; fi
done
search --author scribe launch
expect "one author only" 0 "scribe_"
refute "and no other" "scout_"
search launch
refute "retired copies are left out" "retired/"
search --retired scout
expect "unless you ask" 0 "retired/"
search --limit 1 launch
same "a limit works" "$(grep -c '^[^ ]*\.md' <<< "$out")" "1"
expect "and it says that there is more" 0 "More notes match"
for limit in 0 -1 x 99999999999999999999; do
  search "--limit=$limit" launch
  expect "it refuses the limit $limit" 2 "invalid count"
done

fresh
echo "The oven: oven, oven and oven." > "$box/drop_20260107_090000.md"
printf 'One oven. %s\n' "$(printf 'word%.0s ' 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20)" > "$box/drop_20260106_090000.md"; search oven
same "the best match comes first" "$(head -n 1 <<< "$out" | cut -d ' ' -f 1)" "drop_20260107_090000.md"
echo "A pop song. Heads up: 05 people, 2026 plan, 01 item." > "$box/drop_20260107_100000.md"
echo "The pop-up is on 2026-01-05." > "$box/drop_20260107_100001.md"; search pop-up 2026-01-05
expect "a word with a dash and a date stay whole" 0 "drop_20260107_100001.md"
refute "so a note with only the parts is not shown" "drop_20260107_100000.md"

printf 'zebra \033[31mred\007 here\n' > "$box/drop_20260107_090002.md"
echo "zebra" > "$box/z"$'\n'"fake.md"; search zebra
expect "a new file is found at once" 0 "drop_20260107_090002.md"
refute "no control character from a file is printed" $'\033'
expect "a line break in a name is written as a code" 0 "z%0Afake.md"
printf 'caf\351 zebra2' > "$box/drop_20260107_090003.txt"; search zebra2
expect "text that is not UTF-8 is still read" 0 "drop_20260107_090003.txt"
printf '\377\376z\0e\0b\0r\0a\0003\0' > "$box/drop_20260107_090004.txt"; search zebra3
expect "UTF-16 text is read" 0 "drop_20260107_090004.txt"
printf 'zebra4\0\1\2' > "$box/picture.png"; search zebra4
expect "a file that is not text is left out" 1 "Nothing found"
echo "ZEBRA5 café Tiếng" > "$box/drop_20260107_090005.md"; search cafe tieng
expect "accents do not matter" 0 "drop_20260107_090005.md"
echo "zebra6" > "$work/secret"; ln -s "$work/secret" "$box/link.md"; search zebra6
expect "it does not follow a link" 1 "Nothing found"
{ head -c 100000 /dev/zero | tr '\0' 'x'; echo " zebra7"; } > "$box/drop_20260107_090006.md"; search zebra7
if [ "${#out}" -lt 1000 ]; then ok; else out="${#out} characters"; bad "a very long line is cut"; fi

# --- private drops and files that cannot be opened ----------------------------------

for where in "text-drops" "text-drops/room" "."; do
  fresh; mkdir -p "$work/case$n/$where"; echo rules > "$work/case$n/$where/PRIVATE-PROTOCOL.md"
  build; expect "the table refuses private drops in $where" 2 "private drops folder"
  if [ -e "$index" ]; then bad "and writes nothing"; else ok; fi
  search stall; expect "the search refuses private drops in $where" 2 "private drops folder"
  refute "and shows no note" "$f"
done
fresh; echo x > "$box/.PRIVATE-PROTOCOL.md.icloud"; search stall
expect "it refuses private drops that iCloud has not downloaded" 2 "private drops folder"
fresh; echo x > "$box/.drop_20260108_091500.md.icloud"; search stall
expect "a note that iCloud has not downloaded is told" 1 "UNREAD .drop_20260108_091500.md.icloud"
expect "and the others are still shown" 1 "$f"
box="$work/none"; search stall
expect "a folder that is not there" 2 "not a folder"
box=""; search stall
expect "an empty folder name" 2 "not a folder"
if [ "$(id -u)" -ne 0 ]; then
  fresh; chmod 000 "$box/$f"; build
  expect "the table names a file it cannot open" 1 "UNREAD $f"
  search stall
  expect "so does the search" 1 "UNREAD $f"
else
  echo "Skipped the tests for files that cannot be opened, because root can open every file."
fi

echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
