# Effects (VFX) catalogue

> UE5 production follows [the migration plan](unreal.md). Preserve the design and use Godot details only for parity.

Draft by the VFX Artist (task VX-1), for the Game Director to review. One entry
per Stitch ability effect: the class in `core/feel/`, its spawn call, the moment
in the ability that should call it, and how long it lasts. The Systems Engineer
wires them in (task A2-W).

Source: the Stitch ability sheets and paintings in `art/reference/stitch/`
(`*_ability_vfx_concepts.*`, `*_vfx_<key>.jpg`, Concept A of every card) and
the 11 motion reference videos in `art/reference/vfx/` (`shadow_*.mp4`,
`storm_*.mp4`, `shadow_dagger_vfx.mp4`).

## Rules for every effect

- **Fire and forget.** Every effect frees itself. Gameplay never waits on one.
  A few return their node so gameplay *can* steer them (marked "keep the node").
- **`parent`** is the room node (in the game, `ctx.effects_parent` or the
  player's parent). **Positions are floor points** (y = floor) unless the entry
  says otherwise; floor effects lift themselves 7 cm (`FxKit.FLOOR_LIFT`) to
  sit above the pond water.
- **Colours and sizes always come in as parameters.** `core/` holds no champion
  colours. Suggested values are listed below (from the sheet swatches and the
  paintings) and live in the champion data, not in `core/`.
- **Cost.** GPU particles only, small capped counts (listed per effect), no
  shadows on any effect light, all lights short-lived.
- **Gallery:** `core/feel/gallery/vfx_gallery.tscn` plays every effect at the
  gameplay camera. Command (needs a window):
  `<godot> --path . res://core/feel/gallery/vfx_gallery.tscn -- <png folder> [effect numbers]`.
  `check` instead of a folder runs it once without screenshots (works headless).

## Suggested colours

| Name | Value | From |
|---|---|---|
| Shadow teal | `#4FDBC8` | shadow sheet swatch |
| Obsidian (ink) | `#0B0E15` | shadow sheet swatch |
| Shadow violet glow | about `#9E52FF` (`Color(0.62, 0.32, 1.0)`) | shadow paintings and model picture (DEC-0005) |
| Blood red | about `#C70A1A` (`Color(0.78, 0.04, 0.1)`) | shadow RMB painting (deep blood red) |
| Blood hot core | `#FFB3B6` | shadow sheet "crimson" swatch, used only as the pale hot centre of lines |
| Storm cyan | `#5DE6FF` | storm sheet swatch |
| Turquoise wind | `#00CBE6` | storm sheet swatch |
| Spirit silver | `#E0E2EC` | storm sheet swatch |
| Lightning | about `#B8DBFF` (`Color(0.72, 0.86, 1.0)`) | storm paintings (white-blue arcs) |

The shadow sheet's "crimson" swatch `#FFB3B6` is pale pink, but the RMB
painting is a deep blood red. The effects follow the painting and use the pink
only as the hot core of the lines.

## Shadow

### 1. LMB, Void Razor Arcs: `InkSlash` + `FloorSigil`

Pitch-black ink ribbon with a crisp teal edge that sweeps out and burns away,
with teal sparks. The 4th hit stamps a pulsing sigil on the floor under each
target it marks.

```gdscript
InkSlash.spawn(parent, origin, facing, reach, arc_degrees, ink, edge,
    duration = 0.32, core = Color(0,0,0,0), sparks = Color(0,0,0,0),
    mirror = false, height = 0.9, lightning = Color(0,0,0,0)) -> InkSlash
FloorSigil.attach(target, radius, edge, fill, duration = 6.0,
    inner = Color(0,0,0,0), spikes = 7, pulse_period = 1.1) -> FloorSigil   # keep the node
```

- **When:** `InkSlash` on every combo hit, at the moment the hit lands (where
  `SlashEffect.spawn` is called today), with the step's reach and arc
  (360 for the spinning slash). Alternate `mirror` on hits 1 and 2 so the swings
  go both ways. `FloorSigil.attach` on each enemy the 4th hit marks, with the
  mark's duration (6 s); call `dismiss()` on the returned node if the mark ends
  early.
- **Suggested:** `ink = Color(obsidian, 0.92)`, `edge = teal`,
  `core = Color(violet, 0.2)`, `sparks = teal`. Sigil: `radius 1.25`,
  `edge = teal`, `fill = Color(0.08, 0.03, 0.16, 0.6)`, `inner = Color(violet, 0.5)`.
- **Lasts:** slash 0.32 s; sigil as long as the mark.
- **Cost:** 14 spark particles per slash; the sigil is one floor quad.

### 2. Space, Smoke Silhouette Decoy: `AfterimageDecoy`

He leaves a dark copy of his body with a violet rim and glowing teal eyes,
wrapped in black-teal mist circling the feet with violet lightning crackling
round the ring. At `lifetime` it collapses into the chest and flashes.

```gdscript
var style := AfterimageDecoy.Style.new()   # body, rim, eyes, mist, wisps, lightning, crouch, eye_points, ring_radius
AfterimageDecoy.spawn(parent, source, style = null, lifetime = 0.6) -> AfterimageDecoy
AfterimageDecoy.trail(parent, from, to, edge, glow, duration = 0.5) -> void   # smoke-lightning trail + purple landing rune ring
```

- **`source`** is the node whose meshes are copied: today the placeholder
  `ChampionBody`, later the model's wrapper scene. Every visible
  `MeshInstance3D` under it is copied; skinned meshes are baked in their current
  pose (`bake_mesh_from_current_skeleton_pose`). Copy it **before** the dash
  moves the body.
- **`style.eye_points`** (in the source's local space): for today's shadow
  placeholder use `[Vector3(-0.075, 1.82, -0.19), Vector3(0.075, 1.82, -0.19)]`;
  later the model's eye sockets. Empty = guessed from the body's size.
- **`style.crouch`**: 0.2 squashes and leans a standing body into a crouch. Set
  0 once the model has its own dash pose.
- **When:** at dash start, from the start position. `lifetime` = the remnant's
  delay (0.6 s), so the collapse flash lands on the remnant blast.
- **Suggested:** `rim = violet`, `eyes = teal`, `wisps = teal`,
  `lightning = violet` (the dash painting shows violet arcs on the mist ring).
- **Lasts:** `lifetime` + 0.05 s.
- **Cost:** 24 smoke + 14 wisp + 16 collapse particles; about 12 short
  lightning arcs; one 0.25 s light.

### 3. RMB, Crimson Sigil Pulse: `SigilPulse` (+ `TetherBeam`)

A blood-red magic circle grows across the floor (rings, runes, curved blade
strokes, thin pale outer rings), dark blood blades swirl round its rim, embers
rise, and a tether shoots to each marked enemy and stays on it while it is
pulled in.

```gdscript
SigilPulse.spawn(parent, center, radius, main, hot, targets = [],
    duration = 0.9, fill = Color(0.18, 0.0, 0.02, 0.45)) -> SigilPulse
TetherBeam.spawn(parent, anchor, target, color, hot, duration = 0.5,
    width = 0.18, target_height = 1.0) -> TetherBeam   # used by SigilPulse; also usable alone
```

- **When:** at the moment the ring bursts, at the player's feet, with the ring
  radius (5 m) and the marked enemies as `targets` (the ones the pull affects).
- **Suggested:** `main = blood red`, `hot = #FFB3B6`.
- **Not built:** "his right eye blazes" needs the real model's eye socket and
  emissive slot.
- **Lasts:** 0.9 s (tethers 0.54 s).
- **Cost:** 34 embers + 10 per tether latch; 6 swirling blood blades; one light for about 0.6 s.

### 4. Q, Shadow Soldiers: `ShadowPortal`

Dagger-into-stone ground slam with radial violet-teal `floor_cracks` and
lightning shockwave (`slam`), plus glowing purple `rune_circle` summoning
portals with rising dark-violet `flame_column` pillars and teal spirit wisps
(`spawn`). Wired as `vfx_id = &"shadow_portal"` (ready for Phase B summon AI).

```gdscript
ShadowPortal.slam(parent, center, edge, glow, duration = 0.85) -> ShadowPortal
ShadowPortal.spawn(parent, position, radius, edge, glow,
    ink = Color(0.04, 0.03, 0.08, 0.92), duration = 1.6) -> ShadowPortal
```

### 5. R, Void Severance: `DimensionSlash`

Katana draw ring (`draw`), jagged `fracture` dimensional tears hanging in the
air along each zig-zag hop with crackling purple lightning (`cut`), and an
X-shaped floor fracture + `floor_cracks` disc bursting with purple lightning
and triangle shatter shards (`shatter`). Wired into `ChainDash` via
`vfx_id = &"dimension_slash"`.

```gdscript
DimensionSlash.draw(parent, center, edge, glow, ink) -> void
DimensionSlash.cut(parent, from, to, edge, glow, hold_time = 0.45, accent) -> DimensionSlash
DimensionSlash.shatter(parent, center, edge, glow, accent) -> DimensionSlash
```

### 5b. E, Void Vortex (`VoidVortex`, Pipeline B of `VX-P1`)

Real-time cel-painted dark-fantasy black-hole vortex: Fresnel abyssal singularity core, dark halo, 5 fast inner energy rings, 3 counter-rotating ink shadow ribbons, 6 asymmetrical sweeping outer spiral arms, 4 outer wisps, 32 orbiting `GPUParticles3D` shards, crackling `GroundLightning` disc, and a single pulsing shadowless `OmniLight3D`. Wired into Veyrath's `E` (`spell_3`) via `VortexEffect` (`vfx_id = &"void_vortex"`).

```gdscript
VoidVortex.spawn(parent, center, radius = 3.2, duration = 3.0,
    primary = Color(0.56, 0.14, 1.0), highlight = Color(0.94, 0.22, 0.92),
    core_ink = Color(0.03, 0.01, 0.08)) -> VoidVortex
```

### 5c. C, Crimson Dimensional Slashes (`CrimsonSlash`, Pipeline B of `VX-P2`)

Directional 3-slash crimson-and-black anime energy barrage: staggered sweeping crescent blades with white/pink-hot leading streaks, ink-black shadow trails, spiraling secondary ribbons, outward-ejecting crimson shards, and lingering crimson-black `DimensionalRift` tears along the slash corridor. Wired into Veyrath's `C` (`spell_4`) via `BeamEffect` (`vfx_id = &"crimson_slash"`, hold `C` up to `1.5 s` to widen & empower).

```gdscript
CrimsonSlash.spawn(parent, origin, direction, length = 9.5, width = 3.2,
    duration = 0.65, ground_duration = 2.0,
    crimson = Color(0.92, 0.06, 0.16), hot = Color(1.0, 0.88, 0.92),
    ink = Color(0.035, 0.005, 0.015)) -> CrimsonSlash
```

## Storm

### 6. LMB, Dragon-Claw Shockwaves: `ClawTrail` + `ThunderCone`

Translucent turquoise claw trails rake along the jab (straight) and the
roundhouse kick (wide arc), with electric sparks and short forks; the third hit
is a crisp cyan shockwave cone.

```gdscript
ClawTrail.spawn(parent, origin, facing, reach, arc_degrees, color, core,
    sparks = Color(0,0,0,0), duration = 0.3, claws = 3, mirror = false, height = 1.0) -> ClawTrail
ThunderCone.spawn(parent, origin, facing, length, half_angle_degrees, color, core,
    lightning = Color(0,0,0,0), duration = 0.3, height = 1.0) -> ThunderCone
```

- **When:** `ClawTrail` when hit 1 (`arc_degrees` 0: straight) and hit 2 (the
  kick's arc) land; `ThunderCone` when hit 3 lands, with the palm's reach and
  half its arc.
- **Suggested:** claws `color = turquoise`, `core = silver`,
  `sparks = lightning`; cone `color = storm cyan`, `core = silver`,
  `lightning = lightning`.
- **Lasts:** 0.26 to 0.32 s.
- **Cost:** 12 sparks and 3 forks per claw trail; 16 sparks, 3 forks and one
  0.3 s light per cone.

### 7. Space, Swirling Wind Cyclone: `WindCyclone`

A tight turquoise spiral wraps him, a twisting double spiral trails along the
dash, and a small spinning cyclone stays at the start point.

```gdscript
WindCyclone.wrap(target, radius, height, color, core, duration = 0.3) -> WindCyclone
WindCyclone.trail(parent, from, to, radius, color, core, travel_time = 0.2,
    duration = 0.45, height = 0.9) -> WindCyclone
WindCyclone.spawn(parent, position, radius, height, color, core, duration = 1.0) -> WindCyclone
```

- **When:** all three at dash start: `wrap` on the player (radius 0.75,
  height 2, the dash's duration), `trail` from start to end (`travel_time` =
  dash time), `spawn` at the start point (radius 1.2, height 2). The cyclone is
  only visual: deflecting projectiles (Stitch) stays in gameplay.
- **Suggested:** `color = turquoise`, `core = silver`.
- **Lasts:** wrap 0.3 s, trail 0.45 s, cyclone 1 s.
- **Cost:** 16 particles (cyclone only).

### 8. RMB, Compressed Storm Sphere: `StormSphere` + `VortexDome`

A tight spinning orb of turquoise wind with white-blue lightning crawling over
it forms in the palm, drops onto the target point and leaves a lingering
spinning dome of wind with lightning forking inside.

```gdscript
var orb := StormSphere.spawn(parent, position, radius, color, core,
    lightning = Color(0,0,0,0), charge_time = 0.35, anchor = null)   # keep the node
orb.slam(point, travel_time = 0.12, dome_radius = 3.0, dome_duration = 2.0)
VortexDome.spawn(parent, center, radius, duration, color, core, lightning = Color(0,0,0,0))
```

- **When:** `StormSphere.spawn` when the charge starts (with `anchor` = the
  body and `position` = a palm offset in its local space, for example
  `Vector3(0.35, 1.2, -0.55)`; later the palm socket), `charge_time` = the
  charge (0.35 s). `slam()` at the moment the vortex is created, with the
  vortex radius and duration (3 m, 2 s). An orb that is never slammed fades by
  itself after 3 s.
- **Today's `Vortex`** (`core/combat/vortex.gd`) still draws its own rings and
  arcs. A2-W should switch those off when `VortexDome` is used (those lines are
  visual; they belong to the VFX Artist on a task that claims the file).
- **Suggested:** `color = turquoise`, `core = silver`, `lightning = lightning`.
- **Lasts:** orb for the charge plus 0.12 s; dome as long as the vortex.
- **Cost:** orb 0 particles, one light, short arcs every 0.03 s; impact 20
  sparks plus a 0.3 s light; dome 20 particles, one light for its life, a fork
  about every 0.1 s.

### 5b. E, Void Vortex (`VoidVortex`, Pipeline B of `VX-P1`)

Real-time cel-painted dark-fantasy black-hole vortex: Fresnel abyssal singularity core, dark halo, 5 fast inner energy rings, 3 counter-rotating ink shadow ribbons, 6 asymmetrical sweeping outer spiral arms, 4 outer wisps, 32 orbiting `GPUParticles3D` shards, crackling `GroundLightning` disc, and a single pulsing shadowless `OmniLight3D`. Wired into Veyrath's `E` (`spell_3`) via `VortexEffect` (`vfx_id = &"void_vortex"`).

```gdscript
VoidVortex.spawn(parent, center, radius = 3.2, duration = 3.0,
    primary = Color(0.56, 0.14, 1.0), highlight = Color(0.94, 0.22, 0.92),
    core_ink = Color(0.03, 0.01, 0.08)) -> VoidVortex
```

### 5c. C, Crimson Dimensional Slashes (`CrimsonSlash`, Pipeline B of `VX-P2`)

Directional 3-slash crimson-and-black anime energy barrage: staggered sweeping crescent blades with white/pink-hot leading streaks, ink-black shadow trails, spiraling secondary ribbons, outward-ejecting crimson shards, and lingering crimson-black `DimensionalRift` tears along the slash corridor. Wired into Veyrath's `C` (`spell_4`) via `BeamEffect` (`vfx_id = &"crimson_slash"`, hold `C` up to `1.5 s` to widen & empower).

```gdscript
CrimsonSlash.spawn(parent, origin, direction, length = 9.5, width = 3.2,
    duration = 0.65, ground_duration = 2.0,
    crimson = Color(0.92, 0.06, 0.16), hot = Color(1.0, 0.88, 0.92),
    ink = Color(0.035, 0.005, 0.015)) -> CrimsonSlash
```

## Storm (VX-1b additions)

### 9. Q, Dragon's Roar Beam: `SpiritBeam`

Blinding cyan `energy_beam` core and outer sheath, counter-spiraling twin-helix
`wind_streak` ribbons, a roaring translucent `spirit_body` dragon-head muzzle
projection, electric bolts, rising embers, and a lingering strip of crackling
`floor_cracks` after the beam ends. Wired into `Beam` via
`vfx_id = &"spirit_beam"`.

```gdscript
SpiritBeam.spawn(parent, origin, direction, length, width, duration,
    ground_duration, color, core, lightning, accent) -> SpiritBeam
```

### 10. R, Twin Dragon Ascension: `TempestDragon`

Takeoff swirling wind cyclone + blossom petals (`takeoff`), followed by a
sky-to-ground lightning strike, electrified `floor_cracks` + `floor_swirl`,
layered spinning wind funnels, a coiled translucent `spirit_body` storm dragon
rising out of the vortex, and drifting blossom petals (`dive`). Wired into
`Leap` (`vfx_id = &"tempest_dragon"`) and `Vortex`
(`vfx_id = &"tempest_dragon_vortex"`).

```gdscript
TempestDragon.takeoff(parent, center, radius, color, core, lightning, duration = 0.65) -> void
TempestDragon.dive(parent, center, radius, duration, color, core, lightning, accent) -> TempestDragon
```

*(All 10 champion ability effects are built, upgraded against the reference
videos in `art/reference/vfx/`, rendered in `vfx_gallery.tscn`, and verified
by the smoke test.)*
