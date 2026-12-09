#!/usr/bin/env bash
# Set up a new text drop archive.
#
# Usage: scripts/init-archive.sh <folder> [agent-name ...]
#
# Creates <folder>, copies PROTOCOL.md into it, and writes one
# ABOUTME_<agent>.md for each agent name you give. Never overwrites a file.

set -euo pipefail
set -o noclobber

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <folder> [agent-name ...]" >&2
  exit 1
fi

folder="$1"
shift

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
templates="$here/../templates"

mkdir -p "$folder"

if [ -e "$folder/PROTOCOL.md" ]; then
  echo "kept    $folder/PROTOCOL.md (already exists)"
else
  if { cat "$templates/PROTOCOL.md" > "$folder/PROTOCOL.md"; } 2>/dev/null; then
    echo "created $folder/PROTOCOL.md"
  else
    echo "kept    $folder/PROTOCOL.md (already exists)"
  fi
fi

for agent in "$@"; do
  case "$agent" in
    *[!A-Za-z0-9-]* | "")
      echo "skipped agent name '$agent' (use letters, digits and hyphens only)" >&2
      continue
      ;;
  esac
  target="$folder/ABOUTME_${agent}.md"
  if [ -e "$target" ]; then
    echo "kept    $target (already exists)"
  else
    content="$(sed "s/<agent>/${agent}/g" "$templates/ABOUTME_agent.md")"
    if { printf '%s\n' "$content" > "$target"; } 2>/dev/null; then
      echo "created $target"
    else
      echo "kept    $target (already exists)"
    fi
  fi
done

echo
echo "Next: give each agent access to '$folder' only, and paste"
echo "templates/agent-instructions.md into each agent's instructions."
