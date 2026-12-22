# Shadow champion: technical report

> UE5 production follows [the migration plan](../unreal.md). Preserve the design and use Godot details only for parity.

## C-10 · Live v040

Run Blender in background with `art/characters/shadow/scripts/25_chisel.py`
on the saved v039 source. The script reshapes the face, bevels plates and
paints steel maps and skin color. The exports are shadow040 and katana040.
Use `25_contacts.py` to check 389 integer frames in 12 NLA tracks.
The blade sections cleared body, head, collar, chest armor, mantle and coat.
This excludes guards, inter-plate contacts, procedural blends and subframes.
If changing grips, update both the hand-local arc endpoints in ChampionBody
and the test's socket transform. The drawn katana uses X −80° and Y 90° in
Godot. The Blender test accounts for the additional −90° export rotation.

## S-09 · Historical v039

The six Stitch turnaround views and four weapon designs in
[`reference/`](../../art/characters/shadow/reference/) informed the layered plates,
high collar, torn coat, chest star, hooked daggers and sweeping katana.
[`24_forge.py`](../../art/characters/shadow/scripts/24_forge.py) builds on v038
and saves `art/characters/shadow/blender/shadow_v039.blend`. Exports live under
`assets/characters/shadow/`. The body in `shadow039.glb` has 32,016 triangles
and retains all 55 ordered bones and 14 clips. The separate drawn sword
in `katana039.glb` has 3,168 triangles.

`game/champions/shadow/shadow.tres` selects the body. In
`game/champions/champion_body.gd`, hide the violet `shadow_katana` on
`UpperChest` when showing the crimson blade at `socket_hand_R` (+Y along blade).
Dagger arcs follow `LeftHand` and `RightHand`. Recalculate the bind-pose guard
and tip coordinates there if changing the grip or silhouette.
The [pose survey](../../tools/shadow_survey.gd) samples each clip once.

Written by the Blender Artist. Stage 1 sets the plan. Later stages add measured
counts, bones, sockets and animation clips. The design brief is
[shadow.md](shadow.md); pipeline rules are in
[asset-pipeline.md](../asset-pipeline.md).

| Stage | Status |
|---|---|
| 1 Reference analysis | Approved 2026-12-19 with Option B (DEC-0004). **Design superseded by DEC-0005 (2026-12-19): the model follows the Stitch model picture exactly.** Sections 1.4, 1.12 and the Option B choices are history; the description of the picture in 1.1 (the same design) is what we build. Proportions, budgets, rig and pipeline plans (1.5 to 1.10) still apply |
| 2 Base character | **Approved by the user, 2026-12-19** (`shadow_v012.blend`, kept as `shadow_stage2_approved.blend`; see "Stage 2: base character" below) |
| 3 Detailed modelling | **Done (`shadow_v028.blend`, 20,740 tris, zero modifiers — well under the 31k budget).** 3a face & hair (`shadow_v015.blend`), 3b armour (`shadow_v023.blend`), 3c collar, under-suit, waist/coat, legs/boots, weapons & cleanup (`shadow_v028.blend`). Ready for Stage 4 (UVs, materials & textures) |
| 4 Materials and textures | **Done (`shadow_v031.blend`).** All 31 meshes UV-unwrapped, 11 PBR/painterly materials with separate emissive slots, 14 PNG textures in `art/characters/shadow/textures/`, EEVEE previews rendered & inspected (section "Stage 4" below) |
| 5 Rig | **Done (`shadow_v033.blend`, saved in neutral A-pose).** Godot-compatible humanoid armature `shadow_rig` (55 bones: 44 deforming + `Root` + 10 attachment sockets), all 31 meshes skin-weighted (max 4 weights/vert), deformation-tested in run/slash/dash poses (section "Stage 5" below) |
| 6 Godot export | **Done (`shadow_v034.blend` → `assets/characters/shadow/shadow.glb`, 4.14 MB).** 4 starter NLA clips (`idle`, `run`, `attack`, `dash`), all transforms applied (`none` unapplied), Godot 4.8 headless `--import` verified with zero errors (section "Stage 6" below) |

## Words used in this file

| Word | Meaning |
|---|---|
| Triangle (tri) | The smallest flat piece a 3D surface is made of. The count tells you how heavy a model is to draw |
| LOD (level of detail) | Lighter copies of the model. Godot swaps them in when the model is small on screen |
| Draw call | One "draw this" order to the graphics card. Each mesh part with its own material costs one. The ink outline doubles it |
| Material, texture, UVs | Material: the surface recipe (colour, glow). Texture: an image wrapped onto the model. UVs: the "unfolded" model that says where each pixel of the image goes |
| Emission mask | A black-and-white image that marks which parts glow |
| Rig, bones, skin weights | The invisible skeleton that moves the mesh. Weights say how strongly each bone pulls each point |
| Socket | A small named bone marking where an effect or weapon attaches |
| A-pose | Standing straight, arms about 45° down. The neutral pose used for modelling and rigging |
| Modifier | A non-destructive Blender operation: *mirror* (model one half), *subdivision* (smooths), *solidify* (gives a thin surface thickness), *bevel* (rounds edges), *shrinkwrap* (sticks one surface onto another), *lattice* (bends a shape with a simple cage) |
| Inverted hull | Our outline method: a slightly bigger, inside-out copy of the mesh drawn in ink `#090B10` |
| Shape key (blend shape) | A stored deformation of the mesh, for example "eyes closed", that can be blended in |

---

## Stage 1: reference analysis

### 1.0 Summary

- The concept is a front view only, in a dynamic wide stance, wrapped in violet
  flames and lightning. Back, feet and side views are not shown and have to be
  designed (listed in 1.1).
- He reads about **8 to 8.5 heads tall** in the image. I propose **7.5 heads**
  for the model (head a little larger, so the face and hair read from the game
  camera). Height 1.85 m to the crown, hair tips at 1.95 m.
- The two curved blades in the art **are the combo's twin daggers**: both are
  held in reverse grip, as the game needs. The sword on the back is there too.
  So no change to the kit is needed.
- **Both** layered waist armour **and** long split coat tails are in the art.
- **Originality problem:** the ringed violet eye, red eye, spiky black hair
  with bangs between the eyes, soft high collar, sword on the back and purple
  lightning together read as one very famous anime character. I propose three
  fixes and recommend **Option B "Hollow Crown"** (section 1.4).
- **Budget:** about **31,000 triangles** with weapons (cap 34,000), 5 materials,
  9 mesh parts (18 draw calls with the outline), about 11 MB of textures and
  87 bones including sockets.
- Main risks: the face and hair are hard to make by script, and the 3 cm
  outline will swallow thin parts (section 1.10).

### 1.1 What the concept shows

Source: `art/characters/shadow/reference/concept_stitch.png` (896 × 1200).
Inspected at full size and in enlarged crops (index at the end of this file).
Two annotated sheets were made for this analysis:

- `art/characters/shadow/reference/crops/20_parts_map.png`: every part numbered
  as in the table below.
- `art/characters/shadow/reference/crops/21_proportions.png`: landmark lines and a
  head-unit ruler.

"Right" and "left" always mean **the character's own** right and left. In the
image his right side is on the viewer's left.

**Silhouette and pose**

- Wide stance, feet far apart, shoulders square to the viewer. Chin lowered,
  looking up from under his brows: cold and threatening.
- Right arm low at his side, blade raised along the forearm. Left fist raised
  to the chest, blade lying along the forearm and pointing out to his left.
- Overall shape: spiky hair crown, a tall collar framing the face, broad spiked
  shoulder guards, a narrow waist, then coat tails flaring wide below the hips.
  An "X" or hourglass outline: wide, narrow, wide.

**Measured proportions** (pixels in the original image)

| Landmark | y (px) | Note |
|---|---|---|
| Hair spike tips | 78 | |
| Crown (top of skull) | about 137 | Estimated under the hair |
| Eye line | 208 | Red eye centre measured at x 438, y 208 |
| Chin | about 265 | Hidden in the collar |
| Shoulder joints | about 305 | |
| Emblem centre | 358 | |
| Waist (narrowest) | about 500 | |
| Crotch | about 730 | |
| Knees | about 845 | |
| Soles | about 1170 | Hidden by rocks and flames |

Head (crown to chin) ≈ 128 px. Crown to soles ≈ 1,035 px straight down, about
1,080 px measured along the spread legs. That is **8 to 8.5 heads**. The low
viewpoint and the wide stance stretch the body and shrink the head, so this is
approximate. The torso reads long (chin to crotch about 3.6 heads, where a
classic 8-head figure has 3).

**Every visible part** (numbers match the parts map)

| # | Part | What the concept shows |
|---|---|---|
| 1 | Hair | Black with a cool blue sheen. Big spiky mass: about 8 to 10 large spikes sweeping up and back from the crown, smaller spikes over the ears, side locks down to the jaw. A curtain of long bangs, with one long lock falling between the eyes to below the nose bridge, slightly to his left. Spike tips rise about half a head above the skull |
| 2 | Face | Pale, cool skin. Sharp, narrow V-shaped jaw, straight nose, small flat mouth, heavy frowning brows. The lower face is partly hidden by the collar |
| 3 | Right eye | Red iris, dark pupil, glowing |
| 4 | Left eye | Pale violet, glowing, the iris drawn as **concentric rings** |
| 5 | Collar | Very high, soft, folded cloth collar, open in a V at the front, reaching mouth level at the sides. It belongs to a dark long coat worn under the armour |
| 6 | Collar edge | A thin crimson line (lining or piping) at the front opening |
| 7 | Chest armour | Black plates with a satin sheen, shaped like overlapping leaves or scales in downward chevrons that meet on the centre line (like a ribcage or feathers). Violet glowing seams between plates, densest around the emblem |
| 8 | Chest emblem | A glowing four-pointed star at the upper chest, longer lower point, white-hot core, glow running out into the seams. About 19 × 16 cm including the rays, core about 6 cm |
| 9 | Right shoulder guard (pauldron) | Large, layered: 3 to 4 overlapping curved plates and a tall upward spike. The biggest shape on that side |
| 10 | Left shoulder guard | Same family, partly hidden, spikes up and out. Assumed mirrored |
| 11 | Upper arms | Smaller scale plates over dark cloth |
| 12 | Right forearm guard | Layered bracer with 3 to 4 blade-like fins pointing back towards the elbow (saw-tooth outline) |
| 13 | Left forearm fins | The same fins, seen above the left blade |
| 14, 15 | Gauntlets | Fully armoured hands, a separate plate per finger segment, glowing seams at the wrist |
| 16 | Waist | A pointed belly plate where the chest chevrons end, with a belt line under it |
| 17 | Hip plates | Long plates on the sides of the hips over dark trousers, which show folds at the crotch |
| 18, 19, 20 | Coat tails | A long coat from the waist down, open at the front, flaring out on both sides and visible behind the legs. Deep violet cloth, very ragged flame-like hem with holes. The holes blend into the painted flames, so they are partly an effect of the painting |
| 21 | Thigh armour | Scale plates with glowing seams |
| 22 | Right knee guard | Diamond-shaped plate with a central ridge |
| 23 | Left knee guard | A strong spike pointing up and out. Probably on both knees; it shows better on the left |
| 24 | Shin guards (greaves) | Plated shins with a sharp front ridge |
| 25 | Boots | Mostly hidden. The feet are never visible |
| 26 | Sword grip | Long two-handed grip with a diamond wrap, dark |
| 27 | Pommel | Angular cap with a curled hook on top |
| 28 | Tassel | A short chain with a violet pendant, plus long dark ribbons hanging from the pommel |
| 29 | Sword guard | Angular cross-guard with small swept-back points |
| 30 | Sword end | A straight, single-edged dark blade (or a slim dark scabbard) showing behind his left hip, pointing down |
| 31 | Right-hand blade | Long curved blade: hollow cutting edge, hooked tip, small hooks along the back. Reverse grip, the blade rising along the forearm past the elbow. Short grip with a spiked pommel below the fist. Lightning on it |
| 32 | Left-hand blade | Same design. Reverse grip at the chest, blade along the forearm pointing out to his left. Lightning on it |

