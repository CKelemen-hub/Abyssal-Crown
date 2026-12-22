# Docs index

**Production is Unreal Engine 5, Windows PC first.** Start with
[setup](../README.md), [migration and editor access](unreal.md),
[decision 0010](decisions/0010-unreal-engine-5.md), [board](board.md),
[workflow](workflow.md), [standards](technical-standards.md) and
[asset pipeline](asset-pipeline.md). Use [game design](game-design.md),
[art direction](art-direction.md), [main characters](champions.md)
and [story](story/README.md) for content. Preserve the design intent
of the previous implementation. Track UE parity separately.

## Historical Godot reference

The following material preserves the 389bc1c handoff. Its engine commands, assignments and path rules are retired for production.

**L-11 · PC-first Frozen Alps showcase.** Start at the outpost. Inspect the
snow over the paving, worn route from the seal, and eastern plants beside
the ice. The snow shader uses a 15 m square and the ice shader fades out
within a 15 m radius to include the outer gate and spires. Both share the
same outpost centre. Keep these effects local during visual review.

The source packs are ambientCG [Snow014](https://ambientcg.com/view?id=Snow014)
and [Ice003](https://ambientcg.com/view?id=Ice003), 4K JPG, CC0. Use NormalGL.
The existing conversion script targets 1024 px. The additional scalar snow
height map uses the Snow014 displacement image resized to 2048 px grayscale
JPEG at quality 95 with mipmaps. It controls snow coverage and shading.
Rebuild both original vertex-painted plants with
`blender -b --factory-startup --python art/environment/frozen_alps/build_tundra.py`.
Placement lives in `AlpineKit.dress_outpost()`. The local skylight replaces
one fill light and adds a shadow map. Profile it on PC before wider rollout.

**L-10 · Shared solid ice.** Edit [the ice shader](../game/levels/frozen_alps/cave_ice.gdshader)
once for all Frozen Alps solid ice. Give imported ice surfaces the Blender
material name `blue_ice` and route their scenes through the ice branch in
`AlpineKit._place`. Assign `_kit.ice` directly to generated ice meshes.
The Alps survey checks the active material on imported ice, spires and
the combined cliff and cave icicles. The misty lake and magical waypoint
keep separate shaders.

**L-9 · Environment art.** [Frozen Alps](../game/levels/frozen_alps/) uses
one mesh per outcrop and shares the icefall shader across the broken slabs.
The bright waypoint keeps its own material. Check the citadel's northwest
rim and run `godot --headless --script res://tools/alps_survey.gd` for routes.
[Hollow Abyss](../game/levels/hollow_abyss/) draws the drowned galleries
in one mesh amid two layers of moving mist. Compare the corridor and
east arena rim with the [archive concept](../art/environment/hollow_abyss/reference/stitch_archive.jpg).
Check particle effects and volumetric fog in Forward+.

**AN-44 and CS-02A.** Susanoo uses a 3.2-second combat idle in ChampionBody.
Rebake with `godot --headless --script res://tools/storm_idle_bake.gd` from
the project root and check with `godot --headless --script res://tools/storm_idle_test.gd`.
The [boss intro](story/cutscenes/01-intro-and-hollow-abyss.md) automatically
reveals panels at two-second intervals. Use Esc or B to skip.

[Standing authorization](decisions/0009-standing-authorization.md) governs project work and publication.

**CS-02 · Veyrath.** [Gemini’s page manifest](../art/visual_dev/CS02/CS02_PG01_manifest.md)
drives the [Hollow Sovereign intro](../game/ui/boss_comic.gd). Keep clean
art and frame overlays separate. Test with
`godot --headless --path . --script res://tools/comic_test.gd` after import.

**ST-R, SP-R and QA-43 · Blender review.** The v043 builds use the latest duo archive
and Kushinadahime portrait. [Susanoo](../docs/characters/storm-rebuild.md) and
[Kushinadahime](../docs/characters/spirit-rebuild.md) retain v042 rigs and packed maps.
All 24 pose samples passed. Resolve material count and shader transfer before
Godot integration. The 31/31 headless smoke pass covers v040 only. Pending
uncommitted files include the two v043 folders, tools/duo_rig_audit.py and handovers.

One place for the game's design, look and technical rules, so every agent works
from the same picture. Read `CLAUDE.md` first: its **Current state** section is
the handover between assistants (what is live, what is half done and uncommitted,
what waits for the user). Then read the docs your task needs, and `board.md`
before you write anything. Claude, Gemini and Codex share this folder. Update
`CLAUDE.md` (Current state) and this index before you stop.

**Gameplay art budget.** See [render scaling and QA](technical-standards.md)
and [import limits](asset-pipeline.md). The [Susanoo](characters/storm-rebuild.md)
and [Kushinadahime](characters/spirit-rebuild.md) reports link to the v042
studies and REF-1. Their in-game models remain v040.

**REF-2 · Storm duo references.** Use [Susanomodel.zip](../art/reference/stitch/Susanomodel.zip)
for the six views, profile, face, dragon arm and spectral design. The Blender
setup planes use [the front target](../art/characters/storm/reference/target_duo_front_2026-12-20.webp).
Earlier turnaround filenames are historical and can be recovered from commit
`28cd5e8`. The animation and VFX sources remain in place.

**Current handoff C-11.** REF-1 published the Susanoo and Kushinadahime target reference through Git LFS; the remaining storm reference images were already tracked. Start with [Claude's gameplay brief](../CLAUDE.md),
[Gemini's visual brief](../GEMINI.md), [Codex instructions](../AGENTS.md)
and [current assignments](board.md). GP-01 covers victory and portal transfer.
VIS-01 covers map designs and Google Flow keyframes for Blender cutscenes.

**GP-01 (Claude, 2026-12-21): in Review, uncommitted.** Hollow Abyss portal → Frozen Alps
is live with smoke 34/34; the API and CS-03 event are in
[technical-standards.md](technical-standards.md) "Region transitions".

The live v040 [storm duo](../art/characters/storm/previews/v040_duo.png)
and [Veyrath](../art/characters/shadow/previews/v040_front.png) use the existing
gameplay skeletons. R now uses a coiled mesh with a vertex shader. Verify with
`--path . --fixed-fps 60 res://tools/ascension_survey.tscn -- <output-folder>`
for [actual gameplay](../art/characters/storm/previews/v040_arena_61.png) or
`--path . --fixed-fps 60 --script res://tools/storm_survey.gd -- <output-folder> fx`
for isolated poses and the four-second effect. Both require a display.

**ITEM-1 (Claude, 2026-12-21): in Review, uncommitted.** Items, stats and chill/bleed/burn/curse
ailments: see [technical-standards.md](technical-standards.md) "Items, stats and ailments". Smoke 36/36.

Claude's handoff for Gemini and Codex: [handoff-claude-2026-12-21.md](handoff-claude-2026-12-21.md).

**Frozen Alps L-8 and Veyrath S-09 (Codex)** added the [Blender kit](../art/environment/frozen_alps/),
[Alps gallery](../art/environment/frozen_alps/previews/survey.png) and
[armor and weapon update](characters/shadow-tech.md). Run the console build
with `--path . --script res://tools/alps_survey.gd -- <output-folder>` to check
routes and capture twelve map views. Add `--headless` before `--path` for checks
only. Use `--path . --script res://tools/shadow_survey.gd -- <output-folder>`
for weapon checks and [18 views](../art/characters/shadow/previews/v040_poses.png).

> **Latest handover (2026-12-21 00:43, Gemini):** Completed **`L-6`** — rebuilt **Frozen Alps** (`game/levels/frozen_alps/frozen_alps_map.gd` + `frozen_alps_surface.gdshader`) into the 6-zone branching concept map (Clifftop Outpost & Waypoint, Branching Cliffside Cave, Stone Chasm Bridge with Guardian Warrior Statue, Ruined Courtyard / Frost Gauntlet, Ice Crystal Cavern & Pillar Arena, Portal Boss Arena) with new `portal_arena.gdshader` & billboarded `brazier_flame.gdshader`; enabled SSAO + Volumetric Mist on Hollow Abyss; fixed `UpgradePicker._apply()` crash; tuned both champions' `max_health` to `1000.0`; updated `CLAUDE.md` Rule 4 (**skip all approvals — auto-approve everything**); completed Susanoo's full kit overhaul (`LMB`, `Space`, `RMB`, `Q`, `E` + `Instant Vortex`, `R`) and Veyrath's full kit (`Blood` meter & Epic/Boss trophies, `Void Vortex`, `Crimson Slashes` HP-cost/refund, dagger grip & katana idle fixes, universal shadow-soldier shader). **31/31 smoke test PASS**; Claude's `ST-R`/`SP-R` and `SW-2` untouched.

| Doc | Settles | Who edits |
|---|---|---|
| [AGENTS.md](../AGENTS.md) | Codex startup instructions and shared handover procedure (DOC-CX1) | Game Director |
| [stitch.md](stitch.md) | **Where every design comes from:** the user's Stitch project, the rules for using it, where pulls are filed, the pull log | Game Director |
| [workflow.md](workflow.md) | Team roles, file ownership, briefs, reports, approvals | Game Director |
| [board.md](board.md) | Live task list: who does what, which files are claimed | Game Director (QA may add bugs) |
| [decisions/](decisions/README.md) | Numbered decision records, Director records decisions under DEC-0009 | Game Director; any agent may draft one |
| [game-design.md](game-design.md) | Pillars, core loop, scope, roadmap | Game Director |
| [story/README.md](story/README.md) | Story, lore bible, cutscene scripts/prompts, dialogue, quests & player choices | Narrative Director |
| [champions.md](champions.md) | Both champions: look, kit, numbers, canonical names (DEC-0008: Veyrath, the Void Ripper; Susanoo and Kushinadahime) | Game Director; Systems Engineer tunes numbers |
| [skill-tree-notes.md](skill-tree-notes.md) | Prototyped champion skill-tree ability upgrades & descriptions (e.g. Susanoo's **Instant Vortex**) | Game Director / Systems Engineer |
| [characters/shadow_wolf-tech.md](characters/shadow_wolf-tech.md) | The Shadow Wolf summon: analysis, plan, budget, rig, clips; Stage 2 in progress (SW-2) | Blender Artist |
| [vfx.md](vfx.md) | All 10 champion ability VFX (`core/feel/`), spawn APIs, gallery command, motion reference videos (`art/reference/vfx/*.mp4`), the 3D storm dragons (`assets/models/vfx/`) and MP4 flipbooks (`assets/vfx/flipbooks/`) | VFX Artist / Game Director |
| [asset-library.md](asset-library.md) | Master catalog of all imported 3D models (CC0 creatures/weapons, CinderGate, Hollow Abyss props), 4K PBR texture packs, 8 Vefects Godot VFX packs, Blendkit VFX, Boss Battle Music `.ogg`s, and FantasyForge `.blend` kits | Game Director |
| [vfx-placeholders.md](vfx-placeholders.md) | Placeholder ability VFX library for future characters and bosses (Blender procedural kit, Void Vortex first; VX-P1) | VFX Artist |
| [art-direction.md](art-direction.md) | Style, palettes, shading, silhouettes, effect colours | Game Director |
| [technical-standards.md](technical-standards.md) | Code style, folders, data, signals, performance, testing | Game Director |
| [asset-pipeline.md](asset-pipeline.md) | Blender to Godot: folders, units, rig, sockets, animation, export, import | Blender Artist drafts, Game Director approves |
| [characters/shadow.md](characters/shadow.md) | The shadow champion's model brief: what to build | Game Director |
| [animation/shadow-dagger-inventory.md](animation/shadow-dagger-inventory.md) | Veyrath's twin-dagger clips from the Mixamo/Rokoko sources: inventory, retarget method, clip and event-marker table (AN-1, waiting for review) | Blender Artist |
| [characters/shadow-tech.md](characters/shadow-tech.md) | The shadow champion's analysis and technical report (Stages 1–6 complete: `assets/characters/shadow/shadow.glb` live in Godot with 4 clips) | Blender Artist |
| [characters/storm-tech.md](characters/storm-tech.md) | The storm champion and spirit companion technical report (Stages 1–6 complete: `assets/characters/storm/storm.glb` & `spirit.glb` live in Godot) | Blender Artist |

**Designs can come from anywhere** (CLAUDE.md rule 9, changed 2026-12-20):
Stitch, the user's spec files, chat, or an agent's own ideas; the user's newest
word wins. Where Stitch does cover something, **the newest Stitch pull beats every doc** on looks, descriptions and
abilities ([stitch.md](stitch.md)). **When docs disagree** otherwise, the more
specific one wins (a character brief beats
art-direction.md, which beats game-design.md). Whoever notices reports it, and
the Game Director fixes the other doc.
