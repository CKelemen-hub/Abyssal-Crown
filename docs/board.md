# Task board

The live list of work. A task's **claims** are the only files it may change;
claims of open tasks never overlap. The Game Director keeps this current; QA may
add rows to Bugs.

Statuses: Backlog · Ready · In progress · Waiting for approval · Review · Done ·
Blocked (waiting on something outside the team).

## Waiting for the user

| ID | Item | Needs |
|---|---|---|

## Shadow champion: model and integration

Order: S-01 → S-02 → S-03 → S-04 → S-05 → S-06, then S-07 and S-08. S-0V can run
alongside S-02 to S-05 (different files).

| ID | Task | Owner | Status | Claims | Done when |
|---|---|---|---|---|---|
| S-02 | **Stage 2: base character.** Proportions, head and face structure, silhouette; untextured. Design per DEC-0004 (characters/shadow.md section 7) | Blender Artist | In progress | `art/characters/shadow/**`, `art/scripts/**`, `docs/characters/shadow-tech.md` | Front, side, rear, three-quarter and game-camera previews inspected; **approved by the user** |
| S-03 | **Stage 3: detailed modelling.** Face, hair, coat and armour, accessories, weapons, chest emblem as its own part | Blender Artist | Backlog | `art/characters/shadow/**` | Previews from all views inspected; counts reported |
| S-04 | **Stage 4: materials and textures.** UVs, palette, stylised textures, emissive slots | Blender Artist | Backlog | `art/characters/shadow/**` | Final previews; **approved by the user** before it goes into the game |
| S-05 | **Stage 5: rig.** Humanoid armature, weights, deformation tests, attachment points | Blender Artist | Backlog | `art/characters/shadow/**` | Deformation test renders inspected; bone and socket list in shadow-tech.md |
| S-06 | **Stage 6: export.** GLB into Godot, wrapper scene with toon materials and sockets | Blender Artist | Backlog | `art/characters/shadow/**`, `assets/characters/shadow/**` | Imports without errors; shown in the screenshot tour |
| S-0V | Toon shader reads textures (albedo, emission mask, including a per-channel mask so each eye and the emblem can flare separately). Outline that can use smoothed normals and a per-vertex thickness stored in the mesh, ideally constant width on screen (shadow-tech.md section 1.10) | VFX Artist | Backlog | `core/feel/shaders/**`, `core/feel/toon.gd` | Placeholder bodies unchanged in screenshots; textured test mesh renders correctly; thin parts keep a clean outline |
| S-07 | Champions use the model when one exists (`ChampionData` gets a model scene), animations follow combo, dash and casts | Systems Engineer | Backlog | `core/characters/**`, `game/champions/**`, `game/player/**` | Both champions play; shadow uses the model, storm keeps its placeholder |
| S-08 | Tests: model loads, missing clips don't crash, budgets and frame time checked | QA Engineer | Backlog | `tools/**` | Smoke test covers it and passes |

Animations (idle, run, the four combo hits, dash, casts, hit, death) are listed
in characters/shadow.md section 6. Making them is a later task after S-06.

## Other work

| ID | Task | Owner | Status |
|---|---|---|---|
| A2 | Full kits: Dragon's Roar beam, ultimates and gauge, trails, ability icons (docs/champions.md section 7) | Systems Engineer, VFX Artist, UI/UX Designer | Backlog |
| B | Enemies that fight back, death and restart | Systems Engineer, Level Designer | Backlog |
| ST | Storm champion model, same stages. Reference: `art/characters/storm/reference/concept_stitch.png`. Its Stage 1 needs the same originality pass: the concept (blindfold, glowing dragon arm, bare chest) reads as a famous game character, and the placeholder title "Storm Dragon Disciple" echoes one of that game's skin names | Blender Artist | Backlog: not before S-02 is approved |
| VX | Shadow effects: shadow tears with teal edges and violet cores instead of lightning (DEC-0004) | VFX Artist | Backlog |

## Done

| ID | Task | Date |
|---|---|---|
| A1 | Two champions playable, select screen, toon look | 2026-12-19 |
| F-1 | Design-system fonts installed | 2026-12-19 |
| T-0 | Team structure, workflow and shared docs | 2026-12-19 |
| T-1 | Git repository with LFS (DEC-0002) | 2026-12-19 |
| S-01 | Shadow champion Stage 1: reference analysis, approved as Option B (DEC-0004) | 2026-12-19 |

## Bugs

| ID | Steps · expected · actual | Severity | Owner | Status |
|---|---|---|---|---|
| (none open) | | | | |
