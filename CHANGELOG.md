# Changelog

One number is used. See [docs/versioning.md](docs/versioning.md).

## Unreleased (planned: Protocol 1.1)

### Added
- Docs: [Keeping it private](docs/security.md), [security stories](docs/security-stories.md), [security decisions](docs/security-decisions.md). Status: proposal.
- `docs/critique.md`: an AI review of the repo's claims, with a tracking table.
- `docs/versioning.md`, `ROADMAP.md`, `docs/backlog.md`.
- Scripts: `new-drop.sh` and `init-archive.sh` no longer overwrite a file when two runs start together.
- Landing page and `memory.textdrop.md` site, social preview images, logos.
- Protocol: "Retire old text" under rule 4. Before an agent changes a file that already exists, it saves the old text in `retired/YYYY-MM/` and starts the new text with `previous:` and `reason:` lines. Nothing is deleted. Files in `retired/` are frozen. Resolves #23 (folder named `retired/`, not `archive/`). Status: proposal.
- `scripts/check-archive.sh`: checks files under `retired/` for name format and personal data, and skips the `src:` check for a pointer file.
- Example archive: a retired copy of `ABOUTME_scout.md`, so CI tests the new check.

### Changed
- Wording softened where the docs promised more than the rules deliver (add-only, re-read, "check each other's work").
- `docs/privacy-and-safety.md`: new section "Enforce it if you can".

### Planned for 1.1 (proposals, not yet rules)
- `Protocol: text-drop 1.1` line in `PROTOCOL.md` and in logs (#24).
- File versioning (#23): see "Retire old text" under Added.

### Not fixed yet
See the open issues: #1, #2, #3, #4, #5, #8 and the security items #15 to #19.

## 1.0 (2026-12-02)

First release. `PROTOCOL.md` says `Protocol version: 1.0`.
