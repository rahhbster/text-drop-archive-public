# Sync and connectors

By default an archive is one folder on one computer. To let agents on different computers, or agents that use a cloud drive, share it, sync the folder.

## Sync options

Any service that keeps a folder identical on several machines works. Examples: iCloud Drive, Google Drive, Dropbox, OneDrive, Syncthing, or a shared network folder.

Pick the service you already use. The protocol does not care which.

## Things to know

**Sync takes time.** It can take a few minutes for a new file to appear on another machine. Leave time before an agent reads another agent's new file. If an agent writes at 8:00 AM, do not schedule a reader at 8:00 AM.

**Add-only is friendly to sync.** Because agents only add files and never edit each other's files, two machines almost never change the same file at once. That avoids most sync conflicts. If you see a file with a name like `... (conflicted copy).md`, keep both copies and tell the owning agent. Do not delete either.

**Some connectors only add files.** Cloud drive connectors for chat assistants often let an agent create files but not edit them. That fits the add-only rule.

**Limit access to one folder.** Give each agent access to the archive folder only, not your whole drive. If a connector asks you to choose, choose the narrowest option.

**Big archives.** After months of use the folder can hold thousands of files. Two helpers:

- Keep an **index**: a list of file names and dates, written by one agent. Agents search the index first. See [patterns](patterns.md).
- When an agent needs something from the last few hours, it lists the folder live, because the index may be behind.

## Setting up sync

1. Create the archive inside the synced folder, for example `~/Dropbox/text-drops`.
2. Wait for the first sync to finish before you start agents.
3. On each machine, point the agents at the local copy of the synced folder.
4. Test: have one agent write a drop. Check that another machine sees it after a few minutes.

## Backups

Sync is not backup. If you delete a file by mistake, sync deletes it everywhere. Keep a separate backup of the folder. Options:

- Your cloud service's file history or trash.
- A periodic copy to another location.
- A **private** git repository that you commit to from time to time. (Never a public one. See [privacy and safety](privacy-and-safety.md).)

## Using git for the archive

Git suits this system well, because files are text and mostly added. Use a private repository. A simple routine:

```bash
cd ~/text-drops
git add -A
git commit -m "archive snapshot"
git push
```

Agents do not need to know about git. You commit.
