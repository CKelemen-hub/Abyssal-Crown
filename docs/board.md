# Task board

The live list of work. A task's **claims** are the only files it may change;
claims of open tasks never overlap. The Game Director keeps this current; QA may
add rows to Bugs.

Statuses: Backlog · Ready · In progress · Review · Done ·
Blocked (waiting on something outside the team).

## Unreal Engine 5 production

| ID | Goal and source | Owner | Status | Paths | Acceptance |
|---|---|---|---|---|---|
| UE-00 | UE5 production migration foundation | Codex Director | Done, native build pending | Unreal project, Git settings, team docs | Structure and simulated build dispatch checked. Godot reference 36/36 |
| UE-01 | Local Win64 bring-up | Codex Director | Ready | Unreal project and Config | Confirm installed UE minor, editor and game builds, load Entry, test local MCP if available |
| UE-02 | Top-down playable controller | Claude gameplay | Ready | Unreal/Source/AbyssalCrown/Player and Tests/Player | Camera, movement, idle and dash with keyboard and controller. Integrate after UE-01 |
| UE-03 | Frozen Alps and Susanoo | Codex art and level team | Ready | Unreal/Content/AbyssalCrown/Maps, Environments and Characters | Import validated assets, confirm Frostscape dependencies, match outpost camera and rig |
| UE-04 | Combat, AI and run systems | Claude gameplay | Backlog | Unreal/Source/AbyssalCrown/Gameplay and Tests/Gameplay | Three abilities and encounter first, then full kits, progression, GP-01 and ITEM-1 per port plan |
| UE-05 | HUD, effects and manga | Codex presentation | Backlog | Unreal/Content/AbyssalCrown/UI, FX, Cinematics | Input-safe two-second sequence, inventory and status feedback |
| UE-06 | Shipping parity | Codex QA | Backlog | Unreal automation and PC build report | Check both heroes, zones, progression, cooked build and performance |

See [port acceptance](unreal.md). Standing authorization and existing creative
work remain active. Retain paused claims. Earlier engine-specific tasks below
are history and parity inputs, with no automatic UE completion credit.

## Godot baseline and prior handoffs

