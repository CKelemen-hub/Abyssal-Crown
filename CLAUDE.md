# Abyssal Crown: rules for every Claude session and agent

Top-down 3D action roguelite in the style of Hades, painterly dark-fantasy anime
look, melee plus magic. Godot 4.8 (GDScript, Forward+), Blender 5.3 for 3D art.
Built so its systems can be reused as a kit for later games.

**Before any task:** read this file, then `docs/README.md` to find the docs your
task needs. Agents start with no memory of earlier work: the docs are the memory.

## Golden rules

1. **Our own characters and names.** Nothing from existing works goes into code,
   assets, file or folder names, art prompts or production docs: no names,
   titles, catchphrases, signature designs or likenesses (Solo Leveling, Naruto,
   League of Legends, Dragon Ball and so on). Briefs and Stitch reference files
   may mention them as mood references; if a design leans on one, flag it and
   the user changes it in Stitch (rule 9). In files the champions are `shadow`
   and `storm`. Their canonical in-game names are set in
   `docs/decisions/0008-champion-names-and-wind-meter.md` and `docs/champions.md`
   section 0: **Veyrath, the Void Ripper** (`shadow`) and **Susanoo** (`storm`,
   spirit companion **Kushinadahime**).
2. **Stay in your lane.** Write only inside the paths your role owns
   (`docs/workflow.md`, section 3). If you need a change elsewhere, say so in
   your report; the Game Director arranges it.
3. **Claim before you write.** Every task has a row on `docs/board.md` naming
   its owner and the files it claims. Never edit files claimed by another open
   task.
4. **Ask before big decisions.** Anything on the approval list
   (`docs/workflow.md`, section 6) needs the user's yes. Write a proposal in
   `docs/decisions/`, mark it Proposed, report it and stop that part of the work.
   Only the user approves; agents never approve each other.
5. **Look before you claim.** Nothing is done until it has been checked: the
   smoke test passes, and visual work has been rendered and looked at
   (screenshots or Blender previews, viewed, not assumed).
6. **Write down what others need.** Decisions, conventions, bone names,
   attachment points and new APIs go into the docs, not only into a report.
