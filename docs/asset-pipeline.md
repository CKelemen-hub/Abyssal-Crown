# Asset pipeline · Blender and Fab to UE5

Use the [UE5 import and staging guide](unreal.md). Keep source art and
reference renders in art/. Export rigged characters and animation with an
identified skeleton and validated bind pose. Verify orientation, centimetres,
root motion, sockets, material slots and physics in Unreal before replacing
any asset. Import color as sRGB and masks as linear. Check normal green
channel direction for OpenGL source maps. Build reusable master materials
and instances. Keep third-party license and provenance records.

## Historical Godot reference

The following material preserves the 389bc1c handoff. Its engine commands, assignments and path rules are retired for production.

How characters (and later props) go from concept art to a model in the game.
Settled by [DEC-0003](decisions/0003-character-modelling-approach.md). Points
marked *confirm in S-06* get checked in the first real export and then fixed
here.

## 1. Folders

Godot imports everything inside the project except folders containing a
`.gdignore` file. Blender sources, references and previews must not be imported,
so they live in `art/`; only the exports go to `assets/`.

```
art/                         (has .gdignore: Godot skips it)
  scripts/                   shared Blender scripts: previews, reports, export
  characters/
    shadow/
      reference/             concept art and analysis sketches
      blender/               shadow_v001.blend, shadow_v002.blend, … and approved copies
      scripts/               this character's modelling scripts, one per step
      models/                intermediate or imported meshes
      textures/              texture sources (painted, baked, layered)
      materials/             palette swatches and material notes
      rig/                   rig scripts and deformation test renders
      animations/            animation sources
      previews/              review renders
    storm/                   same layout, later
assets/
  characters/
    shadow/                  shadow.glb, textures/*.png, shadow_model.tscn
```

**Mapped from the Blender Artist brief:** `Characters/<Name>/{Blender, Models,
Textures, Materials, Rig, Animations, Previews}` becomes
`art/characters/<id>/{blender, models, textures, materials, rig, animations,
previews}`, and `Exports/` becomes `assets/characters/<id>/`. Folder names use
the code ids (`shadow`, `storm`), lowercase, never borrowed names.
`reference/` and `scripts/` are added.

## 2. Versions

- Every saved step makes a new file: `shadow_v001.blend`, `shadow_v002.blend`, …
- At each approved stage, also save `shadow_stage2_approved.blend` (and so on).
  Approved files are never overwritten or deleted.
- Previews are named after the version they show:
  `previews/stage2_v007_front.png`.
- Turn off Blender's compression and backup files (`.blend1`) in scripts, so the
  folders hold only intentional versions.

## 3. Working in Blender by script

No Blender MCP server is connected, so the Blender Artist works like this:

1. Write a script for **one step** (proportions, head, hair, chest armour, …) in
   `art/characters/<id>/scripts/`, numbered in order: `03_head.py`.
2. Run it with Blender in background mode on the latest version. It saves the
   **next** version and never touches older ones.
3. Render previews (`art/scripts/render_previews.py`) and **look at them**.
4. Fix what's wrong with another small script, re-render, repeat.
5. Report counts (`art/scripts/report.py`).

Never build a whole character with one large script, and never report a step as
done without looking at its previews.

## 4. Inside the .blend

- **Units:** metric, 1 unit = 1 m, unit scale 1.0.
- **Orientation:** Z up, the character faces **−Y** (towards Blender's front
  view), standing on the ground plane, origin at floor level between the feet.
- **Pose:** A-pose (arms about 45° down) for modelling and rigging.
- **Transforms:** applied (scale 1, rotation 0) on every exported object.
- **Collections:** `REF`, `BODY`, `HEAD` (face, eyes, hair), `OUTFIT`, `ARMOUR`,
  `ACCESSORIES`, `WEAPONS`, `SOCKETS`, `RIG`. Only what is exported sits outside
  `REF`.
- **Object names:** `<id>_<part>[_L|_R]`: `shadow_body`, `shadow_hair`,
  `shadow_pauldron_L`, `shadow_chest_emblem`, `shadow_sword`.
- **Material names:** `M_<id>_<slot>`: `M_shadow_skin`, `M_shadow_outfit`,
  `M_shadow_hair`, `M_shadow_emissive`.
- **Separate objects** for parts that move, swap or glow on their own: weapons,
  the chest emblem, hair, big armour pieces, loose cloth.

## 5. Budgets (starting guidance)

The Blender Artist **proposes the real budget for each character in Stage 1**,
based on the concept art and the two camera distances in art-direction.md, and
explains it. Starting guidance:

| Item | Guidance | Why |
|---|---|---|
| Playable champion, full detail | 30k–50k triangles including hair, armour and weapons | Seen up close on the select screen; at most two on screen |
| Same champion in gameplay | Godot's automatic levels of detail reduce it | About 100–150 px tall in play |
| Materials per character | 3–4 (skin and face, outfit and armour atlas, hair, emissive) | Each material is a draw call, doubled by the outline pass |
| Textures | Up to 2048² for main characters, faces and weapons | Close-up quality without waste |
| Bones | about 55 humanoid bones with fingers, plus cloth and hair chains, under about 90 | Animation retargeting plus secondary motion |
| Skin weights | at most 4 bones per vertex | Godot's default |

