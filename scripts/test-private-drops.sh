#!/usr/bin/env bash
# Tests for init-private-drops.sh and check-private-drops.sh.
#
# Usage: scripts/test-private-drops.sh
#
# Works in a temporary folder and removes it. All names and data are made up.
# Exits 1 if any test fails.

set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/private-test.XXXXXX")" || exit 1
trap 'find "$work" -delete' EXIT
work="$(cd "$work" && pwd -P)"

# A made-up home folder, so the result does not depend on the machine.
export HOME="$work/home"
mkdir -p "$HOME"

passed=0
failed=0
out=""
code=0

run() { out="$("$@" 2>&1)"; code=$?; }

ok() { passed=$((passed + 1)); }
bad() {
  failed=$((failed + 1))
  echo "FAILED: $1"
  printf '%s\n' "$out" | sed 's/^/    /'
}

# expect <what> <exit code> [text that must appear]
expect() {
  if [ "$code" -ne "$2" ]; then bad "$1 (exit $code, wanted $2)"; return; fi
  if [ "$#" -ge 3 ] && ! grep -qF -- "$3" <<< "$out"; then bad "$1 (no '$3')"; return; fi
  ok
}

# refute <what> <text that must not appear>
refute() { if grep -qF -- "$2" <<< "$out"; then bad "$1"; else ok; fi; }

n=0
# fresh: a new, valid folder with the rooms ledger and clinic, in $box
fresh() {
  n=$((n + 1))
  box="$HOME/case$n/private-drops"
  mkdir -p "$HOME/case$n"
  "$here/init-private-drops.sh" "$box" ledger clinic > /dev/null 2>&1
}

note() { # note <path> [body line]
  printf 'Protocol: private-drop 1.0\n\n%s\n  src: bank statement, Jan 5 9:00 AM\n' "${2:-- The rent was paid.}" > "$1"
}

check() { run "$here/check-private-drops.sh" "$box"; }

# --- init-private-drops.sh ---------------------------------------------------------

run "$here/init-private-drops.sh"
expect "init with no arguments shows how to use it" 1 "Usage:"

run "$here/init-private-drops.sh" "$HOME/none"
expect "init with no room shows how to use it" 1 "Usage:"

box="$HOME/new folder/private-drops"
run "$here/init-private-drops.sh" "$box" ledger clinic
expect "init makes a folder, and spaces in the path are fine" 0
for f in PRIVATE-PROTOCOL.md ledger/PRIVATE-PROTOCOL.md clinic/PRIVATE-PROTOCOL.md; do
  if [ -f "$box/$f" ]; then ok; else bad "init makes $f"; fi
done
for d in "$box" "$box/ledger" "$box/clinic"; do
  # shellcheck disable=SC2012
  mode="$(ls -ld "$d" | cut -c5-10)"
  if [ "$mode" = "------" ]; then ok; else bad "only the owner's account can open $d ($mode)"; fi
done

echo "my own text" > "$box/ledger/PRIVATE-PROTOCOL.md"
run "$here/init-private-drops.sh" "$box" ledger
if [ "$(cat "$box/ledger/PRIVATE-PROTOCOL.md")" = "my own text" ]; then ok; else bad "init never overwrites a file"; fi

fresh
for f in "$box" "$box/ledger" "$box/clinic"; do echo "Owner's own line." >> "$f/PRIVATE-PROTOCOL.md"; done
run "$here/init-private-drops.sh" "$box" travel
expect "a room added later gets the owner's changed rules" 0

for name in "../out" "two words" "" "retired" "-x" "a/b"; do
  run "$here/init-private-drops.sh" "$HOME/names/private-drops" "$name"
  expect "init refuses the room name '$name'" 1
done
if [ -e "$HOME/names" ]; then bad "a refused name makes nothing"; else ok; fi

mkdir -p "$HOME/text-drops/deep"
echo "Protocol: text-drop 1.1" > "$HOME/text-drops/PROTOCOL.md"
for place in "$HOME/text-drops" "$HOME/text-drops/private-drops" "$HOME/text-drops/deep/private-drops"; do
  run "$here/init-private-drops.sh" "$place" ledger
  expect "init refuses a place inside text drops" 1 "inside a text drop folder"
done
if [ -e "$HOME/text-drops/ledger" ] || [ -e "$HOME/text-drops/private-drops" ]; then bad "a refused place makes nothing"; else ok; fi

ln -s "$HOME/text-drops" "$HOME/shortcut"
run "$here/init-private-drops.sh" "$HOME/shortcut/private-drops" ledger
expect "init sees through a link into text drops" 1 "inside a text drop folder"

run "$here/init-private-drops.sh" "$HOME/none/../text-drops/private-drops" ledger
expect "init refuses .. in a new path" 1 "without '..'"
if [ -e "$HOME/none" ] || [ -e "$HOME/text-drops/private-drops" ]; then bad "a path with .. makes nothing"; else ok; fi

mkdir -p "$HOME/bare/text-drops"
run "$here/init-private-drops.sh" "$HOME/bare/text-drops/private-drops" ledger
expect "init knows a text-drops folder by its name" 1 "inside a text drop folder"

