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
  (chosen champion). Record new autoloads in the handover.
- **Input actions** are defined in `core/input/game_input.gd`; every action
  works on keyboard, mouse and gamepad.
- **UI reads, never writes:** the UI listens to signals and reads data; it never
  changes gameplay state directly. Systems adds signals the UI needs.
- **Effects are fire-and-forget nodes** created through their static `spawn()`
  helpers; gameplay never waits on a visual.

## Champion kit API (A2-S, 2026-12-19)

- **Ultimate:** `ChampionData.ultimate: AbilityData` (separate from
  `abilities`), `ultimate_gauge_max` (100), `damage_per_gauge_point` (3),
  `gauge_per_hit_taken` (5). `Player.ultimate_gauge` is a `Mana`;
  `Player.ultimate_slot` is the caster slot after the abilities (2 for both
  champions) and is the slot `cast_failed` reports for the ultimate.
- **Signals:** `Player.ultimate_changed(current, max_value)` fires on every
  change and once (deferred) after ready. `Player.damage_dealt(target, info)`;
  `Hits.deal` emits `damage_dealt` on any attacker that declares it.
- **Abilities:** `AbilityData.gauge_cost`, `opening_slow_motion`,
  `opening_time_scale`, `cast_pose` (body poses `katana_draw`, `spirit_brace`,
  `spirit_merge`). `AbilityEffect.check(ctx) -> String` can refuse a cast before
  anything is paid (`AbilityCaster.blocked_reason`). `DamageInfo.fills_gauge` and
  `AbilityContext.fills_gauge` keep the ultimates from refilling the gauge.
  `AbilityCaster.hold_changed(held)` / `is_held()` and `Player.State.HELD` hold
  the player during a chain dash or leap.
- **Effects:** `BeamEffect` (beam with optional shocked ground, cut by walls),
  `ChainDashEffect` (marked enemies first, else the nearest), `LeapEffect`
  (optional invulnerability, then a landing effect).
