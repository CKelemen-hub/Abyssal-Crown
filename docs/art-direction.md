# Art direction

> UE5 production follows [the migration plan](unreal.md). Preserve the design and use Godot details only for parity.

Record changes under the standing authorization in workflow.md section 6.

## Style

**Painterly 3D dark fantasy with anime influences.**

- Stylised anime anatomy, distinctive silhouettes, expressive eyes.
- Layered clothing, segmented armour, accessories with visible craft.
- Painterly, hand-made-looking colour on surfaces; never photoreal.
- Dramatic light, deep shadows, rich but controlled palettes.
- Magic glows; ordinary materials don't. Emission is reserved for the
  supernatural.

Avoid: photorealism, noisy micro-detail that turns to mush at game distance,
pure black (use ink `#090B10`), and anything that copies an existing character.

## Seen from two distances

| View | Camera | What the player sees | So, priorities |
|---|---|---|---|
| **Gameplay** | Top-down, about 17 m away, looking 55° down, 40° field of view | A champion about 100 to 150 px tall in a 900 px high window; faces are a few pixels | Silhouette, big colour blocks, glowing accents, readable weapon and pose |
| **Select screen and close-ups** | Front three-quarter, character fills most of a card (about 500 to 700 px tall) | Face, eyes, armour detail, materials | Face and eye quality, armour craft, material detail |

Modelling detail goes where it pays off: strong shapes for gameplay, a fine face
and armour for the close-up. Godot can drop detail at distance (levels of
detail), so one model serves both.

## Shading (one look for every character and enemy)

- **Toon shader** (`core/feel/shaders/toon.gdshader`): three light bands, a
  coloured rim light, emission for glowing parts.
- **Outline:** inverted hull in ink `#090B10`, about 3 cm thick.
- Textures carry colour and painted detail. No baked lighting, no
  metal/roughness maps (the toon shader doesn't use them). Glowing areas come
  from an emission mask.
- Blender materials are for previews; in Godot every model uses the toon shader.

## Palettes

**Shadow champion:** base black and charcoal (Obsidian `#0B0E15`), secondary
deep purple and violet (Void Violet `#7C3AED`), accents cyan and teal (Shadow
Teal `#14B8A6`), crimson used sparingly (Blood Crimson `#E11D48`: blood
abilities, one eye).

**Storm champion:** base black, charcoal and dark blue (Storm Slate `#1E293B`),
secondary silver and muted bronze or gold (Antique Gold `#F59E0B`, muted),
accents bright cyan and electric blue (Turquoise Wind `#22D3EE`, Electric Blue
`#3B82F6`), emissive turquoise for supernatural energy.

**Environment (the blossom pond, the starter room today):** deep teal-green
stone and moss, near-black silhouettes, a softly glowing pink blossom tree,
cyan and violet lanterns, cool moonlight from behind, mist and rain. Reference:
the user's earlier concept picture, removed from the project in the R-5 pull
(still in Git history); Stitch has no map screens yet.

## Effect colour language

| Element | Colours | Seen in |
|---|---|---|
| Shadow and void | Teal edges on black, violet cores | Void Flicker, Shadow Bolt, marks |
| Blood | Crimson, pink-white hot centre | Crimson Pact |
| Wind | Cyan and white, translucent | Gale Step, Spiral Tempest |
| Lightning | Electric blue, white-hot arcs | Vortex, Dragon's Roar |
| UI accents | Teal `#4FDBC8` (shadow), cyan `#5DE6FF` (storm), soft crimson `#FFB3B6` (danger) | Select screen, HUD |

## Models and effects are separate

Models hold the body, face, eyes, hair, clothing, armour, weapons and accessories,
with simple emissive slots where magic sits (eyes, emblem, blade edges). Auras,
energy, lightning, wind, dragon-shaped projections, trails and particles are VFX
made in Godot and attached to the model's attachment points. Details:
[asset-pipeline.md](asset-pipeline.md).

## UI

The Abyssal Crown design system: obsidian surfaces (`#0B0E15`, `#10131A`,
`#191B23`), hairline borders (`#3C4947`), text `#E0E2EC` and `#BBCAC6`, fonts
Crimson Pro (titles), Commissioner (text), Source Code Pro (labels and numbers).
Tokens live in `game/ui/ui_theme.gd`.
