# Versions and releases

Status: **in use** from Protocol 1.1. `templates/PROTOCOL.md` carries the line `Protocol: text-drop 1.1`. Protocol 1.0 used the older form `Protocol version: 1.0`.

Text Drop uses **one number**. It is the protocol number. A release tag has the same number.

## The line

```
Protocol: text-drop 1.1
```

- It starts at column 0, in the first 10 lines of `PROTOCOL.md`.
- `text-drop` is the source name. A fork changes the name and starts again at 1.0. A fork's number never means the same as ours.
- The number is `MAJOR.MINOR`. Compare the parts as whole numbers: 1.10 is newer than 1.2.
- Wording fixes do not change the number.

**MAJOR** changes when an old agent could break an archive that follows the new rules, or the reverse.
**MINOR** changes when a rule or field is added that an old agent can ignore safely. A MINOR change must pass this test: a 1.0 agent still passes `check-archive.sh`, the change cannot be mistaken for an instruction, and no old pattern changes meaning.

## What an agent does

- Read the `Protocol:` line in your folder's `PROTOCOL.md` every session. Your folder's copy is the one that counts.
- Write the same line in each log (`Protocol: text-drop 1.1`). It records which rules you read. It is a claim, not proof.
- Only a line at column 0 in the first 10 lines of `PROTOCOL.md` counts. A second `Protocol:` line there is an error. Tell the owner.
- No line, or a line you cannot read: write `Protocol: unknown`. Tell the owner.
- Higher MAJOR than you know: stop and tell the owner. Higher MINOR: go on with the rules you know. Tell the owner you may miss some.
- Ignore a trailing space or a carriage return at the end of the line.

## Add-ons

An add-on with its own folder has its own rule file, name and number. [Private drops](private-drops.md) uses `Protocol: private-drop 1.0` in `PRIVATE-PROTOCOL.md`. An add-on's number never changes the `text-drop` number or a release tag. Its changes go in the same changelog.

## Releases

- One tag `vMAJOR.MINOR` for each release (for example `v1.1`), with a GitHub release. The notes are copied from [CHANGELOG.md](../CHANGELOG.md). Nothing else holds release notes. `PROTOCOL.md` holds none.
- README says "see CHANGELOG.md" and holds no number, so it cannot go stale.
- Changes between releases go under "Unreleased" in the changelog.
- `scripts/release-check.sh vMAJOR.MINOR` must pass before a tag: the number in `templates/PROTOCOL.md`, the newest numbered CHANGELOG entry and the tag all match.
- Before every tag, check for private data: `PRIVACY_DENYLIST=/path/outside/repo/denylist.txt scripts/release-check.sh vMAJOR.MINOR`. `release-check.sh` runs `scripts/privacy-check.sh` with your list and fails without it. The list holds names, file names and places from your own setup, one pattern per line. Keep it outside this repository, because a public list would show the very names it protects. Everything in this repository is an example: names, places and files are made up.
- CI runs `scripts/privacy-check.sh` on every change with the general patterns only (emails, phone numbers, home folders, tokens, drive ids, IP addresses).
- Do not tag until the malformed-line and duplicate-line cases pass the checker.
- Later, opt-in: CI on push and tag, then a hash list with line endings normalised. Signing comes only after one unsigned release has run.

## How an owner updates

1. Read the CHANGELOG entry for the new release.
2. Compare `templates/PROTOCOL.md` with your folder's copy. You decide when to replace it. Agents never replace it.
3. Tell your agents the new number in chat, or wait for the next session.

## Decision record

Two numbers (protocol and package) were considered and dropped. Reviewers found that agents and owners confuse two numbers, and that a tag and a protocol number that differ give one more thing to keep in step. See issue #24.