- **Input:** action `ultimate`, R on keyboard, LB on gamepad (waiting for the
  user's approval, board I-1).
- **Visuals (A2-W):** which effect plays is data: `AttackStep.vfx` and
  `vfx_mirror`, `DashData.vfx` and `afterimages`, `vfx_id` on `AreaEffect` and
  `VortexEffect`, `DelayedEffect.show_marker`. Effects with a `vfx_id` call the
  game hook `AbilityContext.vfx` (set from `AbilityCaster.vfx_handler`); with no
  hook (for example a future enemy) they draw the old placeholder look.
  `game/champions/champion_vfx.gd` makes the `core/feel` calls. Colours come from
  `ChampionData.fx_colors`: shadow `ink`, `edge`, `glow`, `mark_fill`, `blood`,
  `blood_hot`; storm `wind`, `cyan`, `silver`, `lightning`. `Vortex.spawn` and
  `DelayedTrigger.spawn` take an optional switch to hide their own visuals.
  The beam, Severance, Twin Dragon Ascension and Shadow Bolt still use the
  `_vfx_*` placeholder functions until VX-1b.
- **VX-1b & B-1 additions (2026-12-19):**
  - `BeamEffect.vfx_id`, `ChainDashEffect.vfx_id`, `LeapEffect.vfx_id` follow
    the same `ctx.show_vfx()` hook as `AreaEffect` and `VortexEffect`. All 10
    champion ability VFX are wired in `ChampionVfx`.
  - `FollowCamera.follow_y` defaults to `false` so vertical leaps keep the
    arena steady (C-1).
  - `core/enemies/`: `EnemyArchetype` (basic + skill 1 + skill 2; T1–T3 inherit),
    `BossData` (`all_abilities()` combines a map's archetypes), and `Enemy`
    (chase, telegraph ring, `AbilityCaster` with `target_mask = PLAYER`, death).
  - `Player.State.DEAD` and `Player.died`; `game/main.gd` handles death message
    and run restart (`restart_run()`).

### Summons: Shadow Soldiers (A2-Q, 2026-12-20)

- **`SummonEffect`** (`core/combat/effects/summon_effect.gd`, an `AbilityEffect`):
  `count` 2, `lifetime` 10 s, `raise_window` 8 s, `raise_radius` 10 m, `raised`
  and `fallback` (`SummonData`), `fill_missing` (false: one kill gives one
  shade, no wolf), `fallback_spacing`, `fallback_forward`, `portal_radius`,
  `portal_duration`, `vfx_id`. Visual hook calls: `{stage: &"slam", center}`
  once, then `{stage: &"spawn", center, radius, duration}` per ally as it rises
  and as it leaves (`&"shadow_portal"` in `ChampionVfx`).
- **`SummonData`** (`core/combat/summon_data.gd`): stats, one area attack
  (`make_attack()`), and look (`make_look()`; `shape` `UPRIGHT` or
  `FOUR_LEGGED`, ink, rim, eye and attack colours).
- **`SummonedAlly extends Enemy`** (`core/enemies/summoned_ally.gd`):
  `create(data, look, summoner, hostile_mask, lifetime)`, `dismiss()`,
  `time_left()`, `is_leaving()`, signal `expired(ally)`. No collision layer
  (nothing hits it, it never blocks the player); mask world and enemy. Targets
  the nearest living body on `hostile_mask` every 0.2 s, otherwise follows its
  summoner; leaves when time runs out or the summoner dies; a child of the room.
  Its hits go through `Hits.deal` with the ally as source, don't fill the
  ultimate gauge and don't mark.
- **`FallenLog`** (`core/combat/fallen_log.gd`, static): `Hits.deal` notes
  killing blows (`note(body, layer)`; an addition, the signature is unchanged).
  `recent(room, center, radius, max_age, layer_mask)` nearest first,
  `forget(entry)`, `size()`, `clear()`. Entries belong to their room and drop
  after 30 s.
- **`BodyLook`** (`core/combat/body_look.gd`): a body's model and size, read from
  its `body_look` property or its capsule. `Enemy` gained `body_look`,
  `shows_telegraph` and the overridable `_idle_velocity()` and `_is_walking()`.
- Shade eyes sit on `socket_eye_L` / `socket_eye_R` if a model has them, else in
  front of the `Head` bone, else at head height. Enemy models should get eye
  sockets when they are next touched (asset-pipeline.md).
- Cast pose `&"dagger_slam"` in `ChampionBody`.
- Placeholders (Stitch gives none): shade 8 damage, wolf 6, both +15% on marked
  targets; the wolf is a grey-box body. Stitch still needs: the wolf design, the
  shades' exact look, their strike effect, an icon.

### Hollow Abyss map and prop slots (L-4, 2026-12-20)

The map follows the user's Stitch zone map (R-9): four rooms west to east,
Start Room, Corridor, Gauntlet Room (octagon), Boss Arena (round).
- **Code:** `game/levels/hollow_abyss/hollow_abyss_map.gd` (layout), `hollow_abyss_props.gd`
  (stand-ins), `abyss_surface.gdshader` (floors and walls: palette #0F141A, #154245,
  #4E626B, #2CFCF9, #B755F8, cyan and violet rim light, rune glow), `abyss_prop.gdshader`,
  `abyss_texture_gen.gd` (bakes `abyss_cracked_floor_albedo.png` and `abyss_rune_mask.png`;
  can be re-run). Flow: `game/hollow_abyss_run.gd`.
- **Room centres:** `HollowAbyssMap.ROOM_CENTERS`: `start_room` (-51, 0, -44), `corridor`
  (-25.4, 0, -44), `gauntlet_room` (0, 0, -44), `boss_arena` (32, 0, -44).
- **Gauntlet:** stepping on the north or south rune circle starts it; the east exit stays
  sealed until wave 2 is cleared. The arena seals once the player is within 11.5 m of its
  centre. Smoke-test names kept: `archive_started`, `gauntlet_wave`, `_gauntlet_enemies`,
  `alive_enemies`.
- **Prop slots:** `HollowAbyssMap.prop_slots()` returns `{id, position, yaw, variant,
  height}`. Each slot becomes a `Marker3D` named `prop_<id>_<nn>` under the map's `Props`
  node. Yaw 0 means the prop's front faces +Z (towards the camera), 90 east, 180 north.
  Collision, lights and flames belong to the slot, so they stay when a model replaces a
  stand-in.
- **Models for the slots (E-2):** `HollowAbyssProps.instance()` loads
  `res://assets/models/hollow_abyss/<id>.glb` as soon as it exists, trying
  `<id>_<variant>.glb` first (the broken corridor pillars use `stone_pillar_broken.glb`).
  Metres at scale 1, origin at the centre of the base on the ground, front facing
  Blender's -Y. Ids: `barrel`, `bookshelf`, `lectern`, `crate`, `soul_lantern`,
  `abyssal_tree`, `shadow_bush`, `rune_moss`, `vine_archway`, `waystone`, `stone_pillar`,
  `iron_door`, `brazier`, `dragon_statue`, `rubble`.
- **Placeholders (Stitch gives no sizes):** prop heights in metres: barrel 0.9, bookshelf
  2.4, lectern 1.2, crate 0.86, soul_lantern 2.0, abyssal_tree 5.0, shadow_bush 1.0,
  rune_moss 0.5, vine_archway 3.6, waystone 2.65, stone_pillar 4.5, iron_door 3.6, brazier
  1.05, dragon_statue 2.6, rubble 0.8. Rooms: Start Room 24 x 22 m, Corridor 9 m wide and
  about 28 m long, octagon 11 m centre to wall, arena radius 15.2 m. The rune glyphs are
  generated shapes, not Stitch runes.

## Performance targets

- Target 60 fps at 2560×1440 on PS5. Keep normal play near 13–14 ms to
  leave room under the 16.67 ms frame budget. The UI uses a 1600×900
  logical canvas and draws at output resolution. RenderBudget caps 3D
  at 1440p and never supersamples smaller windows. At 16:9, two half-second
  samples below 56 fps lower the ceiling by 120 lines down to 1080p. Eight
  samples at 59 fps or better raise it one step. At the floor the mesh LOD
  threshold doubles and new FxKit bursts above 12 particles use 60% density
  with a floor of 12. Combat timing, hitboxes and enemy counts stay unchanged.
- Profile frame times on target hardware in the two dungeon maps with 30
  enemies, summons and overlapping ultimates. Log CPU and GPU time, 99th
  percentile frame time, draw calls and memory at each scale. Investigate
  CPU stalls separately. Resolution changes primarily reduce GPU work.
- Run `godot --headless --path . --script res://tools/render_budget_test.gd`
  to test thresholds and `python tools/art_budget.py` to audit imports.
  Real hardware measurements are still required before claiming 60 fps.
- Characters: material and polygon budgets are proposed per character in Stage 1
  and recorded in its brief. Default guidance in asset-pipeline.md.
- Particles: prefer GPU particles; cap the count per effect and say it in the
  report.
- Lights: effects may add short-lived lights; no shadows on effect lights.

## Testing and checks

- The smoke test must pass before any task is reported done.
- Smoke test steps run through `_run_step` and must return `true` from their
  last line; any engine error during the run (script errors in any code,
  `push_error`) fails it, and a 300 s watchdog fails a stuck run (Q-2). An
  error from someone else's unfinished work fails it too: say so in the report.
- New gameplay or loading behaviour gets a test (QA writes it from the owner's
  description).
- Visual changes are checked with the screenshot tour (`tools/showcase.tscn`) or
  Blender previews, and the images are looked at.
- New or changed assets: run Godot's import and check for errors.

## Version control

Git ([DEC-0002](decisions/0002-version-control.md)). Branch `main`,
remote `origin` on GitHub (connected by the user on 2026-12-19). The Game Director has standing authorization
to push reviewed changes to origin/main under DEC-0009.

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
