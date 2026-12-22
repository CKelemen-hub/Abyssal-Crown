# Master Asset Library (`assets/`, `Vefects/`, `art/`)

> UE5 production follows [the migration plan](unreal.md). Preserve the design and use Godot details only for parity.

One index of every 3D model, 4K PBR texture pack, Godot VFX pack, Blendkit effect, Blender source kit, and audio pack available in the project so every agent can combine them cleanly when building abilities, enemies, bosses, and rooms.

---

## 1. Godot-Native VFX Packs (`res://Vefects/`)

| Pack | Folder | Key Prefabs / Uses |
|---|---|---|
| **Zap VFX** | `Vefects/Zap VFX/` | `VFX/Zap/Particles/VFX_Zap_02_Blue.tscn` (wired into `SpiritBeam` Q & `TempestDragon` R) |
| **Wind VFX** | `Vefects/Wind VFX/` | `VFX/Particles/VFX_Wind_Flows_02_Fast.tscn` (wired into `SpiritBeam` Q, `TempestDragon` R, `WindCyclone` Space) |
| **Free Blood VFX** | `Vefects/Free Blood VFX/` | `VFX/Particles/Once/VFX_Splat_01_Floor_Rot_Once.tscn` (wired into `SigilPulse` RMB *Blood Sacrifice*) |
| **Easy Impact Frames** | `Vefects/Easy Impact Frames/` | `VFX/Extra/Particles/VFX_Extra_Eye_Candy_01.tscn` (wired into `DimensionSlash.shatter()` R) |
| **Candle VFX** | `Vefects/Candle VFX/` | `Flames/Particles/VFX_Candle_Flame_01.tscn` (wired into Hollow Abyss `soul_lantern` props) |
| **Free Fire VFX** | `Vefects/Free Fire VFX/` | Stylized fire shaders, particles & audio (braziers, Soul-Flame Revenant) |
| **Trails VFX** | `Vefects/Trails VFX/` | Weapon/projectile trail prefabs & masks |
| **Tentacles VFX** | `Vefects/Tentacles VFX/` | Void tentacle particles & shaders (Hollow Abyss / Yamata no Orochi) |

---

## 2. 3D VFX & Cosmic Models (`res://assets/models/vfx/`)

| File | Source | Wired Into |
|---|---|---|
| `storm_dragon_head.glb` | CC0 800k → 14k tris + 4K blue dragon scales | `SpiritBeam` (Susanoo `Q`) |
| `storm_dragon_coiled.glb` | Custom sculpted + 4K armored dragon scales | `TempestDragon` (Susanoo `R`) |
| `lightning_arrow.glb` | Blendkit (baked `.webp` lightning textures) | `Projectile`, `SpiritBeam`, `TempestDragon`, `StormSphere` |
| `fiery_reentry_trail_animated.glb` | Blendkit | Fast `Projectile` (`speed >= 20`) |
| `5th_dimension_wormhole_animated.glb` | Blendkit | `DimensionalRift` (Veyrath `R`) |
| `black_hole.glb` | Blendkit | `ShadowPortal` (`Q` & enemy spawns) |
| `black_hole_feeding.glb` | Blendkit | `VortexDome` |
| `force_field_animated.glb` | Blendkit | `StormSphere` (`RMB`) |
| `lava_asteroid.glb` | Blendkit | Available for boss/meteor VFX |

---

## 3. 3D Creatures, Characters & Weapons

### Game-Ready Decimated CC0 Creatures (`res://assets/models/creatures/`, ~15k tris each, 1024px PBR)
- `crystal_dragon.glb` (4.2 m) · `frost_giant.glb` (3.6 m) · `stone_gargoyle.glb` (2.4 m) · `cerberus.glb` (2.0 m) · `chimera.glb` (2.4 m) · `phoenix.glb` (2.6 m) · `cockatrice.glb` (1.8 m) · `magma_elemental.glb` (2.8 m) · `minotaur.glb` (2.8 m) · `ogre.glb` (2.7 m) · `basilisk.glb` (1.9 m)

### Weapons (`res://assets/models/weapons/`)
- `fantasy_sword.glb` (6k tris, 1.4 m, hilt-centered)

### CinderGate Dark-Fantasy Sample Creatures (`res://assets/characters/cindergate/`)
- `sol_brute.glb` (Stone Wolf, 5,498 tris) · `volant_corbeau.glb` (Raven, 3,998 tris) · `volant_lanterne.glb` (Lantern Spirit, 3,998 tris)

### Rigged Characters & Mobs (`res://assets/characters/`)
- Champions: `shadow/shadow.glb` + `katana.glb`, `storm/storm.glb` + `spirit.glb`
- Hollow Abyss: `abyss_juggernaut/juggernaut.glb`, `abyss_revenant/revenant.glb`, `abyss_wraith/wraith.glb`, `sovereign/sovereign.glb`
- Frozen Alps (Gobkit CC0): `alps_berserker/berserker.glb`, `alps_archer/archer.glb`, `alps_relic_caller/relic_caller.glb`, `alps_matriarch/matriarch.glb`

### Environment Props (`res://assets/models/hollow_abyss/`)
- All 15 Hollow Abyss `E-2` props + `stone_pillar_broken.glb` (box-projected PBR textured)

---

## 4. 4K PBR Texture Packs & VFX Textures

- **VFX Textures (`assets/vfx/textures/`):**
  - `armored_dragon_scales/` (albedo, normal-ogl, roughness, metallic, ao, height) — wired into Storm Dragons & `dragon_statue.glb`
  - `python_snake_skin/` (4K diffuse, normal, roughness, ao, displacement, metalness)
  - `starry_nebula/starry_nebula_albedo.png` (2K baked from Blendkit *Starry Nebula Velvet Material*) — wired into `fracture.gdshader`, `DimensionalRift`, `DimensionSlash`
- **Environment PBR (`assets/environment/pbr/`):**
  - `blossom_pond/` (`grass`, `stone`, `forest_moss/` 4K, `dry_grass/` 4K)
  - `hollow_abyss/` (`dark_rock`, `rock_wall`)
  - `frozen_alps/` (`ice`, `snow`)
- **Character PBR (`assets/characters/pbr/`):**
  - `natural_leather/` (4K), `linen_slub/` (4K), `wool_knit/` (4K)

---

## 5. Audio (`res://assets/audio/`)
- **Boss Battle Music Pack Vol. 2 (`assets/audio/music/boss_pack/`):** 42 `.ogg` files — 8 full tracks (`1_abyssal_tyrant.ogg` … `8_bloodbound_fight.ogg`), 8 seamless `loops/`, and 26 `phases/` intro/loop stems.

---

## 6. Blender Source Kits (`art/` — ignored by Godot via `art/.gdignore`)
- `art/sources/fantasy_forge/` — 144 `.blend` FantasyForge architectural/prop source files
- `art/models/cc0_raw/` — raw 800k-tri CC0 `.glb` sculpts + `batch_decimate_cc0.py` + `process_dragon_head_q.py`
- `art/vfx/blendkit/` — raw `.blend` shader graphs for all Blendkit VFX (`animated_super_explosion.blend`, `starry_nebula_velvet.blend`, `force_field_animated.blend`, etc.)
- `addons/blendkit/` — Blendkit Godot 0.7.2 editor plugin enabled in `project.godot`
