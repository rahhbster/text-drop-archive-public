#!/usr/bin/env bash
# Check that a release's version numbers agree (docs/versioning.md).
#
# Usage: scripts/release-check.sh [tag]
#
# Checks:
#   1. templates/PROTOCOL.md has exactly one "Protocol: text-drop MAJOR.MINOR"
#      line in its first 10 lines.
#   2. The newest numbered entry in CHANGELOG.md ("## MAJOR.MINOR (date)")
#      has the same number.
#   3. examples/text-drops/PROTOCOL.md is the same as the template.
#   4. If a tag is given (for example v1.1), it has the same number.
#   5. If a tag is given, scripts/privacy-check.sh passes with the private
#      denylist named in PRIVACY_DENYLIST (kept outside this repository).
#
# Exits 1 if any check fails.

set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
fail=0

top="$(head -n 10 "$root/templates/PROTOCOL.md" | tr -d '\r')"
lines=$(grep -Ec '^Protocol: text-drop [0-9]+\.[0-9]+ *$' <<< "$top" || true)
if [ "$lines" -ne 1 ]; then
  echo "FAIL   templates/PROTOCOL.md needs exactly one 'Protocol: text-drop MAJOR.MINOR' line in its first 10 lines"
  exit 1
fi
proto="$(grep -E '^Protocol: text-drop ' <<< "$top" | awk '{print $3}')"

log="$(grep -E '^## [0-9]+\.[0-9]+ ' "$root/CHANGELOG.md" | head -n 1 | awk '{print $2}')"
if [ "$proto" != "$log" ]; then
  echo "FAIL   PROTOCOL.md says $proto but the newest CHANGELOG entry is ${log:-missing}"
  fail=1
fi

if ! diff -q "$root/templates/PROTOCOL.md" "$root/examples/text-drops/PROTOCOL.md" >/dev/null; then
  echo "FAIL   examples/text-drops/PROTOCOL.md differs from templates/PROTOCOL.md"
  fail=1
fi

if [ "$#" -ge 1 ]; then
  case "$1" in
    v[0-9]*.[0-9]*) ;;
    *) echo "FAIL   tag $1 must look like vMAJOR.MINOR"; fail=1 ;;
  esac
  tag="${1#v}"
  if [ "$tag" != "$proto" ]; then
    echo "FAIL   tag $1 does not match protocol $proto"
    fail=1
  fi
fi

if [ "$#" -ge 1 ]; then
  if [ -z "${PRIVACY_DENYLIST:-}" ]; then
    echo "FAIL   set PRIVACY_DENYLIST to your private denylist before a release (see docs/versioning.md)"
    fail=1
  elif ! bash "$root/scripts/privacy-check.sh" "$PRIVACY_DENYLIST"; then
    fail=1
  fi
fi

if [ "$fail" -eq 0 ]; then
  echo "OK: protocol $proto, changelog $log${1:+, tag $1}"
fi
exit "$fail"