| ID | Goal and source | Owner | Status | Paths | Acceptance |
|---|---|---|---|---|---|
| L-11 | PC first, Frozen Alps outpost showcase | Codex director and five specialists | Done, PC outpost study rendered and 31 smoke steps passed | game/levels/frozen_alps/**, art/environment/frozen_alps/build_tundra.py, assets/models/frozen_alps/tundra*, assets/environment/pbr/frozen_alps/snow_height*, README.md, director docs | Review materials, plants, dressing, light and gameplay |
| L-10 | Shared material on every solid alpine ice surface | Codex | Done, 42 surfaces verified | game/levels/frozen_alps/*.gd, tools/alps_survey.gd, director docs | Check every imported ice surface and procedural batch |
| L-9 | Frozen Alps natural ice and Hollow Abyss atmospheric scenery | Codex (director, level art, QA) | Done, Godot stills inspected, routes and 31 smoke steps passed | game/levels/frozen_alps/**, game/levels/hollow_abyss/**, director docs | Compare ice, corridor and arena in Godot and verify routes and smoke suite |
| AN-44 | Susanoo relaxed combat idle | Codex (Animation) | Done, 33 samples and movement check passed | tools/storm_idle*.gd*, game/champions/storm/combat_idle.tres, game/champions/champion_body.gd, docs | Lower arms, loop and verify return from run |
| CS-02A | Automatic manga timing and fades | Codex (Director) | Done, 5 cases passed | game/ui/boss_comic.gd, tools/comic_test.gd, README, story docs and handover | Two-second beats, pause through both transitions, skip and cleanup |
| CS-02 | User manga pipeline and Gemini page 01 | Codex (Director) | Review, four Godot captures and five interaction checks | assets/comics/cs02/**, game/ui/boss_comic.gd*, game/hollow_abyss_run.gd (intro only), tools/comic_test.gd*, AGENTS.md, README.md, docs and handover | Shadow arena page advances, skips and releases combat |
| QA-43 | User-requested rig and art review of ST-R and SP-R | Codex (Technical Artist) | Done, 24 pose checks | tools/duo_rig_audit.py, director handover | Compare v042 rigs, maps, animation samples and triangle limits |
| REF-2 | Retire obsolete duo sheets after user ZIP | Codex (Director) | Review | art/characters/storm/reference/stitch_storm_*.jpg, storm/scripts/{landmarks.json,10_spirit_setup.py,08_s3_head_hair_blindfold.py}, art/reference/stitch/stitch_storm_turnaround.*, docs and handover | Verify ZIP and setup paths |
| PERF-01 | User 1440p/60 gameplay art budget | Codex (Director, art and QA) | Review, 31/31 smoke, PS5 profiling outstanding | .gitattributes, project.godot, game/render_budget.gd*, core/feel/fx_kit.gd, game/levels/blossom_pond/blossom_props.gd, tools/render_budget_test.gd*, assets and Vefects texture .import files, tools/art_budget.py, docs/technical-standards.md, docs/asset-pipeline.md, CLAUDE.md, docs/README.md, docs/board.md | Check all runtime art, preserve masters, test scaling and smoke |
| DOC-41 | Canonical main character labels | Codex (Director) | Done | README.md | Working links and canonical names |
| H-40 | User role split and GitHub handoff after C-10 | Codex (Game Director) | Done | README.md, AGENTS.md, CLAUDE.md, GEMINI.md, docs index, workflow, board, shadow tech | Explicit owners, setup, outputs and tests |
| GP-01 | Hollow Abyss victory portal to Frozen Alps, from existing progression brief | Claude (Systems) | **Review** (2026-12-21, uncommitted for Codex): smoke 34/34 PASS, headless Alps survey passed. Event `GameState.region_transition_started(source, destination, champion_id)` ready for CS-03. No missing markers (trigger parents to the map's `RegionPortal`). Note for review: after victory, Space (dash) still restarts the run per the existing restart path, so dashing toward the portal restarts — Director's call | game/hollow_abyss_run.gd, game/frozen_alps_run.gd, game/game_state.gd, tools/smoke_test.gd | Both champions transfer once, no early entry, restart resets, smoke passes |
| ITEM-1 | Item system, stats, ailments (chill, bleed, burn, curse buildup) and cleanses, from the user's chat brief | Claude (Systems) | **Review** (2026-12-21, uncommitted for Codex): smoke 36/36 PASS (2 new steps). API in technical-standards "Items, stats and ailments". Needs from others: HUD for inventory, ailment bars and potion use; VFX/audio for freeze, burn, bleed, curse and cleanse (hooks listed in the docs); icons. Items persist across regions, cleared on restart | core/stats/**, core/items/**, core/combat/ailments.gd, core/combat/{status_effects,health,mana,hits,damage_info,ability_data,ability_context,ability_caster}.gd, core/enemies/{enemy,boss_data}.gd, game/player/player.gd, game/enemies/*_roster.gd, tools/smoke_test.gd | Items change stats, ailments behave as briefed, cleanses work, smoke passes |
| VIS-01 | Frozen Alps boards and CS-03 Flow frames, from user refs and story | Gemini (Visual development) | Ready | art/visual_dev/VIS-01/ | Clean paired frames, map and mood boards, continuity sheet, Flow prompts |

## Follow-ups under standing authorization

| ID | Item | Needs |
|---|---|---|
| SW-G2 | Shadow Wolf Stage 2 gate: base model with fur, claws, armour and flame cards (`art/characters/shadow_wolf/previews/stage2_v010_*.png`, `docs/characters/shadow_wolf-tech.md` section 10) | Authorized. Proceed to Stage 3 |
| L-5 | Delete the Hollow Abyss files the rebuild no longer uses: `game/levels/hollow_abyss/hollow_abyss_sanctum.gd` (invented "Sunken Obsidian Sanctum") and the old textures `abyss_flagstone`, `abyss_moss_ground`, `abyss_bookshelf`, `abyss_root_bark` | Authorized within scope after dependency checks |
| N-4 | Rule 1: the HUD's "System" message titles and "System Upgrade" (upgrade picker) may lean on Solo Leveling's "System". Keep or rename? | Director to resolve against current design |
| R-12 | Missing from Stitch for the Hollow Abyss: real rune glyphs, a broken-pillar variant, what the start-room chests hold | Designs in Stitch |
| N-3 | The Shadow Wolf sheet's title in Stitch uses "Shadow Slave" (a novel's title), "Shadow Monarch" and "Arise". The game uses "Shadow Wolf"; renaming the Stitch screen is up to the user | The user renames it in Stitch (optional) |

## Shadow champion: model and integration

Order: S-01 → S-02 → S-03 → S-04 → S-05 → S-06, then S-07 and S-08. S-0V can run
alongside S-02 to S-05 (different files).

| ID | Task | Owner | Status | Claims | Done when |
|---|---|---|---|---|---|
| S-03 | **Stage 3: detailed modelling** (3a face & hair, 3b armour, 3c collar/under-suit/coat/boots/weapons/cleanup) | Blender Artist | **Done** (`shadow_v028.blend`, **20,740 total tris**, zero modifiers, all previews inspected; ready for Stage 4 UVs/materials) | `art/characters/shadow/**` except `reference/`, `art/scripts/**`, `docs/characters/shadow-tech.md` | Previews from all views inspected; counts reported per part; within budget after 3c |
| S-04 | **Stage 4: materials and textures.** UVs, palette, stylised textures, emissive slots | Blender Artist | **Done** (`shadow_v031.blend`, 20,740 tris, 11 materials, 14 PNG textures, EEVEE previews inspected) | `art/characters/shadow/**` | Final previews inspected |
| S-05 | **Stage 5: rig.** Humanoid armature, weights, deformation tests, attachment points | Blender Artist | **Done** (`shadow_v033.blend`, 55 bones / 44 deforming, 10 `socket_*` bones, run/slash/dash deformation renders inspected) | `art/characters/shadow/**` | Deformation test renders inspected; bone and socket list in shadow-tech.md |
| S-06 | **Stage 6: export.** GLB into Godot, wrapper scene with toon materials and sockets | Blender Artist | **Done** (`assets/characters/shadow/shadow.glb`, 4.14 MB, 55 bones, 14 embedded textures, 4 clips: `idle`/`run`/`attack`/`dash`, zero import errors) | `art/characters/shadow/**`, `assets/characters/shadow/**` | Imports without errors |
| S-0V | Toon shader reads textures (albedo, emission mask, including a per-channel mask so each eye and the emblem can flare separately). Outline that can use smoothed normals and a per-vertex thickness stored in the mesh, ideally constant width on screen (shadow-tech.md section 1.10) | VFX Artist | Backlog | `core/feel/shaders/**`, `core/feel/toon.gd` | Placeholder bodies unchanged in screenshots; textured test mesh renders correctly; thin parts keep a clean outline |
| S-07 | Champions use the model when one exists (`ChampionData` gets a model scene), animations follow combo, dash and casts | Systems Engineer | **Done** (`ChampionData.model_scene` + `ChampionBody._build_from_model()` + `AnimationPlayer`; Shadow plays as real 3D model, Storm keeps placeholder until ST-6) | `core/characters/**`, `game/champions/**`, `game/player/**` | Both champions play; shadow uses the model, storm keeps its placeholder |
| S-08 | Tests: model loads, missing clips don't crash, budgets and frame time checked | Gemini | **Done** (smoke test covers champion model loading, Frozen Alps mob GLBs, and all 16 Hollow Abyss E-2 prop GLBs; 30/30 pass) | `tools/**` | Smoke test covers it and passes |

Animations (idle, run, the four combo hits, dash, casts, hit, death) are listed
in characters/shadow.md section 6. Making them is a later task after S-06.

## Starter room: the blossom pond

| ID | Task | Owner | Status | Claims | Done when |
|---|---|---|---|---|---|
| C-10 | Veyrath sculpt, painted steel and combat checks, storm duo and R redesign. User turnarounds and new images 2–3, depends on S-09 and live storm rigs. | Codex (Blender / Systems / VFX / QA) | Done (389 frames, R 240 frames, smoke 31/31) | `art/characters/{shadow,storm}/scripts/25*`, corresponding `blender/*040*`, `previews/*040*`, `assets/characters/{storm,shadow}/*040*`, `game/champions/{shadow,storm}/*.tres`, `champion_body.gd`, `spirit_companion.gd`, `core/feel/*dragon*`, `assets/models/vfx/*040*`, `tools/*survey*`, docs handover | Render all three, sample combat, check R and smoke |
| S-09 | Veyrath armor and blades from user's turnaround and weapon sheets. Depends on rig v038. | Codex (Blender / Systems / QA) | Done (18 views and smoke passed) | `art/characters/shadow/scripts/24*`, `art/characters/shadow/blender/shadow_v039.blend`, `art/characters/shadow/previews/v039*`, `assets/characters/shadow/*039*`, `game/champions/shadow/**`, `game/champions/champion_body.gd`, `tools/shadow_survey.gd*`, `docs/characters/shadow-tech.md`, handover | Preserve clips and sockets, check poses and gameplay |
| L-8 | Build and integrate Blender cliffs, firs, Gothic ruins, cave ice and suspension bridge. Sources are user map and four cave stills. Depends on L-7. | Codex (Blender / Level / QA) | Done (12 views, routes, rails and smoke passed) | `art/environment/frozen_alps/**`, `assets/models/frozen_alps/**`, `game/levels/frozen_alps/**`, `tools/alps_survey.gd`, shared board and handover | Inspect renders, routes and smoke |
| L-7 | Frozen Alps terrain and lighting from user images 1–2. Depends on L-6. Inspect all branches and pass smoke. | Codex (Level Designer / QA) | Done (9 Forward+ views, route and rim checks, 31/31 smoke) | `game/levels/frozen_alps/**`, `tools/alps_survey.gd*`, shared board and handover | Forward+ renders and route checks |

The user's concept (an earlier Stitch picture drawn as a boss room, removed in
R-5 and still in Git history) becomes the starter room now, with the training dummies.
Runs alongside S-02 (no shared files).

| ID | Task | Owner | Status | Claims | Done when |
|---|---|---|---|---|---|
| L-2 | **Room polish, after the user has played it.** Known list from L-1: moss on the rim too bright, trunk too pink, clouds read as snow, cliff drop unclear, prop outlines faint at game distance, hollow-looking step sides, canopy needs blossom texture, dummies dark on the pink side, rain splashes. Plus the user's notes | Level Designer | Backlog | `game/levels/**`, `assets/environment/**` | The user's notes addressed; screenshots inspected |
| L-6 | **Frozen Alps lighting & 6-zone concept map overhaul.** Rebuilt `frozen_alps_map.gd` + `frozen_alps_surface.gdshader` + `portal_arena.gdshader` + `brazier_flame.gdshader` to match the 6-zone concept map (Clifftop Outpost & Waypoint, Branching Cliffside Cave, Stone Chasm Bridge with Guardian Warrior Statue, Ruined Courtyard / Frost Gauntlet, Ice Crystal Cavern & Pillar Arena, Portal Boss Arena) with desaturated charcoal-slate stonework, silver-grey snow, misty alpine peaks, warm amber fire braziers vs. cold cyan crystals, and swirling violet-cyan Boss Portal floor | Level Designer / Gemini | **Done** (5 live Forward+ renders inspected; 31/31 smoke test pass) | `game/levels/frozen_alps/**`, `core/feel/shaders/portal_arena.gdshader`, `core/feel/shaders/brazier_flame.gdshader` | Dark-fantasy cold atmospheric lighting; snow readable without white blowout; screenshots inspected |
| L-3 | Proposal: move `game/levels/mesh_kit.gd` (generic mesh helpers) to `core/levels/` | Director | Ready | | |
| Q-1 | Tests: the rim wall keeps the player in; room API constants | Gemini | **Done** (`_test_blossom_pond_and_models` in `tools/smoke_test.gd`; 30/30 pass) | `tools/**` | Smoke test covers it and passes |
| E-1 | Blossom pond props as real models (tree, lantern, pillar, rocks, steps) | Blender Artist | Backlog: after the shadow model's Stage 4 | `art/environment/blossom_pond/**`, `assets/environment/blossom_pond/models/**` | Grey-box props replaced, previews inspected |
| E-2 | **Hollow Abyss props (R-9), 15 models** (+ `stone_pillar_broken.glb`) from the three props sheets, exported for Godot (`assets/models/hollow_abyss/<id>.glb`); auto-loaded by `HollowAbyssProps.instance()` | Gemini | **Done** (`art/environment/hollow_abyss/build_hollow_abyss_props.py`, 16 GLBs imported with 0 errors, gallery preview `art/environment/hollow_abyss/previews/e2_props_gallery.png` inspected, smoke test 29/29 pass) | `art/environment/hollow_abyss/**` except `reference/`, `assets/models/hollow_abyss/**` | Previews of each prop beside its sheet and at the game camera, inspected; counts reported |
| Q-4 | Update `tools/hollow_abyss_tour.gd` to the new rooms (use `HollowAbyssMap.ROOM_CENTERS`, the game camera plus a wider shot, an orthographic overview of size 116 centred on (-8, 0, -44)); fix the stale step text "Sanctum" and "Sunken Archive" in the smoke test; test the sealed east exit, the arena seal and the south rune circle | Gemini | **Done** (`tools/hollow_abyss_tour.gd` updated & run, all 4 rooms + overview inspected with live `E-2` props, smoke test updated and 29/29 pass) | `tools/**` | Tour shots of all four rooms inspected; smoke test passes |

Room-specific ambient particles (rain, petals, mist) are built by the Level
Designer inside `game/levels/`; reusable effects stay with the VFX Artist.

## Champion kits, effects and the storm model (from the Stitch sheets)

Source: the shadow and storm ability sheets in `art/reference/stitch/`
(`*_ability_vfx_concepts.html/.png`, one painting per ability `*_vfx_<key>.jpg`).
In every card **Concept A is the selected one**; Concept B is not built.
Gameplay (A2-S) and effects (VX-1) run at the same time in separate files; A2-W
puts the effects into the abilities afterwards.

| ID | Task | Owner | Status | Claims | Done when |
|---|---|---|---|---|---|
| SW-2 | **Shadow Wolf, Stage 2: base model** per the approved plan (DEC-0007). Body blocked out (v005); the face fell short after one fix round, and the user chose on 2026-12-20: finish fur, claws, armour and flame cards now, redo the face in Stage 3 as one fused surface | Blender Artist | **Done** (SW-G2 cleared by standing authorization): `shadow_wolf_v010.blend`, 6,630 triangles; face left as a rough block for Stage 3 | `art/characters/shadow_wolf/**` except the `reference/stitch_*` files, `docs/characters/shadow_wolf-tech.md` | Previews from all views beside the reference, and at the game camera beside shadow, inspected; reviewed under standing authorization |
| SW | Shadow Wolf Stages 3 to 6, then the Systems Engineer sets it as Shadow Soldiers' `fallback` model (`SummonData.model_scene`) | Blender Artist, Systems Engineer | Ready after SW-2 |  |  |
| VX-1 | The ten Concept A effects as reusable effect classes with documented spawn calls, a gallery scene, `docs/vfx.md`. Shadow gets violet lightning where the Stitch pictures show it (DEC-0005) | VFX Artist | Done (all 10 effects built, upgraded against `art/reference/vfx/*.mp4`, wired in, gallery rendered & inspected, smoke test passing) | `core/feel/**` except `toon.gd`, `shaders/toon.gdshader`, `shaders/outline.gdshader`; `assets/vfx/**`; `docs/vfx.md` | Each effect rendered in the gallery and the screenshots inspected; smoke test passes |
| C-1 | Camera: don't follow the champion up during the Twin Dragon Ascension leap | Systems Engineer | Done (`FollowCamera.follow_y = false`, covered in smoke test) | `core/camera/**` | Screenshot of the leap shows the arena steady |
| VX-2a | Storm's spirit dragon as effect models | Blender Artist | **Superseded & deleted:** Gemini built and wired `assets/models/vfx/storm_dragon_coiled.glb` and `storm_dragon_head.glb` (95efdb3). Claude's unfinished `art/vfx/storm_dragon/` WIP was deleted on the user's word (2026-12-20) | | |
| VX-2b | Dragon effects in the game (`TempestDragon`, `SpiritBeam`) | Gemini | **Done** (95efdb3, 4a4831b, b22fbbe: dragon GLBs, painted textures, MP4 flipbooks) | | |

## Other work

| ID | Task | Owner | Status |
|---|---|---|---|
| REF-1 | Publish the user-provided Susanoo and Kushinadahime target reference at `art/characters/storm/reference/target_duo_front_2026-12-20.webp` through Git LFS | Codex (Game Director) | Done (committed and pushed; other storm reference images were already tracked) |
| DOC-CX1 | Added Codex instructions and aligned ownership and handover in `AGENTS.md`, `docs/board.md`, `docs/workflow.md`, `CLAUDE.md`, `docs/README.md`. | Codex (Director documentation) | Done. Links checked and Godot smoke test passed 31/31. |
| B-1 | Enemy framework in `core/`: archetype data (basic attack, skill 1, skill 2), tiers T1 to T3 that inherit, a final boss built from a map's archetypes; enemies that fight back, player death and restart. Tested with grey-box stand-ins that invent nothing | Systems Engineer | Done (`core/enemies/`, `game/enemies/hollow_abyss_roster.gd`, `Player.State.DEAD` + restart in `main.gd`, covered in smoke test) |
| B-2 | The first map's enemies, mini-bosses, final boss, and rooms — **Hollow Abyss** (4-zone seamlessly connected PoE × Hades map in `game/levels/hollow_abyss/hollow_abyss_map.gd` with 5 painterly textures & triplanar toon shader: Sanctum → Twin-Lane Corridor → Sunken Archive Locked Gauntlet → Spectral Cathedral Boss Arena + Frozen Alps portal; press `H` from Blossom Pond; 28-step smoke test passing) | Systems Engineer, Blender Artist, Level Designer, VFX Artist | Connected 4-zone textured map & boss run **playable** (real 3D enemy/boss models next) |
| ST-R | **Storm (Susanoo) rebuild to 2K gameplay standard** (user, 2026-12-20: the in-game look `art/characters/storm/previews/current_ingame_problem_2026-12-20.png` is far from the target `art/characters/storm/reference/target_duo_front_2026-12-20.webp`). New model + 2K gameplay textures, first stage: gap analysis, base mesh, 2K gameplay textures, previews beside the target, then inspect and continue. Claims: `art/characters/storm/rebuild/**`, `docs/characters/storm-rebuild.md` (live `storm.glb` preserved until integration checks pass) | Codex (Blender) | Review, v043 and 2K maps checked in Blender, v040 live |
| SP-R | **Kushinadahime (spirit) rebuild to 2K gameplay standard**, same target image (right figure). Claims: `art/characters/storm/spirit_rebuild/**`, `docs/characters/spirit-rebuild.md` (live `spirit.glb` preserved until integration checks pass) | Codex (Blender) | Review, v043 and 2K maps checked in Blender, v040 live |
| AN-1 | **Veyrath twin-dagger animations** from `art/animation/mixamo/` per `Mixamo_Animation_Adaptation_Agent.md`: `combat_idle` + 4-hit Twin Fang Combo (`combo_1`–`combo_4`) merged into `shadow_v036.blend` (`08_merge_and_export_shadow.py`), exported to `assets/characters/shadow/shadow.glb` (13 NLA clips preserved), wired into `ChampionBody` & `Player` | Blender Artist / Gemini | **Done** (live in-game, Forward+ showcase inspected, 30/30 smoke test pass) |
| VX-P1 | **Placeholder ability VFX library**, first item Void Vortex per `DarkFantasy_VFX_Agent_Specification.md`. Pipeline A (180-frame 4K `3840×2160` PNG RGBA master in `art/vfx/placeholder/void_vortex/cinematic_4k/`) rendered & inspected; Pipeline B real-time Godot `VoidVortex` (`core/feel/void_vortex.gd`, `void_vortex.gdshader`, `void_core.gdshader`) built & wired onto Veyrath (`E` / `spell_3`) | VFX Artist / Gemini | **Done** (Pipeline A 4K 180/180 RGBA rendered; Pipeline B live on Veyrath `E`, Forward+ verified, 30/30 smoke test pass) |
| ST | Storm champion & Spirit companion (Seren) models, Stages 2 to 6 | Blender Artist | **Done** (`assets/characters/storm/storm.glb` 22,620 tris / 41 bones / 4 clips + `spirit.glb` 11,932 tris / 38 bones / `idle` clip — both wired & live in Godot!) | `art/characters/storm/**`, `assets/characters/storm/**`, `docs/characters/storm-tech.md` | Imports without errors; live in Godot |

## Done

| ID | Task | Date |
|---|---|---|
| A2-Q2 | Veyrath Blood meter (`BLOOD` below `MP` on `Hud`), T2 Epic & Boss `SoulEssence` billboarded `[HOLD Q] ABSORB LIFE FORCE` prompt, persistent `GameState` Trophy Roster + placeholder `TrophyMenu` (`T`), and 1.5 s Hold-`Q` at full Blood to summon the equipped Epic/Boss trophy & reset Blood to 0 (normal `Q` costs 0 Blood) | 2026-12-20 |
| Q-4 | Updated `tools/hollow_abyss_tour.gd` (`HollowAbyssMap.ROOM_CENTERS`, game + wide shots, 116 m orthographic overview), visually inspected all 4 rooms with live `E-2` props; fixed stale Sanctum/Sunken Archive text in `tools/smoke_test.gd` and verified south rune circle, gauntlet wave clear, and Boss Arena trigger (29/29 pass) | 2026-12-20 |
| FA-R | Wired `game/enemies/frozen_alps_roster.gd` (`FrozenAlpsRoster`: Rimeclad Berserker, Frostfang Archer, Glacial Relic-Caller, Black-Ice Matriarch inheriting 9 moves) auto-loading the 4 pulled `alps_*` GLBs; covered in smoke test (29/29 pass) | 2026-12-20 |
| E-2 | All 15 Hollow Abyss prop GLBs + `stone_pillar_broken.glb` exported to `assets/models/hollow_abyss/`, auto-loaded by `HollowAbyssProps`, gallery preview inspected, smoke test 29/29 pass | 2026-12-20 |
| FA-M | 4 Frozen Alps mob GLBs pulled via `gobkit-free-3d` MCP (`alps_berserker/berserker.glb`, `alps_archer/archer.glb`, `alps_relic_caller/relic_caller.glb`, `alps_matriarch/matriarch.glb`), normalized to 1.85–2.45 m, 13 bones, 7 lowercase clips (`idle`, `walk`, `run`, `attack`, `hit`, `death`, `special`), imported cleanly in Godot | 2026-12-20 |
| L-4 | Hollow Abyss rooms to the Stitch zone map (R-9): Start Room, Corridor, octagonal Gauntlet Room with rune circles, round Boss Arena with arches and braziers; 15 prop stand-ins in named slots; texture-board floor and rim light (API and prop convention in technical-standards.md); smoke test 29 steps pass | 2026-12-20 |
| SW-1 | Shadow Wolf Stage 1: analysis and plan (`docs/characters/shadow_wolf-tech.md`), approved (DEC-0007) | 2026-12-20 |
| A2-Q | Shadow Soldiers, shadow's Q (replaces Shadow Bolt): shades from recent kills, grey-box wolves otherwise, 10 s; reusable `SummonEffect`, `SummonedAlly`, `FallenLog` (technical-standards.md). Also fixed cast poses being cancelled every frame | 2026-12-20 |
| Q-3 | Smoke test covers Shadow Soldiers (29 steps); showcase shot `shadow_7_shadow_soldiers` | 2026-12-20 |
| B-2c | Hollow Abyss enemy and boss models (juggernaut, revenant, wraith, the Hollow Sovereign) exported and auto-loaded; enemy animations, 3D health bars, floor attack warnings; upgrade picker after the gauntlet; boss health bar. Done in a Gemini session, committed by the Director after a passing smoke test (28 steps). Upgrade names and room names are not in Stitch yet (rule 9) | 2026-12-19 |
| UI-B1 | Storm select card text readable over the glow (darker backing) | 2026-12-19 |
| A1 | Two champions playable, select screen, toon look | 2026-12-19 |
| F-1 | Design-system fonts installed | 2026-12-19 |
| T-0 | Team structure, workflow and shared docs | 2026-12-19 |
| T-1 | Git repository with LFS (DEC-0002) | 2026-12-19 |
| S-01 | Shadow champion Stage 1: reference analysis, approved as Option B (DEC-0004) | 2026-12-19 |
| S-02 | Shadow champion Stage 2: base character, approved by the user (`shadow_stage2_approved.blend`) | 2026-12-19 |
| A2-W | The six VX-1 effects wired into the abilities and the Shadow Mark (data ids in technical-standards.md) | 2026-12-19 |
| Q-2 | Smoke test fails on any stopped step or engine error; covers the beam, the gauge and both ultimates (25 steps) | 2026-12-19 |
| A2-U | HUD R slot with the ultimate gauge (charging, ready, refused); R on the controls line and select cards | 2026-12-19 |
| A2-S | Ultimate gauge, Severance, Dragon's Roar Beam, Twin Dragon Ascension, Stitch ability names (API in technical-standards.md) | 2026-12-19 |
| ST-1 | Storm Stage 1: reference analysis (`docs/characters/storm-tech.md`, crops in `art/characters/storm/reference/crops/`); stops at the gate in section 6 (N-2) | 2026-12-19 |
| R-3 | Stitch enemy and boss sheets for the Hollow Abyss and Frozen Alps pulled | 2026-12-19 |
| L-1 | Blossom pond starter room, playable (room API in the header of `game/levels/blossom_pond/blossom_pond.gd`; previews in `assets/environment/blossom_pond/previews/`) | 2026-12-19 |
| R-6 | Stitch pull: shadow dagger 4-view + infused + VFX, single-view references, `stitch-pull` skill | 2026-12-19 |
| DEC-0006 | Approvals recorded: I-1 (`ultimate` on R / LB), N-2 (storm Stage 1 gate), N-1 (canonical names set in docs & `.tres`) | 2026-12-19 |
| VX-1b | All 4 remaining VFX built & wired (`SpiritBeam`, `DimensionSlash`, `TempestDragon`, `ShadowPortal`); all 6 existing VFX upgraded against `art/reference/vfx/*.mp4`; gallery rendered & inspected; smoke test 25/25 pass | 2026-12-19 |
| S-03a | Shadow face and spiky black hair accepted by the user (`shadow_v015.blend`); next is S-03b armour | 2026-12-19 |
| R-7 | Pulled the 4 Hollow Abyss room concepts (`art/environment/hollow_abyss/reference/stitch_*.jpg`); set Hollow Abyss as the first dungeon map | 2026-12-19 |
| C-1 | `FollowCamera.follow_y = false` keeps arena steady during Twin Dragon Ascension leap | 2026-12-19 |
| B-1 | Reusable enemy framework (`core/enemies/`), Hollow Abyss roster stand-ins, fighting AI + telegraphs, player death & restart flow | 2026-12-19 |
| S-03b | Shadow detailed armour (`shadow_v023.blend`, 6,268 tris): segmented cuirass, separate violet star emblem, 3-tier spiked pauldrons, arm guards, bladed bracers, gauntlets | 2026-12-19 |
| ST-2 | Storm (`storm_v007.blend`, 18,134 eval tris) & Spirit Seren (`spirit_v005.blend`, 9,914 eval tris) Stage 2 base models, previews inspected | 2026-12-19 |
| S-03c | Shadow Stage 3 complete (`shadow_v028.blend`, 20,740 total tris, zero modifiers): collar, under-suit, belt/tassets, jagged coat, leg greaves, sabaton boots, curved daggers & katana/scabbard | 2026-12-19 |
| B-2a | Playable Hollow Abyss Sunken Obsidian Sanctum (`game/hollow_abyss.tscn`) with 4 escalating waves (T1 -> T2 -> T3 -> The Hollow Sovereign) & `H` shortcut from Blossom Pond; 28-step smoke test passing | 2026-12-19 |
| ST-3 | Storm (`storm_v011.blend`, 22,620 tris) & Spirit Seren (`spirit_v008.blend`, 11,932 tris) Stage 3 detailed models, zero modifiers, previews inspected | 2026-12-19 |
| S-04 | Shadow Stage 4 materials & textures (`shadow_v031.blend`, 11 materials, 14 PNG textures, separate emissive eyes/emblem/weapons, EEVEE previews inspected) | 2026-12-19 |
| ST-4 | Storm (`storm_v012.blend`, 5 materials/7 textures) & Spirit Seren (`spirit_v009.blend`, 4 materials/6 textures) Stage 4 UVs & painterly textures, EEVEE previews inspected | 2026-12-19 |
| S-05 | Shadow Stage 5 rig (`shadow_v033.blend`, 55 bones / 44 deforming, 10 sockets, run/slash/dash deformation renders inspected) | 2026-12-19 |
| S-06 | Shadow Stage 6 GLB export (`assets/characters/shadow/shadow.glb`, 4.14 MB, 55 bones, 14 textures, 4 clips: `idle`/`run`/`attack`/`dash`, zero import errors) | 2026-12-19 |
| S-07 | `ChampionData.model_scene` + `ChampionBody` 3D model & `AnimationPlayer` hookup; Shadow live in-game as real 3D model | 2026-12-19 |
| ST-5 & ST-6 | Storm (`storm.glb`, 22,620 tris, 41 bones, 4 clips) & Spirit Seren (`spirit.glb`, 11,932 tris, 38 bones, `idle` clip) rigged, exported, wired & live in Godot | 2026-12-19 |
| B-2b | Connected 4-zone textured Hollow Abyss map (`hollow_abyss_map.gd`, 5 painterly textures, triplanar toon shader): Sanctum → Twin-Lane Corridor → Sunken Archive 2-wave locked gauntlet → Spectral Cathedral Boss Arena + Frozen Alps portal; all 4 zones visually inspected & 28-step smoke test pass | 2026-12-19 |

## Bugs

| ID | Steps · expected · actual | Severity | Owner | Status |
|---|---|---|---|---|
| VX-B1 | The training dummies' white hit flash covers the slash and claw effects at impact | Low | VFX Artist | Open |
| VX-B2 | The placeholder shadow wolves (Shadow Soldiers with no recent kills) are almost invisible on the dark floor: only a thin dotted rim shows | Low | Systems Engineer (or the wolf model once Stitch has one) | Open |
| VX-B3 | Shadow Soldiers start hitting at about 1 s, while the portal column (1.6 s) still hides them: shorten the column or delay the first attack (`summon_effect.gd` `portal_duration`) | Low | Gemini | **Fixed** (`portal_duration` shortened from 1.6 s to 0.9 s in `core/combat/effects/summon_effect.gd`; 30/30 smoke test pass) |
