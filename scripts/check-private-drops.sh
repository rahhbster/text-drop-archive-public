#!/usr/bin/env bash
# Check a private drops folder (docs/private-drops.md).
#
# Usage: scripts/check-private-drops.sh <folder>
#
# Fails (exit 1) on:
#   PLACE   the folder is inside a text drop folder
#   ROOT    no rooms, or a file next to the rooms that is not PRIVATE-PROTOCOL.md
#   RULES   a room whose PRIVATE-PROTOCOL.md is missing or differs from the root
#   LINK    a link, because it may lead out of the folder
#   NAME    a note or a retired copy with a wrong name, or a long number in a name
#   SRC     a note with no "src:" line
#   SECRET  text that looks like a password or a key
#   UNREAD  something this script could not open, so could not check
# Warns (exit 0) on:
#   PLACE   a place that may sync to a cloud drive, or a git repository
#   OPEN    a folder that other accounts on this computer may open
#
# It changes nothing and never prints what is in a file. It is a helper, not a
# guarantee.

set -uo pipefail
shopt -s nullglob dotglob
unset CDPATH

if [ "$#" -ne 1 ] || [ ! -d "$1" ]; then
  echo "Usage: $0 <folder>" >&2
  exit 1
fi

folder="$(cd "$1" && pwd -P)" || exit 1
fail=0
warnings=0

problem() { printf '%-7s%s\n' "$1" "$2"; fail=1; }
warn() { printf 'WARN   %-7s%s\n' "$1" "$2"; warnings=$((warnings + 1)); }

key_re='-----BEGIN [A-Z ]*PRIVATE KEY|(^|[^A-Za-z0-9])((gh[opsu]_|github[_]pat_|xox[abp]-|sk[-_])[A-Za-z0-9_-]{16}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30})'
password_re='(^|[^a-z])(password|passcode|passphrase|pin|(sign-in|security|recovery) code|recovery (key|phrase)|(private|secret|api)[ _-]?key)s?["*_ ]*[:=]["*_ ]*[^"*_ ]'

# 1. The place
parent="$folder"
while [ "$parent" != "/" ]; do
  if [ -e "$parent/PROTOCOL.md" ] || [ "$(basename "$parent")" = "text-drops" ]; then
    problem PLACE "this folder is inside a text drop folder. Every agent there can open it. Move it out."
  fi
  if [ -e "$parent/.git" ]; then
    warn PLACE "this folder is inside a git repository. A push would copy it to another computer."
  fi
  parent="$(dirname "$parent")"
done

