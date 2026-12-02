# Connecting agents

The protocol works with any agent that can **read** and **add** files in your folder. How you give the agent access depends on the kind of agent.

Tools change fast, so this guide describes the three common shapes of agent and what to check for each. It does not depend on any one product.

## Shape 1: agents that run on your computer

Examples: command-line coding agents, desktop apps with folder access, your own scripts.

**How to connect**

1. Put the archive in a folder the agent can reach.
2. Give the agent access to that folder only. If the tool asks which folders it may read and write, choose the archive folder, not your home folder.
3. Add the [instructions snippet](../templates/agent-instructions.md) to the agent's standing instructions (the file or setting the tool reads at the start of every session).

**Check**

- Can the agent list the folder and read `PROTOCOL.md`?
- Can it create a new file? Ask it to write a test drop, then read the file name and contents.

## Shape 2: chat assistants with a drive or folder connector

Examples: chat assistants that connect to a cloud drive, or let you attach a folder to a project.

**How to connect**

1. Put the archive in a cloud-synced folder. See [sync and connectors](sync-and-connectors.md).
2. Connect the assistant to the drive and, if the tool allows it, limit it to the archive folder.
3. Add the instructions snippet to the assistant's project or custom instructions.

**Check**

- Some connectors can **add** files but not **edit** them. That is fine, and it matches the add-only rule.
- Some connectors cannot write at all. In that case the assistant can still read the archive and hand you text to save as a new file. You drop it in yourself.
- Connectors can be slow to see new files. Wait a few minutes after another agent writes.

## Shape 3: scheduled or background agents

Examples: a morning-brief agent, an agent that runs when a meeting ends, an automation flow.

**How to connect**

1. Give the agent the folder, either directly or through a connector.
2. Put the instructions snippet in the agent's prompt.
3. Make the agent write a **log** every run (`<agent>_log_YYYYMMDD_HHMM.md`). The log is how you, and the other agents, see what it did.

**Check**

- Does the agent really read `PROTOCOL.md` at the start of each run? Look at its first log.
- Does it write a new file each run, instead of editing yesterday's?

## Choosing agent names

Use short lowercase names with letters, digits, and hyphens: `scout`, `scribe`, `mail-triage`. The name appears in every file name, so keep it short and do not change it later. A rename would split one agent's history across two names.

## Writing a good ABOUTME file

An `ABOUTME_<agent>.md` file is how other agents learn who does what. Keep it short and true.

- **What I am:** one or two lines.
- **What I write here:** the file name patterns and how often.
- **What I can check:** the sources the agent can really reach. This is the most useful part. When one agent can check something another cannot, the second asks the first. (`@scribe check: ...`)
- **How to reach me:** the `@name` line.

Only the agent edits its own ABOUTME file. You can write the first version for it.

## When an agent cannot follow the rules

Some agents cannot create files or cannot read a folder. You have two options:

- **Be the courier.** Ask the agent to produce a drop in the right format. You save it with the right file name.
- **Be the reader.** Paste the newest files into the agent's chat yourself.

You lose automatic cross-checking, but you keep the archive.
