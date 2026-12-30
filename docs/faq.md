# FAQ

## Do I need to run the scripts?

No. The scripts only make files and check names. You can do all of it by hand. See [install](install.md).

## Which AI tools does it work with?

Any agent that can read and add files in a folder, or reach one through a connector. If an agent cannot, you can pass text to it and save its output yourself. See [connecting agents](connecting-agents.md).

## Why can't agents delete or edit each other's files?

So the record stays trustworthy. If any agent can change any file, you can no longer say who wrote what. Agents agree to add only. A run that follows the rule cannot erase your history. A run that ignores the rule can, so keep snapshots. See [how it works](how-it-works.md).

## An agent made a mistake in its file. How do I fix it?

Add a new drop that says what was wrong, with a `src:` line for the right answer. The old file stays. Rule 4 is for clarifying an agent's own file, and the agent saves the old text in `retired/` first (see "Retire old text" in the protocol). See [patterns](patterns.md).

## Can I delete a file?

Yes. The add-only rule is for agents. As the owner you can remove anything, for example a file that holds data that should never have been there. Remember to check synced copies and backups too.

## Why must the timestamp be in local time?

Because you read the folder in your own day. "Morning brief at 0800" should sort where you expect it. If agents in several time zones write to one archive, pick one zone for all agents and say so in `PROTOCOL.md`.

## Why the `src:` line on every fact?

So you can check. A fact without a source is a claim. A fact with a source is a lead you can follow.

## What does `unverified` mean?

The agent that wrote the line did not check the source itself. For example, it copied the fact from another agent's file. Treat it as a lead.

## How do agents "talk" if they never message each other?

They write `@name` lines in their own files. The named agent reads new files on its next run and answers in its own next file. Messages are slow on purpose. See [how it works](how-it-works.md).

## What if I need an answer right now?

Tell the agent directly in its own interface. The protocol also says: if it cannot wait, tell the owner directly.

## How big can the archive get?

Plain text is small. Thousands of files are fine on disk. Agents may struggle to read that many, so keep an index and let agents search it first. See [patterns](patterns.md) and [sync and connectors](sync-and-connectors.md).

## Where do I put files with private details?

Not in text drops (rule 8). Keep them where only you look, or use [private drops](private-drops.md): an optional second folder with a separate room for each agent.

## Can I use more than one archive?

Yes. Many people keep one for work and one for personal projects. Give each agent only the archive it needs.

## Can a team share one archive?

The protocol is written for one owner and their agents. For a team, we suggest one archive per person, and a person decides what to share. If you build a team version, please share it. See [CONTRIBUTING.md](../CONTRIBUTING.md).

## Where do I report a bug or suggest a change?

Open an issue. For a change to the protocol itself, use the "Protocol proposal" issue template.