**Asymmetric details**

| Detail | Side |
|---|---|
| Red eye | Right |
| Ringed violet eye | Left |
| Sword hilt, guard and tassel | Above the **right** shoulder |
| Sword end (blade or scabbard tip) | Behind the **left** hip (the sword lies diagonally across the back) |
| Long lock between the eyes | Centre, falling slightly to his left |
| Blade raised at the chest / blade held low | Left / right. **Pose only**, not part of the design |

Everything else (shoulder guards, fins, knee guards, coat tails) looks
symmetrical; the visible differences come from pose and camera angle. I model
them mirrored.

**Not shown or unclear, so we design it**

- The whole back: back armour, how the coat hangs behind, how the sword is
  mounted. No strap crosses the chest, so the scabbard clips onto the back
  armour.
- Feet and boots below the shin.
- Whether part 30 is a bare blade or a scabbard. A sword carried on the back
  needs a scabbard, so I model one.
- Exact grips: the image is AI-made and the hands are vague. I read both as
  reverse grip, which matches the game.
- No sheaths for the blades (see question 3).
- **No teal on the character at all.** Teal appears only in the background
  flames, although teal is one of his palette colours.

### 1.2 Model or effect

| Item | Geometry (modelled) | Emissive material area | Godot VFX (VFX Artist) |
|---|---|---|---|
| Body, face, hair, collar, coat, armour, gauntlets, boots | Yes | No | No |
| Eyes | Eye meshes | Irises glow; each eye can be controlled on its own | Flares, halo, sigil flash |
| Chest emblem | **Separate object** | The whole emblem | Pulse, light rays, transformation |
| Glowing seams in the armour | No (painted, not cut in) | Emission mask: chest around the emblem, forearms, a few lines on thighs and shins | Animated "cracks of light" through a shader setting |
| Blade edges (daggers, drawn sword) | The blades | Thin edge strip on the mask | Trails, slash tears |
| Lightning on the blades | No | No | VFX, but I suggest dropping it (1.4) |
| Violet and teal flames, aura, smoke wisps | No | No | Yes |
| Ragged, holed coat hem | Jagged hem as geometry, **no see-through holes** | No | Optional smoke/dissolve on the hem edge |
| Bloom around emblem and eyes | No | No | Post-processing glow |
| Flying rocks, ruined dungeon | No | No | Not part of this character |
| Tassel pendant | Yes | No (not magic, so it doesn't glow) | No |

### 1.3 Answers to the open questions (shadow.md section 7)

1. **Eye colours.** The concept shows the **right eye red** and the **left eye
   violet with concentric rings**. champions.md says left teal with a violet
   ring, right crimson with a fang sigil. Both agree on **crimson on the
   right**. They differ on the left eye. I recommend the champions.md version:
   the ringed violet eye is the most recognisable borrowed element (1.4).
2. **Weapons.** The concept shows the **sword on the back and two curved
   blades held in reverse grip**. These blades are the combo's twin daggers,
   drawn as long curved "fang knives" (about 0.55 to 0.65 m of blade in the
   image). The combo can stay with the daggers; no design change is needed.
   Their final length and where they go during the ultimate are questions 2
   and 3.
3. **Coat or waist cloth.** **Both.** Layered waist armour (pointed belly
   plate, hip plates over dark cloth) and long split coat tails from the waist,
   open at the front, flaring at the sides, with a back panel, reaching about
   mid-calf. My plan: both, with 6 tail panels and a jagged angular hem instead
   of see-through holes (question 4).
4. **Emblem and motifs.** The concept's emblem is a four-pointed star with rays.
   That is a very common symbol (a sparkle or compass star), so it borrows
   nothing, but it isn't distinctive either. Its motifs are downward chevron
   scales, blade-like fins and spikes. I recommend an original emblem, a hollow
   crown, and a matching "fang crown" motif (Option B below).

### 1.4 Originality adjustments (CLAUDE.md rule 1)

**The problem, stated generally.** Each feature on its own is a common anime
idea. Together, these features match the signature look of **one very famous
anime swordsman**:

- a pale violet eye drawn as concentric rings (that franchise's trademark eye
  design), paired with
- a red eye,
- spiky black hair with long bangs falling between the eyes,
- a tall, soft, open collar,
- a sword worn across the back with the hilt over the right shoulder,
- purple lightning on the blades.

The ringed eye is the strongest single tell, followed by the hair and collar
together. Rule 1 says we don't ship a likeness, so this must change. The options
below keep the concept's mood (black segmented armour, violet glow, menace,
the coat, the weapons) and make him clearly our own. **These are choices for
you, not decisions I have made.**

| | **Option A: Light touch** | **Option B: "Hollow Crown"** (recommended) | **Option C: "Broken Circlet"** |
|---|---|---|---|
| Eyes | Left: teal iris with a thin violet outer ring. Right: crimson iris with one fang-shaped sigil inside a broken circle (from champions.md). No concentric rings | Same as A | Same as A |
| Chest emblem | Hollow crown (as in B) | **An inverted hollow crown**: five points facing down, so they read as fangs and continue the armour's downward chevrons. Empty centre showing dark armour, a crack through the band. Violet glow, white-hot rim | Same as B |
| Hair | As in the concept | Same black, spiky volume, reshaped as **a crown of about 7 long blade-like spikes** swept up and back (the top-down camera sees a dark crown). Shorter sides showing the ear tips. **No curtain of bangs between the eyes.** Instead, one long forelock from a left parting sweeps across to his right and ends at the right cheekbone, beside the crimson eye, not over it. One **ash-violet streak** in that forelock | Same as B |
| Collar | As in the concept | Still high, but **stiff and angular**: the front edges cut into two sharp points like crown tips, with a crimson lining. Reads as armoured cloth, not a soft fold | Same as B |
| Armour motif | As in the concept | **"Fang crown"**: plate tips end in downward fang points; shoulder and knee spikes in the same family; chest scales keep the chevron flow into the emblem | Same as B |
| Sword | As in the concept | Guard shaped as **a broken ring** (echoes the eye sigil), pommel as **a downward fang** instead of the hook, crimson tassel cord with a dark violet stone | Same as B |
| Extra part | None | None | **A broken black-metal circlet** in the hair: three short points, cracked open at the left temple, faint violet glow in the crack |
| Effect colours (VFX, not modelled) | Shadow tears with teal edges and violet cores instead of lightning | Same as A | Same as A |
| Extra triangles | None | None (same parts, different shapes; the hair gets fewer, bigger locks) | About +800 |
| How strongly he reads as "ours" | Weak: hair, collar, back sword and black outfit together still evoke the famous look | Strong, while staying close to the concept's mood | Strongest; best read from above |
| Downside | Least safe | Hair and collar differ from the concept | A part the concept doesn't have; competes with the emblem as the focal point; hair and circlet must be fitted carefully |

**Why I recommend B**

- It removes every strong tell (the ringed eye, the curtain of bangs, the soft
  collar, lightning) without adding parts or triangles.
- It gives him one idea that ties everything together: a fallen, hollow king.
  The crown appears in the hair, the emblem, the collar points and the armour
  tips. That fits the game's name, *Abyssal Crown*, and his placeholder title,
  *the Hollow Sovereign*.
- It brings in the palette colours the concept lacks: teal (left eye, blade
  edges) and crimson used sparingly (right eye, collar lining, tassel).
- Dropping lightning also keeps the two champions apart: lightning is the storm
  champion's element in our effect colour language (art-direction.md).
- The crimson eye's fang sigil should stay **one single shape**. Several marks
  arranged in a ring would point back at the same famous design.

Record design changes under DEC-0009 before continuing to the next stage.

### 1.5 Proportions and scale

**Target: 7.5 heads tall**, head (crown to chin) 0.247 m. That is inside the
brief's 7 to 7.5. The concept reads closer to 8; going to 7.5 gives the head
and hair a bit more presence from the game camera and on the select card. The
long-legged look stays: legs are about 48% of his height.

**Heights** (from the floor, character in A-pose)

| Landmark | Height | Note |
|---|---|---|
| Hair spike tips | 1.95 m (max 1.97) | Brief: about 1.95 m |
| Crown (top of skull) | 1.85 m | Brief: about 1.85 m |
| Eye line | 1.73 m | Middle of the head |
| Nose tip / mouth | 1.675 / 1.645 m | |
| Chin | 1.60 m | |
| Collar top edge (sides and back) | 1.66 m | Covers the jaw at the sides, as in the concept |
| Neck base | 1.55 m | |
| Shoulder joints | 1.50 m | Where the arms pivot |
| Shoulder-guard spike tips | about 1.62 m | 0.30 m out from the centre, clear of the head |
| Emblem centre | 1.40 m | Upper chest, on the breastbone |
| Chest line | 1.36 m | |
| Elbows (arms hanging) | 1.17 m | |
| Waist (narrowest) | 1.12 m | |
| Hip joints | 0.96 m | |
| Wrists (arms hanging) | 0.90 m | |
| Crotch | 0.89 m | |
| Fingertips (arms hanging) | 0.71 m | |
| Knees (joint centre) | 0.51 m | |
| Coat hem | 0.45 m, points down to 0.30 m | About mid-calf |
| Ankles | 0.085 m | |
| Soles | 0 | 2 cm boot sole included |

**Widths and lengths**

| Measure | Size |
|---|---|
| Head width × depth (skull) | 0.16 × 0.20 m |
| Hair silhouette | about 0.34 m wide and deep |
| Shoulders, body only (outside of upper arm to outside) | 0.47 m |
| Across the shoulder guards | 0.64 m |
| Chest, width × depth | 0.34 × 0.24 m (armour adds about 2 cm) |
| Waist / hips width | 0.27 / 0.34 m |
| Upper arm / forearm / hand | 0.33 / 0.27 / 0.19 m |
| Hand (palm width) | 0.09 m; gauntlet adds about 1 cm |
| Thigh / shin | 0.45 / 0.425 m |
| Boot length | 0.29 m |
| Heels in A-pose | 0.11 m either side of the centre |

