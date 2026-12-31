#!/usr/bin/env bash
# Tests for the password and key check in check-archive.sh.
#
# Usage: scripts/test-check-archive.sh
#
# Works in a temporary folder and removes it. All names and data are made up.
# Keys are put together while the test runs, so no line here looks like a key.
# Exits 1 if any test fails.

set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/archive-test.XXXXXX")" || exit 1
trap 'find "$work" -delete' EXIT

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

# fresh: a new, valid archive in $box, with one agent note in $note
fresh() {
  n=$((n + 1))
  box="$work/case$n"
  mkdir -p "$box"
  cp "$here/../templates/PROTOCOL.md" "$box/"
  note="$box/scout_drop_20260105_140212.md"
  printf -- '- The stall is open.\n  src: market website, Jan 5 1:48 PM\n' > "$note"
}

# A Mac uses UTF-8, so the tests do too.
check() { out="$(LC_ALL=C.UTF-8 "$here/check-archive.sh" "$box" 2>&1)"; code=$?; }

# expect <what> <exit code> <text that must appear>
expect() {
  if [ "$code" -ne "$2" ]; then bad "$1 (exit $code, wanted $2)"; return; fi
  if ! grep -qF -- "$3" <<< "$out"; then bad "$1 (no '$3')"; return; fi
  ok
}

# refute <what> <text that must not appear>
refute() { if grep -qF -- "$2" <<< "$out"; then bad "$1"; else ok; fi; }

# rep <text> <times>
rep() { local s="" i=0; while [ "$i" -lt "$2" ]; do s="$s$1"; i=$((i + 1)); done; printf '%s' "$s"; }

fresh; check
expect "a clean archive passes" 0 "OK: 2 files checked"

# --- text that has the shape of a key: fail ----------------------------------------

a="$(rep Ab1 14)"
for key in "sk""-$a" "sk""-proj-$a" "sk""_live_$a" "gsk""_$a" "hf""_$a" "xai""-$a" "gh""p_$a" "gh""r_$a" \
  "github""_pat_$a" "glpat""-$a" "npm""_$a" "xox""b-$a" "AK""IA$(rep A1 8)" "AS""IA$(rep A1 8)" "AI""za$a" \
  "xapp""-$a" "rk""_live_$a" "wh""sec_$a" "eyJ""${a}.eyJ$a" "AK""IA$(rep ABCD 4)" "12345678"":${a%???????}" $'\342\200\234'"gh""p_$a" "-----BEGIN OPENSSH"" PRIVATE KEY-----" "Authorization: Bear""er $a"; do
  fresh; printf 'Here it is: %s\n' "$key" >> "$note"; check
  expect "a key is found: ${key%%"$a"*}" 1 "SECRET scout_drop_20260105_140212.md:3 "
  refute "the key is not printed: ${key%%"$a"*}" "$key"
done

for key in "sk""-learn-pipeline-notes-for-spring" "hf""_datasetsforbakers"; do
  fresh; printf -- '- %s\n' "$key" >> "$note"; check
  expect "a long word with no digit is not a key: $key" 0 "no problems found."
done

# --- a password word with a value that looks like a password: fail -----------------
# Each line holds @, and the value after the ~ goes there.

while IFS='~' read -r line value; do
  fresh; printf '%s\n' "${line/@/$value}" >> "$note"; check
  expect "a password is found: ${line/@/$value}" 1 "SECRET scout_drop_20260105_140212.md:3 "
  refute "the value is not printed: $value" "$value"
done << 'EOF'
Password: @~hunter22
- password = @~hunter22
export DB_PASSWORD="@"~s3cr3t!
{"api_key": "@"}~abcd1234efgh
**Password:** @~hunter22
Password: `@`~hunter22
client_secret: @~9f8e7d6c5b
access token: @~a1b2c3d4e5
private key: @~k9f8e7d6c5
PIN: @~4829
PIN code: @~4829
Sign-in code: @~482913
Login code: @~482913
Backup codes: @~48291377
Door code: @~4829
Passcode: @~482913
Passphrase: @~horse-7-battery
recovery code: @~abcd-1234
Recovery key: @~abcd-1234-efgh
password: '@ horse battery'~correct1
api-key=@~k3y-value-here
API_KEY: @~hunter22
Password: @~P@ssword
Password: @ (old one)~P@ssw0rd
Wifi password: @~bakery2026
Password for the wifi: @~bakery2026
Password (new): @~hunter22
passwords: @~hunter22
The password is @.~hunter22
The password is "@".~hunter22
Password is: @~hunter22
Password:	@~hunter22
“Password: @”~hunter22
{"accessToken": "@"}~a1b2c3d4e5f6
dbPassword=@~hunter22
pw: @~hunter22
Verification code: @~482913
postgres://bob:@@db.example.com/shop~hunter22
pwd=@~hunter22
| Password | @ |~hunter22
API key: https://example.com/v1?token=@~a1b2c3d4e5
password=<user>&token=@~a1b2c3d4e5
EOF

# --- a password word with a value that may be plain words: warn ---------------------

while IFS='~' read -r line value; do
  fresh; printf '%s\n' "${line/@/$value}" >> "$note"; check
  expect "it may be a password: ${line/@/$value}" 0 "WARN   scout_drop_20260105_140212.md:3 "
  refute "the value is not printed: $value" "$value"
  expect "a pass says that there are warnings" 0 "1 warning(s)"
done << 'EOF'
Password: @~hunter
Password: @~ab12!
Password: @~8675309!
password: @ horse battery staple~correct
secret = @~opensesame
Recovery phrase: @ banana cherry dog~apple
EOF

