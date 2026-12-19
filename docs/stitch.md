# Stitch: where every design comes from

The user designs the game in Google Stitch: characters, enemies, bosses, rooms,
abilities, effects, UI and their descriptions. Decided by the user on
2026-12-19: **no agent creates descriptions or ideas; they always come from
Stitch.** Agents turn Stitch designs into the game.

## The rules

1. **Stitch is the only source of content.** Looks, names, descriptions,
   abilities, attack patterns, effects, rooms and screens come from the newest
   Stitch pull. Don't fill gaps with your own ideas.
2. **The newest pull wins.** When a Stitch design differs from an older doc
   (`champions.md`, a character brief, an earlier pull) or from something
   already built, follow the newest pull and say what changed in your report.
3. **Missing from Stitch?** Stop that part. In your report, list exactly what
   is missing (for example "the second skill of archetype 2's elite has no
   description"), so the user can add it in Stitch. Grey-box placeholders are
   fine meanwhile if they are clearly temporary and invent nothing (a capsule
   with a plain attack, no new lore or ability).
4. **What agents still decide:** how to build it. Code structure, topology,
   polygon budgets, rigs, shader techniques, file layout, performance work, and
   tuning numbers that Stitch doesn't give (marked as placeholders until Stitch
   or the user sets them).
5. **Borrowed names or likenesses** (CLAUDE.md rule 1): if a Stitch design uses
   a name, title or signature design from an existing work, flag it in your
   report. The user changes it in Stitch; agents don't invent the replacement.
   Reference files keep their original text; game files and docs use our ids.

## Where pulls are filed

| What | Folder |
|---|---|
| Character concept art | `art/characters/<id>/reference/` |
| Enemies and bosses | `art/enemies/<map_id>/reference/` |
| Rooms and maps | `art/environment/<room_id>/reference/` |
| UI screens | `art/ui/reference/` |
| Ability and effect sheets, anything else | `art/reference/stitch/` |

File names: `stitch_<screen>.png` (from R-4 on), lower case with underscores, with
the screen's HTML beside the image when Stitch has it. Keep `<screen>` short:
whole paths must stay under Windows' 260-character limit, or Blender can't open
the file. Files pulled up to R-3 keep the older `stitch_<project>_<screen>`
names, and some of those paths are already too long. A changed design is
pulled again under the same name (Git keeps the old one). Each pull is one
commit, `R-<n>: …`, and a row below.

**Pulling:** a session with the Stitch MCP tools (the Game Director's session
has them) reads the project, saves the files as above and reports what is new
or changed. Stitch is read only: nothing is changed there.

## Pull log

| Pull | Date | What |
|---|---|---|
| R-1 | 2026-12-19 | Project "Shadow & Storm Dungeon Crawler": character select screen; shadow and storm ability and effect sheets |
| R-2 | 2026-12-19 | The two ability and effect sheets pulled again, with a painted image per ability (`*_vfx_lmb`, `_rmb`, `_q`, `_r`, `_space`) and two in-game model pictures |
| R-3 | 2026-12-19 | Enemy and boss sheets: Hollow Abyss enemies (juggernaut, revenant, wraith), Frozen Alps enemies (archer, berserker, relic caller), the Hollow Sovereign and Black-Ice Matriarch bosses, with in-game model pictures (`art/characters/<id>/reference/`) and a painted image per attack (`art/reference/stitch/`) |
| R-4 | 2026-12-19 | Model sheets, short names: storm turnaround, main turnaround, storm and spirit 6-view, storm skill tree, shadow turnaround, shadow 6-view (sheets in `art/reference/stitch/stitch_*`; model images in `art/characters/<id>/reference/stitch_*`). The two shadow sheets disagree: the turnaround has the violet star and one red and one violet eye, the 6-view a red X and two red eyes. The ability sheet was unchanged; the skill tree's paintings repeat R-2 and were skipped |
| R-5 | 2026-12-19 | The user's clean-up pull: Stitch now holds one model sheet per champion. Kept: storm turnaround (storm and the spirit companion; she floats behind his right shoulder, about 40% of her tucked behind him) and shadow turnaround. Removed because they are gone from Stitch: storm main turnaround, storm and spirit 6-view, shadow 6-view, the eight storm turnaround crops, the old character select screen. Also removed: the older concept pictures (`concept_stitch.*` for shadow, storm and the blossom pond) and the 3a head comparison preview. New: Hollow Abyss and Frozen Alps 3D turnarounds, four characters each (sheets in `art/reference/stitch/`, one image per character in `art/enemies/<map_id>/reference/`), and the shadow skill tree. The removed files stay in Git history (commit 81b1ad0 and earlier) |
