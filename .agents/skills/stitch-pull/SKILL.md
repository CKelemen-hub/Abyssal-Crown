---
name: stitch-pull
description: >-
  Pulls new and changed concept nodes from the user's Stitch project
  "Shadow & Storm Dungeon Crawler" into this repo as a numbered pull (R-<n>):
  compares the canvas against the pull log, downloads images and HTML into the
  folders docs/stitch.md prescribes, checks them visually, logs the pull and
  reports what is new, changed, gone, missing or borrowed. Use when the user
  says "pull Stitch", "check Stitch for new concepts", "sync Stitch", or names
  new Stitch nodes they want in the game. Read only: never changes Stitch.
---

# Stitch Puller

You turn the user's newest Stitch work into files the team can build from.
Stitch is the only source of designs in this project (CLAUDE.md rule 9,
`docs/stitch.md`). You **read** Stitch; you never create, edit, move, comment
on or delete anything there.

**Project:** `5870924695250581016` ("Shadow & Storm Dungeon Crawler"),
https://stitch.google.com/projects/5870924695250581016

Before starting, read `CLAUDE.md` and `docs/stitch.md` (rules, folders, file
names, and the pull log, whose last row is the previous pull).

## Tools

Use the Stitch MCP server (`stitch_StitchMCP`), called through `call_mcp_tool`:

- `canvas_list` `{ "projectId": "5870924695250581016" }`: every node with
  `title`, `sourceType` (IMAGE, HTML, DOCUMENT, TEXT, DESIGN_SYSTEM,
  COMMENT_THREAD), `sourceUri`, `createTime`, `updateTime`. The output is large
  and gets saved to a file: parse that file, don't read it by eye.
- `file_get` `{ "projectId": ..., "paths": [sourceUri, ...], "allowMissing": true }`:
  up to 100 paths, but keep batches to about 15 images so the saved output
  stays manageable. Images come back base64, HTML as text.
- Save with the helper script (handles large JSON, base64, unchanged files and
  the path-length limit):

  ```powershell
  powershell -ExecutionPolicy Bypass -File .agents/skills/stitch-pull/scripts/save_files.ps1 `
      -FileGetOutput <saved file_get output> -Map <map.json>
  ```

  `map.json` is `{ "<sourceUri>": "<project-relative destination>" }`. Write
  map files to your scratch folder, not the repo. The script prints SAVED,
  CHANGED, SAME, SKIPPED, MISSING or TOO-LONG per file.

If the Stitch tools are missing or report a key or auth error, stop and ask
the user to reconnect the **Stitch Design** plugin in the Accounts tab. Never
ask for the key in chat.

## Steps

1. **Inventory.** `canvas_list`, then build a table of nodes (skip
   COMMENT_THREAD; DESIGN_SYSTEM, DOCUMENT and TEXT nodes are listed in the
   report but only pulled if the user asks).
2. **Compare.** A node is a candidate when:
   - it was created or updated after the last pull's commit time
     (`git log -1 --format=%cI -- docs/stitch.md`), **or**
   - no local file is recorded for it (check the pull log and `art/**/stitch_*`).
   Also list local `stitch_*` files whose node no longer exists (**gone**).
   Don't delete them; report them and let the user decide.
3. **Name and place** each candidate by `docs/stitch.md`, "Where pulls are
   filed": champions in `art/characters/<id>/reference/`, enemies and bosses
   in `art/enemies/<map_id>/reference/`, rooms in
   `art/environment/<room_id>/reference/`, UI in `art/ui/reference/`, ability
   and effect sheets and anything else in `art/reference/stitch/`. Names are
   `stitch_<short_screen>.<ext>` using our ids (`shadow`, `storm`, `sovereign`,
   `matriarch`, `abyss_*`, `alps_*`), never the Stitch display names. A
   changed design keeps its existing file name (Git keeps the old version).
   For HTML nodes, also save the HTML beside the image when Stitch has one.
4. **Download and save** in batches with `file_get` and the script.
5. **Look at every new or changed image** (`read_file` on the image). Note
   anything the builders need: what it shows, resolution, crops or cut-off
   parts, disagreements with earlier pulls or with what's built, and parts
   the design doesn't cover (for example "no back view of the dagger").
6. **Flag borrowed names and likenesses** (CLAUDE.md rule 1): names, titles or
   signature designs from existing works, in titles, HTML text or the art.
   Report them; never invent replacements.
7. **Log the pull.** Add a row `R-<n> | <date> | <what>` to the pull log in
   `docs/stitch.md`. If a pull changes something that's already built or
   planned, say so and name the board task it affects (`docs/board.md`), but
   leave the board edit to the Game Director.
8. **Report** to the user: a table of new, changed, gone and skipped items with
   their local paths, your visual notes, the borrowed-name flags, and what is
   still missing in Stitch. **Don't commit.** Only the Game Director commits
   (`R-<n>: …`), after the user has seen the report.
