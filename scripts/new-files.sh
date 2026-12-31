#!/usr/bin/env bash
# List the files in an archive that you have not read yet.
#
# Usage:
#   scripts/new-files.sh <folder> <list>    show what is new, changed or gone
#   scripts/new-files.sh --done <list>      after you read them: remember them
#
#   <list>  a file outside the archive, one for each agent. It holds the names
#           and fingerprints (sha256) of the files you have read, no text.
#
# It compares names and content, not times. So it also finds a file that was
# written before your last run and arrived after it (docs/patterns.md).
#
#   NEW       you have not read this file
#   CHANGED   its text is not the text you read
#   GONE      it was deleted or renamed, or it is not on this computer now
#   UNREAD    it is there but could not be opened. It comes back until it can.
#
# Read the whole output and open every file it names. Only then run --done. It
# remembers what the last look showed, so a file that arrives while you read is
# shown next time. If you stop before --done, you see the same files again.
# Use one list for one run at a time.
#
# Skips hidden files, links and the top retired/ folder (old copies). In a
# name, a control character or a % is shown as % and two hex digits.
# It never changes the archive. A name only says who claims to have written it.
#
# Exits 1 if something could not be opened, or if the look failed.

set -uo pipefail
unset CDPATH
export LC_ALL=C

usage() {
  echo "Usage: $0 <folder> <list>" >&2
  echo "       $0 --done <list>" >&2
  exit 1
}
stop() { echo "$1" >&2; exit 1; }

head_line="# new-files.sh list 1"
is_list() { [ "$(head -n 1 "$1" 2>/dev/null)" = "$head_line" ]; }

[ "$#" -eq 2 ] || usage
if [ "$1" = "--done" ]; then
  [ -f "$2.next" ] || stop "There is nothing to finish. First run: $0 <folder> $2"
  is_list "$2.next" || stop "$2.next is not from this script. Nothing was changed."
  if [ -e "$2" ] && ! is_list "$2"; then stop "$2 is not a list from this script. Nothing was changed."; fi
  mv -f -- "$2.next" "$2" || exit 1
  echo "Done: $(($(wc -l < "$2") - 1)) files are on the list."
  exit 0
fi

place="$(cd -- "$(dirname -- "$2")" 2>/dev/null && pwd -P)" || stop "Folder not found: $(dirname -- "$2")"
list="$place/$(basename -- "$2")"
if [ -e "$list" ] && ! is_list "$list"; then stop "$list is not a list from this script. Nothing was changed."; fi
# An older look must not be finished after this one fails.
if [ -e "$list.next" ]; then
  is_list "$list.next" || stop "$list.next is not from this script. Nothing was changed."
  unlink "$list.next" || exit 1
fi

folder="$(cd -- "$1" 2>/dev/null && pwd -P)" || stop "Folder not found: $1. Is the drive connected?"
above="$place" # compare folders, not text: a Mac treats Text-Drops and text-drops as one
while :; do
  if [ "$above" -ef "$folder" ] || [ -e "$above/PROTOCOL.md" ]; then
    stop "Keep the list outside the archive, so it does not sync and no other agent uses it."
  fi
  [ "$above" = "/" ] && break
  above="$(dirname -- "$above")"
done

if command -v sha256sum > /dev/null 2>&1; then
  hash_file() { sha256sum < "$1"; }
else
  hash_file() { shasum -a 256 < "$1"; }
fi

# One name, one line: control characters and % become % and two hex digits.
encode() {
  local name="$1" hex
  case "$name" in
    *[[:cntrl:]%]*)
      for hex in $(printf '%s' "$name" | od -An -v -tx1); do
        case "$hex" in
          [01]? | 7f | 25) printf '%%%s' "$(tr '[:lower:]' '[:upper:]' <<< "$hex")" ;;
          *) printf '%b' "\\x$hex" ;;
        esac
      done ;;
    *) printf '%s' "$name" ;;
  esac
}

work="$(mktemp -d "${TMPDIR:-/tmp}/new-files.XXXXXX")" || exit 1
work="$(cd -- "$work" && pwd -P)" || exit 1
trap 'unlink "$work/found"; unlink "$work/now"; rmdir "$work"' EXIT
: > "$work/now" && : > "$work/found" || exit 1

cd -- "$folder" || exit 1
# iCloud Drive leaves .name.icloud in place of a file that is not downloaded.
if ! find . -mindepth 1 -name '.*.icloud' -type f -print0 -o \
  \( -name '.*' -o -path ./retired -type d \) -prune -o \( -type f -o -type d \) -print0 > "$work/found"; then
  stop "Part of the folder could not be opened, so this look is not complete. Nothing was remembered."
fi

while IFS= read -r -d '' path; do
  path="${path#./}"
  base="${path##*/}"
  sum="-"
  case "$base" in
    .*.icloud)
      base="${base#.}"
      name="$(encode "${path%"${path##*/}"}${base%.icloud}")" ;;
    *)
      [ -d "./$path" ] && continue
      name="$(encode "$path")"
      read -r sum _ < <(hash_file "./$path" 2>/dev/null) || sum="-" ;;
  esac
  printf '%s\t%s\n' "$sum" "$name" >> "$work/now" || exit 1
done < "$work/found"

[ -s "$work/now" ] || stop "No files found in $folder. Is the drive connected and synced?"

old=/dev/null
[ -e "$list" ] && old="$list"
news="$(awk -F '\t' '
  FILENAME == ARGV[1] { if ($1 !~ /^#/) was[$2] = $1; next }
  { seen[$2] = 1 }
  $1 == "-" { print "UNREAD   " $2; next }
  !($2 in was) { print "NEW      " $2; next }
  (was[$2] "") != ($1 "") { print "CHANGED  " $2 }
  END { for (name in was) if (!(name in seen)) print "GONE     " name }
' "$old" "$work/now" | sort)" || stop "The files could not be compared. Nothing was remembered."

{ echo "$head_line" && awk -F '\t' '$1 != "-"' "$work/now" | sort -k 2; } > "$list.next" ||
  { unlink "$list.next"; stop "Could not write $list.next. Nothing was remembered."; }
printf '%s\n' "${news:-No new or changed files.}"

if grep -q '^UNREAD   ' <<< "$news"; then exit 1; fi
