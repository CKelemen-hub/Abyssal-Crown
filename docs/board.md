# Task board

The live list of work. A task's **claims** are the only files it may change;
claims of open tasks never overlap. The Game Director keeps this current; QA may
add rows to Bugs.

Statuses: Backlog · Ready · In progress · Waiting for approval · Review · Done ·
Blocked (waiting on something outside the team).

## Waiting for the user

| ID | Item | Needs |
|---|---|---|
| R-3 | Enemy and boss designs for the first map: 3 archetypes (basic attack, skill 1, skill 2 each), their T1/T2/T3 looks, and the final boss (game-design.md, "Enemies and bosses") | The user's next Stitch pull |

## Shadow champion: model and integration

Order: S-01 → S-02 → S-03 → S-04 → S-05 → S-06, then S-07 and S-08. S-0V can run
alongside S-02 to S-05 (different files).

| ID | Task | Owner | Status | Claims | Done when |
|---|---|---|---|---|---|
| S-03 | **Stage 3: detailed modelling,** in three parts, one task each: **3a** face and hair; **3b** armour (chest and emblem, shoulders, arms, forearm guards, gauntlets); **3c** collar and under-suit, waist and coat, legs and boots, weapons, clean-up and counts. The Stage 2 review counts were 110k triangles after smoothing: by the end of 3c the model must fit the 31k budget | Blender Artist | In progress: 3a | `art/characters/shadow/**` except `reference/`, `art/scripts/**`, `docs/characters/shadow-tech.md` | Previews from all views inspected; counts reported per part; within budget after 3c |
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

## Other work

| ID | Task | Owner | Status |
|---|---|---|---|
| A2 | Full kits: Dragon's Roar beam, ultimates and gauge, trails, ability icons (docs/champions.md section 7) | Systems Engineer, VFX Artist, UI/UX Designer | Backlog |
| B-1 | Enemy framework in `core/`: archetype data (basic attack, skill 1, skill 2), tiers T1 to T3 that inherit, a final boss built from a map's archetypes; enemies that fight back, player death and restart. Tested with grey-box stand-ins that invent nothing | Systems Engineer | Backlog: can start any time (a new `core/` area needs the user's yes) |
| B-2 | The first map's enemies, mini-bosses and final boss, built from the Stitch designs | Systems Engineer, Blender Artist, VFX Artist | Waiting for R-3 |
| ST | Storm champion model, same stages. Reference: `art/characters/storm/reference/concept_stitch.png`. Its Stage 1 must flag, for the user to change in Stitch (CLAUDE.md rule 9), that the concept (blindfold, glowing dragon arm, bare chest) reads as a famous game character, and the placeholder title "Storm Dragon Disciple" echoes one of that game's skin names | Blender Artist | Backlog: not before S-02 is approved |
| VX | Champion effects built from the Stitch ability and effect sheets (`art/reference/stitch/*_vfx_*`); for shadow, no lightning (DEC-0004) | VFX Artist | Backlog |

## Done

| ID | Task | Date |
|---|---|---|
| A1 | Two champions playable, select screen, toon look | 2026-12-19 |
| F-1 | Design-system fonts installed | 2026-12-19 |
| T-0 | Team structure, workflow and shared docs | 2026-12-19 |
| T-1 | Git repository with LFS (DEC-0002) | 2026-12-19 |
| S-01 | Shadow champion Stage 1: reference analysis, approved as Option B (DEC-0004) | 2026-12-19 |
| S-02 | Shadow champion Stage 2: base character, approved by the user (`shadow_stage2_approved.blend`) | 2026-12-19 |
| L-1 | Blossom pond starter room, playable (room API in the header of `game/levels/blossom_pond/blossom_pond.gd`; previews in `assets/environment/blossom_pond/previews/`) | 2026-12-19 |

## Bugs

| ID | Steps · expected · actual | Severity | Owner | Status |
|---|---|---|---|---|
| (none open) | | | | |
