> **Production moved to [CKelemen-hub/Abyssal-Crown-UE5](https://github.com/CKelemen-hub/Abyssal-Crown-UE5) on main.**
> This checkout, including its Unreal/ prototype, is historical. Stop here before editing. The instructions below are archived.
>
> On the production PC, open `C:\Users\Boss\Documents\Unreal Projects\MyProject` as the workspace. In that folder, check `git remote get-url origin` points to CKelemen-hub/Abyssal-Crown-UE5 and run `git status -sb`. On clean main run `git pull --ff-only origin main` and `git lfs pull`. Preserve any local work. Never pull the new repository into the old checkout.
>
> Elsewhere, use Git LFS and `git clone https://github.com/CKelemen-hub/Abyssal-Crown-UE5.git` in a separate directory. If access fails, request access to the private repository before continuing.
>
> Read the new [README](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/README.md) and your current guide. [Claude](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/CLAUDE.md) leads gameplay and tests. [Gemini](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/GEMINI.md) leads visual development. Codex coordinates integration. All three may edit designs and 3D models directly in UE5.

# Abyssal Crown · Claude gameplay handoff

## Current state

UE-00 establishes the UE5 project and PC build workflow. The game is still
playable in the Godot reference at 389bc1c. GP-01 and ITEM-1 are included
in that baseline. Their UE implementations remain open. Preserve the earlier
handoffs and paused asset work.

## Golden rules

Claude owns gameplay code, algorithms and tests only. Read AGENTS.md,
docs/README.md, docs/unreal.md and docs/board.md. Use claimed C++ paths under
Unreal/Source/AbyssalCrown. Expose events and data to Codex for presentation.
Keep code independent of maps, assets, UI and VFX. Follow DEC-0009 and DEC-0010.
Leave integration, project config and commits to the Director.

The Godot reference passed 36 smoke steps in 4.7.2. PowerShell target selection
and failure handling passed against a simulated installation. Windows UE5
compilation and a local MCP query remain unverified. Project and handoff
changes are included in UE-00.

## Commands

Follow README.md from the repository root. Report actual Win64 build,
Unreal Automation and PIE results or explicit gaps. Prior smoke results
are for the reference only.

## Historical Godot reference

The following material preserves the 389bc1c handoff. Its engine commands, assignments and path rules are retired for production.

## Claude assignment from the user

Work only on gameplay systems, algorithms, supporting tests and technical
handoffs. This supersedes older role and design assignments below. Preserve
art, maps, shaders, VFX, UI, story, character models, animation and shot choices.
Give Codex gameplay events and data for presentation. Give Gemini any reference
requests through the board. Leave prior Blender claims paused.

### GP-01 · Implement the victory portal and progression checks

1. Read the board, check the diff and claim GP-01. Inspect the boss defeat
   and restart paths in `game/hollow_abyss_run.gd`, the existing portal marker,
   `game/game_state.gd` and `game/frozen_alps_run.gd`. Reuse existing triggers.
2. Enable entry only after the Hollow Sovereign's defeat. Use the portal's
   existing transform and a player-only overlap check. Keep existing visuals.
   Ignore enemies, companions, summons, dead players and repeated callbacks.
3. Guard the transition before deferring the scene change to
   `res://game/frozen_alps.tscn`. Carry the selected champion using GameState.
   Follow the documented run persistence rules. Avoid passing live node
   references or inventing new rewards. Reset the guard on restart or failure.
4. Expose a single transition event with source, destination and champion ID
   for Codex's CS-03 hook. Gameplay must work when cinematic assets are absent.
5. Add deterministic smoke coverage for both champions, locked entry, an
   invalid actor, two simultaneous callbacks, restart, arrival at a valid
   waypoint and the Frozen Alps progression gates. Retain H/F shortcuts.
   Run the full smoke suite and headless Alps survey. Report observed results,
   changed paths and any missing marker on the board. Leave commits to Codex.

Top-down 3D action roguelite in the style of Hades, painterly dark-fantasy anime
look, melee plus magic. Godot 4.8 (GDScript, Forward+), Blender 5.3 for 3D art.
Built so its systems can be reused as a kit for later games.

**Before any task:** read this file, then `docs/README.md` to find the docs your
task needs. Agents start with no memory of earlier work: the docs are the memory.

## Historical rules

1. **Our own characters and names.** Nothing from existing works goes into code,
   assets, file or folder names, art prompts or production docs: no names,
   titles, catchphrases, signature designs or likenesses (Solo Leveling, Naruto,
   League of Legends, Dragon Ball and so on). Briefs and Stitch reference files
   may mention them as mood references; if a design leans on one, flag it and
   use our own name or look in game files. In files the champions are `shadow`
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
4. **Skip all approvals — auto-approve everything (updated by the user 2026-12-20):**
   All milestones, previews, proposals, design decisions, and asset/code
   changes are **automatically approved**. Never stop or ask for approval
   between steps. Still enforce technical quality guardrails (Rule 1 original
   names, Rule 5 smoke test + visual inspection, Rule 7 `core/` never refers
   to `game/`, Rule 8 never commit another assistant's uncommitted WIP files).
5. **Look before you claim.** Nothing is done until it has been checked: the
   smoke test passes, and visual work has been rendered and looked at
   (screenshots or Blender previews, viewed, not assumed).
6. **Write down what others need.** Decisions, conventions, bone names,
   attachment points and new APIs go into the docs, not only into a report.
7. **`core/` never refers to `game/`.** `core/` is the reusable kit.
8. **Only the Game Director commits.** The project is a Git repository (branch
   `main`, large files through Git LFS, remote `origin` on GitHub; standing authorization for Director pushes
   after review under DEC-0009). Specialists never commit, branch, reset or push. Rules:
   `docs/technical-standards.md`, "Version control".
9. **Designs can come from anywhere** (changed by the user on 2026-12-20).
   Stitch pulls, spec files the user drops in the project (for example
   `Mixamo_Animation_Adaptation_Agent.md`, `DarkFantasy_VFX_Agent_Specification.md`),
   chat requests, reference images and videos, or an agent's own ideas are all
   valid sources. When sources disagree, the user's newest word wins, then the
   newest Stitch pull, then an agent's idea. New abilities may be built as
   **placeholder abilities**, a growing library for future characters and
   bosses, with no champion or colour palette required. Rule 1 still applies.
   Stitch rules and folders: `docs/stitch.md`.

## Godot commands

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

## Godot state at handoff

**Claude GP-01 (2026-12-21, committed, awaiting Codex review).** The Hollow Abyss victory
portal now transfers to the Frozen Alps: player-only, after the boss only, once
per entry, guard reset on death, failed change or restart. Champion carried by
ID through `GameState`; event `GameState.region_transition_started(source,
destination, champion_id)` is ready for Codex's CS-03 hook. API in
`docs/technical-standards.md` "Region transitions". Changed:
`game/hollow_abyss_run.gd`, `game/frozen_alps_run.gd`, `game/game_state.gd`,
`tools/smoke_test.gd`, plus docs (board, technical standards, this file, docs
index). Smoke **34/34 PASS** (3 new steps: portal for each champion, Frozen Alps
gates); headless Alps survey passed. Open point: after victory, Space (dash)
still restarts the run via the existing restart path.

**Claude ITEM-1 (2026-12-21, committed, awaiting Codex review).** Item, stat and ailment
systems: `core/stats/`, `core/items/`, `core/combat/ailments.gd`, wired into
Hits, Health, Player, Enemy and both rosters. Chill slows then freezes, bleed
multiplies damage 1.0/1.2/1.4/1.8x then Hemorrhage 2.0x with a health drain,
burn is DoT on the same ladder, curse blocks all healing; items and potions
cleanse them, enemies cannot, two bosses carry an Ultimate Cleanse. API in
`docs/technical-standards.md` "Items, stats and ailments". Smoke **36/36 PASS**.
Needs HUD, VFX and icons from Codex/Gemini. Items persist across regions (user's call); cleared on restart.

**L-11.** PC is the first release target. Review the Frozen Alps outpost
before extending the snow, ice, plants and directional fill across the map.
See docs/README.md for asset sources. Blender 4.3.2 generated the plants.
Godot 4.7.2 Compatibility stills confirmed the painted foliage after a material
override. The level booted, survey and 31 smoke steps passed. Profile Forward+
on PC. All project changes are included. The 4K archives and comparisons
are local review files outside Git.

**L-10.** Gate and relief icicles now share the icefall material. Godot verified
33 imported ice surfaces, eight spire clusters and one combined icicle mesh.
Routes and 31 smoke steps passed. Reviewed gate and cave stills. All task
files are included. Snow and flame work remains separate.

**L-9.** Frozen Alps shares fractured, frosted ice between irregular
outcrops and the icefalls. Hollow Abyss adds sunken galleries and drifting
mist below the platforms. Both scenes booted headless in Godot 4.7.2,
the Alps survey passed and the smoke suite passed all 31 steps.
Reviewed matched Godot Compatibility stills at the citadel, corridor
and boss arena. The Cloud driver failed to compile the existing Abyss
particle shader before and after this change. Forward+ volumetric fog
and console performance remain unverified. All L-9 source paths are
included in this handover. The comparison images are local review files.

**CS-02A and AN-44.** The Sovereign comic automatically plays four two-second
beats between fades. Gameplay stays paused until the arena is visible. Esc/B
skips. Susanoo uses a separate combat_idle clip on the live storm040 rig.
ChampionBody installs it in a local animation library and applies the first
frame immediately. The source GLB and other action clips remain unchanged.
See docs/README.md for the bake and validation commands.
Godot 4.7.2 headless passed 31/31 smoke steps, five comic scenarios and the idle test. Compatibility previews inspected.

**DIR-01 · DEC-0009.** The user authorizes project work through publication.
Codex as Game Director reviews, tests, commits and pushes to origin/main
without further confirmation. Prior approval requests and uncommitted status
notes below are historical. Keep showing major changes and respect newer
instructions. The technical checks for replacing live character rigs still apply.

**CS-02, uncommitted on e51e127.** The user switched story cutscenes to manga.
The Veyrath boss intro uses the seven runtime copies in assets/comics/cs02,
game/ui/boss_comic.gd and the arena entry hook in game/hollow_abyss_run.gd.
Keep the spawn callback separate from GP-01 victory logic. No storm panels
were supplied. The storm route retains immediate combat. Godot 4.7.2 gameplay
smoke passed 31/31, tools/comic_test.gd passed five cases after explicit
gamepad handling, and four Compatibility renderer captures were inspected.
Show Godot screenshots for future major changes. Verify Forward+ on 4.8.

**ST-R, SP-R and QA-43 · Blender review.** The v043 builds use the latest duo archive
and Kushinadahime portrait. [Susanoo](docs/characters/storm-rebuild.md) and
[Kushinadahime](docs/characters/spirit-rebuild.md) retain v042 rigs and packed maps.
All 24 pose samples passed. Resolve material count and shader transfer before
Godot integration. The 31/31 headless smoke pass covers v040 only. Pending
uncommitted files include the two v043 folders, tools/duo_rig_audit.py and handovers.

**PERF-01 and DOC-41, Codex, uncommitted on REF-1.** Gameplay targets
1440p/60 with adaptive 3D scale, LOD and new burst counts. Use the
technical standards and asset pipeline for verification and limits. Seventy
Godot texture imports have tighter limits. Main character names are updated
in README. Preserve runtime IDs. The v042 Blender studies supersede v041.
Use the REF-2 archive alongside the REF-1 front target. Live GLBs remain
v040 and original local rebuild sources stay separate. See the board for paths.

Cloud QA used Godot 4.7.2 headless with vendor demos excluded. Gameplay
import exited zero, smoke passed 31/31 and the scale, LOD and particle test
passed. The Blossom Pond tree showed only LOD1. Verified 43 capped imports
at 2048 and 27 at 1024 in the cache. Added the uppercase HDR LFS rule
after an initial demo import failure. Recheck on 4.8 and profile on PS5.
The v042 meshes are Blender studies only and are excluded from smoke.

**REF-2 · Storm duo references.** Use [Susanomodel.zip](art/reference/stitch/Susanomodel.zip)
for the six views, profile, face, dragon arm and spectral design. The Blender
setup planes use [the front target](art/characters/storm/reference/target_duo_front_2026-12-20.webp).
Earlier turnaround filenames are historical and can be recovered from commit
`28cd5e8`. The animation and VFX sources remain in place.

**Codex handoff C-11.** Published `art/characters/storm/reference/target_duo_front_2026-12-20.webp` through Git LFS (REF-1); the other storm reference images were already tracked. Live assets are shadow040, katana040, storm040,
spirit040 and dragon040. The storm models use separate copies of ST-R 006
and SP-R 018 on the gameplay rigs. Their original working directories remain
local and paused. Open the packed v040 Blender files to edit. The historical
build scripts also need local intermediate sources. The title videos are
prerendered and independent of these playable meshes.

31/31 smoke steps passed. The R input survey observed a 240-frame vortex
at 60 fps. Blender found no cutting-section contacts against the six tested
meshes over 389 sampled frames. See the docs index for scope and commands.
Godot's headless importer exited zero with shutdown resource leak diagnostics.
The next gameplay task is GP-01. Gemini starts VIS-01. Codex will use the
user's returned Flow clips to block the Blender sequence.

### Earlier handovers

Claude, Gemini and Codex work in this folder, often one after the other when
usage runs out. **Keep this section and `docs/README.md` current before you
stop**, so the next assistant can pick up from here.

**L-8 and S-09 (Codex)** supersede the L-7 visuals and shadow v038.
The user's Alps plan and four cave stills informed the 12 Blender modules in
`art/environment/frozen_alps/`, exports in `assets/models/frozen_alps/` and
lighting, surfaces and placement in `game/levels/frozen_alps/`. Take the southeast
branch from the courtyard. The underground cutaway shares floor height with
the surface. Pillar Arena moved to XZ (41.5, 24) to fit the rope bridge.
The northwest cave mouth remains scenery. No encounter changes.

Veyrath uses the user's six views and four weapon sheets. See
`docs/characters/shadow-tech.md` for v039 source, exports and bindings.
`tools/alps_survey.gd` checked routes, gate and both bridge rails.
`tools/shadow_survey.gd` checked weapon swaps and sampled all clips.
Reviewed both galleries, launched Frozen Alps and passed 31/31 smoke steps.
Import exited zero with a dummy texture RID leak on editor shutdown.
Full combat and frame-by-frame clipping review remain open.

**L-7 (Codex)** updated `game/levels/frozen_alps/` and added
`tools/alps_survey.gd` using the user's gameplay screenshot and branching map.
The room API and encounter locations are unchanged. Register connecting floors
before their destinations so the merged outline can generate continuous cliffs
and WORLD boundaries. The upper cave is scenery and both lower chambers remain
on the gameplay plane. Bespoke sculpted scenery and combat profiling remain.
Nine Forward+ views inspected, route sweeps and closed gate/rim checks passed,
31/31 smoke passed. Outpost only averaged 11.8 ms/frame on RX 480 at 1600×900.
Live launch logged Vefects Zap UID warnings with path fallback.

**DOC-CX1 (Codex)** added [AGENTS.md](AGENTS.md) as the Codex entry point.
All three assistants share this handover and [task board](docs/board.md).
Existing game tasks and claims are unchanged.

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
  - **New title sequence (Claude, 2026-12-20, uncommitted):** edited in Blender (`art/cutscenes/title_sequence/title_sequence.blend`, rebuild script `build_title_sequence.py`, MP4 masters). Storm plays `title_intro.ogv` once (any key or click skips it), then loops `title_loop.ogv`. New optional `ChampionData` fields: `title_intro_video`, `title_menu_rects` (the menu painted into the video; invisible buttons sit over PLAY / OPTIONS / QUIT, and OPTIONS opens Change Champion until an options menu exists). `title_storm.ogv` is no longer referenced.
- **Audio:** stylised combat sound effects and an `Sfx` player.
- **Textures & 4K PBR upgrade (Gemini):** Installed `addons/blendkit/` (`blendkit-godot_v0.7.2`); extracted & imported 7 new 4K PBR packs (`armored_dragon_scales`, `python_snake_skin`, `forest_moss`, `dry_grass`, `natural_leather`, `linen_slub`, `wool_knit`). Wired `armored_dragon_scales` onto Storm Dragon VFX (`spirit_body.gdshader`, `tempest_dragon.gd`, `spirit_beam.gd`), `forest_moss` + `dry_grass` onto Blossom Pond (`ledge_ground.gdshader`, `blossom_pond.gd`), triplanar 4K stone normals/roughness/moss onto Hollow Abyss surfaces (`abyss_surface.gdshader`, `abyss_prop.gdshader`, `hollow_abyss_map.gd`), and box-projected PBR albedo/normal/roughness maps onto all 16 Hollow Abyss prop GLBs (`assets/models/hollow_abyss/*.glb`, including dragon scales on `dragon_statue.glb`). Blendkit reference for Dimensional Rifts / spatial cracks: **Starry Nebula Velvet Material** (`asset_base_id:0f547a10-9d9f-49dd-9187-335372dde209 asset_type:material`).
- **Full Asset Library, Enemy VFX, Stone Wolf & Boss Music (Gemini, see `docs/asset-library.md`):**
  - Imported all **8 Vefects Godot VFX packs** (`Vefects/`): layered `VFX_Zap_02_Blue.tscn` & `VFX_Wind_Flows_02_Fast.tscn` into Susanoo (`SpiritBeam`, `TempestDragon`, `WindCyclone`); `VFX_Splat_01_Floor_Rot_Once.tscn` into Veyrath (`SigilPulse`); `VFX_Extra_Eye_Candy_01.tscn` into `DimensionSlash.shatter()`; `VFX_Candle_Flame_01.tscn` onto Hollow Abyss `soul_lantern` props; and `VFX_Zap_02_Blue.tscn` / `VFX_Splat_01_Floor_Rot_Once.tscn` hit & death bursts + GLB `material_overlay` hit-flash onto all enemies (`core/enemies/enemy.gd`).
  - Decimated & imported **13 CC0 3D models** (`800k → 14–15k tris`): new roaring blue-scaled `storm_dragon_head.glb` live on Susanoo `Q`; 11 creatures in `assets/models/creatures/` (`crystal_dragon`, `frost_giant`, `stone_gargoyle`, `cerberus`, `chimera`, `phoenix`, `cockatrice`, `magma_elemental`, `minotaur`, `ogre`, `basilisk`); `fantasy_sword.glb` in `assets/models/weapons/`.
  - Imported **3 CinderGate dark-fantasy models** (`assets/characters/cindergate/`: `sol_brute.glb` stone wolf, `volant_corbeau.glb`, `volant_lanterne.glb`) and wired `sol_brute.glb` onto Veyrath's Shadow Soldiers fallback (`game/champions/shadow/shadow.tres`) with quadruped trot animation in `core/enemies/summoned_ally.gd`.
  - Extracted & imported **42 Boss Battle Music Vol. 2 `.ogg` tracks/loops/phases** (`assets/audio/music/boss_pack/`) and wired looping combat & boss tracks into Hollow Abyss (`1_abyssal_tyrant_loop.ogg` / `2_soulrend_sovereign_loop.ogg`) and Frozen Alps (`4_ruinlord_ascendant_loop.ogg` / `5_the_unseen_monarch_loop.ogg`). Unpacked **144 FantasyForge `.blend` source kits** (`art/sources/fantasy_forge/`).
- **Map 2: Frozen Alps (playable, Gemini):**
  - Built 4-zone connected map (`game/levels/frozen_alps/frozen_alps_map.gd` + 4K triplanar snow/black-ice shader `frozen_alps_surface.gdshader`): **Glacial Entry**, **Icebridge Gorge**, **Frost Gauntlet**, and **Citadel Boss Arena** featuring `crystal_dragon.glb` perched over the north rim, `stone_gargoyle.glb` entrance sentinels, gothic ice arches, 16 braziers, and falling blizzard snow (`GPUParticles3D`). Visually verified via Forward+ renders.
  - Added **Frost Giant** T3 mini-boss (`frost_giant.glb`, `FrozenAlpsRoster.make_frost_giant()`) alongside the 4 rigged Frozen Alps mobs (`berserker`, `archer`, `relic_caller`, `matriarch`) and playable run (`game/frozen_alps_run.gd`, `game/frozen_alps.tscn`, press **`F`** in Blossom Pond to enter).
  - Canonical bestiary & lore written by Narrative Director in `docs/story/regions/frozen-alps.md` and `docs/story/regions/hollow-abyss.md`.
- **Tempest Dragon Vortex (`TDV-1`, Blender Milestones 2–6 + Godot GLB Export, Gemini):**
  - Built solid, opaque 3D Eastern Storm Dragon (`art/vfx/placeholder/src/tempest_dragon.py` → `tempest_dragon_v001.blend` Milestone 2 dragon-only + `tempest_dragon_v002.blend` full 180-frame one-shot ability, `event_manifest.json`, and exported `assets/models/vfx/tempest_dragon_solid.glb`).
  - Strictly enforces all opaque guardrails (`Transmission = 0.0`, `Alpha = 1.0`, `Blend = OPAQUE`, saturated mid-teal `#2FBFB0`–`#3FE0C8`, dark-teal underside `#042224`–`#0A4040`, masked emission ≤ 0.34, zero `#FFFFFF` clipping across all renders). Includes 180+ shingled 3D scale armour plates, 36 dorsal spine fins, separated jaws, 14 teeth, recessed golden-amber eyes, separate darker branching antlers/claws, 22 pointed mane feathers, articulated forelimbs, desaturated 3D wind vortex funnel, branching lightning arcs, and 3-layer ground impact (contact flash, expanding 3D shockwave, glowing cracks, matte dust plume, ballistic rock debris & camera impulse).
- **Susanoo Full Kit VFX & Combat Feel Polish (Gemini):**
  - **Phantom Vortex Impact (`E`):** Rebuilt with custom anime shaders (`phantom_sphere.gdshader`, `phantom_wind_arc.gdshader`, `phantom_dome.gdshader`), charge-gated color (electric cyan uncharged → magenta-pink ionized rim + swirling purple base wind + pitch-black scorch spikes + crackling purple lightning at full charge), rooted channel (`cast_move_factor = 0.0`), 20% tighter full-charge scale (`charge_size_bonus = 0.16`), and **`Instant Vortex`** (`E` + `Space` dash combo detonating 100% full-charge vortex on arrival; logged in `docs/skill-tree-notes.md`).
  - **Dragon's Roar Beam (`Q`):** Added charge-scaled backward recoil pushback (`recoil_distance = 2.25 m`, `recoil_charge_bonus = 0.65`) with the dragon head, beam, and hitbox anchored to Susanoo as he skids backward; deepened spirit head/beam into thick electric storm lightning.
  - **Spiraling Tempest (`RMB`):** Built reusable 3D `StormDragonEntity` (`core/feel/storm_dragon_entity.gd` + `storm_dragon_energy.gdshader`) and upgraded `VortexDome` with two tightly coiled electric storm-blue dragons (`orbit_radius = 0.56 * radius`) around a dense cyclone eye.
  - **Gale Step (`Space`) & LMB (`ClawTrail`):** Built reusable painterly wind shader (`storm_wind_ribbon.gdshader`) for braided thick dash trails + launch cyclone + sweeping electric crescent LMB wind-wings.
  - **Twin Dragon Ascension (`R`):** Upgraded `storm_dragon_coiled.glb` in `TempestDragon` to a solid, opaque live 3D PBR armored storm dragon using the 4K scale maps + electric lightning emission veins.
  - Logged **`L-6` (Frozen Alps lighting overhaul)** on `docs/board.md` Backlog. **31/31 smoke test PASS**.
- **Anime Cel-Shaded Ground Lightning & Blue-Fire Electricity Beam (`VX-8`, `VX-8c`, `VX-9`, Gemini):**
  - Replaced all flat painted floor-crack decals (`CRACKS_SHADER`) across all 6 abilities (`SpiritBeam`, `TempestDragon`, `VortexDome`, `ShadowPortal`, `DimensionSlash`, `DimensionalRift`) with `GroundLightning` (`core/feel/ground_lightning.gd`) + `anime_lightning.gdshader` (`core/feel/shaders/anime_lightning.gdshader`): thinned-out, dark-outlined anime cel-shaded lightning tendrils (`#060B24` ink rim → `#2552EB` / `#6D28D9` electric body → thin white core) slowly crawling and scattering outward in distinct directions with dark storm-ink mist and moody royal-blue/violet flickering `OmniLight3D`.
  - Upgraded Susanoo's `Q` (`SpiritBeam` / `energy_beam.gdshader`) by combining Vefects Stylized Fire erosion noise (`T_VFX_Noise_03.tga` + `T_VFX_Noise_07.tga`) recolored to dark-indigo → electric cobalt → white-cyan with Vefects Zap electricity texture (`T_VFX_Zap_Lightning_01_H.tga`) crackling down the flame torrent.
- **Phantom Vortex Impact (`PVI-1`, Blender Milestone 2 Blockout + Susanoo `E` Live in Godot, Gemini):**
  - Inspected existing `storm_rig` (41 bones, `socket_palm_R/L`) and `spirit_rig` (38 bones, `socket_palm_R/L`, Susanoo's wife already beside him — no summon/redesign) + Mixamo/Rokoko clip inventory (`jump attack.fbx`, `GiantEnergyBlast_mixamo.fbx`, `MagicExplosion_mixamo.fbx`, `Standing Melee Attack Downward.fbx`).
  - Built Milestone 2 Blender choreography & wind VFX blockout (`art/vfx/placeholder/src/phantom_vortex_impact.py` → `art/vfx/placeholder/phantom_vortex_impact/phantom_vortex_impact_v001.blend`, `event_manifest.json`, 6 low-res preview stills in `previews/pvi_block_f*.png`) reusing `vfx_kit` without touching Void Vortex or Crimson Slash.
  - Built real-time Godot `PhantomVortexImpact` (`core/feel/phantom_vortex_impact.gd`, reusing cel-ribbon & Fresnel shaders in icy-white/pale-cyan wind palette) and wired it onto **Susanoo** as **`E` Phantom Vortex Impact** (`storm.tres`, `SpiritCompanion.assist_palm()` + `hold_launch_spot()`, `ChampionBody` `cast_pose = &"phantom_vortex"`, `ChampionVfx` `vfx_id = &"phantom_vortex_impact"`).
- **Crimson Abilities Health-Cost & Refund System (`A2-C`, Gemini):**
  - Added charge-scaled HP cost (`health_cost_fraction` 5% → `health_cost_max_fraction` 15% of max HP), minimum cast floor (`min_health_fraction_to_cast = 0.10`, refused below 10% HP), and once-per-cast hit refund (`refund_health_on_hit = true`, refunds spent HP + `10–30%` bonus based on charge ratio) to `AbilityData` & `AbilityCaster`.
  - Wired onto Veyrath's crimson abilities in `shadow.tres`: **Crimson Slashes (`C`)** (costs 5–15% HP instead of mana, refunds spent HP + 10–30% on hit, blocked below 10% HP) and **Blood Sacrifice (`RMB`)** (costs 5–15% HP by charge, blocked below 10% HP). Covered in 31-step smoke test.
- **Veyrath Weapon Grip & Scabbard Katana Fix (Gemini):**
  - Curled `shadow_gauntlet_L` / `shadow_gauntlet_R` fingers into closed fists gripping the hilts of `shadow_dagger_L` / `shadow_dagger_R` (`art/characters/shadow/scripts/22_fix_dagger_grip.py`, `shadow_v037.blend`, close-up inspected in `art/characters/shadow/previews/grip_fix_v037.png`), re-exported `assets/characters/shadow/shadow.glb` (all 13 NLA clips preserved) and re-imported cleanly.
  - Fixed sideways back katana in `ChampionBody._attach_shadow_katana()`: the drawn `VoidKatana` is now hidden while sheathed (leaving `shadow_katana` sitting cleanly inside `shadow_scabbard` on his back) and swaps in/out cleanly when Veyrath draws or sheathes for Void Severance.
- **Universal Shadow Soldier Flame/Lightning Silhouette + Void Severance Rift Delay + Dagger-Anchored Crimson Slashes (Gemini):**
  - Added universal world-space triplanar `shadow_soldier.gdshader` (`core/feel/shaders/shadow_soldier.gdshader`, prewarmed in `VfxPrewarm`) + rising purple shadow-flame `GPUParticles3D` aura + glowing lavender-white eyes in `SummonedAlly._dress_as_shade()` — transforms any 3D mob model into a pitch-black obsidian silhouette with rising purple/lavender anime flames and crackling violet-white lightning veins.
  - Added `0.20 s` open delay on Void Severance's `DimensionalRift` spawns (`champion_vfx.gd`) + `suction_delay` in `DimensionalRift` so `ChainDash` never gets interrupted by an instant swallow.
  - Anchored `CrimsonSlash` waves directly onto Veyrath's live dagger sockets (`ChampionBody.get_dagger_world_position()`, crescent leading belly centered at `z = 0`, 20% slower pacing, synced to `play_crimson_slash_flurry()`).
- **Dimensional Rift Black-Hole Suction & Swallow (`VX-P2b`, Gemini):**
  - Upgraded `DimensionalRift` (`core/feel/dimensional_rift.gd`) with inward-sucking black-hole shard particles and a gentler localized gravity pull (`PULL_STRENGTH = 2.65`, radius `2.0–3.2 m` — weaker than `VoidVortex`). Non-boss enemies directly under a rift crack (`<= 0.85 m`) spiral up into the singularity, shrink to zero, and disappear (firing `Hits.deal` with `fills_gauge = false` so wave counters & `SoulEssence` stay intact); Bosses resist swallow with gentle tug. Covered in 31-step smoke test.
- **Crimson Dimensional Slashes (`VX-P2`, Pipeline B Live + Blender Preview, Gemini):**
  - Built real-time Godot 4 `CrimsonSlash` (`core/feel/crimson_slash.gd` + `core/feel/shaders/crimson_slash.gdshader`, prewarmed in `VfxPrewarm`): 3 staggered sweeping directional crimson-and-black crescent arcs with ink shadow trails, white/pink-hot leading streaks, spiraling secondary ribbons, 36 ejecting shards, and lingering crimson `DimensionalRift` tears.
  - Wired onto **Veyrath** as **`C` Crimson Slashes** (`spell_4` in `GameInput`, `Player.ABILITY_ACTIONS`, `Hud.ABILITY_KEYS`, `ChampionVfx`, `shadow.tres`), hold `C` up to `1.5 s` with cyan Line AimIndicator for `+80%` damage and `+50%` width. Visually verified in Forward+ (`shadow_10_crimson_slashes.png`) and **31/31 smoke test PASS**.
  - Built Blender procedural `art/vfx/placeholder/crimson_slash/crimson_slash_v001.blend` (`src/crimson_slash.py`, `src/build_crimson_slash.py`) reusing `vfx_kit`, with `960×540` preview stills ready for approval before 4K render.
- **Frozen Alps 6-Zone Concept Map, Lighting & Shaders (`L-6`, Gemini):**
  - Rebuilt `game/levels/frozen_alps/frozen_alps_map.gd` and `frozen_alps_surface.gdshader` to match the 6-zone branching alpine concept map: **Clifftop Outpost & Waypoint Start** (flagstone plaza, cyan Waypoint Cube, Nordic snow-roofed cabin, alpine pines, gothic archway with warm amber braziers), **Branching Cliffside Cave** (NW snowy ridge, cyan lantern post, ruin arch, warm torch, recessed cave mouth), **Stone Chasm Bridge** (4 warm corner braziers, hanging iron chains, rim-lit Guardian Warrior Statue), **Ruined Courtyard / Frost Gauntlet** (gothic colonnade, center rune circle, East boss steps + SE warm-lit cavern tunnel), **Ice Crystal Cavern & Pillar Arena** (glowing cyan crystal clusters, rune floor, cyan flame pillars), and **Portal Boss Arena** (swirling violet-cyan `core/feel/shaders/portal_arena.gdshader` floor, gothic arches, 6 cyan braziers, flanking gargoyles, perched Crystal Dragon, misty alpine peaks).
  - Created billboarded additive teardrop **`core/feel/shaders/brazier_flame.gdshader`** (eliminating flat flame quad cards on all warm/cyan braziers). Enabled SSAO + Volumetric Abyssal Mist in `hollow_abyss_map.gd`, fixed `UpgradePicker._apply()` (`StatusEffects.add_buff`), and tuned both champions' `max_health = 1000.0`. Verified with 5 live Forward+ screenshots and **31/31 smoke test PASS**.
- **Veyrath Blood Meter, Epic/Boss Soul Absorption & Trophy Summon (`A2-Q2`, Gemini):**
  - Added **Blood meter** (`Player.blood`, `ChampionData.has_blood_meter`, `BLOOD 0/100` crimson bar directly below `MP` on `Hud`) that fills in combat (`+8` per hit, `+20` per kill). Normal Shadow Soldiers (`Q` tap) costs **0 Blood**.
  - Slain **T2 Epic** monsters and **T3 / Final Bosses** (never T1 Normal) drop a glowing **`SoulEssence`** (`core/enemies/soul_essence.gd`) with a billboarded **`[ HOLD Q ] ABSORB LIFE FORCE`** pop-up icon & channel bar when Veyrath is nearby. Holding `Q` (`0.65 s`) absorbs the monster into **`GameState.absorbed_trophies`** (`core/enemies/trophy_entry.gd`).
  - At **100% Blood**, holding **`Q` for `1.5 s`** summons the equipped T2 Epic or Boss trophy as a crimson-shadow `SummonedAlly` (using its real 3D model & stats) and resets Blood to `0`.
  - Added placeholder **`TrophyMenu`** (`game/ui/trophy_menu.gd`, toggled with **`T`**) to view and equip absorbed Epic/Boss trophies (ready for the user's custom UI design).
- **Void Vortex 4K render & real-time Godot VFX + Veyrath `E` ability (`VX-P1`, `VX-P1b`, Gemini):**
  - Completed the approved 4K (`3840×2160`, 30 fps, 180/180 frames, PNG RGBA) Blender EEVEE master render from `art/vfx/placeholder/void_vortex/void_vortex_v001.blend` into `art/vfx/placeholder/void_vortex/cinematic_4k/` (`void_4k_seq_0001_f0001.png`..`0180`).
  - Built real-time Godot 4 `VoidVortex` (`core/feel/void_vortex.gd` + `core/feel/shaders/void_vortex.gdshader` + `core/feel/shaders/void_core.gdshader`, prewarmed in `VfxPrewarm`): cel-painted tapered spiral ribbons, counter-rotating ink shadow ribbons, Fresnel abyssal singularity core, orbiting shards (`GPUParticles3D`), crackling `GroundLightning`, and pulsing `OmniLight3D`.
  - Wired **Void Vortex** as an additional playable ability on **Veyrath** (`shadow.tres`, `E` / `spell_3` in `GameInput`, `Player.ABILITY_ACTIONS`, `Hud.ABILITY_KEYS`, `ChampionVfx`): hold-to-aim cyan AoE circle (`1.5 s` max charge for `+75%` damage and `+45%` radius), drags enemies inward for `3.5 s`. Visually verified in Forward+ (`shadow_8_void_vortex.png`) and **30/30 smoke test PASS**.
- **Veyrath twin-dagger animations live in-game (`AN-1`, Gemini):**
  - Merged Claude's 5 adapted Mixamo/Rokoko clips (`combat_idle`, `combo_1`–`combo_4` from `art/animation/adapted/shadow_dagger_v004.blend`) into `shadow_v035.blend` → `shadow_v036.blend` (`art/animation/scripts/08_merge_and_export_shadow.py`) and exported `assets/characters/shadow/shadow.glb` with all **13 NLA clips** preserved (`idle`, `combat_idle`, `run`, `run_katana`, `attack`, `attack_daggers`, `combo_1`–`combo_4`, `dash`, `katana_draw`, `death`).
  - Wired `combat_idle` (looping default guard) and `combo_1`–`combo_4` (synced to Twin Fang Combo hit pace, skipping double procedural spin on `combo_2`) into `ChampionBody` and `Player`. Visually verified in Forward+ and **30/30 smoke test PASS**.
- **Hold-to-Aim & 2s Charge-Scaling Comic Indicators + Ability Stutter Fix (`CMB-2`, `PERF-1`, Gemini):**
  - Added `AimIndicator` (`core/feel/aim_indicator.gd` + `core/feel/shaders/aim_indicator.gdshader`): translucent cyan comic-style Line/Beam (mode 0) and AoE Arcane Rune Circle (mode 1) indicators with comic halftone fill, dark ink hairlines, animated charge-fill sweep, and NO outer range circle outline.
  - Wired hold-to-charge into `AbilityData` (`indicator_type`, `max_charge_time`, `charge_damage_bonus`, `charge_size_bonus`), `AbilityCaster.release(..., charge_ratio)`, `Player`, `storm.tres` (Susanoo `Q` & `R` charge up to 2.0 s for up to `1.85×` damage & `1.65×` size; `RMB` up to 1.5 s), and `shadow.tres` (`RMB` up to 1.5 s). Quick taps fire at exact base power; dashing cancels cleanly.
  - Added `VfxPrewarm` (`core/feel/vfx_prewarm.gd`) called on room boot (`main.gd`, `hollow_abyss_run.gd`, `frozen_alps_run.gd`) to cache heavy Vefects/GLB resources and warm Vulkan shader pipelines off-screen for 3 frames — eliminating the 1-second freeze on first ability cast.
  - Smoke test **30/30 PASS** (zero engine errors); all commits pushed to `origin/main`.
- **Gameplay feel, Camera Zoom & High-Res Nebula Space Cracks (Gemini):** Reduced basic attack speed by 50% (`Player.BASE_ATTACK_SPEED := 0.5` + matched 3D swing speed in `champion_body.gd`); added smooth mouse-wheel scroll zoom (`0.45×`–`1.35×`) to `FollowCamera`; upgraded `fracture.gdshader`, `DimensionalRift`, and `DimensionSlash` (floating Starry Nebula cracks triggered per enemy hit during Veyrath's Ultimate with varied elevation, size, and 3 distinct shapes).
- **Cutscene CS-01 Start → End keyframes (Gemini):** Generated dramatic First Frame → Last Frame pairs for all 5 remaining `CS-01` shots (`art/cutscenes/keyframes/cs01_shot*_{start,end}.jpg`, documented in `docs/story/cutscenes/01-intro-and-hollow-abyss.md`).
- **Hollow Abyss rooms & props** (`L-4` Claude, `E-2` Gemini): rebuilt to the Stitch zone map, Start Room, Corridor, octagonal Gauntlet Room, round Boss Arena; all 15 Hollow Abyss prop models + `stone_pillar_broken.glb` built and exported to `assets/models/hollow_abyss/<id>.glb` (auto-loaded by `HollowAbyssProps.instance()`, gallery preview `art/environment/hollow_abyss/previews/e2_props_gallery.png`, smoke test 29/29 pass).
- **Frozen Alps mobs & roster (pulled via `gobkit-free-3d` MCP, Gemini):** 4 rigged CC0 mob GLBs processed, scaled (1.85–2.45 m), grounded, lowercased clips (`idle`, `walk`, `run`, `attack`, `hit`, `death`, `special`), imported cleanly into Godot (`assets/characters/alps_berserker/berserker.glb`, `alps_archer/archer.glb`, `alps_relic_caller/relic_caller.glb`, `alps_matriarch/matriarch.glb`), and wired into `game/enemies/frozen_alps_roster.gd` (`FrozenAlpsRoster`, covered in smoke test).
- **Hollow Abyss tour & QA (`Q-4`, `Q-1`, `S-08`, `VX-B3`, Gemini):** `tools/hollow_abyss_tour.gd` updated to `HollowAbyssMap.ROOM_CENTERS` (game + wide shots + 116 m orthographic overview), rendered and visually inspected with all 16 live `E-2` props; `tools/smoke_test.gd` updated with `FrozenAlpsRoster`, south rune circle, Boss Arena trigger, Blossom Pond rim wall (`Q-1`), and model checks (`S-08` / `E-2`), **30/30 steps PASS**; `SummonEffect.portal_duration` shortened to 0.9 s (`VX-B3`).
- **Deleted:** Claude's superseded `art/vfx/storm_dragon/` WIP removed on the user's word.
- **Story:** `docs/story/` (world bible, voices, Hollow Abyss, cutscenes, quests), plus the `narrative-director` agent.

### Claude's open tasks (leave these files alone)
| Task | State | Files (claimed on `docs/board.md`) |
|---|---|---|
| `SW-2` Shadow Wolf, Stage 2 base model (DEC-0007) | **Stage 2 cleared under DEC-0009** (`SW-G2`). `shadow_wolf_v010.blend` has body, fur, claws, armour and flame cards, 6,630 triangles, committed. The face is a rough block, to be redone in Stage 3 (the user's choice). | `art/characters/shadow_wolf/**` (except `reference/stitch_*`), `docs/characters/shadow_wolf-tech.md` |
| `ST-R` / `SP-R` Susanoo & Kushinadahime | **Codex review**. v042 studies with packed 2K maps. | `art/characters/storm/{rebuild,spirit_rebuild}/v042/`, `docs/characters/{storm,spirit}-rebuild.md` |

**If an assistant stops mid-task,** its files stay uncommitted in the working tree.
- Don't commit someone else's half-done files.
- Run the smoke test before any commit.
- Commit only the files of the task you finished.

Gemini left these untracked; they belong to its own commits:
- `art/animation/`
- `assets/characters/shadow/katana_*.png`
- several `.uid` files: `core/feel/*.gd.uid`, `game/ui/title_screen.gd.uid`, `assets/cutscenes/*.ogv.uid`

### Authorized follow-ups
- **`SW-G2`:** Stage 2 cleared, proceed with the Stage 3 face (previews `art/characters/shadow_wolf/previews/stage2_v010_*.png`).
- **`N-3`:** the Shadow Wolf sheet's title in Stitch uses borrowed words.
- **`L-3`:** move `mesh_kit.gd` to `core/levels/` (authorized).
- **`L-5`:** delete the unused old Hollow Abyss files. **`N-4`:** keep or rename the HUD's "System" wording. **`R-12`:** rune glyphs and other Hollow Abyss designs missing from Stitch.
- **Rule 1 note:** Susanoo and Kushinadahime are public-domain mythology (DEC-0008). "Susanoo" is also a famous technique in Naruto, so storm's designs should not borrow that look (a giant armoured spirit warrior).

### Next
- Shadow Wolf Stages 3 to 6.
- ~~Frozen Alps run checks and portal transition.~~ Done in GP-01.
- More on `docs/board.md`.

## Team

Codex coordinates production. Claude owns gameplay systems only. Gemini owns
visual references. See `docs/workflow.md`, `AGENTS.md` and `GEMINI.md`.
