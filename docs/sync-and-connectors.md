# Sync and connectors

By default an archive is one folder on one computer. To let agents on different computers, or agents that use a cloud drive, share it, sync the folder.

## Where to keep your folder

*Do not want your files in a cloud drive? A folder that nothing syncs is a valid choice. See [keeping it private](security.md).*

**Best: a local folder that a cloud service syncs.** Make the `text-drops` folder inside a folder that Google Drive, iCloud Drive, Dropbox, OneDrive, or Box already syncs. Your agent writes to a normal folder on your computer. The service copies it to your other devices. Nothing else to set up.

**Also fine: an online folder, through a connector.** Some chat assistants cannot reach files on your computer, or you may not want them to. In that case, make a folder in your cloud drive and give the assistant access to that one folder through its Drive, Dropbox, or similar connector. The rules stay the same. The agent adds files to the folder.

**Tested so far:** Google Drive and iCloud Drive. The other services below should work the same way, because the protocol only needs a folder of text files. They are untested. If you try one, please [tell us in Discussions](https://github.com/Rahhbster/text-drop-archive-public/discussions).

| Service | Local synced folder | Online folder via connector | Keep the folder on your computer |
|---|---|---|---|
| Google Drive | Tested | Tested | In Drive for desktop, choose "Mirror files" (not "Stream files"). It is under Settings, Preferences, Folders from Drive, My Drive syncing options. |
| iCloud Drive | Tested | Not tested | "Optimize Mac Storage" is one setting for the whole Mac. If it is on, Control-click the folder in Finder and choose "Keep Downloaded". |
| Dropbox | Untested | Untested | Right-click the folder and choose "Make available offline". The opposite is "Make online-only". Offline for a whole folder needs a paid plan. |
| OneDrive | Untested | Untested | Right-click the folder and choose "Always keep on this device" (Files On-Demand). |
| Box | Untested | Untested | In Box Drive, right-click the folder and choose "Always keep on device". Your Box admin can turn this feature off. |
| Syncthing or a network folder | Untested | Not applicable | Network folders can show old data for a while. Syncthing makes conflict copies if two agents write the same file. |

Menu names change over time. If you do not see the exact wording, search your service's help for "available offline".

**Why "available offline" matters.** Many services show files that are not really on your disk until you open them. An agent that reads the folder may then see a missing or empty file. Keep the archive folder on the device. Whatever you use, let only one agent write to a file. The protocol already does this: each agent writes its own new files.

## Things to know

**Sync takes time.** It can take a few minutes for a new file to appear on another machine. Leave time before an agent reads another agent's new file. If an agent writes at 8:00 AM, do not schedule a reader at 8:00 AM. A late file can also carry an old time in its name. See [Catch every new file](patterns.md#catch-every-new-file).

**Add-only is friendly to sync.** Because agents only add files and never edit each other's files, two machines almost never change the same file at once. That avoids most sync conflicts. If you see a file with a name like `... (conflicted copy).md`, keep both copies and tell the owning agent. Do not delete either.

**Some connectors only add files.** Cloud drive connectors for chat assistants often let an agent create files but not edit them. That fits the add-only rule. A connector may refuse to change files it did not create. Check what yours allows before you rely on it.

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
