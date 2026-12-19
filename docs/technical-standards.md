# Technical standards

## Engine and language

- Godot 4.8, Forward+ renderer, GDScript only.
- Static typing everywhere (`var speed: float`, typed arrays, typed returns).
- Files `snake_case.gd`; classes `PascalCase` via `class_name`; constants
  `UPPER_SNAKE`; private members start with `_`.
- Every script starts with a `##` comment saying what it is for. Comments explain
  why, not what.
- Code first: rooms, characters and UI are built in GDScript, with a root node
  plus a script per scene. Imported models are the exception: each gets a small
  wrapper scene (asset-pipeline.md).

## Folders

| Folder | Rule |
|---|---|
| `core/` | Reusable in any game. Never refers to `game/`, champion names or this game's content |
| `game/` | This game only |
| `tools/` | Tests and the screenshot tour |
| `art/` | Blender sources; contains `.gdignore`, so Godot never imports it |
| `assets/` | Everything Godot imports, grouped by kind: `characters/`, `models/`, `vfx/`, `ui/`, `fonts/`, `environment/` |

## Data, not code

Tunable content is a Resource (`.tres`) so it can be changed in the Inspector:
`ChampionData`, `WeaponData` and `AttackStep`, `DashData`, `AbilityData` with a
list of `AbilityEffect`s (area, buff, projectile, vortex, delayed). A new
ability should mostly be a new list of existing effects.

## Shared rules in the code

- **Damage** only through `Hits.deal()` (applies the marked bonus and
  lifesteal).
- **Health and resources:** `Health` (signal `changed`), `Mana` (reused for Wind
  Charge), `StatusEffects` (marks and buffs, child node named `Status`).
- **Collision layers** (`core/physics_layers.gd`): WORLD 1, PLAYER 2, ENEMY 4.
- **Autoloads:** `GameInput` (input map), `HitStop` (freeze-frames), `GameState`
  (chosen champion). Adding one is approval-gated.
- **Input actions** are defined in `core/input/game_input.gd`; every action
  works on keyboard, mouse and gamepad.
- **UI reads, never writes:** the UI listens to signals and reads data; it never
  changes gameplay state directly. Systems adds signals the UI needs.
- **Effects are fire-and-forget nodes** created through their static `spawn()`
  helpers; gameplay never waits on a visual.

## Performance targets

- 60 fps at 1600×900 on the user's PC, with headroom for about 30 enemies and
  their effects.
- Characters: material and polygon budgets are proposed per character in Stage 1
  and recorded in its brief. Default guidance in asset-pipeline.md.
- Particles: prefer GPU particles; cap the count per effect and say it in the
  report.
- Lights: effects may add short-lived lights; no shadows on effect lights.

## Testing and checks

- The smoke test must pass before any task is reported done.
- New gameplay or loading behaviour gets a test (QA writes it from the owner's
  description).
- Visual changes are checked with the screenshot tour (`tools/showcase.tscn`) or
  Blender previews, and the images are looked at.
- New or changed assets: run Godot's import and check for errors.

## Version control

Git ([DEC-0002](decisions/0002-version-control.md)). Branch `main`,
remote `origin` on GitHub (connected by the user on 2026-12-19). Nothing is
pushed without the user's word for that push.

- **Only the Game Director commits,** after a task has been reviewed and
  accepted. Specialists never commit, branch, reset or rewrite history.
- **One commit per accepted task.** Subject line: `<task ID>: <what changed>`,
  for example `S-02: Shadow champion base character`. Body: what and why, if
  it isn't obvious. Write the message to a file and use `git commit -F <file>`:
  Windows PowerShell 5.1 breaks `-m` messages that contain double quotes.
  The repository has `core.longpaths` switched on, because the project folder's
  own path is long and Windows otherwise refuses files past 260 characters.
- **Large binary files** (`.blend`, `.glb`, images, fonts, audio) go through Git
  LFS automatically, by the rules in `.gitattributes`. New binary types get a
  rule there first.
- **Godot files:** commit `.import` and `.uid` files with their assets; never
  `.godot/`.
- **Parallel sessions** each work in their own worktree on a branch named after
  the task (`s-05-shadow-rig`). The Director merges it into `main` after review.
- Approved Blender versions are still kept as separate files
  (asset-pipeline.md section 2), so they're easy to open side by side.