**Weapons**

| Weapon | Proposed size | Concept (estimated) |
|---|---|---|
| Twin daggers ("fang knives") | **0.63 m total**: curved blade 0.45 m (4 to 6 cm wide, hooked tip), guard 3 cm, grip 11 cm, pommel spike 4 cm | About 0.75 m total. Shortened so the reverse-grip blades don't cut through his own upper arms and shoulder guards when the elbows bend (question 2) |
| Sword | **1.30 m total**: single-edged, nearly straight blade 0.95 m, guard 0.14 m wide, two-handed grip 0.28 m, pommel 7 cm | About 1.35 m |
| Scabbard | 1.00 m, clipped to the back armour | Not clearly shown |
| Tassel | 0.25 m cord with a stone | About the same |

**Sword on the back.** It lies diagonally: scabbard mouth behind the right
shoulder at about 1.56 m, pommel about 1.88 m high and 0.35 m to his right, tip
behind the left hip at about 0.80 m. That is slightly steeper than in the
concept (about 60° instead of 55° from horizontal), so the hilt sits closer to
the head and gets in the way of the raised right arm less.

**Fit with gameplay.** The collision capsule is 1.8 m tall with a 0.4 m radius.
The body and shoulder guards (0.32 m from the centre) fit inside it. The hair
rises 0.15 m above, and the coat tails flare out in motion, which is fine
because the capsule only handles collisions.

**Modelling pose:** A-pose (arms 45° down, palms facing down and in, fingers
slightly curled), facing −Y, origin on the floor between the feet, symmetric
across the X axis. Asymmetric parts (sword, scabbard, forelock, sigil) are
separate objects or painted.

**What the game camera can show.** In gameplay he is about 100 to 150 px tall,
so one screen pixel covers about 1.3 cm. The 3 cm ink outline is 2 to 3 px
wide, and his head is about 18 px tall. **Anything smaller than about 4 to
5 cm disappears in play.** It only pays off on the select screen.

### 1.6 Modelling strategy

**How I work.** Blender 5.3 run by Python scripts in background mode (no live
window). One numbered script per step in `art/characters/shadow/scripts/`.
Each opens the latest `shadow_v###.blend` and saves the next version. After
every step: previews from the front, side, rear and three-quarter, plus the game
camera (55° down from about 17 m). I look at them before moving on.

**Shared helpers** (created at the start of Stage 2 in `art/scripts/`):

- `render_previews.py`: the five views, plus a front view next to the concept
  at the same height. Workbench (Blender's fast clay renderer) for shape stages,
  EEVEE for material stages.
- `report.py`: triangles per object and total, materials, textures and sizes,
  bones.
- `export_glb.py` later, in Stage 6.

**How each part is built**

| Part | Method | Stage |
|---|---|---|
| Body | "Lofted" from a table of cross-sections: a ring of points at each landmark (ankle, calf, knee, thigh, hip, waist, chest, shoulder, neck; the same for the arms), joined into a clean four-sided mesh, mirrored, smoothed with subdivision. Edge rings land exactly on the joints, so the body bends cleanly once rigged. Every later part fits onto this body | 2 |
| Head and face | A low-poly anime head written as a table of points and faces (about 400 to 600 faces before smoothing), with rings of edges around the eyes and mouth. Mirror plus subdivision. Then tuned in small numbered steps against the face crops. Eyes are separate lens-shaped meshes in the sockets. Brows and lashes painted, with a thin shape for the upper lash line | 2 structure, 3 detail |
| Hands | Generated: each finger is 3 tapered segments, plus a thumb base and a palm block, joined and slightly curled. Armour plates cover most of the hand, which forgives anatomy | 2 block, 3 plates |
| Hair | Stage 2: one simple mass, to judge the silhouette. Stage 3: about 25 to 35 locks, each a curve from the scalp with a lens-shaped cross-section tapering to a point, placed in layers (back, crown, sides, forelock), converted to mesh and joined over a scalp cap | 2 mass, 3 locks |
| Collar | An open band shaped with a lattice, given thickness with solidify, edges bevelled | 2 block, 3 |
| Under-suit (cloth under the armour) | A copy of the body pushed out a few millimetres; everything hidden under armour is deleted | 3 |
| Chest, back and waist armour | Plates as "shells": copy an area of the body, push it out 1 to 2 cm, solidify 6 to 10 mm, bevel the rims. About 14 large chevron plates placed by script from one template plate and shrinkwrapped onto the chest. The small scale lines are painted in Stage 4, not modelled | 3 |
| Shoulder guards | 3 to 4 curved, tapered strips generated along the shoulder curve, plus an extruded spike; solidify and bevel | 2 block, 3 |
| Forearm guards and fins | A tube-shaped shell around the forearm. Fins are flat blade outlines, extruded and bevelled to a sharp edge, slotted into the guard | 3 |
| Gauntlets | A small shell per finger segment, knuckle plates, a plate on the back of the hand | 3 |
| Thighs, knees, shins, boots | Shells like the chest. Knee guard: a diamond plate with a spike. Boots: a box shape with overlapping toe plates | 3 |
| Coat tails | 6 panels made from subdivided strips hanging from a ring at the waist. Jagged hem by moving points onto a designed outline. Solidify about 1 cm (the outline needs real thickness). A short cloth simulation drapes them naturally in A-pose and is then applied; the fallback is shaping with a lattice | 2 block, 3 |
| Chest emblem | A flat outline (curve) extruded and bevelled, set into a shallow recess in the chest plate. Separate object | 3 |
| Daggers | Blade outline extruded and bevelled to a sharp edge (the edge strip gets the teal glow). Grip made by spinning a profile around an axis. A mirrored pair | 2 block, 3 |
| Sword and scabbard | Blade outline with a central ridge; guard from a flat shape; grip spun, with the wrap painted rather than modelled; fang pommel; tassel from a curve and a small mesh. Scabbard: the blade outline grown by 4 mm, given thickness | 2 block, 3 |
| Clean-up | Apply modifiers where needed, fix normals, delete hidden faces, merge loose points, count triangles | End of 3 |

**Order of the steps**

- **Stage 2** (one script and one saved version each): 01 setup (units,
  collections, concept as a reference plane, landmark guides) → 02 body →
  03 head structure → 04 hands → 05 eye placement → 06 silhouette blocks
  (hair mass, collar, shoulder guards, coat tails, sword, daggers) → previews
  and the comparison sheet → **gate**.
- **Stage 3**, in the brief's priority order: 07 face detail → 08 hair locks →
  09 chest armour and emblem → 10 shoulder guards → 11 arms, forearm guards,
  gauntlets → 12 collar and under-suit → 13 waist and coat tails → 14 legs and
  boots → 15 weapons → 16 clean-up and counts.

**What is hard to do by script, honestly**

- **Face:** the hardest part. I can't sculpt with a brush; I write coordinates
  and adjust them. Expect several rounds, judged against the face crop at
  select-card size (head about 75 px tall). Stylised anime faces are simpler
  shapes than realistic ones, which helps.
- **Hands:** mostly inside gauntlets, so the design helps a lot. They only need
  to grip and spread.
- **Hair:** curve-based locks suit stylised spiky hair, but making them look
  designed rather than like a pincushion takes iteration. I check the shape from
  the front and from above (the game camera sees the top of the head most).
- **Coat drape:** cloth simulation runs in background mode but can misbehave;
  the fallback is lattice shaping.
- **Fallback, only if needed:** if the Stage 2 face and proportions fall short of
  the concept, DEC-0003 allows an AI image-to-3D base mesh, which I would then
  clean up and send through the same pipeline. It would need a clean front
  A-pose model sheet first (this concept, a dynamic pose full of effects, is
  unsuitable as input). Choosing it is a new decision for you.

### 1.7 Budgets, with reasons

**The two cameras decide the budget**

- **Gameplay** (100 to 150 px tall, about 1.3 cm per pixel): the character
  covers about 3,000 to 5,000 screen pixels. Graphics cards waste effort on
  triangles smaller than a few pixels, so **about 5,000 to 8,000 triangles is all
  gameplay can show**. Godot's automatic LODs give him that in play.
- **Select screen and close-ups** (about 600 px tall, about 3 mm per pixel, face
  about 75 px): toon shading shows a too-coarse mesh as jagged edges on the light
  bands, so curved parts (face, hair, arms) need enough density. **Around
  30,000 triangles is where more stops being visible** at that size.
- **Cost:** the outline draws every triangle a second time, and the shadow pass
  again. 31k triangles × 2, for at most two champions at once, is small for the
  target (60 fps at 1600 × 900 with about 30 enemies), as long as the LODs work
  in gameplay. Draw calls and enemy counts are the real limits, not the
  champion's triangles.
- So I land close to the starting guidance (25k to 35k), for these reasons
  rather than by copying it: detail goes into the face, hair and big armour
  shapes; small scales are painted.

**Triangles per part** (full detail, LOD0)

| Part | Triangles | Why this much |
|---|---|---|
| Head and face (ears, neck; no mouth interior) | 2,600 | Priority 1. Close-up quality around eyes and mouth; no lip-sync needed |
| Eyes, plus upper-lash shape | 500 | Small, but the focal point of the close-up |
| Hair | 4,500 | Priority 2. Biggest silhouette piece; the top-down camera mostly sees the top of the head |
| Under-suit (neck, cloth between plates) | 2,200 | Hidden parts deleted |
| Collar | 800 | Big, simple shape |
| Coat tails (6 panels with thickness) | 2,800 | Needs thickness for the outline and enough points to bend |
| Chest and back armour (about 14 big plates) | 3,000 | Priority 3. Big plates modelled, small scales painted |
| Shoulder guards (2) | 2,000 | Priority 4. Strong silhouette from above |
| Upper-arm plates, forearm guards and fins (2) | 2,200 | Priority 4 |
| Gauntlets (2) | 2,000 | Finger segments must bend for grips |
| Waist armour and belt | 1,500 | Priority 5 |
| Thigh plates and knee guards (2) | 1,800 | Priority 6 |
| Shin guards and boots (2) | 1,800 | Priority 6 |
| Chest emblem | 200 | Simple extruded shape |
| Twin daggers (2 × 600) | 1,200 | Seen at both distances |
| Sword, scabbard, tassel | 1,800 | Mostly sheathed; only the hilt shows in play |
| **Total** | **30,900** | **Target about 31k, cap 34k** (10% margin for fixes). Character without weapons about 27.9k. Option C adds about 800 |

**Levels of detail** (Godot makes these automatically when it imports the model)

| Level | About | Used when |
|---|---|---|
| LOD0 | 31k | Select screen, close-ups |
| LOD1 | 15k | Medium size |
| LOD2 | 7k | Gameplay (100 to 150 px) |
| LOD3 | 3.5k | Far away or tiny |

I check in Godot that the gameplay level keeps the hair spikes, collar,
shoulder guards, sword and coat tails intact.

**Materials** (5, against the guidance of 3 to 4)

In Godot every mesh part with a material is one draw call, doubled by the
outline. Draw calls are counted per **mesh part**, so the number of materials
matters less than how the model is split. Plan: keep parts separate in
Blender for editing, but **merge them at export** into as few meshes as
possible.

| Exported mesh | Material surfaces | Draw calls with outline |
|---|---|---|
| `shadow_head` (face, eyes; kept separate because of the blink shape keys) | skin, emissive | 4 |
| `shadow_body` (under-suit, collar, coat, armour, gauntlets, boots, hair) | outfit, hair | 4 |
| `shadow_chest_emblem` | emissive | 2 |
| `shadow_dagger_L`, `shadow_dagger_R` | weapons | 4 |
| `shadow_sword`, `shadow_scabbard` | weapons | 4 |
| **Total** | **9 surfaces** | **18**, plus the shadow pass |

The fifth material (weapons) exists because the weapons are separate meshes
anyway (they move between hand and back), so it costs no extra draw calls, and
packing them into the outfit texture would lower its sharpness. If you prefer
exactly 4 materials, the weapons can share the outfit texture.

**Textures**

| Texture | Size | Why |
|---|---|---|
| Outfit and armour colour | 2048² | The largest surface area; plate edges and seam lines must stay crisp in close-up. Mirrored halves share texture space, doubling sharpness |
| Outfit emission mask | 1024² | Glow lines are soft, so half size is enough |
| Skin and face colour | 1024² | The face takes most of it. More than the select card needs (head about 75 px), leaving room for closer shots |
| Hair colour | 512² | Mostly colour gradients and painted highlight bands |
| Emissive (eyes, emblem) colour and mask | 512² | Small painted irises, sigil, emblem |
| Weapons colour / mask | 1024² / 512² | Three weapons, blade edges |

About 11 MB of video memory after Godot's compression. Small.

**Bones**

| Group | Bones |
|---|---|
| Godot humanoid profile (body, head, eyes, jaw, 30 finger bones) | 56 |
| Coat tails: 6 chains × 3 | 18 |
| Forelock: 1 chain × 2 (Option B or C) | 2 |
| Sockets (10 standard, 1 extra) | 11 |
| **Total** | **87** (under the guidance limit of about 90); 76 move the mesh |

Skin weights: at most 4 bones per vertex (Godot's default).

### 1.8 Rig plan (Stage 5)

**Skeleton**

- Bone names follow **Godot's humanoid skeleton profile** (Root, Hips, Spine,
  Chest, UpperChest, Neck, Head, LeftEye, RightEye, Jaw, LeftShoulder,
  LeftUpperArm, LeftLowerArm, LeftHand, the finger bones such as
  LeftIndexProximal, LeftUpperLeg, LeftLowerLeg, LeftFoot, LeftToes, and the
  Right versions). Godot then maps it automatically, and animations can be
  shared with the storm champion. I verify the exact list against Godot 4.8's
  profile in Stage 5.
- Rest pose is the A-pose. Godot's retargeting has a setting to correct A-pose
  against T-pose animations; to confirm in Stage 6.

**Extra chains**

| Chain | Bones | Purpose |
|---|---|---|
| Coat tails | 6 chains × 3 (front, side and back panel on each side), from Hips | Flare when running, sway in idle. The side chains stop the panels stretching between front and back |
| Forelock | 2, from Head | Life in the select-screen idle |
| Sword tassel | 3, in the **sword's own small skeleton** | Moves with the sword whether it is on the back or in the hand. Fallback: a simple sway in the shader |
| Rest of the hair | None | Stylised spikes are rigid; skinned to Head |

The chains can be moved by Godot's spring-bone node (a small physics helper
that makes chains swing; SpringBoneSimulator3D, to confirm in Stage 6), with
collision spheres on the thighs, or by hand-made animation. Hooking that up is
a Systems task (S-07).

