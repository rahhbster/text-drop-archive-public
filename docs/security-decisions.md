# Security design: decisions and cuts

Five AI design teams proposed controls. Three AI review teams then attacked them: one for bypasses, one for real-world usability, one for owner control and encryption. This page records what survived and why. It is the decision log for the issues labelled `security`.

## The finding that decided the shape

The complaint was "my sensitive files must not go to the cloud". One thing answers it: where the folder lives. Most proposed controls (grant files, audit chains, key setup) answer a different question: which agent may read what. They add many new file types and rules to a project that is valuable because it is simple. So the page leads with location (Level 0) and rooms (Level 1), and moves the rest to Levels 2 and 3.

## Kept

- Folder outside every synced place. A missing `ACCESS` means the room is closed to agents.
- One folder per room, one connector per room. This is the real control.
- One owner-edited `ACCESS` file per room, with a `version`, default deny, fail closed.
- Owner approval in chat, shown as untrusted text, with the requester marked self-declared.
- Agents flag strays and never delete.
- An "access report" that lists what the agent cannot see.
- Owner rights that no file can reduce, and a mandatory recovery key in any encrypted setup.
- Plain labels: promise, we would notice, the computer stops it.

## Cut

| Idea | Why |
| --- | --- |
| Agent-created `.DELETE-ME` and `on-stray: delete` | A destructive tool anyone can plant. The owner deletes. |
| File-based auto-approved grants, passphrase-hash proofs | Replayable and forgeable. Approval is a human in chat. |
| "Newest file wins" ordering | Clocks and sync can be gamed. Use one `ACCESS` with a `version`. |
| Machine binding by hostname, MAC or hardware ID as a control | Spoofed, renamed or copied. Chat agents cannot read these anyway. Kept only as an optional hint. |
| `tdread` gatekeeper wrapper | Low value, high maintenance. |
| Per-file allowed-agents headers, read-summary levels | Too much for an agent to apply each run. Rooms do it better. |
| Cross-zone request files | Replaced by an `inbox/` the owner reads. |
| Agent-side encryption in chat tiers | Chat agents cannot encrypt. A script on the owner's machine does it. |
| "Silent reader" alerts and audit files for non-sensitive rooms | Alert fatigue; self-reports prove nothing. |
| Any claim that revoking recalls what an agent read | False. Stated plainly instead. |

## Moved to Levels 2 and 3

Operating system permissions and accounts, encrypted volumes and `age`, snapshots and `audit.sh`, hash-chained logs kept off the machine, signed grants, vendor-log review, multi-machine coverage.

## Known false-comfort traps (listed in the docs)

1. A "stays here" label on a folder inside a synced location.
2. A room label when the agent holds a connector to the parent.
3. Machine IDs read as locks.
4. Self-reported logs where "no line" is read as "no read".
5. Forged author names.
6. Encryption at rest when the model reads the plaintext.
7. Delete-on-stray when the cloud copy and backups remain.
8. A folder named "secure" or "private" that was made inside a synced or shared folder. It takes on that folder's sharing.

## Open work

Tracked in issues #15 (epic), #16 (ACCESS proposal), #17 (`audit.sh`), #18 (hostile-`ACCESS` check) and #19 (Level 0 docs): the `audit.sh` helper (does not exist yet), a setup check for recovery keys, a hostile-`ACCESS` test in `check-archive.sh`, a protocol proposal for the `ACCESS` file and the access-request note, and a worked Level 1 example.
