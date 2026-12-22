# Shadow Wolf: technical report (`shadow_wolf`)

> UE5 production follows [the migration plan](../unreal.md). Preserve the design and use Godot details only for parity.

**Status:**
- Stage 1 was approved on 2026-12-20 (DEC-0007).
- Stage 2 (SW-2) is cleared for Stage 3 (section 10). The user chose to finish the body now and redo the face in Stage 3.

The Shadow Wolf is what shadow's Q, Shadow Soldiers, summons (two of them) when no
enemy fell nearby (`SummonEffect.fallback`, `soldier_wolf` in
`game/champions/shadow/shadow.tres`). Today it's a grey box
(`SummonedAlly._build_four_legged`).

| Source | File |
|---|---|
| Main picture (Stitch R-8), front, back, side, top | `art/characters/shadow_wolf/reference/stitch_shadow_wolf_turnaround.png` |
| Sheet text | `art/reference/stitch/stitch_shadow_wolf_turnaround.html` |
| Crops (made in SW-1) | `art/characters/shadow_wolf/reference/crops/` `front`, `back`, `side`, `top`, `head_front` (2x), `head_side` (2x) `.png` |
| Scripts | `art/characters/shadow_wolf/scripts/01_reference_crops.py`, `02_palette_sample.py` |

The sheet's title and labels use borrowed words (board item N-3). Files, code and
docs use only `shadow_wolf` and "Shadow Wolf".

## 1. What the picture shows