**Face.** In gameplay the face is a few pixels, so only the select screen
matters:

- Shape keys: `blink_L`, `blink_R`, `eyes_narrow` (an intense squint).
- Eye bones for where he looks.
- The Jaw bone is kept (it is part of the profile) but not used. No mouth
  shapes.

**Designing for clean bending**

- Each armour plate follows one bone rigidly; the cloth between plates takes
  the bending.
- Godot's profile has no forearm-twist bones, so the gauntlet cuff overlaps the
  forearm guard to hide wrist twisting.
- Shoulder guards follow mostly the shoulder bone (collarbone), so they ride up
  with a raised arm instead of crushing into the neck. If tests look bad, I add
  one helper bone per guard (+2 bones).
- Reverse grip: `socket_hand_L/R` sit at the grip centre, oriented so the blade
  comes out of the little-finger side. The sword uses the same socket, flipped
  180° in its own scene.

**Sockets**

| Socket | Parent | Use |
|---|---|---|
| `socket_eye_L`, `socket_eye_R` | Head | Eye glow, sigil flare. On the iris, pointing forward |
| `socket_chest_emblem` | UpperChest | Emblem glow, transformations |
| `socket_hand_L`, `socket_hand_R` | Hands, at the grip | Daggers in reverse grip; the sword in the right hand for the ultimate |
| `socket_palm_L`, `socket_palm_R` | Hands, palm centre, pointing out | Casting (Crimson Pact, Shadow Bolt) |
| `socket_back` | UpperChest | At the scabbard mouth, pointing along the scabbard: sword and scabbard |
| `socket_hip_L`, `socket_hip_R` | Hips | Reserved; used only if you choose dagger sheaths (question 3) |
| `socket_crown` (extra) | Head | About 5 cm above the hair tips, pointing up: a hollow-crown flicker for the ultimate, status effects above the head |

Each weapon also carries `trail_base` and `trail_tip` markers for trails, and
has its origin at the grip centre.

**Deformation tests** (renders saved in `art/characters/shadow/rig/`):
shoulders, elbows, wrists, hips, knees in run, the four combo hits (cross-slash,
spin, lunge, twin impale), dash, jump and cast (palm out), plus arms raised
overhead (shoulder-guard check) and a deep crouch (coat and thigh check).

### 1.9 Materials and textures (Stage 4)

**Material slots**

| Slot | Used by | Textures | Glow |
|---|---|---|---|
| `M_shadow_skin` | Face, ears, neck | 1024² colour | None |
| `M_shadow_hair` | Hair | 512² colour | None |
| `M_shadow_outfit` | Under-suit, collar, coat, armour, gauntlets, boots | 2048² colour, 1024² emission mask | Armour seams |
| `M_shadow_emissive` | Eyes, chest emblem | 512² colour and mask: **red channel = left eye, green = right eye, blue = emblem** | Lets the VFX Artist flare each eye and the emblem separately |
| `M_shadow_weapons` | Daggers, sword, scabbard, tassel | 1024² colour, 512² emission mask | Blade edges |

**How the painterly look is made by script**

1. UVs by script: seams along plate borders and hidden edges, unwrapped and
   packed. Symmetric parts share texture space.
2. A Blender material per part built from palette colours, with soft
   brush-stroke variation in hue and value (about ±5%), gentle colour gradients
   across each plate, and painted highlight lines on plate rims found from the
   geometry's edges.
