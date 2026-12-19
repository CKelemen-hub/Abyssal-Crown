# Task board

The live list of work. A task's **claims** are the only files it may change;
claims of open tasks never overlap. The Game Director keeps this current; QA may
add rows to Bugs.

Statuses: Backlog · Ready · In progress · Waiting for approval · Review · Done ·
Blocked (waiting on something outside the team).

## Waiting for the user

| ID | Item | Needs |
|---|---|---|
| I-1 | Input map change (workflow section 6): new action `ultimate` on R (gamepad LB; champions.md said LB+RB, but RB already fires the special on press). Built in A2-S | The user's yes |
| N-1 | Borrowed words in the Stitch sheets (CLAUDE.md rules 1 and 9): the champion headings "Shadow Monarch", the ability words "Arise", "Monarch's" and "Rasen-", and the notes "Sharingan", "Rinnegan", "Rasengan" and "Kamehameha". Also, the shadow placeholder title "The Hollow Sovereign" is now the name of the Hollow Abyss boss. Until the user renames them in Stitch, the game uses the Stitch names with only the borrowed word left out | The user renames them in Stitch |
| N-2 | Storm look: the R-4 turnarounds still keep the features that read as a famous game champion (eye band, one dragon arm with a gold gauntlet, white top-knot, open gi, beads). The user is re-pulling everything from Stitch, with the spirit wife floating beside him; storm modelling starts from that pull (read the newest screens in the Stitch project) | The user's new Stitch pull |

## Shadow champion: model and integration

Order: S-01 → S-02 → S-03 → S-04 → S-05 → S-06, then S-07 and S-08. S-0V can run
alongside S-02 to S-05 (different files).

| ID | Task | Owner | Status | Claims | Done when |
|---|---|---|---|---|---|
| S-03 | **Stage 3: detailed modelling,** in three parts, one task each: **3a** face and hair; **3b** armour (chest and emblem, shoulders, arms, forearm guards, gauntlets); **3c** collar and under-suit, waist and coat, legs and boots, weapons, clean-up and counts. The Stage 2 review counts were 110k triangles after smoothing: by the end of 3c the model must fit the 31k budget | Blender Artist | In progress: 3a draft done (`shadow_v015.blend`, head 7,410 triangles). Its hair is spikier and its bangs thinner than the Stitch picture: fix against `stitch_shadow_turnaround` (the user's choice over the 6-view, DEC-0005), then 3b. Waits for the user's re-pull in case the shadow sheets change | `art/characters/shadow/**` except `reference/`, `art/scripts/**`, `docs/characters/shadow-tech.md` | Previews from all views inspected; counts reported per part; within budget after 3c |
| S-04 | **Stage 4: materials and textures.** UVs, palette, stylised textures, emissive slots | Blender Artist | Backlog | `art/characters/shadow/**` | Final previews; **approved by the user** before it goes into the game |
| S-05 | **Stage 5: rig.** Humanoid armature, weights, deformation tests, attachment points | Blender Artist | Backlog | `art/characters/shadow/**` | Deformation test renders inspected; bone and socket list in shadow-tech.md |
| S-06 | **Stage 6: export.** GLB into Godot, wrapper scene with toon materials and sockets | Blender Artist | Backlog | `art/characters/shadow/**`, `assets/characters/shadow/**` | Imports without errors; shown in the screenshot tour |
| S-0V | Toon shader reads textures (albedo, emission mask, including a per-channel mask so each eye and the emblem can flare separately). Outline that can use smoothed normals and a per-vertex thickness stored in the mesh, ideally constant width on screen (shadow-tech.md section 1.10) | VFX Artist | Backlog | `core/feel/shaders/**`, `core/feel/toon.gd` | Placeholder bodies unchanged in screenshots; textured test mesh renders correctly; thin parts keep a clean outline |
| S-07 | Champions use the model when one exists (`ChampionData` gets a model scene), animations follow combo, dash and casts | Systems Engineer | Backlog | `core/characters/**`, `game/champions/**`, `game/player/**` | Both champions play; shadow uses the model, storm keeps its placeholder |
| S-08 | Tests: model loads, missing clips don't crash, budgets and frame time checked | QA Engineer | Backlog | `tools/**` | Smoke test covers it and passes |

Animations (idle, run, the four combo hits, dash, casts, hit, death) are listed
in characters/shadow.md section 6. Making them is a later task after S-06.

## Starter room: the blossom pond

The user's concept (`art/environment/blossom_pond/reference/concept_stitch.webp`,
drawn as a boss room) becomes the starter room now, with the training dummies.
Runs alongside S-02 (no shared files).

