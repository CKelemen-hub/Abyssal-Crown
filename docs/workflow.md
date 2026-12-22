# UE5 team workflow

Read the [board](board.md) and [port plan](unreal.md), fetch main, check
the working tree and claim paths before writing. Retain DEC-0009 authorization.
Report changes and verification to the Director for integration and publication.

## 3. Who may write where

- Codex directs production and owns project setup, integration, maps, art,
  animation, UI, VFX, QA and publication. Assign specialists disjoint paths.
- Claude owns claimed gameplay C++ and algorithm tests inside
  Unreal/Source/AbyssalCrown, plus technical handoffs. Preserve presentation.
- Gemini owns assigned source art under art/visual_dev. Keep gameplay and
  Unreal packages with their production owners.
- One writer per map or binary asset. Preserve paused claims. Show previews
  for large visual changes. Keep the reference game intact.

## Historical Godot reference

The following material preserves the 389bc1c handoff. Its engine commands, assignments and path rules are retired for production.

How the seven roles split the work, who may change which files, how tasks move,
and how standing authorization works. Decided in
[DEC-0001](decisions/0001-team-structure.md).

## 1. What the team really is

- **Codex** coordinates integration as Game Director and handles Blender,
  animation, shaders, VFX, level production and Godot art integration.
- **Claude** handles gameplay systems, algorithms and related tests only.
- **Gemini** generates concept art, mood boards, maps, storyboards and paired
  keyframes. The user creates Flow clips. Codex builds the Blender sequences.
  These user assignments override older assistant assignments. The specialist
  roles below describe responsibilities within these boundaries.
- A specialist **starts with no memory** of earlier tasks. Everything it needs
  must be in the docs or in its brief. That is why the docs are kept current.
- Specialists **cannot talk to each other or to the user**, and cannot start
  other agents. All communication goes through the Director (hub and spoke).
- Starting a specialist costs a fresh read of the project. Small fixes are
  cheaper done by the Director directly; specialists are for real tasks in their
  area (a feature, a shader, a modelling stage, a test pass).

## 2. Roles

| Role | Responsible for | Delivers | Not theirs |
|---|---|---|---|
| **Game Director** (main session) | Talking to the user; turning requests into tasks; architecture; keeping docs and board consistent; briefing and reviewing specialists; integrating across areas; bringing proposals to the user | Board, briefs, decision records, updated docs, summaries for the user | Overriding explicit user instructions |
| **Systems Engineer** | Gameplay, combat, abilities and effects, status, champion data and controller, enemy AI, progression, later saving | GDScript and `.tres` data in its paths; API notes in technical-standards.md; what QA should test | Shaders and particles (calls effect APIs only), UI layout, level geometry, art assets |
| **Blender Artist** | Characters, weapons and props in Blender: reference analysis, modelling, sculpting, retopology, UVs, textures, materials, rigging, skin weights, animation, export to Godot | `.blend` versions, scripts, preview renders, `.glb` exports, model wrapper scenes with attachment points, technical report per character | Gameplay code, magical effects (auras, lightning, energy: those are VFX), changing approved designs |
| **VFX Artist** | Shaders (toon, outline, dissolve, energy, swirl), particles, trails, lighting presets, post-processing, all magical effects, effects attached to character sockets | Shaders and effect scripts in `core/feel/`, effect textures, before/after screenshots, cost notes | Gameplay numbers, timing and hit logic, models |
| **Level Designer** | Room layouts, dungeon structure, procedural generation, encounter and spawn placement, environment dressing, navigation, room lights | Room and generator code, layout notes, top-down screenshots | Modelling props (requests them from the Blender Artist), enemy AI, UI |
| **UI/UX Designer** | Menus, HUD, character select, inventory, pause and settings, icons, theme, fonts, keyboard and gamepad navigation, readability | UI code and theme, icons, screenshots at more than one window size | Gameplay code (asks Systems for signals or data) |
| **Narrative Director** | 3-in-1 Lead Writer, Story Director & Narrative Designer: turns the user's ideas into scripts, lore, cutscene storyboards/prompts, dialogue, quests, missions, and player choices integrated with gameplay | Story/lore docs, cutscene scripts, dialogue & bark sheets, quest/choice specs in `docs/story/` | Code, scenes, art/models, or inventing major canon without the user's idea |
| **QA Engineer** | Smoke and regression tests, screenshot tour, bug reports, performance checks, asset budget checks, scanning for borrowed names | Tests in `tools/`, test results, bug reports, performance reports | Fixing game code (reports bugs to the owner instead) |

## 3. Who may write where

One owner per path. Other roles read anything but write only their own paths.