3. Baked to PNG images with Cycles (Blender's offline renderer), which runs in
   background mode.
4. Exact painted details (irises, sigil, brows, emblem face) drawn by script as
   vector shapes into the textures.
5. The emission mask is generated as a network of crack lines kept to the plate
   seams and around the emblem, then baked.

Not used: baked lighting or shadows (the toon shader lights the model),
metal/roughness maps (the toon shader ignores them), normal maps (shape is in
the geometry, detail is painted). Blender materials are previews only; in Godot
every surface uses the toon shader. It must first learn to read textures and
the emission mask (task S-0V).

**Palette**

| Area | Colour | Hex | Source |
|---|---|---|---|
| Armour plates | Obsidian | `#0B0E15` | Palette |
| Plate rim highlights | Obsidian lifted towards violet | `#2A2440` | Shade of the palette |
| Under-suit, coat outside | Near-black charcoal | `#14161F` | Shade of Obsidian |
| Coat lining and tail undersides | Deep violet | `#2E1A5E` | Darkened Void Violet |
| Armour seams, emblem glow | Void Violet, white-violet core | `#7C3AED`, core `#E4D7FF` | Palette |
| Blade edges, left iris | Shadow Teal | `#14B8A6` | Palette |
| Left-eye outer ring | Void Violet | `#7C3AED` | Palette |
| Right iris, sigil, collar lining, tassel cord | Blood Crimson, sparingly | `#E11D48` | Palette |
| Skin | Pale and cool | `#E9DDD9` | Brief ("pale skin") |
| Hair | Blue-black, cool highlight | `#121522`, highlight `#3A3F5C` | Shades of Obsidian |
| Forelock streak (B, C) | Ash violet | `#8C7FB5` | Muted Void Violet |
| Metal fittings (guard, buckles, clips) | Gunmetal | `#3A3D4A` | Shade of Obsidian. No gold: gold belongs to the storm champion |
| Outline | Ink | `#090B10` | Art direction |

No pure black anywhere. The "shades" are lighter or darker versions of palette
colours. If the Director reads any of them as a palette change, it goes to the
user.

### 1.10 Risks and how I handle them

| Risk | Effect | Mitigation |
|---|---|---|
| Face quality by script | The most important part looks stiff or off-model | Hand-written topology, many small steps, compared with the face crop at card size; the Stage 2 gate exists for exactly this; fallback per DEC-0003 if you choose it |
| Hair looks like a pincushion | Silhouette loses its designed look | Few, big, layered locks (easier with Option B); checked from the front and from the game camera |
| AI concept is vague or inconsistent (fins versus blades, hidden feet, unseen back, vague grips) | Guesswork | My readings are written down in 1.1; you see them at the Stage 2 and 3 previews |
| 3 cm inverted-hull outline on small or sharp parts | Fins, fingers and thin plates turn into ink blobs; hard armour edges split the outline; on the select card 3 cm is about 9 px thick | All thin parts get real thickness. **Needs the VFX Artist:** an outline that uses smoothed normals and a per-vertex thickness value I store in the mesh, and ideally a width that stays constant on screen |
| Godot's automatic LODs collapse thin parts | Coat hem, fins or hair spikes vanish in play | Checked at gameplay distance in Stage 6; thicker shapes or adjusted LOD settings if needed |
| Parts passing through each other | Shoulder guards into the head when arms rise; reverse-grip blades into the arms; coat tails into the legs; sword on the back against the right arm | Clearances in the design, shorter daggers, steeper sword, weight tests in Stage 5, collision spheres for the coat springs |
| Too much glow | He reads as glowing all over and the emblem and eyes lose focus | Glow kept to the chest around the emblem, forearms and blade edges, few lines on the legs (question 6) |
| Godot may skip LODs for a mesh with shape keys | Small extra cost in play | Only the small head mesh carries shape keys |
| EEVEE in background mode on this PC | Material previews might fail to render | Workbench for shape stages; tested on the first run of Stage 2 |
| The toon shader can't read textures yet | Final look can't be checked in the game | Stage 4 judged in Blender previews; task S-0V before Stage 6 |
| Scripted modelling is slow | Many rounds per part | One step per script, saved versions, previews every step; priorities follow the brief |

### 1.11 What you will see at the Stage 2 gate

**Images**

- Front, side, rear and three-quarter views of the untextured grey model.
- The game camera's view (55° down, 17 m away), plus the same view at real
  gameplay size (about 130 px tall).
- The front view next to the concept at the same height.
- A height chart with the 1.8 m collision capsule.
- A close-up of the head from the front and three-quarter.

**What it is:** a smooth grey body with the head and face structure, hands, and
simple blocks for the hair mass, collar, shoulder guards, coat tails, sword and
daggers.

**What to judge**

- Proportions: 7.5 heads, long legs, narrow waist, broad shoulders.
- Face structure: jaw, chin, eye size and spacing, brow angle.
- Size of the hair mass.
- Silhouette from the game camera: can you tell it's him at 130 px?
- Weapon sizes.

**Not yet:** colours, armour detail, individual hair locks, materials, glow.

### 1.12 Questions for you

1. **Originality:** Option A (light touch), **B "Hollow Crown" (recommended)**,
   or C "Broken Circlet"? (section 1.4)
2. **Dagger length:** about 0.63 m in total (recommended: less clipping in
   reverse-grip animations), or the concept's longer 0.75 m?
3. **Daggers during the ultimate,** when he draws the sword: (a) they dissolve
   into shadow (an effect, no extra model; recommended), or (b) sheaths at the
   back of the belt (about +600 triangles)?
4. **Coat:** both waist armour and long split tails, as in the concept, with a
   jagged angular hem **without see-through holes** (recommended)? Holes would
   need transparency, which works badly with the outline.
5. **Proportions:** 7.5 heads (recommended: the face and hair read better from
   the game camera) or about 8 like the concept (longer legs, smaller head)?
6. **Glow amount:** glowing seams kept mostly to the chest around the emblem,
   the forearms and the blade edges, with only a few on the legs (recommended),
   or the concept's glow everywhere?

### Needs from other roles (for the Director)

- **VFX Artist:** S-0V (toon shader reads colour textures and the emission mask,
  including the per-channel mask on `M_shadow_emissive`). An outline that can use
  smoothed normals and a per-vertex thickness stored in the mesh, ideally with
  constant screen width. Shadow effects with teal edges and violet cores,
  without lightning, according to the selected option.
- **Systems Engineer (S-07):** spring-bone motion for the coat tails and
  forelock; switching the sword between `socket_back` and `socket_hand_R` for
  the ultimate; dagger hide/dissolve timing if question 3 is (a).
- **Game Director:** a decision record for the chosen originality option, since
  it changes the reference design.

### Reference crops

All in `art/characters/shadow/reference/crops/`:

| File | Shows |
|---|---|
| `00_full_grid.png`, `00_head_grid.png`, `00_torso_grid.png` | Concept with a pixel grid, used for the measurements |
| `01_head_hair.png`, `02_eyes.png`, `03_collar_neck.png` | Head, hair, eyes, collar |
| `04_chest_emblem.png` | Chest plates and emblem |
| `05_shoulder_R.png`, `06_shoulder_L_arm.png` | Shoulder guards, left fist and blade |
| `07_forearm_R.png`, `08_blade_R.png`, `09_blade_L.png` | Forearm fins, both curved blades |
| `10_sword_hilt_tassel.png`, `11_sword_lower_scabbard.png` | Sword grip, guard, pommel, tassel; blade end at the hip |
| `12_waist_armour.png`, `13_coat_tails.png` | Belly plate, hip plates, coat tails |
| `14_legs_knees.png`, `15_boots_feet.png` | Thighs, knee guards, shins; hidden feet |
| `20_parts_map.png`, `21_proportions.png` | Annotated sheets |

---

## Stage 2: base character

Status: approved by the user on 2026-12-19. File:
`art/characters/shadow/blender/shadow_v012.blend` (A-pose, facing -Y, origin
on the floor between the feet, metres), kept as
`shadow_stage2_approved.blend` (never overwritten).

### What was built

Untextured grey model, one numbered script per step in
`art/characters/shadow/scripts/`, each saving the next version (log:
`blender/version_log.txt`). Re-running 01 to 06d in order rebuilds it.

| Step | Script | Version | Parts |
|---|---|---|---|
| 01 | `01_setup.py` | v001 | Units, collections, concept plane `REF_concept`, landmark guide lines `REF_guide_*` |
| 02 | `02_body.py` | v002, v003 | `shadow_body`: lofted rings (torso 16, legs 10, arms 8), edge rings on every joint, subdivision 2 |
| 03 | `03_head.py` | v004 | `shadow_head` (jaw, chin, nose, brow, eye sockets, mouth area), `shadow_ear_L/R` |
| 04 | `04_hands.py` | v005 | `shadow_hand_L` relaxed, `shadow_hand_R` loose fist (grip frame stored as custom properties) |
| 05 | `05_eyes.py` | v006 | `shadow_eye_L/R` lens shapes in the sockets |
| 06a | `06a_hair.py` | v007 | `shadow_hair` (scalp cap, 7 crown locks, 13 filler locks), `shadow_hair_forelock` (separate object) |
| 06b | `06b_collar_shoulders.py` | v008 | `shadow_collar` (two front points), `shadow_pauldron_L/R` (3 plates with fang edges), `shadow_pauldron_spike_L/R` |
| 06c | `06c_coat_belt_boots.py` | v009, v011 | `shadow_coat` (6 panels, jagged hem), `shadow_belt` with belly point, `shadow_boot_L/R` |
| 06d | `06d_weapons.py` | v010, v012 | `shadow_sword`, `shadow_scabbard`, `shadow_sword_tassel` on the back; `shadow_dagger_R` in the right fist, `shadow_dagger_L` standing by the left foot |

Shared helpers in `art/scripts/`: `blend_io.py` (versioned saves, never
overwrites, refuses "approved" names), `shape_utils.py` (rings, lofts, blades),
`render_previews.py` (Workbench clay previews, game camera, chart),
`report.py` (counts), `compose_sheet.py` (review sheets).

Weapons keep their own frame (origin at the grip, or the guard for the sword
and scabbard; local +Z towards the tip, +X towards the edge), so Stage 5 can
parent them to sockets. That is why `report.py` lists them as having
unapplied rotation. That is intended until Stage 6.

### Counts (report.py, v012)

Stage 2 counts are for the review only. Nothing here is optimised yet.
Full table: `art/characters/shadow/previews/stage2_counts.txt`.

| Collection | Cage tris | After modifiers |
|---|---|---|
| HEAD (head 10,800, hair 4,338) | 16,432 | 33,240 |
| BODY | 2,852 | 28,096 |
| OUTFIT | 3,352 | 28,576 |
| ARMOUR | 3,083 | 19,136 |
| WEAPONS | 1,206 | 1,206 |
| **Total** | **26,925** | **110,254** |

Materials: none yet (only `M_shadow_ref` on the concept plane). No armature.

### Landmarks measured (chart preview)

Hair tips 1.95 to 1.97 m, crown 1.85, eyes 1.73, collar 1.665 at the sides
with points to about 1.70, chin 1.60, shoulder joints 1.50, waist/belt 1.12,
hips 0.96, crotch 0.87, knees 0.51, coat hem 0.45 to 0.50 with points down
to 0.30 to 0.33, ankles 0.085. Across the guards 0.70 m (plan 0.64). At the
game camera the character is 100 px tall in a 1600 × 900 window (plan
estimate 100 to 150 px).

### Deviations from the plan, and why

- **Nose and mouth lower** than table 1.5 (nose base about 1.668, mouth about
  1.636). I measured the face crop: the nose base is at about 74 % and the
  mouth at about 87 % of the head height.
- **Sword angle 65 degrees, not 60.** With a 1.00 m scabbard the plan's
  numbers can't all hold. I kept the pommel position (about x -0.31,
  z 1.90). The mouth is at 1.58 behind the right shoulder and the tip is at
  about 0.68, just outside the left hip. The distance behind the back is
  fitted to the body with a 1.2 cm gap. A straight scabbard leaves a larger
  gap at mid-back. The back armour and a strap fill it in Stage 3.
- **Hair is locks, not one mass.** The plan said a single mass for Stage 2.
  One mass couldn't show the crown and forelock, so I blocked it as 7 crown
  locks, fillers and the forelock.
- **Right hand is a display fist** holding the dagger in reverse grip. It is
  for the review only. Stage 3 builds both gauntlet hands neutral, and the
  grip comes from the rig.
- **Left dagger stands beside the left foot**, because the design has no
  sheaths.
- **Shoulder guards a little wider** than 0.64 m (0.70 m across).
- **Belt and belly point added** as a block, so the coat has something to
  hang from. The layered waist armour is Stage 3.

### Known weaknesses (Stage 3 work)

- **Face:** reads as a blank grey mask. Brows and irises are painted in
  Stage 4. Brow, cheek and mouth shapes need the detailed pass. The head is a
  dense sculpt-style mesh (10.8k triangles). Stage 3 retopologises it to about
  1.5k with loops round the eyes and mouth for blink and expression shape keys.
- **Hair:** the locks still read partly as separate horns on a smooth cap.
  The hairline rim is hard. The back and nape locks are thin. Stage 3 adds
  25 to 35 layered locks with wider, flatter roots that merge into the mass.
- **Collar:** a plain band. It needs the folded inner face and the crimson
  lining.
- **Shoulder guards:** simple plates. They need bevelled rims and
  better-shaped fang points.
- **Torso, arms and legs** are the bare base body. Chest chevron plates, the
  emblem recess, forearm guards and fins, gauntlets, thigh and knee plates
  and greaves come in Stage 3.
- **Coat:** straight panels without drape. Stage 3 adds the cloth drape or
  lattice shaping and lets the panels overlap more.
- **Boots:** plain lofted blocks. Toe plates and shin guards are Stage 3.
- **Weapons:** simple blocks. The broken-ring guard, fang pommel and blade
  outlines get their real shapes in Stage 3. Glow edges get their own
  material slots in Stage 4.
- **Ears:** simple discs.
- **Counts:** about 110k triangles after modifiers. Stage 3 bakes in
  subdivision only where needed, then cleans up and counts again toward the
  budget in 1.7.

### Previews

All in `art/characters/shadow/previews/`:

- `stage2_sheet.png`: overview with labels.
- `stage2_front/side/rear/tq/tq_l.png`: front, side, rear and both
  three-quarter views.
- `stage2_game.png`: game camera, enlarged.
- `stage2_game_small.png` and `stage2_game_small_x4.png`: real size.
- `stage2_game_silhouette_x3.png` and `stage2_front_silhouette.png`:
  silhouettes.
- `stage2_front_vs_concept.png`: front view next to the concept at the
  same height.
- `stage2_chart.png`: height chart with the capsule.
- `stage2_head_front.png` and `stage2_head_tq.png`: head close-ups.
- `wip/`: the earlier progress sheet.

---

## Stage 3a: face and hair

