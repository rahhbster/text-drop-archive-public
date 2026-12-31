#!/usr/bin/env bash
# Check a text drop archive against the protocol.
#
# Usage: scripts/check-archive.sh <folder>
#
# Checks:
#   1. File names follow the naming patterns.
#   2. Agent drops contain at least one "src:" line.
#   3. No email addresses or phone numbers appear in any file.
#   4. Files under retired/YYYY-MM/ are named <name>_YYYYMMDD[_N].md|.txt
#      and pass check 3 too.
#   5. PROTOCOL.md has one readable 'Protocol: <name> <MAJOR.MINOR>' line
#      in its first 10 lines (docs/versioning.md). No line is a warning.
#   6. No passwords or keys, in any file, subfolder or hidden file (links and
#      .git are skipped). It finds a password when the word and the value are
#      on one line, as in "Password: x", "password = x" or "password is x".
#      A password in plain words ("Password: hunter") is only a warning,
#      because an ordinary sentence can look the same.
#      Prints the file and line number, never the text.
#
# Exits 1 if any check fails. This is a helper, not a guarantee:
# it catches common slips, and you still need to read your files.

set -uo pipefail

if [ "$#" -ne 1 ] || [ ! -d "$1" ]; then
  echo "Usage: $0 <folder>" >&2
  exit 1
fi

folder="$1"
[ "$folder" = "/" ] || folder="${folder%/}"
fail=0
count=0
warnings=0

email_re='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
phone_re='(\+?[0-9]{1,2}[ .-])?(\([0-9]{3}\)|[0-9]{3})[ .-][0-9]{3}[ .-][0-9]{4}'

check_pii() {
  if grep -E -n "$email_re" "$2" >/dev/null 2>&1; then
    echo "PII    $1 appears to contain an email address"
    fail=1
  fi
  if grep -E -n "$phone_re" "$2" >/dev/null 2>&1; then
    echo "PII    $1 appears to contain a phone number"
    fail=1
  fi
}

for path in "$folder"/*; do
  [ -f "$path" ] || continue
  name="$(basename "$path")"
  count=$((count + 1))

  # 1. Naming
  case "$name" in
    PROTOCOL.md|README.md) kind="protocol" ;;
    ABOUTME_*.md)          kind="aboutme" ;;
    drop_[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_[0-9][0-9][0-9][0-9][0-9][0-9].md|drop_[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_[0-9][0-9][0-9][0-9][0-9][0-9].txt)
      kind="owner" ;;
    *_drop_[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_[0-9][0-9][0-9][0-9][0-9][0-9].md|*_drop_[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_[0-9][0-9][0-9][0-9][0-9][0-9].txt)
      kind="agent" ;;
    *_log_[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_[0-9][0-9][0-9][0-9].md|*_log_[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_[0-9][0-9][0-9][0-9].txt)
      kind="agent" ;;
    *)
      echo "NAME   $name does not match a naming pattern (see PROTOCOL.md section 3)"
      fail=1
      kind="unknown"
      ;;
  esac

  # 2. Sources
  case "$name" in *_drop_*) is_agent_drop=1 ;; *) is_agent_drop=0 ;; esac
  # A pointer file ("Retire old text" in PROTOCOL.md) starts with previous: and needs no src:.
  first_line="$(head -n 1 "$path" | tr -d '\000')"
  case "$first_line" in previous:*) is_agent_drop=0 ;; esac
  if [ "$kind" = "agent" ] && [ "$is_agent_drop" -eq 1 ] && ! grep -q 'src:' "$path"; then
    echo "SRC    $name has no 'src:' line"
    fail=1
  fi

  # 3. Personal data (the protocol file itself only uses placeholders)
  if [ "$kind" != "protocol" ]; then
    check_pii "$name" "$path"
  fi
done

# 4. Retired copies ("Retire old text" in PROTOCOL.md): retired/YYYY-MM/<name>_YYYYMMDD[_N].<ext>
for path in "$folder"/retired/* "$folder"/retired/*/*/*; do
  [ -f "$path" ] || continue
  count=$((count + 1))
  echo "NAME   ${path#"$folder"/} is not in a retired/YYYY-MM/ folder"
  fail=1
  check_pii "${path#"$folder"/}" "$path"
done
for path in "$folder"/retired/*/*; do
  [ -f "$path" ] || continue
  month="$(basename "$(dirname "$path")")"
  name="$(basename "$path")"
  label="retired/$month/$name"
  count=$((count + 1))
  case "$month" in
    [0-9][0-9][0-9][0-9]-0[1-9]|[0-9][0-9][0-9][0-9]-1[0-2]) ;;
    *) echo "NAME   $label is not in a retired/YYYY-MM/ folder"; fail=1 ;;
  esac
  if ! grep -Eq '^[^_][^/]*_[0-9]{8}(_[0-9]{1,2})?\.(md|txt)$' <<< "$name"; then
    echo "NAME   $label does not match <name>_YYYYMMDD.md or .txt (see PROTOCOL.md, Retire old text)"
    fail=1
  fi
  if ! grep -Eq '^PROTOCOL_[0-9]{8}(_[0-9]{1,2})?\.md$' <<< "$name"; then
    check_pii "$label" "$path"
  fi
