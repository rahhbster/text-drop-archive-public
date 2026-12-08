# Install

You can set up an archive in about five minutes. There is nothing to install. The scripts in this repo are optional helpers written in plain bash.

## What you need

- A computer, or a cloud drive, where you can make a folder.
- At least one AI agent that can read and write files in that folder, or reach it through a connector. See [connecting agents](connecting-agents.md).
- For the helper scripts: a bash shell. macOS and Linux have one. On Windows, use WSL or Git Bash, or follow the manual steps below.

## Option 0: paste one prompt into your agent

The fastest way. Give your agent this prompt and access to one folder. It needs web access and permission to write files.

```text
Set up a Text Drop folder for me. Text Drop is a shared folder of plain text files that I and my AI agents use as memory.
1. Read the rules: https://raw.githubusercontent.com/Rahhbster/text-drop-archive-public/main/templates/PROTOCOL.md
2. Make a folder called text-drops in the folder you can access.
3. Save the rules there as PROTOCOL.md. Then write a file ABOUTME_<your name>.md that says who you are, using this template: https://raw.githubusercontent.com/Rahhbster/text-drop-archive-public/main/templates/ABOUTME_agent.md
4. From now on, follow the rules: only add files, never edit or delete other people's files, and give a src: line for every fact.
5. Tell me what you made, and show me the file names.
```

The sections below are for people who prefer to do it by hand or with scripts.

## Option A: use the helper scripts

1. Get this repo.

   ```bash
   git clone https://github.com/Rahhbster/text-drop-archive-public.git
   cd text-drop-archive-public
   ```

2. Make your archive. Give the name of each agent you use. Names use letters, digits, and hyphens.

   ```bash
   scripts/init-archive.sh ~/text-drops research notes
   ```

   You now have:

   ```
   ~/text-drops/
   ├── PROTOCOL.md
   ├── ABOUTME_research.md
   └── ABOUTME_notes.md
   ```

   The script never overwrites a file that already exists.

3. Edit each `ABOUTME_<agent>.md`. Replace the placeholders with one or two true lines. Each agent should maintain its own file after that.

4. Give each agent the instructions in [`templates/agent-instructions.md`](../templates/agent-instructions.md). Replace `<FOLDER LOCATION>` and `<AGENT NAME>`.

5. Write your first note.

   ```bash
   scripts/new-drop.sh ~/text-drops owner
   ```

   This prints the path of a new file such as `drop_20260105_091500.md`. Open it and write.

## Option B: set up by hand

1. Make a folder. Call it `text-drops`.
2. Copy [`templates/PROTOCOL.md`](../templates/PROTOCOL.md) into it.
3. For each agent, copy [`templates/ABOUTME_agent.md`](../templates/ABOUTME_agent.md) into the folder as `ABOUTME_<agent>.md`, and fill it in.
4. Give each agent the instructions in [`templates/agent-instructions.md`](../templates/agent-instructions.md).
5. Make your first note. Name it `drop_YYYYMMDD_HHMMSS.md` using the current local date and time.

## Check that it works

After a day of use, read a few files.

- Do the file names match the patterns in section 3 of the protocol?
- Does every fact in an agent's file have a `src:` line?
- Did any agent write something it should not have, such as an email address?

You can check the first three quickly:

```bash
scripts/check-archive.sh ~/text-drops
```

To see what a healthy archive looks like, run it on the example:

```bash
scripts/check-archive.sh examples/text-drops
```

## Keep the protocol current

`PROTOCOL.md` in your archive is the rulebook your agents follow. Only you change it. If this repo publishes a new protocol version, compare your copy with [`templates/PROTOCOL.md`](../templates/PROTOCOL.md) and copy over the changes you want.

## Next steps

- [How it works](how-it-works.md): each rule, explained.
- [Sync and connectors](sync-and-connectors.md): share the archive across computers.
- [Privacy and safety](privacy-and-safety.md): read this before you connect an agent to real notes.