**Overall:** a lean, long-legged wolf in a snarling stance. It has a deep chest, a
tucked belly and narrow hindquarters (the back view's "narrow hindquarter
silhouette"). The head is carried low and forward, at about withers height.
Proportions measured on the side crop, in multiples of the withers (shoulder)
height:

| Measure | x withers |
|---|---|
| Chest front to rump | about 1.1 |
| Nose to rump | about 1.5 |
| Top of the head (ears) | about 1.3 |
| Top of the pauldrons | about 1.15 |
| Pauldron span, front view | about 1.0 |
| Top of the flame mane | about 1.8 |

| Part | What the picture shows |
|---|---|
| Head | Wedge-shaped with a long muzzle and a heavy brow. Big pointed ears: upright in the front view, laid back in the side view. Shaggy cheek ruffs and a dark nose. The snarl pulls the lips back from a half-open mouth, showing upper and lower teeth with long fangs |
| Eyes | Slanted, solid glowing cyan-teal, no visible pupil |
| Face lines | Jagged, branching glowing teal lines: from each eye up over the brow towards the base of the ear, and down the side of the muzzle towards the corner of the mouth. The gum line glows too |
| Neck and chest | A thick shaggy ruff, with a tufted V-shaped bib hanging on the chest (front view). On top, the fur runs into the flame mane |
| Body | Obsidian-black, shaggy and jagged fur locks along the back and belly, a lean ribcage, a tucked waist |
| Legs and paws | Digitigrade: it stands on its toes, with a raised wrist and hock. Thick straight forelegs and an angled hock on the hind legs. Big paws with 4 visible toes and long dark hooked claws, splayed in the front view. Jagged fur fringes run down the back of the hocks and the outside of the hind legs (back view) |
| Shoulder plates (L, R) | Large rounded plates over the shoulder and upper foreleg, made of three overlapping lames with raised rims. Jagged spikes on the top and outer edge flare outwards in the front view; the back view shows a toothed rear edge. Dark steel with cool blue-violet highlights |
| Foreleg gauntlets (L, R) | A plated sleeve from below the elbow to the wrist, in 2 to 3 segments, with spikes and fins pointing back and out along the rear edge |
| Flame mane | Tongues of dark-violet to bright-violet flame. It rises from the top of the head, the neck and the shoulders, then streams back over the spine to above the hips, with curling tips. Teal wisps curl at its edges; loose violet embers float above it. From the top it's the main mass between the pauldrons |
| Tail | The views disagree (section 8). Side: a dark, shaggy fur tail streaming back roughly level, with a teal wisp. Top: a long, flame-shaped violet-black tail with a teal streak. Back: no tail visible |
| Other glow | A teal flame streak on the hind haunch (side view) and teal flecks on the tail (top view) |
| Not on the picture | No armour on the head, body or hind legs; no straps or harness holding the plates |

**Measured palette** (`02_palette_sample.py`, median / bright values):

| Group | Median | Bright |
|---|---|---|
| Body fur | `#191928` | `#242536` |
| Flame | `#342253` | `#784FAE` |
| Teal glow | `#4D99A0` | `#77E7E9` |
| Armour steel | `#51536B` | `#696D88` |

These fit the shadow palette in art-direction.md (Obsidian, Void Violet, Shadow
Teal).

**Size (proposal, the picture gives no scale):** **withers 0.85 m.** That gives
the head top about 1.1 m, nose to rump about 1.25 m, a fur tail of about +0.35 m,
a pauldron span of about 0.85 m and a flame top of about 1.5 m. Next to shadow
(1.8 m), the withers reach his hip and the head his lower chest, and the flames
reach his shoulder. That's a dire-wolf scale, so it reads at about 70 px long
from the game camera. Today's grey box uses 0.8 m (`body_height`).
Alternatives: 0.75 m (closer to a real wolf, less clutter with two of them) or
0.95 m (more presence).

## 2. Mesh or effect

| Part | Who | How |
|---|---|---|
| Body, head, ears, ruff, fur fringes, paws, claws, tail fur core, mouth inside | Blender Artist | One skinned mesh. Jagged fur is modelled as silhouette-breaking spiky fringes, not hair particles |
| Eyes, teeth and fangs | Blender Artist | Separate objects with a flat emissive teal material |
| Face lines, gum glow, haunch streak | Blender Artist | Painted into the body's emission mask |
| Pauldrons, gauntlets | Blender Artist | Separate rigid objects |
| Flame mane and tail: geometry | Blender Artist | Layered flame-shaped cards (about 30 on the mane, 10 on the tail), crossed so they read from above and from the side. Skinned to the neck, spine and tail bones. UVs and vertex colours laid out for a shader |
| Flame mane and tail: look and motion | **VFX Artist** | The flame shader on those cards (below) |
| Loose embers, teal wisps, animated eye pulse | **VFX Artist** | Particles on `socket_mane` and `socket_tail`, eye glow on `socket_eye_L/R`. The sheet itself suggests a "`GPUParticles3D` mane trail + emissive eye/fang mask" |
| Bite trail and impact, the sheet's "shadow-corrosion bleed", rise and leave portal (`shadow_portal`, already exists) | **VFX Artist** | On `socket_mouth`, and on the target |

**What the flame shader needs (VFX Artist):**
- UV v runs 0 at the root to 1 at the tip, and u runs across the card.
- Vertex colour R is the sway weight (0 at the root), G a random phase per card.
- One 512² RGBA flame atlas from me: four flame silhouettes in alpha, with a root-to-tip gradient.
- Scrolling noise distortion and an alpha-cut edge.
- Colour from `#342253` at the root to `#784FAE`, with a teal fringe.
- Vertex sway from R and G, double-sided, unshaded or emissive, and **no inverted-hull outline** on the cards.

**Systems Engineer handoff (blocking for Stage 6, not for this gate):**
- `SummonedAlly._dress_as_shade()` puts one silhouette material on every mesh as `material_override`. That would erase the wolf's textures, its glow and the flame shader. A designed model needs a way to keep its own materials, for example a flag on `SummonData`.
- The same function also adds glow spheres on `socket_eye_L/R`. The modelled eyes already glow, so the spheres can be skipped or kept as a bloom accent.

## 3. Budget

Measured from the exported `.glb` files:

| Model | Triangles | Bones | Materials |
|---|---:|---:|---:|
| Revenant (enemy) | 2,598 | 20 | 6 |
| Wraith (enemy) | 2,932 | 20 | 6 |
| Juggernaut (enemy) | 5,192 | 20 | 8 |
| Hollow Sovereign (boss) | 13,764 | 34 | 11 |
| Shadow (champion) | 20,740 | 55 | 11 |

**Proposal: target 6,000 triangles, cap 8,000.** Up to two wolves sit on screen
with a pack of enemies, which makes 12k to 16k for the pair, less than one
champion. A wolf gets no select-screen close-up. It is a little above the
juggernaut because a quadruped with a mane and flame cards has more silhouette to
carry, and the flame mass is what reads from the camera. Godot's automatic levels
of detail reduce it further at distance.

| Part | Triangles |
|---|---:|
| Body incl. head, ears, ruff, fringes, claws, tail core, mouth | 3,700 |
| Eyes | 100 |
| Teeth and fangs | 300 |
| Pauldrons (2 x 350) | 700 |
| Gauntlets (2 x 250) | 500 |
| Flame cards, mane and tail (about 40 cards, subdivided for sway) | 700 |
| **Total** | **6,000** |

## 4. Separate meshes and materials

| Object | Collection | Material |
|---|---|---|
| `shadow_wolf_body` | BODY | `M_shadow_wolf_body` |
| `shadow_wolf_eyes` | HEAD | `M_shadow_wolf_emissive` |
| `shadow_wolf_teeth` | HEAD | `M_shadow_wolf_emissive` |
| `shadow_wolf_pauldron_L`, `_R` | ARMOUR | `M_shadow_wolf_body` |
| `shadow_wolf_gauntlet_L`, `_R` | ARMOUR | `M_shadow_wolf_body` |
| `shadow_wolf_mane_flame`, `shadow_wolf_tail_flame` | ACCESSORIES | `M_shadow_wolf_flame` |

**3 materials:**

| Material | Textures |
|---|---|
| `M_shadow_wolf_body` (fur and armour share one atlas, so the armour adds no draw call) | 1024² albedo; 512² emission mask (face lines, gum line, haunch streak) |
| `M_shadow_wolf_emissive` | None: flat teal `#77E7E9`, emission strength set in Godot |
| `M_shadow_wolf_flame` | 512² RGBA flame atlas. In Godot, the VFX Artist's shader replaces it |

That makes 3 draw calls per wolf, plus 2 for the outline (not on the flame), and
the textures are shared by both wolves. 1024² is enough at about 70 px in play.

## 5. Rig

Godot has no quadruped profile, so these clips are made for this skeleton and
are not retargeted. Names follow the style of the humanoid rigs (PascalCase,
`Left`/`Right` prefixes). It faces −Y in Blender, with the origin on the floor at
the centre of the four paws.

| Group | Bones (parent first) |
|---|---|
| Root | `Root` (floor, not exported as a deform bone) |
| Spine | `Hips`, `Spine`, `Spine1`, `Chest`, `Neck`, `Neck1`, `Head`, `Jaw`, `LeftEar`, `RightEar` |
| Front legs (x2) | `LeftShoulder` (shoulder blade), `LeftFrontUpperLeg`, `LeftFrontLowerLeg`, `LeftFrontFoot`, `LeftFrontToes` |
| Hind legs (x2) | `LeftHindUpperLeg`, `LeftHindLowerLeg`, `LeftHindFoot`, `LeftHindToes` |
| Tail | `Tail1` to `Tail5` (fur core and tail flame cards) |
| Mane | `Mane1` to `Mane3` from `Neck1` and `Chest` (lag and sway of the big flame mass) |

That is 36 deforming bones. The pauldrons are rigid on `LeftShoulder`/`RightShoulder`
and `*FrontUpperLeg`, the gauntlets on `*FrontLowerLeg`. At most 4 bones per
vertex. The leg IK controls stay in Blender and are not exported.

| Socket | Parent | Place and use |
|---|---|---|
| `socket_eye_L`, `socket_eye_R` | Head | On the eyes. The game already looks for them (shade eyes, VFX eye glow) |
| `socket_mouth` | Head | Between the fangs, pointing forward. Bite trail, impact, corrosion |
| `socket_mane` | Neck1 | Root of the flame mane. Embers, wisps |
| `socket_tail` | Tail1 | Root of the tail flame. Embers |
| `socket_chest` | Chest | Centre of the body. Hit flashes, auras |

That's 6 sockets, so 43 exported bones in all, inside the guidance in
asset-pipeline.md.

## 6. Clips

How the game plays clips today (`core/enemies/enemy.gd`):
- It plays `idle` and `run` by speed, with a 0.14 s crossfade.
- It plays `attack` once, at the moment the hit is dealt (after the windup state). Names must be exactly these.
- The rise and the leave are tweens that move the whole model up through the floor and down again (`SummonedAlly`, 0.12 + 0.55 s). No clip is played for them yet.

| Clip | Loop | Length (30 fps) | Contact | Notes |
|---|---|---|---|---|
| `idle` | yes | 60 f (2.0 s) | none | Head low, breathing, snarl twitch, ear flicks, tail sway |
| `run` | yes | 12 f (0.4 s) | none | Gallop in place, sized for `move_speed` 7.5 m/s (stride about 3 m) |
| `attack` | no | 18 f (0.6 s) | frame 8 (0.27 s) | Bite lunge: draw back, jaws snap, recover. Needs Systems to start it at the windup (option B). Option A, no code change: it starts at the hit and snaps on frame 2 |
| `rise` | no | 21 f (0.7 s) | none | Crouched, then rears up and snarls, matching the 0.67 s rise tween. Systems has to play it at spawn |
| `leap` (optional) | no | 18 f (0.6 s) | landing frame | The sheet's "flanking leaps". No gameplay uses it yet, so it's built only if asked for |

- No death clip: summons sink away.
- Loops: set in the Godot import (`idle`, `run`). The existing enemy `.glb.import` files set none, and `enemy.gd` restarts a finished clip, which can hitch.

## 7. Export target

- `assets/characters/shadow_wolf/shadow_wolf.glb`, with its textures in `assets/characters/shadow_wolf/textures/`.
- The wrapper `assets/characters/shadow_wolf/shadow_wolf_model.tscn`: `BoneAttachment3D` sockets, the toon material with outline on body and armour, and the flame slot left for the VFX shader.
- The Systems Engineer then sets `soldier_wolf.model_scene` to the wrapper (`model_yaw_degrees` 180, `body_height` 0.85).
- Export settings as in asset-pipeline.md section 10.

## 8. Missing from Stitch

1. **Scale:** the sheet has none. Proposal in section 1 (0.85 m withers).
2. **Tail:** the views disagree (side: fur; top: flame; back: none). Proposal: a fur core with flame cards along it, which matches the side and top views.
3. **Hind-leg fringes** (back view): fur or armour? Proposal: fur, since the side view shows no hind armour.
4. **How the plates stay on:** no straps or harness are shown. Proposal: none, the plates sit on the fur.
5. **Underside, belly and inside of the mouth:** there's no bottom view. Proposal: plain dark fur and a dark mouth with the glowing gum line seen in the front view.
6. **Motion:** there's no reference for idle, run, bite, rise or leap. The sheet shows only a neutral stance.
7. **Gameplay words on the sheet** that the game doesn't have: "flanking leaps" and a "shadow-corrosion bleed on bite combos". The wolf has only "Shadow Bite" in `shadow.tres`. That's for the Director; the art is unaffected apart from the optional `leap` clip.
8. The sheet's online in-game picture hasn't been pulled. Not needed for this plan.

## 9. Stage 1 decisions recorded in DEC-0007

1. **Size:** withers 0.85 m (or 0.75 or 0.95 m).
2. **Budget:** target 6,000 and cap 8,000 triangles, 3 materials, textures 1024² + 512² + 512², 43 bones.
3. **Mesh or effect split:** flame mane and tail as mesh cards with a VFX shader; embers and wisps as particles; face lines in the emission mask.
4. **The proposals in section 8, items 2 to 5:** tail, hind fringes, no straps, underside.
5. **Clips:** `idle`, `run`, `attack`, `rise`, with `leap` optional. Systems would need to play `rise` and keep the wolf's own materials (section 2).

**Modelling route for Stage 2:**
- A low-poly box-modelled quadruped body, with the head shaped from a primitive.
- Fur fringes as extruded spikes, armour as hard-surface pieces.

The risks are the snarling head by script (the hardest part), the gallop by
script (feet sliding) and the flame cards reading from above. If the head falls
short at Stage 2, the DEC-0003 fallback (AI image-to-3D base mesh) is a new
decision for the user.

## 10. Stage 2: base model (SW-2)

**Status:** Stage 2 cleared under DEC-0009.

**The user's choice on the head** (2026-12-20, option 3 of the head check): finish the body now and redo the face in Stage 3. The head is a rough block for now.

- **Latest file:** `art/characters/shadow_wolf/blender/shadow_wolf_v010.blend`.
- **Setup:** metres, faces −Y, origin on the floor at the centre of the four paws, collections as in asset-pipeline.md.
- **Version log:** `blender/version_log.txt`.

| Step | Script | Versions | What |
|---|---|---|---|
| 03 | `scripts/03_body.py` | v001, v002 | Scene setup and the first lofted body. v002 corrected the thigh, hock, rump and foreleg from the side overlay |
| 04 | `scripts/04_head.py` | v003 to v005 | Head block: skull, muzzle, open jaw, cheeks, ears, brows, snarl folds, nose; eyes, mouth interior, teeth. v004 was the fix round, v005 moved the brows off the eyes |
| 05 | `scripts/05_body_refine.py` | v006 | Body rebuilt: legs shaped like a wolf's (muscular upper arm, elbow point, forearm tapering to a narrow wrist, angled pastern; big thigh, calf, hock point, thin metatarsus), paws with four toes, chest narrowed into the ruff. Teeth cut from 1,000 to 140 triangles |
| 06 | `scripts/06_fur_claws.py` | v007 | `shadow_wolf_fur`: the neck ruff, a spiky collar from behind the head to the shoulders, wrapping under the throat into the chest bib (down to about 0.38 m, as on the sheet); cheek, bib, belly, elbow, thigh, gaskin, hock, croup and tail-end tufts. `shadow_wolf_claws`: 16 hooked claws |
| 07 | `scripts/07_armour.py` | v008 | `shadow_wolf_pauldron_L/R`: three overlapping lames with jagged lower edges, 0.70 m across, six spikes each. `shadow_wolf_gauntlet_L/R`: three flared cuffs from below the elbow to the wrist, spikes along the back edge and at the outer top. The sheet shows no back or neck plate, so none is built |
| 08 | `scripts/08_flames.py` | v009, v010 | `shadow_wolf_mane_flame` (15 cards), `shadow_wolf_tail_flame` (5 cards). v009's narrow blades read as quills. v010 (fix round) uses wide, wavy flame-tongue ribbons that rise, sweep back and flick up, crossed to face the side, the front and the top |
| | `scripts/wolf_lib.py`, `scripts/wolf_previews.py` | | Shared shapes and positions; clay previews, comparisons beside the crops, overlays, game camera with shadow's model (read only) |

**Counts, v010** (stored triangles; `art/scripts/report.py`, full table in `previews/stage2_v010_counts.txt`):

| Part | Objects | Triangles |
|---|---|---:|
| Body (torso, neck, legs, paws with toes, tail core) | `shadow_wolf_body` | 2,068 |
| Head block (face redone in Stage 3) | `shadow_wolf_head` | 1,544 |
| Fur (ruff, bib, fringes, tufts) | `shadow_wolf_fur` | 778 |
| Claws | `shadow_wolf_claws` | 144 |
| Eyes | `shadow_wolf_eyes` | 200 |
| Teeth and fangs | `shadow_wolf_teeth` | 140 |
| Mouth interior | `shadow_wolf_mouth` | 100 |
| Shoulder plates | `shadow_wolf_pauldron_L`, `_R` | 720 (360 each) |
| Gauntlets | `shadow_wolf_gauntlet_L`, `_R` | 496 (248 each) |
| Flame cards, mane | `shadow_wolf_mane_flame` | 330 |
| Flame cards, tail | `shadow_wolf_tail_flame` | 110 |
| **Total** | | **6,630** |

- The total is under the 8,000 cap and about 630 over the 6,000 target.
- Stage 3 brings it to about the target:
  - flame cards become single sheets (−220);
  - the fused head is about 1,100 instead of 1,544;
  - the eyes get lighter (−100).
- Body, head and mouth carry a subdivision modifier (level 1) for the previews only (19,070 triangles evaluated). The stored mesh is what gets exported; the modifier is removed in Stage 3.
- No materials, textures or bones yet. Preview colours only: violet flames, cyan eyes and teeth.

**What matches the reference** (`previews/stage2_v010_overlay_*.png`):
- **Side:** withers 0.85 m, the back and belly line, legs and hocks, the shoulder plates and gauntlets in place, and the flame envelope (tallest tips about 1.5 m over the hips).
- **Front:** the plates' 0.70 m span and height, gauntlet columns, the chest bib's V and point, and a central flame above the head (about 1.56 m) with tongues to both sides.
- **Top:** the plates, the flame mass over the neck and shoulders, and the tail plume.
- **Game camera** (`previews/stage2_v010_game.png`, real size `_game_x4.png`): about two thirds of shadow's on-screen height. The violet flame crown over a dark armoured body is the main read.

**Face plan for Stage 3** (the user's choice, my option 1):
- Rebuild the head as one fused surface: voxel-remesh the skull, muzzle, jaw, cheeks and brows into one mesh, smooth it, and reproject it.
- Then cut in eye sockets that hold the eyes, a heavy brow shelf over them, a deeper and more angular muzzle, and snarl wrinkles along the muzzle and nose bridge. Keep the open jaw as part of the same surface, hinged for the bite.
- Retopologise to about 1,100 triangles, with loops round the eyes and mouth for the jaw bone.
- Merge it with `shadow_wolf_body`, together with the fur, claws and mouth interior, into one body mesh (as planned in section 4).

**Changed from the plan:**
- The pauldron span is 0.70 m, measured on the front crop (section 1 estimated 0.85 m).
- The front legs stand wide, at ±0.20 m.
- In Stage 2 these are separate objects, for review: head, fur, claws and mouth interior. They merge into `shadow_wolf_body` in Stage 3.
- Stage 2 flame cards are two sheets 3 mm apart, so they show from both sides in the clay previews. Stage 3 makes them single sheets with the shader layout.

**Known weaknesses (Stage 3 work):**
- The face (above).
- The gauntlets are plain flared cuffs; they need segment detail and fins.
- The plates are faceted and need rims.
- The fur tufts are stiff cones.
- The legs read slender from the rear.
- The flame cards are angular. Their softness and motion come from the VFX shader.

**Previews** (`art/characters/shadow_wolf/previews/`):
- `stage2_v010_vs_side|front|rear|top.png`: crop beside the model, same scale.
- `stage2_v010_overlay_*.png`: the model over the crop.
- `stage2_v010_side|front|rear|top|tq.png`
- `stage2_v010_game.png` and `stage2_v010_game_x4.png`: game camera beside shadow (his rest T-pose).
- `wip/`: earlier steps and the head close-ups.

**Limits of the comparisons:**
- The drawing's top view is longer through the torso than its side view; its crop is aligned at the mid-body.
- The darker patches on the flatter flame cards in the top and rear views are their undersides, seen from below. That is shading, not broken geometry.
