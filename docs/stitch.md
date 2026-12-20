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
or changed. Stitch is read only: nothing is changed there. In Antigravity the
steps are the `stitch-pull` skill (`.agents/skills/stitch-pull/`), with a
helper script that saves `file_get` output to disk.

## Pull log

| Pull | Date | What |
|---|---|---|
| R-1 | 2026-12-19 | Project "Shadow & Storm Dungeon Crawler": character select screen; shadow and storm ability and effect sheets |
| R-2 | 2026-12-19 | The two ability and effect sheets pulled again, with a painted image per ability (`*_vfx_lmb`, `_rmb`, `_q`, `_r`, `_space`) and two in-game model pictures |
| R-3 | 2026-12-19 | Enemy and boss sheets: Hollow Abyss enemies (juggernaut, revenant, wraith), Frozen Alps enemies (archer, berserker, relic caller), the Hollow Sovereign and Black-Ice Matriarch bosses, with in-game model pictures (`art/characters/<id>/reference/`) and a painted image per attack (`art/reference/stitch/`) |
| R-4 | 2026-12-19 | Model sheets, short names: storm turnaround, main turnaround, storm and spirit 6-view, storm skill tree, shadow turnaround, shadow 6-view (sheets in `art/reference/stitch/stitch_*`; model images in `art/characters/<id>/reference/stitch_*`). The two shadow sheets disagree: the turnaround has the violet star and one red and one violet eye, the 6-view a red X and two red eyes. The ability sheet was unchanged; the skill tree's paintings repeat R-2 and were skipped |
| R-5 | 2026-12-19 | The user's clean-up pull: Stitch now holds one model sheet per champion. Kept: storm turnaround (storm and the spirit companion; she floats behind his right shoulder, about 40% of her tucked behind him) and shadow turnaround. Removed because they are gone from Stitch: storm main turnaround, storm and spirit 6-view, shadow 6-view, the eight storm turnaround crops, the old character select screen. Also removed: the older concept pictures (`concept_stitch.*` for shadow, storm and the blossom pond) and the 3a head comparison preview. New: Hollow Abyss and Frozen Alps 3D turnarounds, four characters each (sheets in `art/reference/stitch/`, one image per character in `art/enemies/<map_id>/reference/`), and the shadow skill tree. The removed files stay in Git history (commit 81b1ad0 and earlier) |
| R-6 | 2026-12-19 | First pull from Antigravity. New: shadow's dagger, a 4-view model sheet (top, bottom, left, right) and the infused version with lightning and corrosion (`art/characters/shadow/reference/stitch_dagger_4view.jpg`, `_infused.jpg`), and its two effect paintings, Purple Lightning and Shadow Corrosion (`art/reference/stitch/stitch_dagger_vfx_lightning.jpg`, `_corrosion.jpg`). Also pulled: single-view pictures that were on the canvas but missing from the repo, front, back, left, right, top and bottom for shadow (`stitch_shadow_<view>`), storm with the spirit (`stitch_storm_duo_<view>`, plus `stitch_storm_side` and `stitch_storm_face`), the Hollow Sovereign (`art/enemies/hollow_abyss/reference/stitch_sovereign_<view>`) and the Black-Ice Matriarch (`art/enemies/frozen_alps/reference/stitch_matriarch_<view>`). The single views are small (405 x 564) crops of the turnaround sheets: use them to read one angle, but the turnarounds stay the main reference. `stitch_storm_face` has black masking over part of the crop. Still on the canvas and never pulled: about 11 map and room pictures (`images/map_*`, among them the Sunken Obsidian Sanctum, Jade Storm Courtyard, the Frozen Alps rooms and boss room, and the Hollow Abyss cathedral and archive), the design system and the guide document. Left for the user to decide |
| R-7 | 2026-12-19 | User picked **Hollow Abyss** as the first dungeon map where the game starts. Pulled the 4 Hollow Abyss room concepts into `art/environment/hollow_abyss/reference/`: Sunken Obsidian Sanctum (`stitch_sanctum.jpg`), Dungeon Room — 2 Lanes (`stitch_2_lanes.jpg`), Spectral Cathedral Courtyard (`stitch_cathedral.jpg`), and Multi-Level Sunken Archive (`stitch_archive.jpg`). All 4 share one cohesive Hades-style painterly dark-stone, tangled-root and teal-flame palette. Still unpulled: Frozen Alps rooms and Jade Storm Courtyard / Grove rooms (saved for later maps) |
| R-8 | 2026-12-20 | Shadow Wolf model sheet (Stitch screen "Shadow Wolf … 3D Model & Turnaround"), the summon of shadow's Q when no enemy fell nearby. Filed from the user's own HTML export as `art/reference/stitch/stitch_shadow_wolf_turnaround.html`; its embedded 4-view picture as `art/characters/shadow_wolf/reference/stitch_shadow_wolf_turnaround.png`. The sheet's in-game picture is only online (not downloaded yet). The sheet's title words "Shadow Slave" (a novel's title), "Shadow Monarch" and "Arise" are borrowed (CLAUDE.md rule 1): files and the game use `shadow_wolf` / "Shadow Wolf". Also new in Stitch, not pulled: two title screens |
| R-9 | 2026-12-20 | The user's Hollow Abyss environment designs, filed by the user in `art/environment/hollow_abyss/reference/<sheet>/screen.jpeg` (committed with f5724e0): **zone map** (1 Start Room with ruined arches and two chests, 2 Corridor with broken pillars and enemy packs, 3 Gauntlet Room, octagonal, rune gauntlet triggers north and south, four packs, 4 Boss Arena, round, gothic arches and cyan flames, boss in the middle); **art and texture board** (palette Deep Abyssal Black, Dark Teal, Muted Slate Gray, Electric Cyan, Toxic Violet; glowing cyan rune texture; cracked stone floor with roots; rim light against deep shadow; brush-stroke title lettering; a shadowed dragon silhouette as mood); **three props sheets**, front, side and top each: iron-banded barrel, archive bookshelf, arcane stone lectern, rune-sealed supply crate, iron soul-lantern stand; twisted abyssal tree, thorny shadow bush, glowing rune-moss shrub, shattered vine archway, runic waystone obelisk; abyssal stone pillar, jagged iron-bound door, glowing cyan brazier, horned dragon statue, cracked rubble cluster. Room names are the sheet's plain ones; the earlier invented names (Sunken Obsidian Sanctum, Twin-Lane Root Corridor, Sunken Archive, Spectral Cathedral) are not from Stitch |
| R-10 | 2026-12-20 | Pulled from Stitch in Antigravity: `images/shadow_monarch_katana_4view.jpg` ("Shadow Monarch Katana — 4-View 3D Model Sheet (Top, Bottom, Left, Right)", created `2026-12-20T01:23`) saved to `art/characters/shadow/reference/stitch_katana_4view.jpg`. Verified that the 5 `2026-12-20` Hollow Abyss environment/mood/props images (`hollow_abyss_connected_map_overview.jpg`, `hollow_abyss_mood_board.jpg`, `hollow_abyss_props_sheet.jpg`, `hollow_abyss_props_foliage.jpg`, `hollow_abyss_props_dungeon_interior.jpg`) are already filed from R-9 under `art/environment/hollow_abyss/reference/*/screen.jpeg` |
| R-11 | 2026-12-20 | Pulled from Stitch (`node_2646085991939799357`): `images/shadow_monarch_katana_infused.jpg` ("Shadow Monarch Katana — Infused (Red Lightning + Shadow Corrosion)") saved to `art/characters/shadow/reference/stitch_katana_infused.jpg` (pairing with `node_6220989334106630547` `stitch_katana_4view.jpg` from R-10). Note: Stitch sheet title uses borrowed name "Shadow Monarch"; game files and docs use `shadow` / **Veyrath, the Void Ripper** (`DEC-0008`) |
