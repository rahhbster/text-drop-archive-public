# Roadmap

This is the plan in plain words. The GitHub issues are the source of truth. This file is a snapshot (last updated 2026-12-17). See [docs/backlog.md](docs/backlog.md) for the full list.

## Now: Protocol 1.0 (docs and scripts only)

- Docs that tell the truth about what the rules do and do not stop (#3, #5).
- Script fixes (#4).
- Privacy docs: [keeping it private](docs/security.md) (proposal, merged).
- Versions and a changelog ([docs/versioning.md](docs/versioning.md), [CHANGELOG.md](CHANGELOG.md)).

## Next: Protocol 1.1 (needs proposal, red-team and owner sign-off)

| Item | Issue |
| --- | --- |
| Rule 1 says "plain text files" | #8 |
| Rule 7 vs `@agent` messages; who may write `PROTOCOL.md` | #1 |
| Rule 4 vs add-only; time order; index size | #2 |
| `Protocol: text-drop 1.1` line in `PROTOCOL.md` and logs; one number; release check (#24) | #24 |
| File versioning: new file with `supersedes:`; only `ABOUTME` changes, old copy archived first | #23 |
| "New files" list (`## Read` in each log) | not filed yet |
| `ACCESS` file and the access-request note | #16 |
| Subfolders for large archives | #11 |
| Non-text files | #12 |

## Tools and docs

- `check-archive.sh` hardening (#4), a check that owner rights cannot be removed (#18).
- `audit.sh` owner-side check (#17).
- PowerShell scripts (#10).
- Keep-it-local text in README and install.md (#19).
- A worked setup example (#13).

## Optional add-ons (not part of the base protocol)

Each add-on is optional and runs on the owner's side. A chat-only user loses nothing by skipping it. Tracked in #22. They need no protocol number.

- Git as your history (#20): a repo kept outside the room, `history-check.sh`, `restore.sh`. A promise, not a lock.
- A rebuildable index (#21): a flat `INDEX.tsv` first, SQLite optional.
- Level 3 guide: separate accounts, off-machine log head, signed approvals.

## Rules for this roadmap

- The base protocol stays plain text, no server, no database.
- A protocol change starts as an issue with the `protocol` label, is red-teamed, and ends as a CHANGELOG entry.
- Nothing here is a promise of a date.
