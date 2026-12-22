# Placeholder ability VFX library

> UE5 production follows [the migration plan](unreal.md). Preserve the design and use Godot details only for parity.

Owner: VFX Artist. Board task `VX-P1`. Specification: `DarkFantasy_VFX_Agent_Specification.md`
(project root).

## Purpose

A growing library of **placeholder abilities** for future characters and bosses. They have
no champion owner and no palette constraint. Rule 9 was changed on 2026-12-20: designs can
now come from anywhere. Each effect is built procedurally in Blender so it stays editable
and can be recoloured or reused. Each effect has two delivery paths:

- **Cinematic (Pipeline A):** a transparent PNG RGBA sequence (loop 1–180, 30 fps, 4K
  master after technical review) for title screens, cut-ins and trailers.
- **Gameplay (Pipeline B):** a separate real-time rebuild in Godot (shaders and
  GPUParticles3D). Blender geometry nodes and procedural materials do **not** transfer
  to Godot (see the last section).

| # | Effect | State |
|---|---|---|
| 1 | Void Vortex | **Done (2026-12-20).** Pipeline A 4K master (180 frames, `3840×2160` PNG RGBA) complete in `art/vfx/placeholder/void_vortex/cinematic_4k/`; **Pipeline B real-time Godot version live** (`core/feel/void_vortex.gd`, wired to Veyrath `E`) |
| 2 | Crimson Dimensional Slash | **Preview + Real-Time Live (2026-12-20).** Blender procedural `crimson_slash/crimson_slash_v001.blend` built (`src/crimson_slash.py`, `src/build_crimson_slash.py`) with `960×540` stills in `crimson_slash/previews/stills/` (waiting for approval before 4K render); **Pipeline B real-time Godot version live** (`core/feel/crimson_slash.gd` + `crimson_slash.gdshader`, wired to Veyrath `C`) |

## Folders

```
art/vfx/placeholder/
  src/                    modular Python (see src/README.md)
    vfx_kit/              shared kit: nodes, geometry, materials, scene_setup, animation, validation
    void_vortex.py        layout tables + build
    build_void_vortex.py  render_preview.py  validate_void_vortex.py
    inspect_png.py  contact_sheet.py  make_preview_mp4.py
  void_vortex/
    void_vortex_v001.blend
    previews/
      stills/             960x540 RGBA, frames 1, 45, 90, 135
      stills_composited/  same frames over dark and over checker (for viewing)
      wrap_seq_960/       960x540 RGBA, frames 166-180 then 1-15 (loop wrap)
      loop_480/           480x270 RGBA, all 180 frames (loop diffing + MP4)
      loop_480_wrapcheck/ frame 181 (must equal frame 1)
      loop_boundary_sheet.png         frames 178 179 180 / 1 2 3
      void_vortex_preview_3loops.mp4  H.264 preview, 3 loops, dark background (no alpha)
      loop_validation.json
```

## Rebuild, render, validate

Blender: `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"` (written `<blender>`
below). Run these from `art/vfx/placeholder/`.

| What | Command |
|---|---|
| Build and save the .blend | `<blender> --background --factory-startup --python src/build_void_vortex.py` |
| Stills | `<blender> --background void_vortex/void_vortex_v001.blend --python src/render_preview.py -- --out void_vortex/previews/stills --frames 1,45,90,135 --prefix void` |
| Wrap sequence | `... render_preview.py -- --out <dir> --seq 166-180,1-15 --prefix void` |
| Full low-res loop | `... render_preview.py -- --out <dir> --seq 1-180 --res 480x270 --samples 32 --prefix void` |
| Validate | `<blender> --background void_vortex/void_vortex_v001.blend --python src/validate_void_vortex.py -- --images <loop dir> --wrap <frame 181 png>` |
| Alpha check and composites | `<blender> --background --factory-startup --python src/inspect_png.py -- <png...> --view <dir>` |
| Preview MP4 | `<blender> --background --factory-startup --python src/make_preview_mp4.py -- --frames <loop dir> --out <mp4> --loops 3` |

A rebuild replaces only this effect's collections, its `GN_*`/`SG_*` groups, its `MAT_Void_*`
materials and the `CMP_VFX_Glow` compositor. The 4K master uses the same `render_preview.py`
with `--res 3840x2160 --seq 1-180` (set PNG colour depth to 16 if wanted). **Do not run it
before the user approves the preview.**