done

# 5. The Protocol: line (docs/versioning.md)
proto="$folder/PROTOCOL.md"
if [ -f "$proto" ]; then
  top="$(head -n 10 "$proto" | tr -d '\r')"
  any=$(grep -c '^Protocol:' <<< "$top" || true)
  good=$(grep -Ec '^Protocol: [a-z0-9][a-z0-9-]* [0-9]+\.[0-9]+ *$' <<< "$top" || true)
  if [ "$any" -eq 0 ]; then
    echo "WARN   PROTOCOL.md has no 'Protocol: <name> <MAJOR.MINOR>' line in its first 10 lines (see docs/versioning.md)"
    warnings=$((warnings + 1))
  elif [ "$any" -gt 1 ]; then
    echo "PROTO  PROTOCOL.md has more than one 'Protocol:' line in its first 10 lines"
    fail=1
  elif [ "$good" -ne 1 ]; then
    echo "PROTO  PROTOCOL.md has a 'Protocol:' line that does not read as 'Protocol: <name> <MAJOR.MINOR>'"
    fail=1
  fi
fi

# 6. Passwords and keys. LC_ALL=C reads bytes, so text in any language or encoding is searched.
export LC_ALL=C
text="$(mktemp "${TMPDIR:-/tmp}/check-archive.XXXXXX")" || exit 1
trap 'unlink "$text"' EXIT

# Some key shapes and key words come from agent-memory, Copyright (c) 2026
# Tigerless Labs, MIT License. See THIRD-PARTY-NOTICES.md.
key_re='(^|[^A-Za-z0-9])(gh[oprsu]_[A-Za-z0-9]{16,}|github[_]pat_[A-Za-z0-9_]{16,}|glpat-[A-Za-z0-9_-]{16,}|npm_[A-Za-z0-9]{16,}|xox[a-z]-[A-Za-z0-9-]{16,}|xapp-[A-Za-z0-9-]{16,}|[rs]k[-_][A-Za-z0-9_-]{16,}|whsec_[A-Za-z0-9]{16,}|gsk_[A-Za-z0-9]{16,}|hf_[A-Za-z0-9]{16,}|xai-[A-Za-z0-9]{16,}|AIza[0-9A-Za-z_-]{30,}|eyJ[A-Za-z0-9_-]{10,}\.eyJ|[0-9]{8,10}:[A-Za-z0-9_-]{35}|[A-Za-z][A-Za-z0-9+.-]*://[^][:space:]/:@]+:[^][:space:]/@]+@|[Bb]earer +[A-Za-z0-9._~+/-]{16,})'
sure_re='(^|[^A-Za-z0-9])(AKIA|ASIA)[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY'
word_re='(^|[^a-z0-9]|client|access|auth|refresh|db|my)(passwords?|passwd|pwd|pw|passcode|passphrase|pin( code)?|secret|token|(sign-in|login|security|recovery|verification|backup|door|gate|alarm) codes?|recovery (key|phrase)|(private|secret|api|access)[ _-]?key)'
value_re="( \\([a-z0-9 ]+\\)| for [a-z ]+)?([\"'\`*_ ]*[:=|][\"'\`*_ |]*| is:? [\"'\`*_]*)([^][:space:]\"'\`|,;&?]+)"