# --- ordinary notes: nothing -------------------------------------------------------

while IFS= read -r line; do
  fresh; printf '%s\n' "$line" >> "$note"; check
  expect "an ordinary line passes: $line" 0 "OK: 2 files checked, no problems found."
  refute "and gives no warning: $line" "WARN"
done << 'EOF'
- The bank asked for a new password. It is in the password manager.
- Password: <ask the owner>
- Password: `<secret>`
- Password: [REDACTED]
- Password: ********
- Password: {{vault.password}}
- Password: YOUR_PASSWORD
- Password:
- password: ""
- Password: in the password manager
- Password: see the password manager
- Password: “see the manager”
- Password: 1Password
- Password: settings.json
- Private key: ~/.ssh/id_ed25519
- The password is required on page 2.
- 1Password: $4.99/mo
| 1Password | $36/yr |
- API key: not needed
- API key: https://vault.example.com/items/42a
- API key: www.example.com/keys/42a
- PIN: none
- The secret to good bread: time.
- The secret: don’t rush the dough.
- Secret: crème fraîche in the filling
- The secret: 24-hour cold proof.
- Token: OAuth2
- Design token: --color-red-500
- Version pin: react@18.2.0
- Pins: 1000 ordered
| Pin | GPIO17 |
- Passwords: 2026 audit
- Login codes: 1200 sent last week
- Password: 90-day rotation
password=$db_password
- Password: ${DB_PASSWORD}
- Password: op://vault/item/42a
- Password: xxxx-xxxx-1234
- Password: REDACTED-2026
password = process.env.DB_PASSWORD_2
token = getToken2(user)
- Spin: 4 times.
- The pin is on the map.
- Risk: task-management-for-the-spring-2026-launch
- Tokens: 20 for the raffle.
- Order 1234567.89 of flour
- src: calendar, Jan 5 10:12 AM
- The bearer of the ticket gets bread.
- Monkey: 12345678
- Token count: 48213
- Shopping: 4 eggs
EOF

# --- where it looks ----------------------------------------------------------------

for place in PROTOCOL.md README.md .env 2026-01/scout_drop_20260105_140212.md .hidden/notes.txt \
  retired/2026-01/PROTOCOL_20260105.md retired/2026-01/ABOUTME_scout_20260105.md; do
  fresh; mkdir -p "$(dirname "$box/$place")"; printf 'Password: hunter22\n' >> "$box/$place"; check
  expect "it looks in $place" 1 "SECRET $place:"
done

fresh; mkdir -p "$box/.git/hooks"; printf 'Password: hunter22\n' > "$box/.git/hooks/x"; check
expect "it does not look inside .git" 0 "OK: 2 files checked"

fresh; printf 'P\0a\0s\0s\0w\0o\0r\0d\0:\0 \0h\0u\0n\0t\0e\0r\0002\0002\0' > "$box/drop_20260105_091500.txt"; check
expect "it reads UTF-16 text" 1 "SECRET drop_20260105_091500.txt:1 "

fresh; real="$box"; box="$real-link"; ln -s "$real" "$box"; printf 'Password: hunter22\n' >> "$note"; check
expect "a link to the archive is followed" 1 "SECRET scout_drop_20260105_140212.md:3 "
box="$real/"; check
expect "a slash at the end changes nothing" 1 "SECRET scout_drop_20260105_140212.md:3 "

fresh; for ((i = 0; i < 24; i++)); do printf '%s\0' "$(cut -c$((i + 1)) <<< "gh""p_$a")"; done > "$box/drop_20260105_091500.txt"; check
expect "it finds a key in UTF-16 text" 1 "SECRET drop_20260105_091500.txt:1 "

fresh; printf 'one\r\nPassword: hunter22\r\n' > "$box/drop_20260105_091500.txt"; check
expect "Windows line ends are fine" 1 "SECRET drop_20260105_091500.txt:2 "

fresh; printf 'Password:\r\n' > "$box/drop_20260105_091500.txt"; check
refute "an empty password with a Windows line end is nothing" "WARN"

fresh; printf 'Password: hunter22\nok\nPIN: 4829\n' >> "$note"; check
expect "every line is named" 1 "SECRET scout_drop_20260105_140212.md:3,5 "

fresh; printf 'Password: hunter22\n' > "$box/bad"$'\n''name'$'\033''.md'; check
expect "a file with a line break in its name is read" 1 "SECRET badname.md:1 "

fresh; printf 'Password: hunter22\n' > "$box/-n.md"; check
expect "a name that starts with a dash is read" 1 "SECRET -n.md:1 "

fresh; echo x > "$box/.drop_20260106_091500.md.icloud"; check
expect "a file that iCloud has not downloaded is told" 1 "UNREAD .drop_20260106_091500.md.icloud"

fresh; mkdir "$work/stub"; printf '#!/bin/sh\nexit 1\n' > "$work/stub/tr"; chmod +x "$work/stub/tr"
out="$(PATH="$work/stub:$PATH" "$here/check-archive.sh" "$box" 2>&1)"; code=$?
expect "a file that fails while it is read is not called clean" 1 "UNREAD"

if [ "$(id -u)" -ne 0 ]; then
  fresh; echo x > "$box/drop_20260105_091500.md"; chmod 000 "$box/drop_20260105_091500.md"; check
  expect "a file it cannot open fails" 1 "UNREAD drop_20260105_091500.md"
  fresh; mkdir "$box/closed"; chmod 000 "$box/closed"; check
  expect "a folder it cannot open fails" 1 "UNREAD closed"
  chmod 700 "$box/closed"
fi

echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