## How it is built

**Look.** The ribbons are cel-painted energy, not neon tubes. Each one is a flat,
slightly cupped tapered ribbon. A shader intensity field is built from four parts:
- the ribbon core across its width, times its envelope along its length
- scrolling brush-streak noise
- static bristle noise
- periodic hot spots

CONSTANT colour ramps cut that field into hard bands: dark ink fringe → deep violet →
violet → magenta → pink-white hot spots. The colour, emission strength and alpha all come
from these bands. Dark "shadow ribbons" (near-black with a violet rim) sit between the
bright ones for depth. A bloom in the compositor rebuilds alpha from the glow, so the glow
survives Film Transparent.

**Shared attribute contract.** Every GN group writes these attributes, and every material
reads them:
- `rib_uv` = (u along the length, v across the width, random value)
- `rib_fx` = (loop phase, energy, width envelope)
- `rib_ctrl` = (colour intensity, reserved, reserved)

**Reusable generators** (`vfx_kit/geometry.py`):

- `GN_TaperedRibbon` turns a curve into a ribbon. Inputs:
  - resolution, width, taper peak and sharpness, width noise
  - twist, flutter, surface thickness (cupping)
  - noise amplitude, deform frequency and cycles
  - spin cycles and offset, phase, seed, energy, colour intensity, material

  Python wrappers: `create_tapered_ribbon()`, `create_energy_ring()`, plus
  `spiral_points()` and `ring_points()` for control points. Curves are editable Bezier
  objects.
- `GN_OrbitStreaks`: deterministic streaks on tilted orbits (sparks, wisps). Visibility
  flickers periodically instead of particles being born and dying.
- `GN_OrbitFragments`: instanced shards (two shapes) on orbits, with tumble and twinkle.
- `GN_LoopAttributes`: periodic pulse and spin plus the attributes, for plain meshes
  (the core and the haze cards).
- `SG_PeriodicNoise` (shader group): 4D noise sampled on a circle, so it is periodic in angle and time.

**Materials:**

| Material | Used on |
|---|---|
| `MAT_Void_Core` | The core sphere |
| `MAT_Void_Energy` | Inner rings, sparks |
| `MAT_Void_Ribbon` | Outer spiral arms, wisps |
| `MAT_Void_ShadowRibbon` | The dark ribbons |
| `MAT_Void_Particles` | Shards |
| `MAT_Void_Haze` | Haze cards |
| `MAT_Void_Halo` | The dark void halo |

The palettes are `Band` lists in `materials.py`. Swap the list to recolour.

**Scene (collections).**

`VOID_VORTEX` contains:
- `Void_Core`
- `Inner_Rings` (6)
- `Outer_Ribbons` (7)
- `Shadow_Ribbons` (3)
- `Energy_Wisps` (2 streak systems)
- `Void_Particles` (sparks and shards)
- `Void_Haze` (3 cards)
- `Void_Controller`

`CAMERAS_AND_RENDER/Void_Camera_Rig` holds `Void_Camera` (85 mm at 24 m: flat,
illustrative perspective).

**Cost of the cinematic file:** no lights, 70 spark streaks, 40 wisp streaks, 80 shards.

## Controller (`Void_Controller` custom properties)

| Property | Default | Effect |
|---|---|---|
| `overall_scale` | 1.0 | Uniform scale (drives `Void_Root`) |
| `rotation_speed` | 1 (int) | Multiplier on every spin |
| `animation_speed` | 1 (int) | Multiplier on the loop phase: all motion, deformation and shader scrolling |
| `energy_intensity` | 1.0 | Emission multiplier |
| `glow_strength` | 0.35 | Compositor bloom strength |
| `particle_density` | 1.0 | Spark, wisp and shard counts |
| `ribbon_thickness` | 1.0 | Ribbon and streak widths |
| `colour_intensity` | 1.0 | Saturation (0 grey, 2 oversaturated) |
| `turbulence_amount` | 1.0 | Ribbon deformation and flutter |
| `loop_frames` | 180 | Informational only |