# Prints "bad", "maybe" or nothing for one match of word_re and value_re.
judge() {
  shopt -s nocasematch
  [[ "$1" =~ $word_re$value_re ]] || return
  local word="${BASH_REMATCH[2]}" sep="${BASH_REMATCH[8]}" value="${BASH_REMATCH[9]}"
  value="$(tr -d '\200-\377' <<< "$value")" # a curly quote or an accent is not a symbol
  while [[ "$value" == *[.\)*_] ]]; do value="${value%?}"; done
  case "$value" in # a placeholder, a link, a path, a file name, code, or "90-day"
    '' | '<'* | '['* | '{'* | '-'* | '%'* | '='* | '$'\{* | *'('* | *://* | www.* | '~'* | /* | ./* | your* | redacted* | xxx* | todo | null | 1password | \
      process.env* | os.* | config.* | *.md | *.txt | *.json | *.toml | *.y*ml | *.env | *.env.* | *.pdf) return ;;
  esac
  [[ "$value" =~ ^\$[a-z_]+$ || "$value" =~ ^[0-9]+-[a-z]+$ ]] && return

  local letter=0 digit=0 symbol=0 long="${#value}"
  [[ "$value" == *[a-z]* ]] && letter=1
  [[ "$value" == *[0-9]* ]] && digit=1
  [[ "$value" == *[!a-z0-9/-]* ]] && symbol=1
  case "$word" in
    pin*) if [[ "$value" =~ ^[0-9]{4,12}$ ]]; then echo bad; fi; return ;;
    pass* | pw* | *code*)
      if [ "$letter$digit$symbol" = 010 ] && [[ "$value" != *[!0-9]* ]]; then
        # "Passwords: 2026 audit" is about passwords, so more than one needs a longer number.
        if [ "$long" -ge 6 ] || { [ "$long" -ge 4 ] && [[ "$word" != *s ]]; }; then echo bad; fi
        return
      elif [ "$letter" -eq 1 ] && [ "$long" -ge 6 ] && [ "$((digit + symbol))" -gt 0 ]; then
        echo bad; return
      fi ;;
    *)
      if [ "$letter$digit" = 11 ] && [ "$long" -ge 8 ]; then echo bad; return; fi
      if [[ "$word" != recovery* && "$sep" != *=* ]]; then return; fi ;;
  esac
  if [[ "$sep" == " is"* ]]; then return; fi
  case "$value" in
    a | an | and | ask | changed | check | for | from | in | is | it | its | kept | my | n/a | needed | never | no | none | not | on | \
      only | or | our | please | required | reset | same | saved | see | stored | tbd | the | to | unknown | use | via | with | yes) ;;
    *) echo maybe ;;
  esac
}

# Joins line numbers: "3 3 5" becomes "3,5".
join_lines() { tr ' ' '\n' <<< "$1" | grep . | sort -n -u | paste -s -d , -; }

check_secrets() { # check_secrets <path> <label>
  local hit bad="" maybe=""
  # Dropping zero bytes makes UTF-16 text readable too.
  if ! { tr -d '\000\r' < "$1" | tr '\t' ' '; } > "$text" 2>/dev/null; then
    unread "$2"
    return
  fi
  # Most files have nothing like a key, so one quick look comes first.
  grep -aiqE -e "$key_re|$sure_re|$word_re$value_re" "$text" || return 0
  while IFS= read -r hit; do
    bad="$bad ${hit%%:*}"
  done < <(grep -anoE -e "$key_re" "$text" | grep -aE '^[0-9]+:.*[0-9]'; grep -anoE -e "$sure_re" "$text")
  while IFS= read -r hit; do
    case "$(judge "${hit#*:}")" in
      bad) bad="$bad ${hit%%:*}" ;;
      maybe) maybe="$maybe ${hit%%:*}" ;;
    esac
  done < <(grep -anoiE -e "$word_re$value_re" "$text")
  if [ -n "$bad" ]; then
    echo "SECRET $2:$(join_lines "$bad") looks like a password or a key. Owner: change it, then take it out of the file."
    fail=1
  fi
  if [ -n "$maybe" ]; then
    echo "WARN   $2:$(join_lines "$maybe") may hold a password. Owner: please look."
    warnings=$((warnings + 1))
  fi
}

unread() { echo "UNREAD $1 could not be opened, so it was not checked"; fail=1; }

while IFS= read -r -d '' path; do
  label="$(tr -d '[:cntrl:]' <<< "${path#"$folder"/}")"
  case "${path##*/}" in .*.icloud) unread "$label"; continue ;; esac # iCloud has not downloaded it
  if [ ! -r "$path" ] || { [ -d "$path" ] && [ ! -x "$path" ]; }; then
    unread "$label"
  elif [ -f "$path" ]; then
    check_secrets "$path" "$label"
  fi
done < <(find -H "$folder" -name .git -prune -o \( -type f -o -type d \) -print0 2>/dev/null)

if [ "$count" -eq 0 ]; then
  echo "No files found in $folder"
  exit 1
fi

if [ "$fail" -eq 0 ]; then
  if [ "$warnings" -gt 0 ]; then
    echo "OK: $count files checked, no problems found, $warnings warning(s) to look at."
  else
    echo "OK: $count files checked, no problems found."
  fi
fi
exit "$fail"
