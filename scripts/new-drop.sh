#!/usr/bin/env bash
# Create a new, correctly named drop file in your archive.
#
# Usage: scripts/new-drop.sh <folder> <author> [drop|log]
#
#   <author>  an agent name, or "owner" for your own notes
#   drop      (default) a note or output file
#   log       an agent work log
#
# Prints the path of the new file. Never overwrites an existing file.

set -euo pipefail
set -o noclobber

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  echo "Usage: $0 <folder> <author|owner> [drop|log]" >&2
  exit 1
fi

folder="$1"
author="$2"
kind="${3:-drop}"

[ -d "$folder" ] || { echo "Folder not found: $folder" >&2; exit 1; }

case "$author" in
  *[!A-Za-z0-9-]* | "")
    echo "Author must use letters, digits and hyphens only." >&2
    exit 1
    ;;
esac

case "$kind" in
  drop)
    stamp="$(date +%Y%m%d_%H%M%S)"
    if [ "$author" = "owner" ]; then
      name="drop_${stamp}.md"
    else
      name="${author}_drop_${stamp}.md"
    fi
    ;;
  log)
    [ "$author" != "owner" ] || { echo "Logs are for agents, not the owner." >&2; exit 1; }
    stamp="$(date +%Y%m%d_%H%M)"
    name="${author}_log_${stamp}.md"
    ;;
  *)
    echo "Kind must be 'drop' or 'log'." >&2
    exit 1
    ;;
esac

path="$folder/$name"
if [ -e "$path" ]; then
  echo "Already exists: $path (wait a second, or a minute for a log, and try again)" >&2
  exit 1
fi

title="$(date '+%Y-%m-%d %H:%M')"
if [ "$kind" = "log" ]; then
  body="$(printf '# %s log, %s\n\n## Now\n\n## Done since last run\n\n## Waiting on owner\n\n## Questions for other agents\n\n## Answers to other agents\n' "$author" "$title")"
else
  body="$(printf '# Note, %s\n\n' "$title")"
fi

# noclobber makes the shell refuse to replace a file that appeared since the check above.
if ! { printf '%s\n' "$body" > "$path"; } 2>/dev/null; then
  if [ -e "$path" ] || [ -L "$path" ]; then
    echo "Already exists: $path (wait a second, or a minute for a log, and try again)" >&2
  else
    echo "Cannot write: $path" >&2
  fi
  exit 1
fi

echo "$path"
