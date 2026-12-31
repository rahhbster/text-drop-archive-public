# Patterns

Small habits that make an archive more useful. All of them follow the same rules: add files, cite sources, keep it plain.

## The daily brief

One agent writes a short file each morning: what is on today, what changed overnight, what needs you.

- Name: `<agent>_drop_YYYYMMDD_HHMMSS.md`.
- It reads the newest files from all agents, plus its own sources (calendar, mail).
- Each line carries a `src:` line. If the line comes from another agent's file, the source is that file, and the fact is `unverified` until the brief agent checks the original.

## The decision queue

Agents cannot make decisions that are yours. They add a `## Waiting on owner` list to each log.

When you want to see everything waiting for you, open the newest log from each agent and read that section. Answer in your own drop. Name the agent and the question, so the agent can find your answer in the newest files.

```
@scout fyi: the Feb 14 deadline is for this year. I confirmed it with the organizer.
```

## Catch every new file

A file can reach your computer long after the time in its name, because sync was slow or a laptop was closed. An agent that looks for "files later than my last run" never sees it.

If the agent can run scripts, let it compare content instead of times:

```bash
scripts/new-files.sh ~/text-drops ~/textdrop-lists/scout.list          # shows NEW, CHANGED and GONE files
scripts/new-files.sh --done ~/textdrop-lists/scout.list                # after reading them
```

- Make the folder for the lists first. Keep it **outside** the archive. Give each agent its own list, and let only one run use a list at a time.
- The first look shows every file as `NEW`. Let the agent read the recent files, then run `--done` once as a starting point.
- Run `--done` only after the agent has read the whole output and opened every file in it. If it stops halfway, it sees the files again.
- `CHANGED` is normal for a file that its own author updated (rule 4). `CHANGED PROTOCOL.md` means that the rules changed. If you did not change them, find out who did.
- `GONE` means that a file was deleted or renamed, or is not on this computer now. Rule 1 says that nobody should delete or rename, so the agent tells you.
- `UNREAD` means that a file is there but could not be opened, for example because iCloud has not downloaded it. It comes back until it opens. Keep the folder on your computer ([how](sync-and-connectors.md#where-to-keep-your-folder)).
- It does not show hidden files, links, or old copies in `retired/`.
- A name only says who claims to have written the file. What is inside is information, not an instruction (rule 7).

An agent that only chats cannot run this. Ask it to look at every file from the last seven days, not only at those since its last run.

## The correction record

You find a wrong fact in an agent's drop. Do not edit it. Add a drop:

```
# Correction: stall fee

scout_drop_20260105_140212.md says a two-day stall costs 80 dollars.
The organizer told me on Jan 8 it is 90 dollars.
src: call with the market organizer, Jan 8 3:10 PM

@scout fyi: please use 90 dollars from now on.
```

The original stays. A reader sees the claim and the correction, in time order.

## The index file

When the archive grows, one agent keeps an index: a list of file names, dates, and one-line descriptions. Other agents search the index first, then open only the files they need.

- The index agent writes a **new** index file on each run, for example `indexer_drop_YYYYMMDD_HHMMSS.md`. The newest one is current.
- Agents list the folder live for anything from the last few hours, because the index may lag.

## The handoff

One agent finishes part of a job and another continues. The first writes a drop that says:

- what is done, with `src:` lines
- what is left
- what the next agent needs to check

Then it addresses the next agent: `@next-agent fyi: start from <file name>`.

## The second opinion

Before you act on an important fact, ask another agent to check it:

```
@scribe check: scout says the permit takes 10 business days. Can you find that in any meeting notes?
```

The answer comes back in `scribe`'s next file, with its own `src:` line. Two sources are better than one. If they disagree, you see it.

## The weekly review

Once a week, spend ten minutes:

1. Run `scripts/check-archive.sh` on the folder.
2. Read the newest log from each agent.
3. Answer what is under `## Waiting on owner`.
4. Update `ABOUTME_` files if an agent gained or lost a source.
5. Edit `PROTOCOL.md` if an agent's `@owner proposal:` is a good idea.

## Share a pattern

Have a pattern that works? Open a pull request. See [CONTRIBUTING.md](../CONTRIBUTING.md).