| Path | Owner | Notes |
|---|---|---|
| `AGENTS.md`, `CLAUDE.md`, `docs/**`, `project.godot`, `.claude/**` | Game Director | Specialists may draft docs for their area (see docs/README.md). `project.godot` changes require Director review |
| `core/combat/**`, `core/characters/**`, `core/input/**`, `core/physics_layers.gd`, `core/camera/**` | Systems Engineer | In `projectile.gd`, `vortex.gd` and `delayed_trigger.gd` the visual parts belong to the VFX Artist: they edit them only on a task that claims the file |
| `game/player/**`, `game/enemies/**`, `game/champions/**` (scripts and data), `game/game_state.gd` | Systems Engineer | Includes the placeholder bodies (`champion_body.gd`, `spirit_companion.gd`) until real models replace them |
| `core/feel/**`, `assets/vfx/**` | VFX Artist | Shaders, glow, lightning, slashes, bursts, hit-stop, damage numbers |
| `game/levels/**`, `core/levels/**`, `assets/environment/**` (layouts, tilesets) | Level Designer | `game/main.gd` is shared: the Level Designer owns the room-building functions, Systems owns player spawning, UI owns HUD setup. Edits go through the board one at a time |
| `art/**`, `assets/characters/**`, `assets/models/**` | Blender Artist | Includes props and environment meshes; the Level Designer places them |
| `game/ui/**`, `game/character_select.tscn`, `assets/fonts/**`, `assets/ui/**` | UI/UX Designer | |
| `docs/story/**` | Narrative Director | Lore bible, region story arcs, cutscene scripts/prompts, dialogue/barks, quests & player choices |
| `tools/**` | QA Engineer | Other roles describe what to test; QA writes the test |

New paths: whoever needs one asks the Director, who adds it to this table first.

## 4. How a task moves

```
Backlog → Ready → In progress → Review → Done
```

**Designs can come from anywhere** (CLAUDE.md rule 9): Stitch, the user's spec
files, chat, references or an agent's own ideas. Every brief names the sources
the task builds from. Placeholder abilities for future characters and bosses
need no champion or Stitch sheet.

1. **Plan.** The Director writes the task on the board: ID, goal, owner, files
   claimed, dependencies, the design sources it builds from, and "done when".
2. **Brief.** The Director starts the specialist with a brief (section 5).
3. **Work.** The specialist works only inside its claimed files and checks its
   own result (tests, renders, screenshots).
4. **Report.** The specialist ends with a report (section 5). Record significant decisions and continue.
5. **Review.** The Director checks the result, and asks QA for tests where the
   change affects gameplay or loading. Share results with the user.
6. **Done.** The Director updates the board and docs and saves the work as one
   Git commit ([DEC-0002](decisions/0002-version-control.md); rules in
   technical-standards.md).

Tasks run **in parallel only when their claims don't overlap**, for example the
Blender Artist on `art/` while the VFX Artist works on `core/feel/`. Anything
touching the same files runs one after the other.

## 5. Brief and report formats

**Brief (Director → specialist):**

```
Task: S-02 Shadow champion: Stage 2 base character
Goal: what to achieve, in one or two sentences.
Read first: CLAUDE.md, docs/asset-pipeline.md, docs/characters/shadow.md
You may write: art/characters/shadow/**
Do not touch: everything else.
Done when: concrete checks (previews rendered and inspected, counts reported…).
Report missing inputs and continue independent work.
```

**Report (specialist → Director), always in this shape:**

```
## Report: <task ID> <title>
Status: done | blocked | in progress
Changed: every file created, edited or deleted
Checked: tests run and results; images rendered and looked at (paths)
Decided within my area: small choices others should know about
Decisions recorded: docs/decisions/NNNN-… (or "none")
Problems and risks:
Docs updated:
Suggested next tasks:
```

**Bug report (QA → board):** ID, steps to reproduce, expected, actual, file and
line if known, severity (blocker, major, minor), owner.

## 6. Standing authorization

[DEC-0009](decisions/0009-standing-authorization.md) supersedes older approval
steps. The user authorizes the team to proceed within assigned work, including
design, architecture, stage transitions, implementation and cleanup. Document
significant decisions and continue. Show screenshots for major visual changes.
Only the Game Director commits and pushes reviewed, tested changes to
`origin/main`. No fresh confirmation is needed for each task or push.

Keep claims separate, protect unrelated work and preserve versioned sources.
Check dependencies before removal. If essential input is missing, identify the
specific blocker and continue independent work. Later user instructions prevail.

## 7. Avoiding duplicated work and conflicts

- One writer per file at a time, enforced by claims on the board.
- No drive-by edits: spotted a problem outside your area? Report it.
- No renames, moves or deletes outside your area.
- Check the board and docs before starting: if something similar exists, extend
  it instead of writing a second version.
- Approved art files are never overwritten: save a new version
  (`shadow_v004.blend`) and keep the approved one (`shadow_stage2_approved.blend`).
- A parallel session gets its own copy of the project (a Git worktree on its
  own branch), so two writers can't collide even by mistake.
- Every accepted task is one commit, so any change can be traced and undone.

## 8. Handoffs between roles

| From → to | What is handed over | Where it's written |
|---|---|---|
| Blender Artist → Systems Engineer | Exported model, animation clip names and lengths, contact frames, loop flags | characters/<id>-tech.md |
| Blender Artist → VFX Artist | Attachment points (eyes, chest emblem, hands, palms, weapons, back), emissive material slots | characters/<id>-tech.md |
| Systems Engineer → UI/UX Designer | Signals and data the UI reads (`Health.changed`, cooldowns, charges) | technical-standards.md |
| Systems Engineer → VFX Artist | Which effect classes an ability uses and their parameters | champion `.tres` files, champions.md |
| Level Designer → Systems Engineer | Spawn points, room exits, navigation | the room code |
| QA Engineer → owner | Bug reports | board.md, Bugs section |

## 9. Running work in separate sessions

Specialists normally run as subagents and report back within the same
conversation. A long stream of work (for example the shadow champion's modelling
stages) can instead run in its own Claude session that the user can open and
steer. Two sessions that write must never share files: each gets its own Git
worktree and branch, and the Director merges it into `main` after review.
