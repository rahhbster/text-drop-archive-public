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
#
# Exits 1 if any check fails. This is a helper, not a guarantee:
# it catches common slips, and you still need to read your files.

set -uo pipefail

if [ "$#" -ne 1 ] || [ ! -d "$1" ]; then
  echo "Usage: $0 <folder>" >&2
  exit 1
fi

folder="$1"
fail=0
count=0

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
  first_line="$(head -n 1 "$path")"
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
  elif [ "$any" -gt 1 ]; then
    echo "PROTO  PROTOCOL.md has more than one 'Protocol:' line in its first 10 lines"
    fail=1
  elif [ "$good" -ne 1 ]; then
    echo "PROTO  PROTOCOL.md has a 'Protocol:' line that does not read as 'Protocol: <name> <MAJOR.MINOR>'"
    fail=1
  fi
fi

if [ "$count" -eq 0 ]; then
  echo "No files found in $folder"
  exit 1
fi

if [ "$fail" -eq 0 ]; then
  echo "OK: $count files checked, no problems found."
fi
exit "$fail"
