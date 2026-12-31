# Changelog

One number is used. See [docs/versioning.md](docs/versioning.md).

## Unreleased

### Added
- Private drops, an optional add-on: a second folder for sensitive files, with one room for each agent or project. Guide: [docs/private-drops.md](docs/private-drops.md). Rules: `templates/PRIVATE-PROTOCOL.md` (`private-drop 1.0`). The base protocol and its nine rules do not change.
- `scripts/init-private-drops.sh` makes the folder and its rooms. `scripts/check-private-drops.sh` checks the place, the permissions, the names, and text that looks like a password. `scripts/test-private-drops.sh` tests both, and CI runs it.
- `docs/security-stories.md` and `docs/security-decisions.md`: a new folder takes on the sharing of the folder it is made in.
- Website: a panel about private drops under the rules, and a link to the guide.

### Changed
- `scripts/check-archive.sh` also looks for passwords and keys, in every file, subfolder and hidden file. Something that looks like one fails the check. A password in plain words is a warning. It prints the file and line number, never the text. `scripts/test-check-archive.sh` tests this, and CI runs it. Part of #4.
- `THIRD-PARTY-NOTICES.md`: the notice for the key shapes that come from agent-memory (MIT).

## 1.1 (2026-12-17)

### Added
- Docs: [Keeping it private](docs/security.md), [security stories](docs/security-stories.md), [security decisions](docs/security-decisions.md). Status: proposal.
- `docs/critique.md`: an AI review of the repo's claims, with a tracking table.
- `docs/versioning.md`, `ROADMAP.md`, `docs/backlog.md`.
- Scripts: `new-drop.sh` and `init-archive.sh` no longer overwrite a file when two runs start together.
- Landing page and `memory.textdrop.md` site, social preview images, logos.
- Protocol: "Retire old text" under rule 4. Before an agent changes a file that already exists, it saves the old text in `retired/YYYY-MM/` and starts the new text with `previous:` and `reason:` lines. Nothing is deleted. Files in `retired/` are frozen. Resolves #23 (folder named `retired/`, not `archive/`).
- `scripts/check-archive.sh`: checks files under `retired/` for name format and personal data, and skips the `src:` check for a pointer file.
- Example archive: a retired copy of `ABOUTME_scout.md`, so CI tests the new check.

### Changed
- Wording softened where the docs promised more than the rules deliver (add-only, re-read, "check each other's work").
- `docs/privacy-and-safety.md`: new section "Enforce it if you can".

### Release process (#24)
- `PROTOCOL.md` now carries the line `Protocol: text-drop 1.1` near the top. It replaces `Protocol version: 1.0`. See [docs/versioning.md](docs/versioning.md).
- `templates/agent-log.md` and the example logs carry the same line.
- `scripts/check-archive.sh` checks the `Protocol:` line in a folder's `PROTOCOL.md`: two lines, or one it cannot read, fail the check. No line at all is a warning, so a 1.0 archive still passes.
- `scripts/release-check.sh`: the number in `templates/PROTOCOL.md`, the newest numbered CHANGELOG entry and the tag must match before a release.
- The README badge links to this changelog and holds no number.
- `scripts/privacy-check.sh` looks for emails, phone numbers, home folders, tokens, drive ids and IP addresses in every file. CI runs it. Before a tag, `release-check.sh` also runs it with a private denylist that stays outside the repo, and checks commit history too.

### Not fixed yet
See the open issues: #1, #2, #3, #4, #5, #8 and the security items #15 to #19. Issue #8 (plain text in rule 1) is not in 1.1.

## 1.0 (2026-12-02)

First release. `PROTOCOL.md` says `Protocol version: 1.0`.
