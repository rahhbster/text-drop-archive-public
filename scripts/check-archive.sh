#!/usr/bin/env bash
# Check a text drop archive against the protocol.
#
# Usage: scripts/check-archive.sh <folder>
#
# Checks:
#   1. File names follow the naming patterns.
#   2. Agent drops contain at least one "src:" line.
#   3. No email addresses or phone numbers appear in any file.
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
  if [ "$kind" = "agent" ] && [ "$is_agent_drop" -eq 1 ] && ! grep -q 'src:' "$path"; then
    echo "SRC    $name has no 'src:' line"
    fail=1
  fi

  # 3. Personal data (the protocol file itself only uses placeholders)
  if [ "$kind" != "protocol" ]; then
    if grep -E -n "$email_re" "$path" >/dev/null 2>&1; then
      echo "PII    $name appears to contain an email address"
      fail=1
    fi
    if grep -E -n "$phone_re" "$path" >/dev/null 2>&1; then
      echo "PII    $name appears to contain a phone number"
      fail=1
    fi
  fi
done

if [ "$count" -eq 0 ]; then
  echo "No files found in $folder"
  exit 1
fi

if [ "$fail" -eq 0 ]; then
  echo "OK: $count files checked, no problems found."
fi
exit "$fail"
