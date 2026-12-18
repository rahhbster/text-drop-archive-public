#!/usr/bin/env bash
# Look for private data in the files of this repository before a release.
#
# Usage: scripts/privacy-check.sh [denylist-file]
#
# Always checks every tracked text file for:
#   - email addresses (except placeholders such as name@example.com)
#   - phone numbers
#   - home folder paths (/Users/<name>, /home/<name>, C:\Users\<name>)
#   - access tokens and API keys
#   - long file ids from cloud drives
#   - public IP addresses
#
# The denylist is optional. It is a plain text file with one pattern (extended
# regex, case ignored) per line; lines that start with # are skipped. Keep it
# OUTSIDE this repository: a public list of private names would leak them.
# Give it as the first argument or in PRIVACY_DENYLIST. With a denylist, the
# check also reads every commit message and author name.
#
# A hit prints the file, the line and the kind of match, never the match
# itself, so the output is safe to share.
#
# Exits 1 if anything is found.

set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1
deny="${1:-${PRIVACY_DENYLIST:-}}"
fail=0

# kind<TAB>pattern
checks="$(cat <<'EOF'
email	[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}
phone	(^|[^0-9.])(\+?1[ .-])?\(?[2-9][0-9]{2}\)?[ .-][0-9]{3}[ .-][0-9]{4}([^0-9]|$)
home folder	/Users/[A-Za-z][A-Za-z0-9._-]*|/home/[a-z][a-z0-9._-]*|[Cc]:\\Users\\[A-Za-z]
token	(ghp_|gho_|ghs_|github_pat_|xox[abp]-|sk-[A-Za-z0-9]{16}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30})
drive id	(drive|docs)\.google\.com/[^ )]*/d/|[?&]id=[A-Za-z0-9_-]{25,}
ip address	(^|[^0-9.])([0-9]{1,3}\.){3}[0-9]{1,3}([^0-9.]|$)
EOF
)"

# Text that is allowed even though it matches a pattern above.
allow='@example\.(com|org|net)|noreply@anthropic\.com|git@github\.com|users\.noreply\.github\.com|@host\.local|/home/user\b|/home/runner\b|(^|[^0-9.])(127\.0\.0\.1|0\.0\.0\.0|10\.[0-9.]+|192\.168\.[0-9.]+)([^0-9.]|$)'

files="$(git ls-files | grep -v -E '\.(png|jpg|jpeg|gif|ico|woff2?)$' | grep -v -x 'scripts/privacy-check.sh')"

scan() {
  # $1 = kind, $2 = pattern, $3 = 1 to ignore case
  local flag=""
  [ "$3" -eq 1 ] && flag="-i"
  local hits
  # shellcheck disable=SC2086
  hits="$(printf '%s\n' "$files" | tr '\n' '\0' | xargs -0 grep -n -I -E $flag -- "$2" 2>/dev/null |
    grep -v -i -E -- "$allow" || true)"
  if [ -n "$hits" ]; then
    printf '%s\n' "$hits" | awk -F: -v k="$1" '{ print "PRIVATE " $1 ":" $2 "  (" k ")" }'
    fail=1
  fi
}

while IFS="$(printf '\t')" read -r kind pattern; do
  [ -n "$kind" ] && scan "$kind" "$pattern" 0
done <<< "$checks"

if [ -n "$deny" ]; then
  if [ ! -f "$deny" ]; then
    echo "FAIL    denylist $deny not found"
    exit 1
  fi
  case "$(cd "$(dirname "$deny")" && pwd)/" in
    "$root"/*)
      echo "FAIL    the denylist is inside this repository. Move it outside, so it is never committed."
      exit 1 ;;
  esac
  history="$(git log --all --format='%an %ae %cn %ce %s %b')"
  n=0
  while IFS= read -r pattern; do
    pattern="${pattern%$'\r'}"
    case "$pattern" in ''|'#'*) continue ;; esac
    n=$((n + 1))
    scan "denylist pattern $n" "$pattern" 1
    if grep -q -i -E -- "$pattern" <<< "$history"; then
      echo "PRIVATE commit history  (denylist pattern $n)"
      fail=1
    fi
  done < "$deny"
  echo "Denylist: $n patterns checked against files and commit history."
else
  echo "Note: no denylist given, so only the general patterns were checked."
fi

if [ "$fail" -eq 0 ]; then
  echo "OK: no private data found in $(printf '%s\n' "$files" | wc -l | tr -d ' ') files."
fi
exit "$fail"
