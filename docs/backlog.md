# Backlog

Snapshot of the open issues on 2026-12-16. The issues are the source of truth: <https://github.com/rahhbster/text-drop-archive-public/issues>. The plan is in [ROADMAP.md](../ROADMAP.md).

Labels: `protocol` (a rules change, needs proposal and red-team), `security`, `scripts`, `documentation`, `bug`, `enhancement`, `add-on` (optional, owner-side).

| # | Title | Labels |
| --- | --- | --- |
| 1 | Protocol: reconcile Rule 7 with `@agent` messaging and `PROTOCOL.md` writability | documentation, enhancement |
| 2 | Protocol: Rule 4 vs add-only, local-time ordering, index scaling | documentation, enhancement |
| 3 | Fix Rule 6 violation in example archive; one definition of `unverified` | bug, documentation |
| 4 | Harden `check-archive.sh`; fix `new-drop.sh` validation | bug, enhancement |
| 5 | Qualify overclaimed guarantees across README, site and docs | documentation |
| 8 | Protocol: rule 1 says "plain text files", plus two warnings | |
| 10 | Windows: PowerShell versions of the helper scripts | enhancement, scripts |
| 11 | Scale: monthly subfolders and a checker that reads them | enhancement, protocol |
| 12 | Non-text files: PDFs, images and exports | documentation, protocol |
| 13 | Worked setup example for one common tool | documentation |
| 15 | Security epic: local-only files, rooms, access control | documentation, security |
| 16 | Protocol proposal: `ACCESS` file and access-request note | protocol, security |
| 17 | `audit.sh`: owner-side snapshot and change check | security, scripts |
| 18 | Check: owner rights cannot be removed by any file | security, scripts |
| 19 | Level 0 docs: keep-it-local box in README and install.md | documentation, security |
| 20 | Add-on: Git as your history | documentation, security, add-on |
| 21 | Add-on: rebuildable SQLite index | enhancement, scripts, add-on |
| 22 | Roadmap: optional add-ons | documentation, protocol, add-on |
| 23 | Protocol proposal: file versioning and an archive folder | enhancement, protocol |
| 24 | Protocol 1.1: `Protocol:` line in logs and release process | protocol |

Done (closed): PR #7 closed; PR #9 and PR #14 merged.

## How to add an item

Open an issue. For a rules change, use the protocol proposal template and add the `protocol` label.
