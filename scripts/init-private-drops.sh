#!/usr/bin/env bash
# Set up private drops: one folder with a separate room for each agent or
# project (docs/private-drops.md).
#
# Usage: scripts/init-private-drops.sh <folder> <room> [room ...]
#
# Creates <folder> and the rooms, and puts PRIVATE-PROTOCOL.md in each. Folders
# that it makes can only be opened by your user account (Mac and Linux). Folders
# that already exist keep their settings. Never overwrites a file. Then runs
# check-private-drops.sh, which warns if the folder is in a place that may sync.

set -euo pipefail
set -o noclobber
umask 077
unset CDPATH

if [ "$#" -lt 2 ]; then
  echo "Usage: $0 <folder> <room> [room ...]" >&2
  exit 1
fi

folder="$1"
shift

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
rules="$here/../templates/PRIVATE-PROTOCOL.md"

for room in "$@"; do
  case "$room" in
    *[!A-Za-z0-9-]* | "" | -* | retired)
      echo "Room name '$room' is not allowed. Use letters, digits and hyphens." >&2
      exit 1
      ;;
  esac
done

case "$folder" in
  -*) folder="./$folder" ;;
esac
case "/$folder/" in
  */../*)
    if [ ! -d "$folder" ]; then echo "Give the path of a new folder without '..'." >&2; exit 1; fi ;;
esac
for room in "$@"; do
  if [ -L "$folder/$room" ]; then echo "$folder/$room is a link. Rooms are real folders." >&2; exit 1; fi
done

# Every agent with a text drop folder can open everything inside it. Look for
# one from the nearest folder that exists up to the top, links resolved.
parent="$folder"
while [ ! -d "$parent" ]; do parent="$(dirname "$parent")"; done
parent="$(cd "$parent" && pwd -P)"
while :; do
  if [ -e "$parent/PROTOCOL.md" ] || [ "$(basename "$parent")" = "text-drops" ]; then
    echo "$folder is inside a text drop folder. Every agent there could open it. Choose another place." >&2
    exit 1
  fi
  [ "$parent" != "/" ] || break
  parent="$(dirname "$parent")"
done

add_rules() {
  if [ -e "$1/PRIVATE-PROTOCOL.md" ]; then
    echo "kept    $1/PRIVATE-PROTOCOL.md (already exists)"
  else
    cat "$rules" > "$1/PRIVATE-PROTOCOL.md"
    echo "created $1/PRIVATE-PROTOCOL.md"
  fi
}

mkdir -p "$folder"
add_rules "$folder"
rules="$folder/PRIVATE-PROTOCOL.md" # a later room gets the owner's text, not the template
for room in "$@"; do
  mkdir -p "$folder/$room"
  add_rules "$folder/$room"
done

echo
bash "$here/check-private-drops.sh" "$folder"
echo
echo "Next: check who can open the folder (docs/private-drops.md, step 2)"
echo "before you put anything private in it."