| ID | Task | Owner | Status | Claims | Done when |
|---|---|---|---|---|---|
| L-2 | **Room polish, after the user has played it.** Known list from L-1: moss on the rim too bright, trunk too pink, clouds read as snow, cliff drop unclear, prop outlines faint at game distance, hollow-looking step sides, canopy needs blossom texture, dummies dark on the pink side, rain splashes. Plus the user's notes | Level Designer | Backlog | `game/levels/**`, `assets/environment/**` | The user's notes addressed; screenshots inspected |
| L-3 | Proposal: move `game/levels/mesh_kit.gd` (generic mesh helpers) to `core/levels/` | Director | Needs the user's approval (new `core/` folder) | | |
| Q-1 | Tests: the rim wall keeps the player in; room API constants | QA Engineer | Backlog | `tools/**` | Smoke test covers it and passes |
| E-1 | Blossom pond props as real models (tree, lantern, pillar, rocks, steps) | Blender Artist | Backlog: after the shadow model's Stage 4 | `art/environment/blossom_pond/**`, `assets/environment/blossom_pond/models/**` | Grey-box props replaced, previews inspected |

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
| VX-1 | The ten Concept A effects as reusable effect classes with documented spawn calls, a gallery scene, `docs/vfx.md`. Shadow gets violet lightning where the Stitch pictures show it (DEC-0005) | VFX Artist | Part done: effects 1, 2, 3, 6, 7, 8 (in `docs/vfx.md`). VX-1b, effects 9, 5, 10, 4: waits for the user's re-pull | `core/feel/**` except `toon.gd`, `shaders/toon.gdshader`, `shaders/outline.gdshader`; `assets/vfx/**`; `docs/vfx.md` | Each effect rendered in the gallery and the screenshots inspected; smoke test passes |
| A2-W | Wire the six VX-1 effects into the abilities and the Shadow Mark sigil; the four others stay placeholders until VX-1b | Systems Engineer | In progress | as A2-S, plus `core/combat/vortex.gd` and `core/combat/delayed_trigger.gd` (to hide their old visuals) | Each of the six effects shows in the game, screenshots inspected; smoke test passes |
| Q-2 | Smoke test: fail when a step stops on a script error (today it still prints PASS); storm step 6 checks the beam; tests for the ultimates and the gauge (specs in the A2-S report, summarised in technical-standards.md) | QA Engineer | In progress | `tools/**` | Smoke test passes for real, and fails on a deliberately broken step |
| C-1 | Camera: don't follow the champion up during the Twin Dragon Ascension leap | Systems Engineer | Backlog | `core/camera/**` | Screenshot of the leap shows the arena steady |

## Other work

| ID | Task | Owner | Status |
|---|---|---|---|
| B-1 | Enemy framework in `core/`: archetype data (basic attack, skill 1, skill 2), tiers T1 to T3 that inherit, a final boss built from a map's archetypes; enemies that fight back, player death and restart. Tested with grey-box stand-ins that invent nothing | Systems Engineer | Backlog: can start any time (a new `core/` area needs the user's yes) |
| B-2 | The maps' enemies, mini-bosses and final bosses, built from the Stitch designs (R-3: two maps, the Hollow Abyss and the Frozen Alps) | Systems Engineer, Blender Artist, VFX Artist | Backlog: after B-1 |
| ST | Storm champion model, Stages 2 to 6 (Stage 1 is ST-1) | Blender Artist | Backlog: after N-2 |

## Done

| ID | Task | Date |
|---|---|---|
| A1 | Two champions playable, select screen, toon look | 2026-12-19 |
| F-1 | Design-system fonts installed | 2026-12-19 |
| T-0 | Team structure, workflow and shared docs | 2026-12-19 |
| T-1 | Git repository with LFS (DEC-0002) | 2026-12-19 |
| S-01 | Shadow champion Stage 1: reference analysis, approved as Option B (DEC-0004) | 2026-12-19 |
| S-02 | Shadow champion Stage 2: base character, approved by the user (`shadow_stage2_approved.blend`) | 2026-12-19 |
| A2-U | HUD R slot with the ultimate gauge (charging, ready, refused); R on the controls line and select cards | 2026-12-19 |
| A2-S | Ultimate gauge, Severance, Dragon's Roar Beam, Twin Dragon Ascension, Stitch ability names (API in technical-standards.md) | 2026-12-19 |
| ST-1 | Storm Stage 1: reference analysis (`docs/characters/storm-tech.md`, crops in `art/characters/storm/reference/crops/`); stops at the gate in section 6 (N-2) | 2026-12-19 |
| R-3 | Stitch enemy and boss sheets for the Hollow Abyss and Frozen Alps pulled | 2026-12-19 |
| L-1 | Blossom pond starter room, playable (room API in the header of `game/levels/blossom_pond/blossom_pond.gd`; previews in `assets/environment/blossom_pond/previews/`) | 2026-12-19 |

## Bugs

| ID | Steps · expected · actual | Severity | Owner | Status |
|---|---|---|---|---|
| UI-B1 | Storm select card: the description text sits over the body's bright glow and is hard to read (`select_storm_1600.png` in the A2-U report) | Low | UI/UX Designer | Open |