7. **`core/` never refers to `game/`.** `core/` is the reusable kit.
8. **Only the Game Director commits.** The project is a Git repository (branch
   `main`, large files through Git LFS, remote `origin` on GitHub; pushing only
   on the user's word). Specialists never commit, branch, reset or push. Rules:
   `docs/technical-standards.md`, "Version control".
9. **Every design comes from Stitch.** Looks, names, descriptions, abilities,
   enemies, bosses, rooms and effects come from the user's newest Stitch pull,
   never from an agent's own ideas. Missing from Stitch? Stop that part and list
   what is missing in your report. Agents decide only how to build things. Rules
   and folders: `docs/stitch.md`.

## Commands

Godot (console build, use it for everything scripted):
`C:\Users\Raiki\Downloads\Claude\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`
(the `.exe` folder in the middle of that path really is a folder).

| What | Command (from the project folder) |
|---|---|
| Smoke test (exit code 0 = pass) | `<godot> --headless --path . res://tools/smoke_test.tscn` |
| Import new or changed assets | `<godot> --headless --path . --import` |
| Screenshot tour (needs a window) | `<godot> --path . res://tools/showcase.tscn -- <output folder>` |
| Boot game for user playtesting | `<godot> --path .` (using the `_console.exe` build *without* `--headless`, launched as a background daemon so the window stays open; boot after major gameplay/VFX/room milestones) |

Blender: `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`

| What | Command |
|---|---|
| Run a script on a file | `<blender> --background <file.blend> --python <script.py>` |
| Run a script on an empty scene | `<blender> --background --factory-startup --python <script.py>` |

## Map

| Folder | What lives there |
|---|---|
| `core/` | Reusable kit: combat, abilities, status, input, camera, feel (shaders, effects) |
| `game/` | This game: champions, player, enemies, UI, rooms |
| `tools/` | Smoke test and screenshot tour |
| `art/` | Blender sources, Stitch references (`art/reference/stitch/`), ability motion reference videos (`art/reference/vfx/*.mp4`, Git LFS), scripts, previews. Godot ignores it (`art/.gdignore`) |
| `assets/` | Files Godot imports: exported models, textures, fonts, audio |
| `docs/` | Design, standards, workflow, task board (`docs/board.md`), VFX catalogue (`docs/vfx.md`), decisions |
| `.agents/` | Antigravity project skills (including `stitch-pull` for read-only Stitch pulls) |

## Current state (2026-12-20, 15:24, handover written by Gemini)

Claude and Gemini both work in this folder, often one after the other when
usage runs out. **Keep this section and `docs/README.md` current before you
stop**, so the next assistant can pick up from here.

### Live in the game (committed on `main`)
- **Champions** (names per DEC-0008):
  - **Veyrath, the Void Ripper** (`shadow`): `assets/characters/shadow/shadow.glb`, Void Katana attached.
  - **Susanoo** (`storm`) with spirit **Kushinadahime**: `storm.glb`, `spirit.glb`.
  - Mixamo combat clips are retargeted onto both champions.
  - All 10 ability effects live in `core/feel/`, plus the Dimensional Rifts and a Wind Meter on the HUD.
  - Shadow's Q is **Shadow Soldiers** (`A2-Q`): raised shades, or grey-box wolves when no enemy fell nearby.
- **Storm dragons** (Gemini, commits 95efdb3, 4a4831b, b22fbbe):
  - `assets/models/vfx/storm_dragon_coiled.glb` and `storm_dragon_head.glb`, wired into `TempestDragon` (R) and `SpiritBeam` (Q).
  - Painted dragon textures, and flipbook atlases made from the MP4s (`assets/vfx/flipbooks/`, `core/feel/flipbook_burst.gd`, `tools/mp4_to_flipbook.py`).
  - This covers board tasks `VX-2a` and `VX-2b`.
- **Hollow Abyss enemies and boss** (`B-2c`), enemy framework (`B-1`), upgrade picker, boss bar, death and restart.
- **Title screen and cut-ins:** per-champion title videos and the ultimate cut-in (`.ogv` in `assets/cutscenes/`), `CutsceneOverlay`.
- **Audio:** stylised combat sound effects and an `Sfx` player.
- **Textures & 4K PBR upgrade (Gemini):** Installed `addons/blendkit/` (`blendkit-godot_v0.7.2`); extracted & imported 7 new 4K PBR packs (`armored_dragon_scales`, `python_snake_skin`, `forest_moss`, `dry_grass`, `natural_leather`, `linen_slub`, `wool_knit`). Wired `armored_dragon_scales` onto Storm Dragon VFX (`spirit_body.gdshader`, `tempest_dragon.gd`, `spirit_beam.gd`), `forest_moss` + `dry_grass` onto Blossom Pond (`ledge_ground.gdshader`, `blossom_pond.gd`), triplanar 4K stone normals/roughness/moss onto Hollow Abyss surfaces (`abyss_surface.gdshader`, `abyss_prop.gdshader`, `hollow_abyss_map.gd`), and box-projected PBR albedo/normal/roughness maps onto all 16 Hollow Abyss prop GLBs (`assets/models/hollow_abyss/*.glb`, including dragon scales on `dragon_statue.glb`). Blendkit reference for Dimensional Rifts / spatial cracks: **Starry Nebula Velvet Material** (`asset_base_id:0f547a10-9d9f-49dd-9187-335372dde209 asset_type:material`).
- **Blendkit VFX & Playtest Polish (Gemini):** Baked **Starry Nebula Velvet** (`starry_nebula_albedo.png`) and wired Blendkit VFX into `core/feel/` & `core/combat/`; upgraded Storm Dragon (`spirit_body.gdshader`) to solid opaque lit PBR 4K armored dragon scales (no ghost translucency) with texture-preserving 3D `lightning_arrow.glb` bolts on `SpiritBeam`, `TempestDragon`, `StormSphere`, and `Projectile`; Veyrath (`shadow`) now draws his glowing Void Katana into hand on Ultimate (`R`), swaps `LMB` to wide Void Katana sword slashes for 10 s, and rips open `starry_nebula` `DimensionalRift` + `DimensionSlash` space cracks. Smoke test **30/30 PASS**.
- **Cutscene CS-01 Start → End keyframes (Gemini):** Generated dramatic First Frame → Last Frame pairs for all 5 remaining `CS-01` shots (`art/cutscenes/keyframes/cs01_shot*_{start,end}.jpg`, documented in `docs/story/cutscenes/01-intro-and-hollow-abyss.md`).
- **Hollow Abyss rooms & props** (`L-4` Claude, `E-2` Gemini): rebuilt to the Stitch zone map, Start Room, Corridor, octagonal Gauntlet Room, round Boss Arena; all 15 Hollow Abyss prop models + `stone_pillar_broken.glb` built and exported to `assets/models/hollow_abyss/<id>.glb` (auto-loaded by `HollowAbyssProps.instance()`, gallery preview `art/environment/hollow_abyss/previews/e2_props_gallery.png`, smoke test 29/29 pass).
- **Frozen Alps mobs & roster (pulled via `gobkit-free-3d` MCP, Gemini):** 4 rigged CC0 mob GLBs processed, scaled (1.85–2.45 m), grounded, lowercased clips (`idle`, `walk`, `run`, `attack`, `hit`, `death`, `special`), imported cleanly into Godot (`assets/characters/alps_berserker/berserker.glb`, `alps_archer/archer.glb`, `alps_relic_caller/relic_caller.glb`, `alps_matriarch/matriarch.glb`), and wired into `game/enemies/frozen_alps_roster.gd` (`FrozenAlpsRoster`, covered in smoke test).
- **Hollow Abyss tour & QA (`Q-4`, `Q-1`, `S-08`, `VX-B3`, Gemini):** `tools/hollow_abyss_tour.gd` updated to `HollowAbyssMap.ROOM_CENTERS` (game + wide shots + 116 m orthographic overview), rendered and visually inspected with all 16 live `E-2` props; `tools/smoke_test.gd` updated with `FrozenAlpsRoster`, south rune circle, Boss Arena trigger, Blossom Pond rim wall (`Q-1`), and model checks (`S-08` / `E-2`), **30/30 steps PASS**; `SummonEffect.portal_duration` shortened to 0.9 s (`VX-B3`).
- **Deleted:** Claude's superseded `art/vfx/storm_dragon/` WIP removed on the user's word.
- **Story:** `docs/story/` (world bible, voices, Hollow Abyss, cutscenes, quests), plus the `narrative-director` agent.

### Claude's open tasks (leave these files alone)
| Task | State | Files (claimed on `docs/board.md`) |
|---|---|---|
| `SW-2` Shadow Wolf, Stage 2 base model (DEC-0007) | **Waiting for the user's Stage 2 approval** (`SW-G2`). `shadow_wolf_v010.blend` has body, fur, claws, armour and flame cards, 6,630 triangles, committed. The face is a rough block, to be redone in Stage 3 (the user's choice). | `art/characters/shadow_wolf/**` (except `reference/stitch_*`), `docs/characters/shadow_wolf-tech.md` |