Status: done, not a gate (Stage 4 is the next review). File:
`art/characters/shadow/blender/shadow_v015.blend`. Design: the Stitch model
picture `reference/stitch_shadow_storm_dungeon_crawler_shadow_ingame_model.jpg`
(DEC-0005), the same design as `concept_stitch.png`.

### Steps

| Step | Script | Version | What |
|---|---|---|---|
| 07 | `07_face.py` | v013, v014 | New `shadow_head`, `shadow_eye_L/R`, `shadow_lash_L/R`, `shadow_ear_L/R`. v014 re-ran it with the eye opening as drawn in the Stitch picture (about 0.4 of the eye width, v013 had 0.32) |
| 08 | `08_hair.py` | v015 | New `shadow_hair` (scalp cap and 34 locks) and `shadow_hair_forelock` (the long lock between the eyes) |

New shared helpers: `art/scripts/inspect_blend.py` (prints objects, bounds,
modifiers), `art/scripts/crop_image.py` (crops and enlarges reference
images with Blender's numpy; Pillow is not installed). `render_previews.py`
gained `--hide <name prefixes>` and the views `head_rear`, `head_top`,
`head_side_r`, `head_rear_tq`.

### Face (step 07)

- **Shape:** the Stage 2 slice field, re-tuned: broader, flatter face front so
  the eyes sit wider and larger (as in the picture), narrow V jaw rising to the
  ear, small pointed chin, short straight nose (tip 1 cm proud), brow ridge
  dipping towards the nose. Landmarks unchanged: crown 1.85, eyes 1.729, nose
  base about 1.668, mouth 1.640, chin 1.60.
- **Topology:** a quad grid of rays (38 columns, 30 rows) projected onto that
  shape, no subdivision. Each eye area is a block re-mapped into rings: lid
  margin (16 vertices round the opening, 7 on each lid between the corners),
  lid crease (24), socket edge (32), plus a tucked inner ring for lid
  thickness. The mouth block gives a lip outline ring and a closed mouth line
  with 5 vertices between the corners. **This is what `blink_L`, `blink_R`
  and `eyes_narrow` (Stage 5) move:** the upper margin and crease rings down
  to the lower margin.
- **Eyes:** lens patches 1.2 mm behind the face surface with a slight dome,
  reaching 3 mm past the opening. Their centre (custom property `socket_eye`
  on each eye object) is the iris centre and the position of
  `socket_eye_L/R`. Stage 4 paints the right iris red and the left iris pale
  violet with concentric rings (no fang sigil), using a planar projection
  along the eye's forward axis so the rings stay round.
- **Lashes:** `shadow_lash_L/R`, a dark wedge along each upper lid with a
  sharp flick past the outer corner. Brows are painted in Stage 4. **Stage 5:
  join the lashes into the head before making the blink shape keys.**
- **Ears:** simple stylised ears (rim on top and back, bowl), sunk into the
  head, joined at export. The Stitch hair hides them.
- **Open edges:** only the two tucked inner lid rings (by design, behind the
  eye lenses).

### Hair (step 08)

- **Construction:** a thin scalp cap above a designed hairline (fills
  everything under the locks), then blade-shaped locks along curves (6-point
  lens or crescent section, sharp tip). A clearance pass keeps every lock
  outside the cap with its root buried in it. `lift` layers the bangs and the
  long lock over the spike roots.
- **Locks (34 plus the long lock):** 9 large crown spikes fanning up and out
  and swept back (front-view tip positions measured on the picture), 3 fillers
  behind the bangs, 8 back and nape locks, 8 side locks (a spike pointing out
  over each ear, and locks in front of, over and behind each ear down to the
  jaw), 6 bangs flowing from the top of the head over the forehead to the
  brows. `shadow_hair_forelock` is the long lock falling from his left to
  just below the nose bridge (tip 1.703 m, centred). It stays a separate
  object so it can take the 2-bone chain planned in 1.8.
- **Heights:** tallest spike tip 1.978 m (plan 1.95 to 1.97; the picture's
  hair is a little taller still). Hair silhouette about 0.36 m wide (spike tip to spike tip).
- **Back and top** are not shown in the picture; they continue the same
  spiky, layered language.

### Counts (report.py, v015; no modifiers on these parts, so stored = exported)

| Part | Triangles | Budget (1.7) |
|---|---|---|
| `shadow_head` | 2,296 | |
| `shadow_ear_L/R` | 2 × 120 | |
| **Head and face** | **2,536** | 2,600 |
| `shadow_eye_L/R` | 2 × 144 | |
| `shadow_lash_L/R` | 2 × 86 | |
| **Eyes and lashes** | **460** | 500 |
| `shadow_hair` (cap 416, crown 1,062, fillers 354, back 812, sides 920, bangs 708) | 4,272 | |
| `shadow_hair_forelock` | 142 | |
| **Hair** | **4,414** | 4,500 |
| **HEAD collection** | **7,410** | 7,600 |

Whole model 84,424 after modifiers; the rest is still Stage 2 blocks, to be
brought into budget by the end of 3c. Full table:
`art/characters/shadow/previews/stage3a_counts.txt`.

### Known limits

- Brows read only faintly in clay; they are painted in Stage 4.
- Workbench shows faint streaks at the eye corners (the lid dent meeting the
  flat face); check under the toon shader in Stage 6.
- The hair is cleaner and more separated into spikes than the painted
  picture, which has many fine strands; the bangs are fewer and more regular
  than drawn. Locks intersect at their roots, which shows as small ink lines.
- At the game camera the head is about 18 px; the crown spikes carry the read.

### Notes for 3b and 3c (DEC-0005)

- **3b:** the chest emblem is the glowing violet four-point star with a
  white-hot core (separate emissive object, part 8 in 1.1); the armour is the
  segmented scale plates of the picture (downward chevrons, glowing seams
  densest round the emblem), not the "fang crown" motif.
- **3c:** the high, soft, folded collar open in a V with crimson piping (parts
  5 and 6 in 1.1); the coat with jagged tears **and see-through holes** (this
  needs transparency or real holes in the mesh; check with the outline,
  risk 1.10); the curved daggers as drawn (hollow edge, hooked tip, small back
  hooks, spiked pommel); sword pommel, guard and tassel as drawn (part 27 to 29).
- **VFX:** violet lightning on the daggers is allowed again (VFX Artist).

### Previews

All in `art/characters/shadow/previews/`:

- `stage3a_sheet.png`: overview with labels.
- `stage3a_head_vs_stitch.png`: the head front beside the Stitch picture.
- `stage3a_head_front/tq/side/rear/top.png`: head close-ups.
- `stage3a_front/side/rear/tq.png`: full views.
- `stage3a_game.png`, `stage3a_game_small.png`, `stage3a_game_small_x4.png`:
  game camera, enlarged and at real size (101 px tall).

---

## Stage 3b: detailed armour

Status: done, not a gate (Stage 4 is the next review). File:
`art/characters/shadow/blender/shadow_v023.blend`. Design reference:
`art/characters/shadow/reference/stitch_shadow_turnaround.jpg` (primary,
DEC-0005) and `stitch_shadow_front/back/left/right.jpg`. Stage 3a face and hair
(`shadow_v015.blend`) were left untouched.

### Steps

| Step | Script | Versions | What |
|---|---|---|---|
| 09 | `09_chest_emblem.py` | v016–v018, v021 | `shadow_chest_armour` (fitted inner cuirass, upper chest yoke & clavicle plates, 4-tier front central chevron spine, 4-tier oblique rib scales, side-flank scales, back scapular carapace, 4-tier lumbar chevrons) and separate `shadow_chest_emblem` (faceted 4-point star). Outward torso raycast via `BVHTree` eliminates arm hits and clipping |
| 10 | `10_shoulders.py` | v019, v022 | `shadow_pauldron_L/R` replacing Stage 2 `shadow_pauldron_*` and `shadow_pauldron_spike_*` blocks: 3 overlapping curved sculpted lames with dorsal crest, pointed rims, bold swept-upward outer wing-spike (`\|x\| ≈ 0.308, z ≈ 1.660`), and stepped Lame 2 winglet |
| 11 | `11_arms_gauntlets.py` | v020, v023 | `shadow_upper_arm_L/R` (fitted under-sleeve + 3 overlapping chevron bicep plates), `shadow_forearm_L/R` (tapered vambrace + 2 layered chevron plates + 3 swept-back saw-tooth dorsal blade fins), and `shadow_gauntlet_L/R` (symmetric neutral A-pose armoured gauntlets replacing Stage 2 `shadow_hand_L/R`: wrist cuff, palm, sculpted dorsal metacarpal & knuckle-guard plate, articulated thumb + 4 fingers with 3 overlapping dorsal segment plates each) |

### Construction & sockets

- **Zero modifiers on all S-03b meshes:** every new armour object is built as a
  closed, low-to-mid-poly mesh directly (`cage == evaluated`), with smooth
  shading on curved plates and flat faceted crystal shading on
  `shadow_chest_emblem`.
- **Body fit:** torso plates and arm guards are projected outward from the
  spine/arm centrelines onto the evaluated `shadow_body` mesh via `BVHTree`,
  leaving zero clipping and zero floating gaps, while keeping back plates clear
  of `shadow_scabbard` (`y ≥ 0.137`).
- **Separate emissive emblem:** `shadow_chest_emblem` is its own mesh object in
  `ARMOUR` (`outline_scale = 0.35`, custom property `socket_chest_emblem` at
  the star core, pointing `-Y`) so Stage 4 materials and Godot VFX can pulse
  and flare it independently.
- **Gauntlet sockets:** `shadow_gauntlet_L/R` are modelled symmetrically in
  neutral A-pose (palms facing down/in, fingers relaxed) and carry
  `socket_hand` and `socket_palm` custom properties (plus `grip_center`,
  `grip_axis`, `blade_dir`, `blade_up` on `shadow_gauntlet_R`) for Stage 3c/5.

### Counts (`report.py`, v023; all S-03b parts have no modifiers, so stored = exported)

| Part | Triangles | Budget (1.7) |
|---|---|---|
| `shadow_chest_armour` | 1,848 | 3,000 |
| `shadow_chest_emblem` | 96 | 200 |
| `shadow_pauldron_L/R` | 2 × 644 = **1,288** | 2,000 |
| `shadow_upper_arm_L/R` | 2 × 300 = 600 | |
| `shadow_forearm_L/R` | 2 × 526 = 1,052 | |
| **Upper-arm + forearm guards & fins** | **1,652** | 2,200 |
| `shadow_gauntlet_L/R` | 2 × 692 = **1,384** | 2,000 |
| **Total S-03b new armour** | **6,268** | **9,400** |
| **HEAD + S-03b ARMOUR combined** | **13,678** | **17,000** |

Whole model in `shadow_v023.blend`: **19,811 cage / 66,196 evaluated**
triangles (down from 84,424 in v015). The remaining evaluated weight is in the
Stage 2 blocks (`shadow_body` 22,208, `shadow_coat` 18,624, `shadow_collar`
8,192, `shadow_boot_L/R` 1,760, `shadow_belt` 528), which S-03c replaces and
brings inside the 31k total budget. Full table:
`art/characters/shadow/previews/stage3b_counts.txt`.

### Notes for S-03c

- `shadow_dagger_R` still sits at its Stage 2 fist display position (it now
  passes near the neutral A-pose `shadow_gauntlet_R`); S-03c rebuilds and
  places the curved daggers and sword/scabbard cleanly.
- `shadow_belt`, `shadow_collar`, `shadow_coat`, `shadow_boot_L/R`, and
  `shadow_body` (converting visible cloth gaps into low-poly `under-suit` and
  deleting faces hidden under armour) remain Stage 2 blocks to be finalised in
  S-03c alongside thigh plates, knee guards, and greaves.
- With HEAD (7,410) + S-03b ARMOUR (6,268) = **13,678 tris**, S-03c has
  **~17,200 tris** of headroom remaining to hit the ~30.9k LOD0 target.

### Previews

All in `art/characters/shadow/previews/`:

- `stage3b_front.png`, `stage3b_side.png`, `stage3b_rear.png`,
  `stage3b_tq.png`, `stage3b_tq_l.png`: full-body turnaround views.
- `stage3b_armour_front.png`, `stage3b_armour_tq.png`,
  `stage3b_armour_rear.png`: close-ups of the chest cuirass, star emblem, and
  layered pauldrons.
- `stage3b_game.png`, `stage3b_game_small.png`, `stage3b_game_small_x4.png`:
  game camera (55° down, 17 m away), enlarged and at real size (101 px tall).
- `stage3b_counts.txt`: full per-object triangle count report.

---

## Stage 3c: collar, under-suit, waist/coat, legs/boots, weapons & final Stage 3 cleanup

Status: **done — Stage 3 complete** (next gate: Stage 4 materials & textures).
File: `art/characters/shadow/blender/shadow_v028.blend`. References:
`art/characters/shadow/reference/stitch_shadow_turnaround.jpg`,
`stitch_shadow_front/back/left/right.jpg`, and
`art/characters/shadow/reference/stitch_dagger_4view.jpg`.

### Steps

| Step | Script | Versions | What |
|---|---|---|---|
| 12 | `12_collar_undersuit.py` | v024 | `shadow_collar` (692 tris: high softly flared folded cloth collar with narrow front V-slit, replacing 8,192-tri Stage 2 subsurf block) and `shadow_body` (1,340 tris: clean watertight low-poly under-suit matching Stage 2 evaluated dimensions, replacing 22,208-tri `subsurf:2` block) |
| 13 | `13_waist_coat.py` | v025 | `shadow_belt` (672 tris: sculpted waist cinch band, sharp pointed front obsidian belly buckle, back lumbar V-buckle, and 2 overlapping angled hip/tasset plates per side) and `shadow_coat` (1,824 tris: 6 draped, flaring split dark-violet coat tail panels with subtle cloth folds and jagged flame-torn hem, ~7.5 mm solid thickness, replacing 18,624-tri Stage 2 block) |
| 14 | `14_legs_boots.py` | v026 | `shadow_leg_armour_L/R` (644 × 2 = 1,288 tris: 3 overlapping diagonal thigh scale plates, faceted diamond knee poleyn with upward horn crest, sculpted shin/calf greaves projected onto `shadow_body` via `BVHTree`) and `shadow_boot_L/R` (216 × 2 = 432 tris: armoured sabaton boots with flat sole, overlapping faceted instep & pointed obsidian toe-cap, replacing Stage 2 subsurf boot blocks) |
| 15 | `15_weapons_cleanup.py` | v027, v028 | `shadow_dagger_L/R` (228 × 2 = 456 tris: curved fang daggers from `stitch_dagger_4view.jpg` — spiked pommel, wrapped grip, swept crescent cross-guard, deep choil cutout, 2 dorsal barbs, stepped mid-spine crest; v028 fixed left-dagger mirror symmetry so both sit symmetrically in reverse grip at `shadow_gauntlet_L/R` with `trail_base`/`trail_tip` properties), `shadow_katana` (216 tris: hooked obsidian pommel, long two-handed grip, swept angular cross-guard, flared ricasso, single-edged blade) and `shadow_scabbard` (142 tris: fitted back scabbard clear of armour/coat; replaces Stage 2 `shadow_sword` & `shadow_sword_tassel`). Verified zero modifiers on all meshes |

### Final Stage 3 Counts (`report.py`, `shadow_v028.blend` — zero modifiers, `cage == evaluated`)

| Object | Collection | Triangles | Budget (1.7) |
|---|---|---:|---:|
| `shadow_head` + `shadow_ear_L/R` | HEAD | 2,536 | 2,600 |
| `shadow_eye_L/R` + `shadow_lash_L/R` | HEAD | 460 | 500 |
| `shadow_hair` + `shadow_hair_forelock` | HEAD | 4,414 | 4,500 |
| `shadow_body` (under-suit) | BODY | 1,340 | 2,200 |
| `shadow_collar` | OUTFIT | 692 | 800 |
| `shadow_coat` | OUTFIT | 1,824 | 2,800 |
| `shadow_boot_L/R` | OUTFIT | 432 | *(with shins)* |
| `shadow_chest_armour` | ARMOUR | 1,848 | 3,000 |
| `shadow_chest_emblem` | ARMOUR | 96 | 200 |
| `shadow_pauldron_L/R` | ARMOUR | 1,288 | 2,000 |
| `shadow_upper_arm_L/R` + `shadow_forearm_L/R` | ARMOUR | 1,652 | 2,200 |
| `shadow_gauntlet_L/R` | ARMOUR | 1,384 | 2,000 |
| `shadow_belt` (waist & hip tassets) | ARMOUR | 672 | 1,500 |
| `shadow_leg_armour_L/R` (thighs, knees, greaves) | ARMOUR | 1,288 | 3,600 *(incl. boots = 1,720)* |
| `shadow_dagger_L/R` | WEAPONS | 456 | 1,200 |
| `shadow_katana` + `shadow_scabbard` | WEAPONS | 358 | 1,800 |
| **TOTAL (whole model, LOD0)** | **ALL** | **20,740** | **30,900 (cap 34,000)** |

By collection: `ARMOUR` 8,228, `HEAD` 7,410, `OUTFIT` 2,948, `BODY` 1,340,
`WEAPONS` 814. **Every single part is under its individual budget**, zero
modifiers remain, and the whole model sits **10,160 triangles under the 30.9k
target**. Note: the 4 weapon objects intentionally retain world-space
placement transforms (`matrix_world`) so their local origins remain at the grip
centre for Stage 5 socket parenting. Full table:
`art/characters/shadow/previews/stage3c_counts.txt`.

### Previews

All in `art/characters/shadow/previews/`:

- `stage3c_front.png`, `stage3c_side.png`, `stage3c_rear.png`,
  `stage3c_tq.png`, `stage3c_tq_l.png`: full-body turnaround views.
- `stage3c_legs_front.png`, `stage3c_legs_tq.png`, `stage3c_legs_side.png`:
  close-ups of the thigh plates, knee guards, greaves, sabaton boots, and coat hem.
- `stage3c_game.png`, `stage3c_game_small.png`, `stage3c_game_small_x4.png`:
  game camera (55° down, 17 m away), enlarged and at real size (102 px tall).
- `stage3c_counts.txt`: full per-object triangle count report.

---

## Stage 4: UVs, painterly materials, textures & emissive slots

Status: **done — Stage 4 review complete** (before Stage 5 rigging).
File: `art/characters/shadow/blender/shadow_v031.blend`. References:
`art/characters/shadow/reference/stitch_shadow_turnaround.jpg` (DEC-0005),
`stitch_dagger_4view.jpg`, and `stitch_dagger_infused.jpg`.

### Steps

| Step | Script | Versions | What |
|---|---|---|---|
| 16 | `16_uv_unwrap.py` | v029 | Clean non-overlapping UVs on all 31 meshes: planar `-Y` projection centred on `socket_eye` for `shadow_eye_L/R` (keeps concentric rings round), seamless front-centred cylindrical UV for `shadow_head`, front-planar UV for `shadow_chest_emblem`, cylindrical UV for `shadow_collar` (crimson piping alignment), outer/inner-split panel UV for `shadow_coat`, analytical local `(spine->edge, pommel->tip)` UV for `WEAPONS`, and Smart UV Project (`60°`, `0.02` margin) for remaining armour/hair/body meshes |
| 17 | `17_materials_textures.py` | v030, v031 | Generated 14 painterly PNG textures in `art/characters/shadow/textures/` and built 11 Principled BSDF material slots (with separate emissive slots for right eye, left eye, and chest emblem). v031 refined skin exposure/shading, deepened the left-eye violet concentric rings, narrowed the crimson collar piping, darkened the under-suit, and restrained the armour violet seam glow |
| — | `render_stage4_eevee.py` | — | Blender 5.3 EEVEE 3-point dark-slate studio renderer for shaded/textured/emissive Stage 4 previews (`stage4_*.png`) |

### Material slots (11 character materials; standard Principled BSDF for clean glTF export)

| Material | Assigned objects | Emissive | Key look |
|---|---|---|---|
| `M_shadow_skin` | `shadow_head`, `shadow_ear_L/R` | No | Pale cool anime skin (`#D8BEB5`), sharp frowning dark brows, subtle nose/socket/lip shading |
| `M_shadow_lash` | `shadow_lash_L/R` | No | Crisp ink-black upper lashes (`#090B10`) |
| `M_shadow_hair` | `shadow_hair`, `shadow_hair_forelock` | No | Deep dark-black spiky hair with subtle vertical strand grain & cool blue-slate sheen |
| `M_shadow_eye_R` | `shadow_eye_R` | **Yes (2.6)** | Separate emissive slot — glowing **crimson red** iris (`#E11D48` / `#FF4569`), dark pupil & catchlight |
| `M_shadow_eye_L` | `shadow_eye_L` | **Yes (2.4)** | Separate emissive slot — glowing **pale violet with concentric rings** (`#AE85FF` / `#7C3AED`, DEC-0005) |
| `M_shadow_emblem` | `shadow_chest_emblem` | **Yes (5.2)** | Separate emissive slot — white-hot core (`#F8F0FF`) radiating into Void Violet (`#9E52FF` / `#7C3AED`) |
| `M_shadow_armour` | `shadow_chest_armour`, `pauldron_L/R`, `upper_arm_L/R`, `forearm_L/R`, `gauntlet_L/R`, `belt`, `leg_armour_L/R`, `boot_L/R` | Subtle (0.45) | Deep obsidian metallic plates (`#0B0E15`, `Metallic=0.58, Roughness=0.34`), subtle violet-slate edge wear & restrained violet seams |
| `M_shadow_undersuit` | `shadow_body` | No | Matte dark charcoal under-suit (`#14161F`, `Roughness=0.86`) |
| `M_shadow_collar` | `shadow_collar` | No | Dark folded charcoal cloth with slender **Blood Crimson (`#C8163E`) piping** along front V-slit & top rim |
| `M_shadow_coat` | `shadow_coat` | No | Dark obsidian-slate outer cloth with vertical drape strokes + deep violet (`#2E1A5E`) & subtle teal (`#14B8A6`) inner lining |
| `M_shadow_weapons` | `shadow_dagger_L/R`, `shadow_katana`, `shadow_scabbard` | **Yes (2.6)** | Dark obsidian blades (`Metallic=0.72, Roughness=0.28`), wrapped leather grips, glowing violet cutting-edge & fuller accents |

### Textures (`art/characters/shadow/textures/`, 14 PNGs)

| File | Size | Use |
|---|---|---|
| `shadow_armour_albedo.png` | 2048×2048 | Painterly obsidian armour base colour |
| `shadow_armour_emissive.png` | 1024×1024 | Restrained glowing violet armour seam accents |
| `shadow_skin_albedo.png` | 1024×1024 | Pale cool anime skin, frowning brows, subtle facial shading |
| `shadow_collar_albedo.png` | 1024×1024 | Dark woven collar cloth + crimson piping |
| `shadow_coat_albedo.png` | 1024×1024 | Outer obsidian-slate coat + inner deep-violet/teal lining |
| `shadow_weapons_albedo.png` | 1024×1024 | Obsidian blade metal, grip wrap bands, violet edge bevel |
| `shadow_weapons_emissive.png` | 512×512 | Glowing violet cutting-edge & fuller rune accents |
| `shadow_hair_albedo.png` | 512×512 | Dark-black vertical hair strand grain & cool sheen |
| `shadow_eye_R_albedo.png` / `_emissive.png` | 512×512 | Crimson red right eye colour & emission |
| `shadow_eye_L_albedo.png` / `_emissive.png` | 512×512 | Concentric-ringed pale violet left eye colour & emission |
| `shadow_emblem_albedo.png` / `_emissive.png` | 512×512 | Four-point star violet emblem colour & emission |

### Counts (`report.py`, `shadow_v031.blend`)

- **Triangles:** **20,740** (`cage == evaluated`, zero modifiers, well within the 30,900 target / 34,000 cap).
- **Materials:** 11 character materials (+ `M_shadow_ref` on `REF_concept`).
- **Textures:** 14 generated PNGs (total ~4–5 MB compressed VRAM in Godot).
- Full report: `art/characters/shadow/previews/stage4_counts.txt`.

### Previews (`art/characters/shadow/previews/`, EEVEE)

- `stage4_front.png`, `stage4_side.png`, `stage4_rear.png`, `stage4_tq.png`:
  full-body shaded, textured, and emissive turnaround views.
- `stage4_head_front.png`: face close-up showing painted brows, glowing
  crimson right eye, concentric-ringed pale violet left eye, dark-black spiky
  hair, and slender crimson collar piping.
- `stage4_game.png`: 55° top-down gameplay camera view.

---

## Stage 5: humanoid armature, skin weights, sockets & deformation tests

Status: **done — ready for Stage 6 Godot export**. File:
`art/characters/shadow/blender/shadow_v033.blend` (saved cleanly in neutral
A-pose rest pose).

### Steps

| Step | Script | Version | What |
|---|---|---|---|
| 18 | `18_rig_sockets.py` | v032 | Built Godot 4.8 humanoid-compatible armature `shadow_rig` in `RIG` collection (55 bones: 44 deforming + `Root` + 10 non-deforming `socket_*` bones) |
| 19 | `19_skin_weights.py` | v033 | Bound and skin-weighted all 31 meshes to `shadow_rig` (`Armature` modifier with `preserve_volume = True`, strictly max 4 normalized weights per vertex for Godot 4.8) |
| — | `render_stage5_poses.py` | — | Non-destructive EEVEE deformation test renderer (run, cross-slash, crouch/dash poses; never saves over `shadow_v033.blend`) |

### Bone hierarchy (`shadow_rig` — 55 bones total: 44 deforming, 11 non-deforming)

- **Core spine (7):** `Root` (non-deform) → `Hips` → `Spine` → `Chest` → `UpperChest` → `Neck` → `Head`
- **Face & hair (4):** `LeftEye`, `RightEye` (parent `Head`), `Forelock_01` → `Forelock_02` (parent `Head`)
- **Arms L & R (8):** `Left/RightShoulder` (parent `UpperChest`) → `Left/RightUpperArm` → `Left/RightLowerArm` → `Left/RightHand`
- **Legs L & R (8):** `Left/RightUpperLeg` (parent `Hips`) → `Left/RightLowerLeg` → `Left/RightFoot` → `Left/RightToes`
- **Coat tails (18):** 6 chains × 3 bones (`Coat_{Front,Side,Back}_{L,R}_01` → `_02` → `_03`, parent `Hips`)
- **Attachment sockets (10, non-deforming `use_deform = False`):**

| Socket bone | Parent | World position in A-pose `(X, Y, Z)` m | Use |
|---|---|---|---|
| `socket_hand_L` | `LeftHand` | `(+0.642, +0.000, +1.011)` | Left dagger / hand weapon attachment |
| `socket_hand_R` | `RightHand` | `(-0.642, +0.000, +1.011)` | Right dagger / katana attachment |
| `socket_palm_L` | `LeftHand` | `(+0.624, +0.000, +1.017)` | Left-hand spell casting VFX |
| `socket_palm_R` | `RightHand` | `(-0.624, +0.000, +1.017)` | Right-hand spell casting VFX |
| `socket_back_weapon` | `UpperChest` | `(-0.150, +0.152, +1.565)` | Back-mounted katana & scabbard |
| `socket_chest_emblem` | `UpperChest` | `(+0.000, -0.142, +1.403)` | Star emblem pulse & transformation VFX |
| `socket_eye_L` | `Head` | `(+0.040, -0.079, +1.729)` | Left ringed-violet eye flare VFX |
| `socket_eye_R` | `Head` | `(-0.040, -0.079, +1.729)` | Right crimson eye flare VFX |
| `socket_feet` | `Root` | `(+0.000, +0.000, +0.000)` | Footstep, dash trail & ground aura VFX |
| `socket_crown` | `Head` | `(+0.000, +0.000, +2.020)` | Ultimate crown / status VFX above hair |

### Skin-weighting summary (max 4 influences/vertex, normalized)

- **Rigid plates & weapons (zero armour collapse):** `shadow_head`/`ear`/`lash`/`hair` (`Head 1.0`), `shadow_eye_L/R` (`Left/RightEye 1.0`), `shadow_chest_emblem` (`UpperChest 1.0`), `shadow_pauldron_L/R` (`0.72 Shoulder + 0.28 UpperArm`), `shadow_upper_arm_L/R` (`UpperArm 1.0`), `shadow_forearm_L/R` (`LowerArm 1.0`), `shadow_gauntlet_L/R` (`Hand 1.0`), `shadow_dagger_L/R` (`Left/RightHand 1.0`), `shadow_katana`/`shadow_scabbard` (`UpperChest 1.0`).
- **Articulated & cloth parts (smooth weights):** `shadow_chest_armour` (`Spine`/`Chest`/`UpperChest`), `shadow_belt` (`Hips`/`Spine`), `shadow_collar` (`UpperChest`/`Neck`/`Head`), `shadow_leg_armour_L/R` (rigid thigh/greave, 50/50 knee poleyn tracking), `shadow_boot_L/R` (`Foot`/`Toes`/`LowerLeg`), `shadow_coat` (`Hips` + 6 coat-tail chains), `shadow_hair_forelock` (`Head` → `Forelock_01..02`), `shadow_body` (analytical limb/torso capsule weights).

### Deformation tests (`art/characters/shadow/previews/`, EEVEE)

- `stage5_pose_run.png`: sprint stride with opposite arm/leg swing, bent knees, and trailing coat tails — clean joint bending, zero tearing.
- `stage5_pose_slash.png`: wide combat lunge with raised slashing arm and twisted torso — clean pauldron clearance, rigid dagger tracking.
- `stage5_pose_dash.png`: deep 88° crouch/dash with swept-back arms and flaring coat — diamond knee guards track cleanly, zero armour collapse.
- `stage5_counts.txt`: full count & armature report (`20,740` tris, `55` bones).

---

## Stage 6: Godot 4.8 `.glb` export & starter animation clips

Status: **done — Shadow model exported and verified in Godot 4.8** (ready for
S-07 Systems hookup / wrapper scene). Files:
- Blender source: `art/characters/shadow/blender/shadow_v034.blend`
- Exported glTF 2.0 binary: `assets/characters/shadow/shadow.glb` (**4.14 MB**,
  embedded PNG textures, 31 meshes, 55-bone `shadow_rig`, 4 NLA animation clips)
- Export script: `art/characters/shadow/scripts/20_export_glb.py`

### Starter animation clips (30 fps, in-place, NLA tracks on `shadow_rig`)

| Clip | Frames | Duration | Loop | Contact frame | Description |
|---|---:|---:|---|---|---|
| `idle` | 1–49 | 1.60 s | Yes | — | Subtle heroic breathing, relaxed dual-dagger combat poise, gentle coat & forelock sway |
| `run` | 1–21 | 0.67 s | Yes | — | Dynamic 2-step forward sprint stride, counter-rotating torso, dual-dagger poise, trailing coat |
| `attack` | 1–12 | 0.37 s | No | **Frame 5** (0.13 s) | Fast twin-dagger cross-slash lunge with anticipation wind-up, torso twist, and recovery |
| `dash` | 1–11 | 0.33 s | No | — | Low predatory forward shadow-dash crouch (88° knee bend), arms & coat swept back |

### Export settings & verification

- **Transforms:** Applied on all 31 exported meshes + `shadow_rig`
  (`Objects with unapplied rotation/scale: none`).
- **glTF 2.0 flags:** `export_format='GLB'`, `use_selection=True` (excludes
  `REF` collection), `export_texcoords=True`, `export_normals=True`,
  `export_materials='EXPORT'`, `export_skins=True`, `export_animations=True`,
  `export_animation_mode='NLA_TRACKS'`, `export_yup=True`,
  `export_def_bones=False` (preserves `Root` and all 10 `socket_*` bones as
  `Skeleton3D` bones for `BoneAttachment3D`), `export_image_format='AUTO'`.
- **Orientation note for S-07:** The model faces `-Y` in Blender, which maps to
  `+Z` in glTF (`+Y` up). Rotate the model child `180°` around `Y` inside the
  Godot wrapper scene (`shadow_model.tscn`) to face Godot's `-Z` gameplay
  forward.
- **Godot 4.8 import check:** Ran
  `Godot_v4.8-stable_win64_console.exe --headless --path . --import` —
  `shadow.glb` imported cleanly with **exit code 0 and zero errors**.
- **Final counts (`stage6_counts.txt`):** **20,740 triangles** (`cage == evaluated`),
  **55 bones** (44 deforming, 10 `socket_*` + `Root`), **11 character materials**,
  **14 embedded PNG textures**, **4 NLA animation clips**.

---

## Later stages

Filled in as each stage is done: measured triangle counts per object,
materials, textures and sizes, bone names, sockets with exact positions,
animation clips with contact frames, export settings, and limits other roles
need to know.
