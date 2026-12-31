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

### A search and a file table for you

An optional script for the owner. The text files stay the source of truth, and it only reads them. It needs Python 3. A Mac may offer to install that the first time.

```bash
python3 scripts/archive-index.py search ~/text-drops stall fee             # notes with these words, best match first
python3 scripts/archive-index.py table ~/text-drops ~/textdrop-table.tsv   # one line for each file; open it in a spreadsheet
```

- **The search** reads the files each time, so it is never out of date and leaves no copy of your notes behind. Add `--author scout` for one agent, `--limit 50` for more notes, or `--retired` for old copies too.
- **The table** shows the name, claimed author, date and size of each file, how many `src:` and `unverified` lines it has, and which agents it writes to. Sort it to see who wrote what, or which notes need a check. Keep it outside the archive. Delete it at any time and make it again.
- File names can be private too, so treat the table like the archive. The script refuses a [private drops](private-drops.md) folder.
- The search does not work well in languages that put no spaces between words, such as Chinese and Japanese.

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
