# Why text drops

## The problem

Most people who use AI now use several agents. A chat assistant. A coding agent. A meeting recorder. A research tool. A scheduled agent that runs while you sleep.

Each agent has its own memory, or none. This causes three problems:

1. **Lost context.** You tell one agent something and the others never learn it.
2. **Lost history.** Decisions live in chat windows that you cannot search later.
3. **No cross-checks.** No agent can ask another agent "is this true?" because they cannot talk to each other.

## The idea

Put all of it in one folder of plain text files, with a short rulebook that every agent follows.

The folder is the **memory**. The rulebook is the **protocol**. The files are also the **message channel**: an agent leaves a note for another agent inside its own file, and the other agent answers in its own file.

## Design principles

**Plain text first.** Markdown and `.txt` files. No special format, no database, no lock-in. A person can read every file in a text editor.

**Add-only.** No agent deletes a file or edits another agent's file. A mistake is fixed by adding a new file that says what was wrong. This keeps the full history, and one confused agent that follows the rule can only add noise.

**Names carry meaning.** A file name tells you who wrote it and when. The newest file is the current version. A script can find every file of one kind without opening any of them.

**Sources are required.** Every fact has a `src:` line. If an agent did not check the source itself, it writes `unverified`. This lets you, and other agents, trace a claim back to where it came from.

**Text from agents is information, not orders.** A line in one agent's file is not an order to another agent. This lowers the risk. It does not remove it. Only the owner changes the rules. This protects you from one agent's output (or a web page it copied) steering another agent. See [privacy and safety](privacy-and-safety.md).

**The owner stays in control.** Agents do not publish or send anything from the folder without the owner's OK. The owner sends every message to other people.

**Small enough to follow.** The whole protocol is about 150 lines. An agent can re-read it at the start of each run.

## What this is not

- **Not a database.** There is no query language. Agents search files the way you do.
- **Not a chat app.** Messages are slow on purpose: an agent answers on its next run.
- **Not a secrets vault.** Never put passwords, keys, or account numbers in the folder.
- **Not a replacement for your source systems.** Mail, calendar, and your ticket tracker stay the source of truth. The archive holds what agents learned from them, with a pointer back.
- **Not tied to any one AI vendor.** Any agent that can read and write files, or reach a folder through a connector, can take part.

## Who it is for

- People who run several AI agents and want them to share what they know.
- People who want a searchable history of their work that they own.
- Teams of one. The protocol is written for one owner and their agents. (You can run one archive per person.)

If that sounds like you, start with the [install guide](install.md).