The speed properties are **integers on purpose**. Every motion is phase × integer, so any
integer keeps the 180-frame loop seamless. A non-integer speed would break the loop.

All drivers use Blender's simple-expression evaluator (only `frame`, `sin` and variables),
so they work when the file is reopened without enabling Python auto-run.

## Loop convention and validation

- phase = 2π·(frame − 1)/180 × animation_speed.
- Frames **1–180** are rendered. Frame 181 is identical to frame 1 and is never rendered,
  so playing 1–180 on repeat has no duplicated frame and no pause.

Result of `validate_void_vortex.py` (2026-12-20, `previews/loop_validation.json`). All
checks pass.

| Check | Result |
|---|---|
| Vertex positions, frame 181 vs 1 (24 objects, world space) | max 1.0e-5 m (float32 precision on a ~3 m effect) |
| Object transforms 181 vs 1 (wobble drivers) | 0.0 |
| Attributes `rib_uv` / `rib_fx` (energy, width, flicker) / `rib_ctrl`, 181 vs 1 | max 3.4e-5 |
| Phase (compared through sin/cos) | 1.7e-7 |
| Vertex count changes over the loop | none |
| Speed across the boundary vs mid-loop | ratio ≤ 1.001 |
| Acceleration across the boundary vs one mid-loop sample | ratio ≤ 1.75. This is ordinary variation: the mid reference is a single frame, and P(181) = P(1) exactly |
| Image diff 180→1 vs the other 179 consecutive pairs (480x270, premultiplied RGBA) | 0.01760 vs median 0.01801 (0.98×, 16th percentile; range 0.01704–0.01987) |
| Render of frame 181 vs render of frame 1 | 6.0e-6 |
| Alpha on border pixels over all 180 frames (clipping) | 0.0 |
| Alpha present (960x540 stills) | ~73% fully transparent, ~19% partial, ~7% opaque |

To check by eye, see `loop_boundary_sheet.png` and the 3-loop MP4.

## Known limitations

- There is no user reference image for the Void Vortex in the repo. The look follows the
  spec text.
- The vortex fills about 55% of the frame height. That margin is needed because the
  ribbons sweep through every angle during the loop.
- The palette leans violet. Magenta and pink-white appear as highlights and hot spots.
- The thin outer wisps are fairly regular orbital arcs.
- The haze and halo cards are flat discs in the vortex plane. They read well from this
  camera but would show their edge from a side view.
- Eevee sorts blended transparency per object. The ribbons use dithered transparency at
  48 samples for correct depth.
- No OpenEXR or GLB yet. Both are planned after technical review.

## Godot real-time version (Pipeline B — Live)

Implemented in `core/feel/void_vortex.gd` (`class_name VoidVortex`) with `core/feel/shaders/void_vortex.gdshader` and `core/feel/shaders/void_core.gdshader` (prewarmed in `VfxPrewarm`). Wired to Veyrath (`shadow.tres`) on **`E`** (`spell_3`) via `VortexEffect` (`vfx_id = &"void_vortex"`) so the player can test it live.

```gdscript
VoidVortex.spawn(parent, center, radius = 3.2, duration = 3.0,
    primary = Color(0.56, 0.14, 1.0), highlight = Color(0.94, 0.22, 0.92),
    core_ink = Color(0.03, 0.01, 0.08)) -> VoidVortex
```

- Procedural cupped/tapered `ArrayMesh` spiral ribbons (5 inner rings, 3 counter-rotating ink shadow ribbons, 6 asymmetrical outer spiral arms, 4 thin wisps) with cel-band energy shader + periodic vertex flutter.
- Abyssal singularity core sphere (`void_core.gdshader`) with animated violet-magenta Fresnel event horizon + dark radial halo quad.
- Orbiting `GPUParticles3D` shards (capped at 32), floor `GroundLightning.spawn_disc()`, and one shadowless pulsing `OmniLight3D`.
- Visually verified in Forward+ (`tools/showcase.tscn`, `shadow_8_void_vortex.png`) and covered by the 30/30 smoke test.

The cinematic PNG sequence (Pipeline A) can be used directly on the title screen and in
cut-ins as an animated texture, after a memory check: 180 frames at 4K is large, so
consider 1080p or a flipbook via `tools/mp4_to_flipbook.py`.