**If an assistant stops mid-task,** its files stay uncommitted in the working tree.
- Don't commit someone else's half-done files.
- Run the smoke test before any commit.
- Commit only the files of the task you finished.

Gemini left these untracked; they belong to its own commits:
- `art/animation/`
- `assets/characters/shadow/katana_*.png`
- several `.uid` files: `core/feel/*.gd.uid`, `game/ui/title_screen.gd.uid`, `assets/cutscenes/*.ogv.uid`

### Waiting for the user
- **`SW-G2`:** approve the Shadow Wolf Stage 2 base model (previews `art/characters/shadow_wolf/previews/stage2_v010_*.png`).
- **`N-3`:** the Shadow Wolf sheet's title in Stitch uses borrowed words.
- **`L-3`:** move `mesh_kit.gd` to `core/levels/` (approval item).
- **`L-5`:** delete the unused old Hollow Abyss files. **`N-4`:** keep or rename the HUD's "System" wording. **`R-12`:** rune glyphs and other Hollow Abyss designs missing from Stitch.
- **Rule 1 note:** Susanoo and Kushinadahime are public-domain mythology (DEC-0008). "Susanoo" is also a famous technique in Naruto, so storm's designs should not borrow that look (a giant armoured spirit warrior).

### Next
- `SW-2` gate, then Shadow Wolf Stages 3 to 6.
- Frozen Alps region map (`game/levels/frozen_alps/`) using `FrozenAlpsRoster`.
- More on `docs/board.md`.

## Team

The main Claude session is the **Game Director**: it talks to the user, plans,
assigns and integrates. Specialists are subagents defined in `.claude/agents/`:
`systems-engineer`, `blender-artist`, `vfx-artist`, `level-designer`,
`ui-ux-designer`, `narrative-director`, `qa-engineer`. Roles, ownership, briefs, reports and approvals:
`docs/workflow.md`.