### Gameplay import limits

Keep high-resolution masters, concept sheets and cinematic sources intact in
`art/`. Apply the following ceilings to the longest edge at Godot import.
Smaller textures keep their original dimensions.

| Use | Texture ceiling | Triangle target at full gameplay detail |
|---|---:|---:|
| Main character | 2048 | 30–50k |
| Spirit companion | 2048 | 15–25k |
| Weapon | 2048 | Included with wielder |
| Standard enemy | 1024 | 5–12k |
| Elite | 1024 by default, 2048 with review | 10–25k |
| Boss | 2048 by default, 4096 for reviewed close-ups | 40–80k |
| Summon | 1024 | 5–10k |
| Tiled environment | 2048 | Profile in the full room |
| Small props and ability effects | 1024 | Profile repeated draws and transparency |

Use fewer triangles where the silhouette permits. With Git LFS populated
and Pillow installed, run `python tools/art_budget.py` from the root.
Use `--apply` to lower oversized imports and audit again. The tool skips
third-party demos, lists raw GLB triangle totals across all meshes including
alternate LODs, and checks Godot LOD generation. Pixel totals exclude
mipmaps and compression. They do not measure resident VRAM.

## 6. Rig

- Humanoid armature with clean hierarchy, named to match **Godot's humanoid
  skeleton profile** (Hips, Spine, Chest, UpperChest, Neck, Head, LeftUpperArm,
  …) or mapped to it at import, so animations can be shared between characters.
- Only deforming bones are exported, plus the socket bones below.
- Extra chains for cloth and coat tails, and hair if needed.
- Deformation tested at shoulders, elbows, wrists, hips and knees, with test
  renders saved in `rig/`. Poses to test: run, attack swings, dodge, jump, cast.

## 7. Attachment points (sockets)

Small non-deforming bones named `socket_*`, parented to the right bone, so VFX,
weapons and gameplay can attach things. In Godot they become `BoneAttachment3D`
markers with the same names.

| Socket | Parent | Used for |
|---|---|---|
| `socket_eye_L`, `socket_eye_R` | Head | Eye glow effects |
| `socket_chest_emblem` | UpperChest | Emblem glow, transformation effects |
| `socket_hand_L`, `socket_hand_R` | Hands, at the grip | Weapons in hand |
| `socket_palm_L`, `socket_palm_R` | Hands, palm centre, pointing out | Casting effects |
| `socket_back` | UpperChest | Sword carried on the back |
| `socket_hip_L`, `socket_hip_R` | Hips | Sheathed side weapons, if the design has them |

Weapons carry their own empties for trails: `trail_base` and `trail_tip`.

## 8. Models and effects

Model it: body, face, eyes, hair, clothing, armour, weapons, accessories, the
chest emblem as its own emissive part, and simple emissive material slots
(eyes, emblem, blade edges).

Make it as VFX in Godot instead (VFX Artist): auras, darkness and void
distortion, energy trails, lightning, wind, dragon-shaped energy, animated eye
glow, particles, explosions and shockwaves, teleport and transform effects.
Companions such as the storm champion's spirit are separate assets, never part
of the champion's mesh.

## 9. Animations

- 30 fps, **in place** (gameplay moves the character, not the animation).
- Names in lowercase snake case, matching the clip list in the character brief:
  `idle`, `run`, `attack_1`, `dash`, `cast_pact`, …
- Looping clips are flagged as loops (name ending `-loop`, or the import setting;
  *confirm in S-06*).
- For every attack, the **contact frame** (when the hit lands) is recorded in
  the technical report, so Systems can match the hit timing in the champion's
  `.tres`.

## 10. Export

- glTF 2.0 binary (`.glb`), +Y up, modifiers applied, deforming and socket bones
  only, animations as actions, no cameras or lights.
- Final textures saved as PNG in `assets/characters/<id>/textures/`, which the
  Godot materials use. *Confirm in S-06* whether textures are also embedded.
- Exported by `art/scripts/export_glb.py`, so every export uses the same
  settings.

## 11. In Godot

- Import settings on the `.glb`: skeleton mapped to the humanoid profile, levels
  of detail on, loop flags as above.
- `assets/characters/<id>/<id>_model.tscn` wraps the import: toon material with
  outline on every surface (textures plus emission mask), `BoneAttachment3D`
  markers for the sockets, and the animation player. It turns the model to
  face **−Z**, the direction the gameplay code uses (glTF from Blender arrives
  facing +Z; *confirm in S-06*).
- The champion's `ChampionData` points to the wrapper scene (task S-07); until
  then the placeholder body is used.

## 12. Checks before a stage is reported

- Previews from front, side, rear, three-quarter and the game camera's angle,
  looked at.
- Counts: triangles per object and total, materials, textures and sizes, bones.
- From Stage 6: Godot import without errors, the model in the screenshot tour,
  smoke test passing.