home="$(cd "${HOME:-/}" 2>/dev/null && pwd -P)"
shopt -s nocasematch
case "$folder/" in
  */Library/Mobile\ Documents/* | */Library/CloudStorage/* | */iCloud*/* | */Dropbox/* | */Dropbox\ \(*/* | \
    */OneDrive/* | */OneDrive\ -*/* | */OneDrive-*/* | */Google\ Drive/* | */GoogleDrive*/* | */My\ Drive/* | \
    */Box/* | */Box\ Sync/* | */Nextcloud/* | */ownCloud/* | */Proton\ Drive/* | */pCloud*/* | */MEGA/*)
    warn PLACE "this looks like a synced folder. It copies to a cloud drive and takes on the sharing of the folder above it." ;;
  "$home"/Documents/* | "$home"/Desktop/* | "$home"/Pictures/*)
    warn PLACE "Documents, Desktop and Pictures can sync to iCloud or OneDrive without asking. Check your settings." ;;
esac
shopt -u nocasematch

# 2. Who can open it on this computer. A "+" after the mode is an extra access list.
check_open() {
  local mode
  # shellcheck disable=SC2012  # ls -ld is the same on macOS and Linux; stat is not
  mode="$(ls -ld "$1" | cut -c5-11)"
  case "$mode" in
    ------+) warn OPEN "$2 has an extra access list. Other accounts on this computer may open it." ;;
    ------*) ;;
    *) warn OPEN "other accounts on this computer may open $2. On Mac or Linux: chmod 700" ;;
  esac
}

# 3. Names. Nine digits or more may be an ID or account number, so print them as #.
long_number() { # dates and timestamps do not count
  local date='s/(^|[^0-9])(19|20)[0-9]{6}(_[0-9]{6})?([^0-9]|$)/\1\4/g' rest
  rest="$(sed -E -e "$date" -e "$date" -e 's/(19|20)[0-9]{2}-[01][0-9]-[0-3][0-9]//g' <<< "$1")"
  grep -Eq '[0-9]([ ._-]?[0-9]){8,}' <<< "$rest"
}
show() {
  local name
  name="$(LC_ALL=C tr -d '[:cntrl:]' <<< "$1")"
  if long_number "$name"; then sed -E 's/[0-9]([ ._-]?[0-9]){8,}/#######/g' <<< "$name"; else printf '%s\n' "$name"; fi
}
check_name() { # check_name <name> <label>
  case "$1" in *[[:cntrl:]]*) problem NAME "$2 has a line break or a hidden character in its name" ;; esac
  if long_number "$1"; then problem NAME "$2 has a long number in its name. File names are not private."; fi
}

# 4. Passwords and keys. Dropping zero bytes makes UTF-16 text readable too.
check_text() { # check_text <path> <label>
  if LC_ALL=C grep -aEq -- "$key_re" < <(LC_ALL=C tr -d '\000' < "$1") ||
    LC_ALL=C grep -aEiq -- "$password_re" < <(LC_ALL=C tr -d '\000' < "$1"); then
    problem SECRET "$2 may hold a password or a key. Move it to a password manager."
  fi
}

check_open "$folder" "the whole folder"
if [ ! -r "$folder" ] || [ ! -x "$folder" ]; then
  problem UNREAD "cannot open the whole folder"
elif [ ! -f "$folder/PRIVATE-PROTOCOL.md" ]; then
  problem RULES "PRIVATE-PROTOCOL.md is missing next to the rooms"
fi

rooms=0
files=0
for path in "$folder"/*; do
  name="$(basename "$path")"
  label="$(show "$name")"
  if [ -L "$path" ]; then problem LINK "$label is a link. Rooms are real folders."; continue; fi
  if [ ! -d "$path" ]; then
    case "$name" in
      PRIVATE-PROTOCOL.md | .DS_Store | Thumbs.db | desktop.ini) ;;
      *) problem ROOT "$label is not in a room" ;;
    esac
    if [ -r "$path" ]; then check_text "$path" "$label"; else problem UNREAD "cannot open $label"; fi
    continue
  fi

  rooms=$((rooms + 1))
  check_name "$name" "$label"
  check_open "$path" "the room $label"
  if ! cmp -s "$folder/PRIVATE-PROTOCOL.md" "$path/PRIVATE-PROTOCOL.md"; then
    problem RULES "$label/PRIVATE-PROTOCOL.md is missing or differs from the copy next to the rooms"
  fi

  while IFS= read -r -d '' item; do
    rel="${item#"$path"}"
    rel="${rel#/}"
    base="$(basename "$item")"
    label="$(show "$name/$rel")"
    if [ -L "$item" ]; then problem LINK "$label is a link. It may lead out of the room."; continue; fi
    if [ ! -r "$item" ] || { [ -d "$item" ] && [ ! -x "$item" ]; }; then problem UNREAD "cannot open $label"; continue; fi
    if [ -d "$item" ]; then
      if [ "$base" = ".git" ]; then warn PLACE "$label is a git repository. A push would copy the room to another computer."; fi
      continue
    fi
    check_text "$item" "$label"
    case "$rel" in PRIVATE-PROTOCOL.md | .DS_Store | */.DS_Store) continue ;; esac
    files=$((files + 1))
    check_name "$rel" "$label"

    case "$rel" in
      retired/*)
        if ! grep -Eq '^retired/[0-9]{4}-(0[1-9]|1[0-2])/[^/]+_[0-9]{8}(_[0-9]{1,2})?\.[A-Za-z0-9]+$' <<< "$rel"; then
          problem NAME "$label does not match retired/YYYY-MM/<name>_YYYYMMDD.<ext>"
        fi ;;
      *_private_*)
        if ! grep -Eq '^[A-Za-z0-9-]+_private_[0-9]{8}_[0-9]{6}\.(md|txt)$' <<< "$base"; then
          problem NAME "$label does not match <agent>_private_YYYYMMDD_HHMMSS.md or .txt"
        elif ! grep -q 'src:' "$item"; then
          problem SRC "$label has no 'src:' line"
        fi ;;
    esac
  done < <(find "$path" \( -type f -o -type l -o -type d \) -print0 2>/dev/null)
done
if [ "$rooms" -eq 0 ]; then
  problem ROOT "found no rooms. Give the folder that holds the rooms, not one room."
fi

if [ "$fail" -eq 0 ]; then
  echo "OK: $rooms rooms and $files files checked, no problem found, $warnings warnings."
fi
echo "This check cannot see: who can open the folder in a cloud drive, which apps and"
echo "agents you gave it to, or what is inside PDFs, images and office files."
exit "$fail"