fresh; mkdir "$HOME/other$n"; ln -s "$HOME/other$n" "$box/linked"
run "$here/init-private-drops.sh" "$box" linked
expect "init refuses a room that is a link" 1 "is a link"
if [ -e "$HOME/other$n/PRIVATE-PROTOCOL.md" ]; then bad "init does not write through a link"; else ok; fi

mkdir -p "$HOME/cd1/private-drops" "$HOME/cd2"
run env CDPATH="$HOME/cd1" bash -c 'cd "$1" && "$2" private-drops ledger' _ "$HOME/cd2" "$here/init-private-drops.sh"
expect "init ignores CDPATH" 0
if [ -d "$HOME/cd2/private-drops/ledger" ]; then ok; else bad "init uses the folder you are in"; fi

# --- check-private-drops.sh: a good folder -----------------------------------------

run "$here/check-private-drops.sh"
expect "check with no arguments shows how to use it" 1 "Usage:"

fresh; check
expect "a new folder passes" 0
expect "a pass still says what the check cannot see" 0 "This check cannot see"
refute "a new folder outside synced places has no warning" "WARN"

fresh
note "$box/ledger/ledger_private_20260105_091500.md"
note "$box/clinic/scribe_private_20260106_080000.txt"
printf '%%PDF' > "$box/ledger/statement_20260105.pdf"
mkdir -p "$box/ledger/retired/2026-01"
echo "old text" > "$box/ledger/retired/2026-01/ledger_summary_20260105.md"
touch "$box/.DS_Store"
check
expect "notes, a PDF, a retired copy and .DS_Store pass" 0
refute "they raise no warning" "WARN"

# --- check-private-drops.sh: the place ---------------------------------------------

mkdir -p "$HOME/drops2"
echo "Protocol: text-drop 1.1" > "$HOME/drops2/PROTOCOL.md"
fresh; mv "$box" "$HOME/drops2/private-drops"; box="$HOME/drops2/private-drops"; check
expect "a folder inside text drops fails" 1 "inside a text drop folder"

for place in "Library/Mobile Documents/com~apple~CloudDocs" "Library/CloudStorage/GoogleDrive-x" \
  "Dropbox" "Dropbox (Bakery)" "OneDrive" "OneDrive - Bakery" "OneDrive-Personal" "Nextcloud" "Proton Drive" "MEGA" "Google Drive/My Drive" "Box" "Documents" "Desktop/things"; do
  fresh; mkdir -p "$HOME/$place"; mv "$box" "$HOME/$place/private$n"; box="$HOME/$place/private$n"; check
  expect "a likely synced place gets a warning: $place" 0 "WARN   PLACE"
done

fresh; mkdir -p "$HOME/My Boxes"; mv "$box" "$HOME/My Boxes/private"; box="$HOME/My Boxes/private"; check
refute "a folder that only looks like a cloud name gets no warning" "WARN"

fresh; mkdir -p "$HOME/Dropbox"; mv "$box" "$HOME/Dropbox/linked"; ln -s "$HOME/Dropbox/linked" "$HOME/plain"; box="$HOME/plain"; check
expect "a link into a synced place gets a warning" 0 "WARN   PLACE"

fresh; mkdir -p "$(dirname "$box")/.git"; check
expect "a folder inside a git repository gets a warning" 0 "WARN   PLACE"

fresh; mkdir "$box/ledger/.git"; check
expect "a git repository inside a room gets a warning" 0 "WARN   PLACE"

fresh; chmod 755 "$box/ledger"; check
expect "a room other accounts can open gets a warning" 0 "WARN   OPEN"
fresh; chmod 750 "$box"; check
expect "a folder a group can open gets a warning" 0 "WARN   OPEN"

# --- check-private-drops.sh: the root and the rules --------------------------------

fresh; echo "x" > "$box/notes.md"; check
expect "a stray file in the root fails" 1 "ROOT"
fresh; echo "x" > "$box/.hidden"; check
expect "a hidden stray file in the root fails" 1 "ROOT"
fresh; echo "edited" >> "$box/ledger/PRIVATE-PROTOCOL.md"; check
expect "a changed rule file in a room fails" 1 "RULES"
fresh; mv "$box/clinic/PRIVATE-PROTOCOL.md" "$HOME/away"; check
expect "a room with no rule file fails" 1 "RULES"
fresh; mv "$box/PRIVATE-PROTOCOL.md" "$HOME/away"; check
expect "a root with no rule file fails" 1 "RULES"
box="$HOME/empty"; mkdir -p "$box"; cp "$here/../templates/PRIVATE-PROTOCOL.md" "$box/"; check
expect "a folder with no rooms fails" 1 "no rooms"
fresh; box="$box/ledger"; check
expect "one room on its own fails" 1 "no rooms"
if [ "$(id -u)" -ne 0 ]; then
  fresh; note "$box/ledger/ledger_private_20260105_091500.md"; chmod 000 "$box/ledger/ledger_private_20260105_091500.md"; check
  expect "a file it cannot read fails" 1 "UNREAD"
  fresh; mkdir "$box/ledger/12345678901"; chmod 000 "$box/ledger/12345678901"; check
  expect "a folder it cannot read fails" 1 "UNREAD"
  refute "a tool error does not print a hidden name" "12345678901"
  chmod 700 "$box/ledger/12345678901"
  fresh; chmod 300 "$box"; check
  expect "a root it cannot list fails" 1 "UNREAD"
  chmod 700 "$box"
