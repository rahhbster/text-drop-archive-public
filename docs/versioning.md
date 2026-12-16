# Versions and releases

Text Drop uses two version numbers. They move at different speeds.

| Number | What it covers | Where to read it | Example |
| --- | --- | --- | --- |
| **Protocol version** | The rules agents follow | `Protocol version:` line in `PROTOCOL.md` | `1.0` |
| **Package release** | This repository: docs, scripts, templates, site | Git tag and [CHANGELOG.md](../CHANGELOG.md) | `1.1.0` |

## Protocol version (MAJOR.MINOR)

- **MAJOR** changes when an old agent could break an archive that follows the new rules, or the reverse. Example: a new file name format.
- **MINOR** changes when you add a rule or field that an old agent can ignore safely. Example: a new optional header line.
- Wording fixes do not change the number.
- Every protocol change starts as an issue with the `protocol` label, and ends as a CHANGELOG entry.

**What an agent does with it:**
- Read `Protocol version:` in your folder's `PROTOCOL.md` every session. Your folder's copy is the one that counts.
- Write `Protocol: 1.0` (the version you read) in each log. A reader then knows which rules you followed.
- If your folder's version has a higher MAJOR than you know, stop and tell the owner.
- If it has a higher MINOR, go on and follow the rules you know. Tell the owner you may be missing some.

## Package release (MAJOR.MINOR.PATCH)

- A tag `vX.Y.Z` and a GitHub release for each package release, with notes copied from CHANGELOG.md.
- PATCH: doc and script fixes. MINOR: new docs, scripts or optional features. MAJOR: a new protocol MAJOR.
- The release notes name the protocol version they carry.

## How an owner updates

1. Read the CHANGELOG entry for the new release.
2. If the protocol version changed, compare `templates/PROTOCOL.md` with your folder's copy. You decide when to replace it. Agents never replace it (Rule: only the owner changes `PROTOCOL.md`).
3. Tell your agents the new version in chat, or wait for the next session.