fi
fresh; ln -s "$HOME" "$box/ledger/home"; check
expect "a link inside a room fails" 1 "LINK"
fresh; ln -s "$HOME" "$box/elsewhere"; check
expect "a room that is a link fails" 1 "LINK"

# --- check-private-drops.sh: files -------------------------------------------------

for name in ledger_private_20260105.md ledger_private_2026-01-05_0915.md _private_20260105_091500.md ledger_private_20260105_091500.docx; do
  fresh; note "$box/ledger/$name"; check
  expect "a badly named note fails: $name" 1 "NAME"
done

fresh; echo "- The rent was paid." > "$box/ledger/ledger_private_20260105_091500.md"; check
expect "a note with no src: line fails" 1 "SRC"

fresh; echo "x" > "$box/ledger/account 12345678901.pdf"; check
expect "a file name with a long number fails" 1 "NAME"
refute "the number is not printed" "12345678901"

fresh; echo "x" > "$box/ledger/1234-5678-9012-3456 card.pdf"; check
expect "a file name with a spaced or dashed long number fails" 1 "NAME"
refute "the dashed number is not printed" "5678"

fresh; mkdir -p "$box/ledger/12345678901"; echo "x" > "$box/ledger/12345678901/a_20260105.pdf"; check
expect "a folder name with a long number fails" 1 "NAME"
refute "the folder's number is not printed" "12345678901"

fresh; echo "x" > "$box/ledger/4111_1111_1111_1111.pdf"; check
expect "a number split by _ fails" 1 "NAME"
fresh; mkdir "$box/123-45-6789"; cp "$box/PRIVATE-PROTOCOL.md" "$box/123-45-6789/"; check
expect "a room name with a long number fails" 1 "NAME"
refute "the room's number is not printed" "123-45-6789"
fresh; echo "x" > "$box/ledger/statement 20260101-20260131.pdf"; echo "x" > "$box/ledger/trip 2026-01-05 to 2026-01-09.pdf"
for f in "taxes 2024-2025" "lease 01-05-2026" "form 1099 2025" "2026.01.05 rent"; do echo "x" > "$box/ledger/$f.pdf"; done; check
expect "dates in a file name are fine" 0
fresh; echo "x" > "$box/ledger/bad"$'\n'"name.md"; check
expect "a line break in a name fails" 1 "NAME"

for name in sub/PRIVATE-PROTOCOL.md desktop.ini; do
  fresh; mkdir -p "$box/ledger/sub"; echo "Password: hunter22" > "$box/ledger/$name"; check
  expect "a password in $name is seen" 1 "SECRET"
done
fresh; printf 'P\0a\0s\0s\0w\0o\0r\0d\0:\0 \0h\0u\0n\0t\0' > "$box/ledger/ledger_plan.txt"; check
expect "a password in a UTF-16 file is seen" 1 "SECRET"

for body in "Recovery codes: abcd-efgh" "Sign-in code: 482913" "PIN: 4829" '"password": "hunter22"' "Passwords: hunter22" "private key: abcdef"; do
  fresh; echo "$body" > "$box/ledger/ledger_plan.md"; check
  expect "a secret is seen: ${body%%:*}" 1 "SECRET"
done
fresh; printf '%s\n' "- See risk-assessment-for-january." "- Spin: 4 times." "- The pin is on the map." > "$box/ledger/ledger_plan.md"; check
expect "ordinary words are not taken for secrets" 0

for body in "-----BEGIN OPENSSH PRIVATE KEY-----" "key AKIA$(printf 'A%.0s' 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6)" "gh""p_$(printf 'a%.0s' 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0)" "Password: hunter22" "api_key = abcdef123456"; do
  fresh; note "$box/ledger/ledger_private_20260105_091500.md" "$body"; check
  expect "something that looks like a password or key fails: ${body%% *}" 1 "SECRET"
  refute "the secret is not printed: ${body%% *}" "${body##* }"
done

fresh; mkdir -p "$box/ledger/retired/2026-01"
echo "Password: hunter22" > "$box/ledger/retired/2026-01/ledger_summary_20260105.md"; check
expect "a password in a retired copy fails" 1 "SECRET"

fresh; note "$box/ledger/ledger_private_20260105_091500.md" "- The bank asked for a new password. It is in the password manager."; check
expect "a note that only talks about a password passes" 0

fresh; mkdir -p "$box/ledger/retired"; echo x > "$box/ledger/retired/old.md"; check
expect "a loose file in retired/ fails" 1 "NAME"

fresh; before="$(cd "$box" && find . -type f -exec cksum {} \; | sort)"; check
after="$(cd "$box" && find . -type f -exec cksum {} \; | sort)"
if [ "$before" = "$after" ]; then ok; else bad "the check changes nothing"; fi

echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
