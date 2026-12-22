# Storm champion: technical report

> UE5 production follows [the migration plan](../unreal.md). Preserve the design and use Godot details only for parity.

**REF-2 · Storm duo references.** Use [Susanomodel.zip](../../art/reference/stitch/Susanomodel.zip)
for the six views, profile, face, dragon arm and spectral design. The Blender
setup planes use [the front target](../../art/characters/storm/reference/target_duo_front_2026-12-20.webp).
Earlier turnaround filenames are historical and can be recovered from commit
`28cd5e8`. The animation and VFX sources remain in place.

Written by the Blender Artist. Stage 1 reads the Stitch pictures and sets the
build plan. Later stages add measured counts, bones, sockets and animation
clips. Pipeline rules: [asset-pipeline.md](../asset-pipeline.md). Terms
(triangle, LOD, draw call, socket, inverted hull, and so on) are explained at
the top of [shadow-tech.md](shadow-tech.md). "Right" and "left" always mean
**the character's own** right and left.

The spirit companion is a separate asset (asset-pipeline.md section 8). She
is planned here because she belongs to this champion.

## 1. Stages

| Stage | Status |
|---|---|
| 1 Reference analysis | **Approved** (DEC-0006, 2026-12-19) |
| 2 Base character | **Approved & committed** (`storm_v007.blend`, `spirit_v005.blend`) |
| 3 Detailed modelling | **Approved & committed** (`storm_v011.blend`, `spirit_v008.blend`; all modifiers applied) |
| 4 Materials and textures | **Approved & committed** (`storm_v012.blend`, `spirit_v009.blend`) |
| 5 Rig, weights & sockets | **Approved & committed** (`storm_v013.blend`, `spirit_v010.blend`) |
| 6 Godot export | **Done** (`storm_v014.blend` → `assets/characters/storm/storm.glb`; `spirit_v011.blend` → `assets/characters/storm/spirit.glb`; Godot 4.8 import & smoke test verified) |

---

## 2. What the Stitch pictures show

### 2.0 Sources

| File | Size | What it is |
|---|---|---|
| `art/characters/storm/reference/stitch_shadow_storm_dungeon_crawler_storm_ingame_model.png` | 348 × 550 | **The newer design**, so it wins where the pictures disagree. One three-quarter view from above, mid-stride, on a grass-and-stone floor. Head about 55 px tall |
| `art/characters/storm/reference/concept_stitch.png` | 896 × 1200 | Older painting: storm crouched in front, the spirit above him, lightning, petals, a dragon's eyes in the sky |
| `art/reference/stitch/stitch_shadow_storm_dungeon_crawler_storm_ability_vfx_concepts.html` / `.png` | 2560 × 6074 | The ability sheet: a model reference card ("In-game 3D model reference"), its palette swatches, five ability cards. Concept A is the selected one in every card |
| `…_storm_vfx_lmb.jpg`, `_space.jpg`, `_rmb.jpg`, `_q.jpg`, `_r.jpg` | 1376 × 768 each | One painting per ability, seen from about the game camera's angle. Storm and the spirit are about 300 to 450 px tall. **The only pictures of the spirit apart from the concept** |

Model reference card text: "Windswept white hair, dark visor, navy-gold
martial arts gi with prayer beads, translucent glowing turquoise dragon-scale
right arm, and serene Spirit Wife companion channeling wind ribbons behind
him."

Annotated sheets: `crops/30_parts_map_storm.png` (23 parts on the in-game
picture) and `crops/31_parts_map_spirit.png` (11 parts on the concept). The
part numbers below (#) match those sheets. Full crop list at the end of this
file.

### 2.1 Proportions and build

- **Not measurable with any accuracy.** The in-game picture is seen from
  above, mid-stride, so the head is nearer the camera and the trailing leg
  runs down the image. The concept is crouched and foreshortened.
- Rough reading from the in-game picture: crown at y ≈ 48, chin at y ≈ 103
  (head ≈ 55 px), lowest sole at y ≈ 540. That suggests **about 7.5 to 8
  heads**. The top-knot rises about 0.7 of a head above the hair.
- Build: athletic and lean-muscular, broad shoulders, narrow waist, long legs.
  Pecs and abs show in the open gi. Not bulky.
- **Stitch gives no height** and no size compared with shadow (1.85 m to the
  crown). Listed in section 4.

### 2.2 Head and face (#5)

- Only the lower face is visible: straight nose, firm jaw and chin, small
  closed mouth, light skin.
- The visor covers the eyes and brows completely in every picture. There is no
  view of his eyes anywhere in Stitch.

### 2.3 Hair (#1 to #3)

| | In-game picture (wins) | Concept | Paintings |
|---|---|---|---|
| Colour | White with a cool lavender tint | Silver-white | White |
| Top | **Tall top-knot standing up**, tied with a purple band | No top-knot | Top-knot; in Space and Q it trails back as a long white ponytail |
| Fringe | Swept forward over the forehead, ends at the visor | Spiky, swept forward and to his left, over the visor | Swept forward |
| Sides and back | Short at the sides; back not shown | Short, spiky | Short |

### 2.4 Visor (#4)

The three sources disagree on what it is:

- **In-game picture:** dark lenses in a gold frame, the frame dipping to a
  **V point over the nose bridge**. Rigid, like eyewear or a mask.
- **Concept:** a dark mask band with silver rims, sharp at the outer corners.
- **Paintings:** a plain black cloth band across the eyes (a blindfold).
- The sheet text says "dark visor".

### 2.5 Gi, left shoulder and left arm (#6 to #11)

- **Gi top** worn wide open: bare chest (pecs, abs) down to the sash. Body of
  the gi cream-white; a broad **gold lapel band** runs from the left shoulder
  down to the waist. The right side is covered by the dragon arm's pattern
  (section 2.9), so it is unclear whether the gi has a right sleeve or right
  panel.
- **Left shoulder guard:** gold, with a flared spike rising above the shoulder
  (in the concept a taller gold plate).
- **Left sleeve:** long, navy, with gold scroll trim at the upper arm.
- **Left bracer:** a gold cuff plus a long silver-white plate along the
  forearm. In the concept it is larger: a gold bracer with a big white oval
  disc and two sickle-shaped hooks.
- **Left glove:** dark brown, with gold pointed knuckle caps. In the concept a
  segmented bronze claw gauntlet.

### 2.6 Prayer beads (#17)

Large round beads, roughly fist-sized against the body, on a black cord, with
tan (concept: gold) spacer discs between them. Lavender-purple in the in-game
picture, dark navy with gold caps in the concept. About 7 are visible across
the front and his right hip; the back is never shown, so the total count is
unknown. The string sits on the sash and dips slightly at the front.

### 2.7 Belt, sash and tabards (#16, #18, #19)

- **Sash (obi):** wide, dusky purple, from the navel to the hips.
- **Tabards:** white cloth with a painted dragon-scale pattern and gold
  borders. Visible: one long narrow panel at the front (to below the knee,
  ragged hem) and one shorter, wider panel over the right thigh. The paintings
  show panels at the front and both sides. The back is never shown.

### 2.8 Legs and feet (#20 to #23)

- **Trousers:** fitted, navy-violet, with thin gold line patterns curving round
  the thighs and a circle motif at the knee.
- **Shin guards:** a bronze strip down the front of each shin, starting at the
  knee.
- **Feet: shoes**, not bare: dark slate, flat soles, gold edging, a flared
  ankle cuff. (champions.md 3.1 says barefoot with wrapped shins; Stitch wins.)

### 2.9 The dragon-scale arm (#12 to #15)

- **In-game picture:** the whole right arm, shoulder to fingertips, is glowing
  blue. A **dragon head sits on the shoulder** (an eye, a swept-back horn or
  fin pointing up). The dragon's body coils from the shoulder **over the right
  side of the chest** in a spiral. The arm is deep electric blue with a lighter
  cyan band of scales spiralling round it. The hand is the brightest part,
  cyan, with distinct fingers. It reads as **opaque glowing**, not see-through.
- **Concept and paintings (RMB, Q):** translucent, with tall blade-like **fins**
  at the shoulder and along the forearm, scale rows, lightning crawling over it.
  In the concept the right chest under it shows violet-blue scales.
- **Unclear:** whether a normal arm is visible inside the energy; where the
  energy ends on the chest; whether the fins and the shoulder head are part of
  the arm or an effect.

### 2.10 The spirit companion

Sources: the concept (`crops/13_concept_spirit.png`, `31_parts_map_spirit.png`)
and the five paintings (`crops/21_paintings_spirit.png`). **There is no model
picture of her.**

| Part | What the pictures show |
|---|---|
| Hair (#1) | Long, silver-white with a lavender tint, flowing to the waist or longer |
| Ears (#2) | Pointed, elf-like |
| Forehead mark (#3) | A **glowing crescent** (opening upward) in a small ring, centred on the forehead |
| Eyes (#4) | Glowing white, no pupils (concept); closed and serene in most paintings |
| Skin | Pale, lavender-tinted, glowing softly |
| Robe (#5, #6) | Kimono-like, dark indigo, worn off the shoulders, plunging neckline, collar trim with a violet and teal pattern |
| Sleeves (#7, #8) | Very wide, hanging sleeves |
| Sash (#9) | Grey-silver sash at the waist |
| Hands (#10) | Open, graceful, glowing fingertips. In Q she holds them together in front of her chest |
| Lower body | Concept: hidden. Space: the robe fades into translucent teal wind. Q: translucent legs and **bare feet**, floating |
| Ribbons (#11) | Long teal and pink ribbons, glowing and see-through, around her and trailing from her arms. The sheet calls them "wind ribbons"; champions.md calls them "silk ribbons" |
| Size and position | About his size in the paintings, floating behind him at shoulder height or above |

### 2.11 Colours (sampled from the in-game picture, approximate)

| Area | Sampled | Note |
|---|---|---|
| Hair | `#EAF0FB` (lit), lavender tint | |
| Hair tie, beads | `#BCB9DB`, `#767ACD` | Lavender, violet |
| Sash | `#3F3C67` | Dusky violet-navy |
| Trousers | `#2C2B46` | Navy-violet |
| Gold (shoulder guard, lapel) | `#B48C5D` | Muted gold |
| Arm: deep / light / hand | `#273E87` / `#71CDFA` / `#3DC7FC` | Highlights near `#E8FDFC` |
| Shoes | `#363632` | Dark slate |
| Spirit robe, trim, mark (concept) | `#312D45`, `#5D598D`, `#D5CFF4` | |

The ability sheet's own swatches are Storm Cyan `#5DE6FF`, Turquoise Wind
`#00CBE6`, Spirit Silver `#E0E2EC`. **Both differ from art-direction.md**
(Storm Slate `#1E293B`, Turquoise Wind `#22D3EE`, Electric Blue `#3B82F6`,
Antique Gold `#F59E0B`). The pictures also use a lot of violet and lavender
(sash, beads, trousers, hair tint), which art-direction.md gives to the shadow
champion. Listed in section 6.

### 2.12 What reads from the game camera

From the paintings, which sit near the game's angle, in order of strength:
the glowing cyan arm (the brightest thing on screen, it identifies him at
once), the white hair and top-knot, the purple bead ring at the waist, the
white tabards, the gold left shoulder. The face and visor are a few pixels.

### 2.13 Where the sources disagree

| Item | In-game picture (wins) | Concept | champions.md 3.1 (older doc) |
|---|---|---|---|
| Hair | White top-knot | Short spiky | Windswept white |
| Eyes | Covered by a gold-framed visor | Covered by a mask | Glowing turquoise eyes, jade-and-gold dragon-horn circlet |
| Gi | Cream-white top, navy left sleeve | Navy robe, gold trim | Sleeveless storm-navy gi |
| Left arm | Gold cuff, silver plate, dark glove | Large bracer with disc and hooks, claw gauntlet | Not described |
| Beads | Lavender-purple | Navy with gold caps | "Prayer beads at the waist" |
| Feet | Shoes | Not visible | Wrapped shins, barefoot |

champions.md section 0 swapped the blindfold for a circlet and glowing eyes.
That swap is not in Stitch, so under rule 9 it is not built unless the user
puts it into Stitch. The Director may want to update champions.md 3.1.

### 2.14 Model or effect

| Item | Modelled | Emissive slot | Godot VFX (VFX Artist) |
|---|---|---|---|
| Body, face, hair, visor, gi, left armour, sash, beads, tabards, trousers, shoes | Yes | No | No |
| Eyes | Yes (hidden while the visor stays) | Irises | Eye glow |
| Right arm: the arm itself | Yes, skin under the shell | No | No |
| Right arm: scale shell, shoulder dragon head, fins | Yes, **separate translucent mesh** | Whole shell, mask for scale lines and hand | Pulses, flares |
| Lightning on the arm and beads | No | No | Yes |
| Spirit companion | Yes, **separate asset** | Eyes, forehead mark, fingertips | Glow, fade, wind |
| Spirit's ribbons | Not decided (section 4): built as VFX unless Stitch says cloth | | Yes, by default |
| Claw trails, wind spirals, storm sphere, beam and its dragon head, ultimate dragon, vortex, floor cracks, petals | No | No | Yes (task VX-1) |
| Ground ring under him in the paintings, dragon eyes in the concept sky | No | No | Not part of the character |

---

## 3. Borrowed-look check (CLAUDE.md rule 1)

### 3.1 The storm figure

Together, these features read as **a famous game champion**, a blind monk
martial artist, and specifically as that champion's dragon-themed alternate
looks. Most identifying first:

1. **The dark band over the eyes** on a martial artist. It is that champion's
   signature (he is blind). Strongest single tell, present in every picture.
2. **One arm turned into glowing blue dragon energy,** with a dragon head on
   the shoulder and scales spiralling down the arm, while the other arm wears
   a gold gauntlet. That champion's dragon-themed alternate looks are built on
   exactly this idea. Together with item 1 it is close to unmistakable.
3. **The monk silhouette:** gi worn open to show the chest, wide low fighting
   stance, palm strikes and kicks. That is the champion's base archetype. The
   archetype alone is generic; with items 1 and 2 it confirms the reading.
4. **White hair tied in a tall top-knot,** which matches the hair of those
   dragon-themed alternate looks.
5. **Costume details:** navy-and-gold gi with a single gold shoulder guard,
   white tabards with gold borders hanging from a wide sash, large prayer beads
   at the waist. Each is common; together with 1 to 4 they match the same
   alternate looks.
6. **The pictures look like that game's own renders.** The in-game picture
   stands on that game's style of grass-and-flagstone map floor, and the LMB,
   Space and Q paintings put that game's style of ground ring under his feet.
   The in-game picture **may be a capture or a close redraw of an existing
   commercial model.** If so, renaming is not enough: nothing in it can be a
   modelling source, and the model must come from a changed Stitch design.
7. **The sheet's title and style line:** the title "Dragonmancer" is the name
   of a skin line in that same game (champions.md section 0 already lists it),
   and the card's subtitle "Smooth …-Style 3D Character" names that game.
   Our art direction is painterly dark-fantasy anime, not that game's style.

Items 1, 2 and 6 matter most. Changing only the colours or the hair would not
remove the reading while the eye band and the single dragon arm stay together.

### 3.2 The spirit companion

Weaker than the storm figure, listed so the user can judge:

- **A serene, floating woman spirit of wind with pointed ears and long pale
  hair** is also the core idea of another champion of the same famous game (a
  wind-spirit support). Her dark kimono and the crescent mark set her apart
  somewhat. Weak to moderate.
- **Long silver hair, pointed ears and a crescent mark on the forehead**
  together are the signature look of a well-known anime character family (a
  demon lord and his mother). Weak to moderate.

### 3.3 Words on the sheet

| Text on the sheet | Where | Borrows from |
|---|---|---|
| "Rasen-" in "Spiraling Rasen-Tempest" | RMB card title | A famous ninja anime's signature technique |
| "Rasengan-Inspired" | RMB card note | The same technique, named |
| "Kamehameha-Inspired" | Q card note | A famous martial-arts anime's signature beam |
| "Dragonmancer" | Sheet title and two effect texts | A skin line of the same famous game |
| "Smooth …-Style 3D Character" | Model card subtitle | Names that game |
| "Tempest" (in "Tempest Palm & Kick" and "Rasen-Tempest") | LMB and RMB titles | Also the name of one of that champion's abilities. A common word; **weak**, flagged because it adds to the same reading |
| "Dragon's Roar Beam" | Q title | Follows the pattern of that champion's ultimate ("Dragon's" plus one word). **Weak**, same reason |

Not borrowed as far as I know: "Gale Step", "Twin Dragon Ascension", "Wind
Charge", "Spirit Wife" (the sheet's descriptive term for the companion).

---

## 4. Missing from Stitch for modelling

| # | Missing | What it blocks |
|---|---|---|
| 1 | **A full-body front view in a neutral pose (A-pose), plain background,** of the changed design | The Stage 2 base: proportions, landmarks, silhouette. The only "model" picture is 348 × 550, from above, mid-stride, head 55 px |
| 2 | **Back and side views** | Back of the gi and sash, how the top-knot is tied, the bead string's full count and path, tabards at the back, the shoulder guard's back, trouser and shoe backs |
| 3 | **A face close-up**, and whether his eyes are ever shown (and what they look like) | Head and face structure, the eyes, the blink shape keys, eye sockets; if eyes show, the emissive eye slot |
| 4 | **Visor design**: rigid gold-framed visor, mask or cloth band (the three sources disagree) | The visor object, how it sits on the head and hair |
| 5 | **The dragon arm up close**: shoulder head, scale pattern, fins, whether a normal arm shows inside, where the energy ends on the chest, translucent or opaque glow | The shell mesh, its material and mask, the arm skin underneath, weights |
| 6 | **Hands**: the bare right hand inside the energy, the left glove open and closed | Hand topology, glove plates, fist and palm socket placement |
| 7 | **Left arm armour** close-up (the in-game version is about 40 px; the concept's is different) | Shoulder guard, bracer, glove |
| 8 | **Shoes** close-up (Stitch shows shoes; champions.md says barefoot) | Feet and shoes |
| 9 | **Prayer beads**: count, size, colour, path round the body | Beads and their bone chain |
| 10 | **Tabards**: number of panels and their layout all round | Tabard panels and their bone chains |
| 11 | **Height and build** compared with shadow (1.85 m to the crown) | Every measurement in Stage 2 |
| 12 | **The spirit's own model picture**: front and back in a neutral pose, a face close-up | The whole spirit model |
| 13 | **The spirit's lower body**: legs and bare feet (Q) or a robe fading into wind (Space) | Her body, robe length, the fade |
| 14 | **The spirit's ribbons**: cloth (modelled, with bones) or wind energy (VFX) | Whether ribbons are in her mesh and rig |
| 15 | **The spirit's size and float height** relative to him | Her scale, `socket_spirit_follow` position, readability from the game camera (a full-size figure behind his shoulder covers a lot of floor) |
| 16 | **A palette for both** that matches art-direction.md, or an art-direction change (section 2.11) | Stage 4 materials (not Stage 2) |

---

## 5. Build plan (holds whatever the user changes)

The plan builds the parts least likely to change first (body, hands,
trousers, shoes) and keeps every part on the borrowed-look list (visor, hair
and top-knot, arm shell, left armour, beads, tabards) as **its own object**,
so a Stitch change replaces one object instead of reworking the model. Same
method as shadow: one numbered Blender script per step in
`art/characters/storm/scripts/`, versioned saves `storm_v###.blend`, previews
after every step (`art/scripts/render_previews.py`), counts
(`art/scripts/report.py`). The shadow helpers for lofted bodies, heads and hands
(`art/scripts/shape_utils.py`) are reused as tools, not his shapes.

### 5.1 Triangle budget

**Storm: target 28,000, cap 31,000** (LOD0, 10% margin for fixes).

| Part | Triangles | Why |
|---|---|---|
| Head and face (ears, neck) | 2,400 | Close-up quality. Built whole even while the visor hides the eyes |
| Eyes and upper-lash shape | 400 | Hidden while the visor stays; deleted at clean-up if it does |
| Visor (or whatever replaces it) | 300 | Its own object, so it can be swapped or dropped |
| Hair: fringe, sides, top-knot, tie | 4,000 | The biggest silhouette piece from the game camera |
| Body skin: chest, abs, neck, the right arm under the shell; hidden parts deleted | 3,200 | The open chest must show pec and ab forms in clean toon bands |
| Hands (2, bare, fist-ready) | 1,800 | His fists are his weapons; seen in close-ups |
| Gi top: open robe, lapels, left sleeve, gold lapel band | 2,600 | Edges need real thickness for the outline |
| Left shoulder guard | 900 | |
| Left bracer and glove plates | 1,300 | |
| Arm energy shell, with shoulder head and fins | 2,800 | A second layer over the arm; fins and horn are thin and need real thickness |
| Sash | 600 | |
| Prayer beads, spacers, cord (about 12 beads) | 2,000 | About 130 per bead: big round shapes show facets in toon bands if too coarse |
| Tabards (about 3 panels with thickness) | 1,500 | |
| Trousers | 2,400 | |
| Shin guards | 500 | |
| Shoes (2) | 1,200 | |
| **Total** | **27,900** | |

**Compared with shadow** (target 30,900, cap 34,000; 27,900 without his
weapons): storm lands at the same size as shadow without weapons. He carries
no weapons and much less armour (one shoulder guard and one bracer instead of
full plate), but the bare chest needs careful topology, and the arm shell and
the beads take the place of the weapons. Draw calls are lower than shadow's
(section 5.2).

**Spirit companion: target 14,000, cap 16,000.**

| Part | Triangles | Why |
|---|---|---|
| Head and face (ears) | 2,200 | Seen at the select screen and in close-ups |
| Eyes | 300 | |
| Forehead mark | 50 | Separate emissive part |
| Hair: long, a few big flowing locks | 3,500 | Her biggest shape |
| Body skin: shoulders, chest, arms, feet; hidden parts deleted | 2,000 | |
| Hands (2, open, expressive) | 1,400 | Her gestures carry the abilities |
| Robe: off-shoulder top, wide sleeves, skirt | 3,800 | Big cloth shapes with thickness |
| Sash | 400 | |
| **Total** | **13,650** | Cloth ribbons, if Stitch says cloth: about +1,500 |

Why less than a champion: she is on screen whenever he is, at gameplay size
(about 100 px). She is translucent, so **overdraw** (the screen drawing the same
pixel several times) costs more than her triangles; fewer layers matter more
than fewer triangles.

**Levels of detail** (made by Godot at import): storm 28k → 14k → 7k → 3.5k;
spirit 14k → 7k → 3.5k. In gameplay the pair costs about 10k triangles. To
check in Stage 6: the top-knot, beads, fins and her hair tips survive the
gameplay level.

### 5.2 Separate meshes

Separate in Blender for editing, merged at export into as few meshes as
possible (draw calls count per mesh part with its own material, doubled by the
outline).

| Exported mesh | Contents | Material surfaces |
|---|---|---|
| `storm_head` | Face, ears, eyes (separate because of blink shape keys) | skin, emissive |
| `storm_body` | Body skin, hands, hair, visor, gi, left armour, sash, beads, tabards, trousers, shoes | skin, outfit, hair |
| `storm_arm_shell` | Scale shell, shoulder dragon head, fins. Same bones as the arm. Its own mesh because it is translucent and the VFX Artist drives it | energy |
| **Storm total** | | **6 surfaces**, about 11 to 12 draw calls with outline (shadow: 18) |
| `storm_spirit_body` | Her whole figure; own file, own skeleton | spirit body, spirit hair, spirit emissive |

Files: `art/characters/storm/blender/storm_v###.blend` for him,
`storm_spirit_v###.blend` in the same folder for her; exports
`assets/characters/storm/storm.glb` and `storm_spirit.glb`, each with its own
wrapper scene. Object and material names use the `storm_spirit_` prefix. This
keeps her inside the storm folders (my claim); the Director may want to note
it in asset-pipeline.md.

### 5.3 Materials and textures

| Material | Used by | Textures | Glow |
|---|---|---|---|
| `M_storm_skin` | Face, chest, hands, arm under the shell | 1024² colour | None |
| `M_storm_hair` | Hair, tie | 512² colour | None |
| `M_storm_outfit` | Visor, gi, left armour, sash, beads, tabards, trousers, shoes | 2048² colour | None (nothing ordinary glows) |
| `M_storm_emissive` | Eyes (if shown) | 512² colour and mask | Eyes |
| `M_storm_energy` | Arm shell | 1024² colour, 1024² mask: **red = scale lines, green = hand core, blue = shoulder head's eye** | The whole shell, translucent |
| `M_storm_spirit_body` | Her skin and robe | 1024² colour | Soft overall glow |
| `M_storm_spirit_hair` | Her hair | 512² colour | Soft |
| `M_storm_spirit_emissive` | Eyes, forehead mark, fingertips | 256² colour and mask: **red = eyes, green = mark, blue = fingertips** | Each separately |

Storm: 5 materials, about 10 MB of video memory. Spirit: 3 materials, about
2 MB. The separate mask channels let the VFX Artist flare the hand when the
storm sphere charges and her mark when she casts, without new materials.

### 5.4 Bones and sockets

**Storm skeleton** (names follow Godot's humanoid profile, as for shadow, so
animations can be shared):

| Group | Bones |
|---|---|
| Humanoid profile (body, head, eyes, jaw, 30 finger bones) | 56 |
| Top-knot chain, from Head (it trails in Space and Q) | 3 |
| Tabards, about 3 panels × 3 (count waits for the back view) | 9 |
| Front of the bead string, from Hips (lets the loop swing) | 2 |
| Sockets (below) | 11 |
| **Total** | **81** (70 move the mesh), under the guidance of about 90 |

The arm shell is skinned to the same arm and hand bones as the arm, so it can
never drift off it.

**Storm sockets** (Blender coordinates in A-pose: facing −Y, his left is +X,
Z up)

| Socket | Parent | Where, and what it is for |
|---|---|---|
| `socket_fist_L`, `socket_fist_R` | LeftHand, RightHand | Front of the knuckles of a closed fist, pointing along the punch. Claw trails (LMB), impact bursts |
| `socket_palm_L`, `socket_palm_R` | LeftHand, RightHand | Palm centre, 3 cm off the skin, pointing out of the palm (standard). **`socket_palm_R` holds the storm sphere** (RMB) and is the beam's origin (Q) |
| `socket_foot_L`, `socket_foot_R` | LeftFoot, RightFoot | Ball of the foot, on the instep. The roundhouse-kick arc (LMB). Both feet, because Stitch doesn't say which foot kicks |
| `socket_spirit_follow` | Root | **The spirit's follow point**, behind and above his left shoulder: (+0.85, +0.75, 1.85), the same as the current `SpiritCompanion.offset` (Godot −X, +Z behind, 1.85 up). On Root so punches don't shake it; the code smooths her motion. Moves if the user sets her size and height (section 4, item 15) |
| `socket_core` | UpperChest | Breastbone, 10 cm in front of the chest. Aura, Wind Charge glow, the spirit merging into him (R) |
| `socket_shoulder_R` | RightUpperArm | At the shoulder dragon head (or the top of the shoulder if it goes). Where lightning starts crawling down the arm |
| `socket_eye_L`, `socket_eye_R` | Head | On the irises (standard). Used only if the eyes are shown |

Lightning crawling along the arm can follow the RightUpperArm, RightLowerArm
and RightHand bones directly (one `BoneAttachment3D` each), so it needs no
extra sockets. New socket names (`socket_fist_*`, `socket_foot_*`,
`socket_spirit_follow`, `socket_core`, `socket_shoulder_R`) should be added to
asset-pipeline.md section 7 by the Director.

**Spirit skeleton:** humanoid profile 56, hair 4 chains × 3 = 12, sleeves
2 × 2 = 4, skirt 4 × 2 = 8, sockets 6, **total 86**. Her sockets:
`socket_palm_L/R` (wind fed into his fists, the clasped-hands cast),
`socket_eye_L/R`, `socket_mark` (forehead), `socket_core` (merge, aura).
Cloth ribbons would add 2 chains × 4 = 8 bones (94); I would then drop her
finger bones to 3 per hand to stay under 90.

### 5.5 What the toon and outline shaders must support (task S-0V)

S-0V already asks for textures, an emission mask with per-channel control,
an outline using smoothed normals and a per-vertex thickness, ideally constant
on screen (shadow-tech.md 1.10). Storm adds:

1. **A translucent version of the toon material** for the arm shell and the
   whole spirit: transparency from a value or texture, a brighter fresnel edge,
   emission from the mask, Godot's "depth pre-pass" transparency mode so a
   figure's own back and inner layers (her hair behind her face, the far side
   of the shell) do not show through, and no shadow casting. The shell must
   draw after the opaque arm under it.
2. **A height fade** for the spirit's lower body (the robe fading into wind in
   the Space painting): transparency driven by a vertex colour channel I paint,
   or by height in the model's own space.
3. **The outline switchable per surface:** on or off, colour and thickness per
   material. An ink hull behind a see-through surface shows through it as a dark
   shape. Whether the shell and the spirit get no outline, a tinted one or the
   ink one is an art-direction question (art-direction.md says ink on every
   character), so it goes to the user; S-0V only needs to make every answer
   possible.
4. **Per-vertex outline thickness** matters more here: beads (round), fins,
   horn and tabard edges are thin or curved and blob or split with a fixed 3 cm
   hull.
5. VX-1's `core/feel/shaders/spirit_body.gdshader` (energy creature: rim,
   scale rows, additive) is close to the arm's look. Additive blending suits a
   flying effect but not a body part: it washes out over bright floors and has
   no toon light bands. A blended, lit variant is the safer base for the shell.
   That is the VFX Artist's call.

### 5.6 Risks

| Risk | Mitigation |
|---|---|
| The design changes in Stitch after modelling starts | Stage 2 starts only after the change; parts on the borrowed list are separate objects |
| The in-game picture may be derived from an existing commercial model | Not used as a modelling source until replaced (section 3.1, item 6) |
| Translucent shell and spirit: sorting errors, outline showing through, overdraw | S-0V items 1 to 3; few layers; checked in Godot at Stage 6 |
| Bare chest anatomy by script | Hand-written body rings for pecs, ribs and abs, checked against the new front view at select-card size |
| The arm shell slides against the arm when bending | Same bones and weights as the arm; elbow and wrist tests in Stage 5 |
| Spirit too large or too opaque from the game camera, hiding enemies | Her size goes to the user (section 4, item 15); checked at gameplay size in Stage 2 |
| Beads and fins collapse in the gameplay LOD | Checked in Stage 6; thicker shapes or LOD settings if needed |

---

## 6. Stage gate: before Stage 2

**The user changes in Stitch:**

1. **The storm look,** so it no longer reads as a famous game champion
   (section 3.1). The eye band (1) and the single dragon arm with a gold
   gauntlet on the other (2) must not stay together, and the hair (4) and
   costume (5) lean the same way. A new in-game model picture that is clearly
   not a render of an existing model (6).
2. **The borrowed words** on the sheet (section 3.3): "Dragonmancer", the
   "…-Style 3D Character" line, "Rasen-", "Rasengan", "Kamehameha"; and,
   the user's call, "Tempest" and "Dragon's Roar".
3. **The spirit,** if the user agrees with section 3.2.
4. **The missing pictures** in section 4, at least: a front A-pose view plus
   back and side of storm (1, 2), a face close-up with the answer on his eyes
   (3), the dragon arm up close (5), and a front and back view of the spirit
   (12).

**The user answers or approves:**

5. Height and build compared with shadow (section 4, item 11); the spirit's
   size and float height (item 15); the spirit's ribbons: cloth or wind
   (item 14).
6. **This plan:** budgets (storm 28k, cap 31k; spirit 14k, cap 16k), the
   separate meshes, the new socket names, the spirit's file names inside the
   storm folders.
7. **Palette:** the pictures' violet and lavender and the sheet's swatches
   differ from art-direction.md's storm palette (section 2.11). Either Stitch or
   art-direction.md changes (record art-direction changes). Needed by
   Stage 4, not Stage 2.
8. **Outline on see-through parts** (section 5.5, item 3): an art-direction
   question.

### Needs from other roles (for the Director)

- **VFX Artist (S-0V):** the items in section 5.5.
- **Systems Engineer (S-07):** read `socket_spirit_follow` from the model
  instead of the hard-coded `SpiritCompanion.offset` once the model exists.
- **Game Director:** add the new socket names and the spirit's file layout to
  asset-pipeline.md; update champions.md 3.1 to the Stitch look (section 2.13);
  N-1 and N-2 on the board cover the renames.

### Reference crops

All in `art/characters/storm/reference/crops/`, made by
`art/characters/storm/scripts/s1_crops.py` (it reads the Stitch files and
never changes them; two Stitch paths exceed Windows' 260-character limit, so
the script copies sources to a temporary folder first).

| File | Shows |
|---|---|
| `00_model_grid.png`, `00_concept_grid.png`, `00_spirit_grid.png` | Pixel grids used for the measurements |
| `01_model_head_hair.png` … `06_model_legs_feet.png` | In-game picture: head and visor, torso and gi, dragon arm, left arm, sash and beads, legs and shoes |
| `10_concept_head.png`, `11_concept_arms.png`, `12_concept_waist_legs.png`, `13_concept_spirit.png` | Concept: head, both arms, waist and legs, the spirit and her face |
| `20_paintings_storm.png`, `21_paintings_spirit.png` | Storm and the spirit in the five ability paintings |
| `22_sheet_header.png` | The sheet's model reference card and its text |
| `30_parts_map_storm.png`, `31_parts_map_spirit.png` | Annotated parts maps |

---

## 7. Stage 2 — Base character (Ryun & Seren)

Built from the approved Stitch turnarounds (`stitch_storm_turnaround.jpg`,
`stitch_storm_spirit_turnaround.jpg`, `stitch_storm_duo_turnaround.jpg`) in
Blender 5.3 via numbered step scripts in `art/characters/storm/scripts/`.
Both models use metric units (1 unit = 1 m), facing `-Y`, `+X` = character's
left, `Z` up, neutral A-pose, with zero objects having unapplied rotation or
scale.

### 7.1 Storm champion (Ryun) — `storm_v007.blend`

- **Height:** 1.85 m crown to soles (matches Shadow's 1.85 m scale); 100 px tall in the game-camera preview.
- **Version history (`art/characters/storm/blender/version_log.txt`):**
  - `storm_v001.blend` (`01_setup.py`): metric units, standard collections, turnaround reference plane, landmark guides (`landmarks.json`).
  - `storm_v002.blend` (`02_body.py`): athletic lean-muscular martial-artist A-pose body (`storm_body`, Subsurf 1).
  - `storm_v003.blend` (`03_head_hands.py`): anime-stylised head/face SDF, ears, eyes, blue cloth blindfold, A-pose hands.
  - `storm_v004.blend` (`04_hair.py`): center-parted swept white hair, flared temple locks, high swept ponytail + blue hair tie.
  - `storm_v005.blend` (`05_outfit.py`): dark neck collar, white fur shoulder collar, dark back capelet & long white back streamer, asymmetric open purple gi top + diagonal gold lapel + left sleeve, wide purple sash, 12 purple prayer beads, front & side tabards, bloused martial-arts trousers, sleek dark shoes.
  - `storm_v006.blend` (`06_armour_dragon_arm.py`): layered gold left pauldron, silver-gold left bracer, bronze shin guards, glowing turquoise dragon-scale right arm energy shell (`storm_arm_shell`).
  - `storm_v007.blend` (`07_storm_polish.py`): visual-inspection polish pass (blindfold front clearance over eyes, wider bangs + cohesive ponytail volume, plush sculpted fur collar roll, flush gi/lapel alignment, softly draped tabards).
- **Previews (`art/characters/storm/previews/`):**
  - `storm_stage2_front.png`, `storm_stage2_side.png`, `storm_stage2_rear.png`, `storm_stage2_tq.png`, `storm_stage2_game.png`

**Measured triangle counts (`storm_v007.blend` — target 28,000, cap 31,000):**

| Object | Collection | Cage tris | Evaluated tris | Verts | Modifiers |
|---|---|---:|---:|---:|---|
| `storm_beads` | ACCESSORIES | 2,016 | 2,016 | 1,032 | — |
| `storm_blindfold` | ACCESSORIES | 332 | 792 | 404 | solidify |
| `storm_hair_tie` | ACCESSORIES | 92 | 92 | 48 | — |
| `storm_arm_shell` | ARMOUR | 434 | 434 | 225 | — |
| `storm_bracer_L` | ARMOUR | 96 | 240 | 120 | solidify |
| `storm_pauldron_L` | ARMOUR | 144 | 392 | 200 | solidify |
| `storm_shin_guards` | ARMOUR | 96 | 272 | 140 | solidify |
| `storm_body` | BODY | 1,380 | 5,552 | 2,780 | subsurf:1 |
| `storm_hand_L` | BODY | 316 | 316 | 170 | — |
| `storm_hand_R` | BODY | 316 | 316 | 170 | — |
| `storm_ear_L` | HEAD | 100 | 100 | 52 | — |
| `storm_ear_R` | HEAD | 100 | 100 | 52 | — |
| `storm_eye_L` | HEAD | 168 | 168 | 86 | — |
| `storm_eye_R` | HEAD | 168 | 168 | 86 | — |
| `storm_hair` | HEAD | 1,780 | 1,780 | 926 | — |
| `storm_head` | HEAD | 2,352 | 2,352 | 1,178 | — |
| `storm_back_capelet` | OUTFIT | 36 | 108 | 56 | solidify |
| `storm_back_streamer` | OUTFIT | 48 | 136 | 70 | solidify |
| `storm_fur_collar` | OUTFIT | 436 | 436 | 220 | — |
| `storm_gi_lapel` | OUTFIT | 52 | 52 | 28 | — |
| `storm_gi_top` | OUTFIT | 156 | 388 | 196 | solidify |
| `storm_neck_collar` | OUTFIT | 96 | 256 | 128 | solidify |
| `storm_sash` | OUTFIT | 120 | 320 | 160 | solidify |
| `storm_shoes` | OUTFIT | 280 | 280 | 144 | — |
| `storm_sleeve_L` | OUTFIT | 72 | 192 | 96 | solidify |
| `storm_tabards` | OUTFIT | 88 | 268 | 140 | solidify |
| `storm_trousers` | OUTFIT | 608 | 608 | 308 | — |
| **TOTAL** | | **11,882** | **18,134** | | **Within 28k target (~9.9k headroom for Stage 3)** |

### 7.2 Spirit companion (Seren) — `spirit_v005.blend`

- **Height:** ~1.75 m crown (1.89 m ear tips, 1.96 m ponytail crest) down to wisp tip hovering at `Z = 0.05 m`; 77 px tall in the game-camera preview.
- **Version history (`art/characters/storm/blender/version_log.txt`):**
  - `spirit_v001.blend` (`10_spirit_setup.py`): metric units, collections, Seren turnaround reference plane (`stitch_storm_spirit_turnaround.jpg`).
  - `spirit_v002.blend` (`11_spirit_body_head.py`): floating slender female upper body (Subsurf 1), graceful open hands, female head/face SDF, eyes, upright pointed fox/spirit ears.
  - `spirit_v003.blend` (`12_spirit_hair.py`): silver-white cranial hair, soft bangs/cheek locks, voluminous long sweeping high ponytail + tie.
  - `spirit_v004.blend` (`13_spirit_outfit_ribbons.py`): halter-neck open-back dark bodice, glowing cyan back wing mark, forearm bracers + right armband, ornate belt, pleated skirt, split flaring dark coat-tails, translucent glowing cyan spirit wisp tail, and 6 swirling wind ribbons.
  - `spirit_v005.blend` (`14_spirit_polish.py`): visual-inspection polish pass (+6 mm bodice surface clearance, wider rear coat-tails tapering to crisp points, all 6 wind ribbons rooted cleanly beneath skirt hem with non-clipping S-curves).
- **Previews (`art/characters/storm/previews/`):**
  - `spirit_stage2_front.png`, `spirit_stage2_side.png`, `spirit_stage2_rear.png`, `spirit_stage2_tq.png`, `spirit_stage2_game.png`

**Measured triangle counts (`spirit_v005.blend` — target 14,000, cap 16,000):**

| Object | Collection | Cage tris | Evaluated tris | Verts | Modifiers |
|---|---|---:|---:|---:|---|
| `storm_spirit_back_mark` | ACCESSORIES | 136 | 136 | 76 | — |
| `storm_spirit_hair_tie` | ACCESSORIES | 56 | 56 | 30 | — |
| `storm_spirit_ribbons` | ACCESSORIES | 708 | 708 | 366 | — |
| `storm_spirit_bracers` | ARMOUR | 140 | 400 | 200 | solidify |
| `storm_spirit_body` | BODY | 732 | 2,992 | 1,500 | subsurf:1 |
| `storm_spirit_hand_L` | BODY | 296 | 296 | 160 | — |
| `storm_spirit_hand_R` | BODY | 296 | 296 | 160 | — |
| `storm_spirit_ears` | HEAD | 164 | 164 | 86 | — |
| `storm_spirit_eye_L` | HEAD | 140 | 140 | 72 | — |
| `storm_spirit_eye_R` | HEAD | 140 | 140 | 72 | — |
| `storm_spirit_hair` | HEAD | 1,400 | 1,400 | 724 | — |
| `storm_spirit_head` | HEAD | 1,728 | 1,728 | 866 | — |
| `storm_spirit_bodice` | OUTFIT | 158 | 444 | 224 | solidify |
| `storm_spirit_skirt_belt` | OUTFIT | 256 | 760 | 384 | solidify |
| `storm_spirit_tail` | OUTFIT | 254 | 254 | 129 | — |
| **TOTAL** | | **6,604** | **9,914** | | **Within 14k target (~4.1k headroom for Stage 3)** |

---

## 8. Stage 3 — Detailed modelling (Ryun & Seren)

All modifiers applied (`cage == evaluated`), normals recalculated, zero objects
with unapplied rotation or scale. Both models stay cleanly under their Stage 1
triangle targets.

### 8.1 Storm champion (Ryun) — `storm_v011.blend`

- **Version history (`art/characters/storm/blender/version_log.txt`):**
  - `storm_v008.blend` (`08_s3_head_hair_blindfold.py`): refined head/face SDF (nose bridge/nostrils, lips, firm jawline), layered cloth blindfold with wrap folds, back knot & twin ties, enriched swept bangs/ponytail, 3 layered silver neck chains (`storm_neck_chains`).
  - `storm_v009.blend` (`09_s3_dragon_arm.py`): detailed `storm_arm_shell` with overlapping sculpted chevron dragon-scale plates, shoulder horn-fin crest, upper-pec energy coil, triple forearm dorsal fins, and wrist flame wisps.
  - `storm_v010.blend` (`10_s3_armour_outfit_detail.py`): beveled 2-tier left pauldron with center ridge, sculpted forearm vambrace + gauntlet back-of-hand plate, beveled diamond-cap shin guards with vertical ridge, 12 prayer beads + 12 gold spacer discs + connecting cord, layered waist sash folds, detailed martial-arts shoes with sole welt & flared collar.
  - `storm_v011.blend` (`11_s3_storm_finalize.py`): applied all modifiers (`cage == evaluated`), cleaned normals.
- **Previews (`art/characters/storm/previews/`):**
  - `storm_stage3_front.png`, `storm_stage3_side.png`, `storm_stage3_rear.png`, `storm_stage3_tq.png`, `storm_stage3_head_front.png`, `storm_stage3_head_tq.png`, `storm_stage3_game.png` (100 px tall in game cam).

**Measured triangle counts (`storm_v011.blend` — target 28,000, cap 31,000):**

| Object | Collection | Cage tris | Evaluated tris | Verts | Modifiers |
|---|---|---:|---:|---:|---|
| `storm_beads` | ACCESSORIES | 2,976 | 2,976 | 1,536 | none (applied) |
| `storm_blindfold` | ACCESSORIES | 1,312 | 1,312 | 668 | none (applied) |
| `storm_hair_tie` | ACCESSORIES | 92 | 92 | 48 | none |
| `storm_neck_chains` | ACCESSORIES | 600 | 600 | 306 | none |
| `storm_arm_shell` | ARMOUR | 1,144 | 1,144 | 648 | none |
| `storm_bracer_L` | ARMOUR | 448 | 448 | 226 | none (applied) |
| `storm_pauldron_L` | ARMOUR | 568 | 568 | 288 | none (applied) |
| `storm_shin_guards` | ARMOUR | 424 | 424 | 216 | none (applied) |
| `storm_body` | BODY | 5,552 | 5,552 | 2,780 | none (applied) |
| `storm_hand_L` | BODY | 316 | 316 | 170 | none |
| `storm_hand_R` | BODY | 316 | 316 | 170 | none |
| `storm_ear_L` | HEAD | 100 | 100 | 52 | none |
| `storm_ear_R` | HEAD | 100 | 100 | 52 | none |
| `storm_eye_L` | HEAD | 168 | 168 | 86 | none |
| `storm_eye_R` | HEAD | 168 | 168 | 86 | none |
| `storm_hair` | HEAD | 2,176 | 2,176 | 1,132 | none |
| `storm_head` | HEAD | 2,700 | 2,700 | 1,352 | none |
| `storm_back_capelet` | OUTFIT | 108 | 108 | 56 | none (applied) |
| `storm_back_streamer` | OUTFIT | 136 | 136 | 70 | none (applied) |
| `storm_fur_collar` | OUTFIT | 436 | 436 | 220 | none |
| `storm_gi_lapel` | OUTFIT | 52 | 52 | 28 | none |
| `storm_gi_top` | OUTFIT | 388 | 388 | 196 | none (applied) |
| `storm_neck_collar` | OUTFIT | 256 | 256 | 128 | none (applied) |
| `storm_sash` | OUTFIT | 576 | 576 | 288 | none (applied) |
| `storm_shoes` | OUTFIT | 440 | 440 | 224 | none |
| `storm_sleeve_L` | OUTFIT | 192 | 192 | 96 | none (applied) |
| `storm_tabards` | OUTFIT | 268 | 268 | 140 | none (applied) |
| `storm_trousers` | OUTFIT | 608 | 608 | 308 | none |
| **TOTAL** | | **22,620** | **22,620** | | **Within 28k target / 31k cap** |

### 8.2 Spirit companion (Seren) — `spirit_v008.blend`

- **Version history (`art/characters/storm/blender/version_log.txt`):**
  - `spirit_v006.blend` (`15_s3_spirit_head_ears_hair.py`): refined anime female head/face SDF (`CUBE_N = 14`), sculpted upper-lash arcs (`storm_spirit_lashes`), detailed pointed fox ears + iconic gold ear-ribbon ornament (`storm_spirit_ear_ornament`), enriched flowing bangs & 5-strand high ponytail.
  - `spirit_v007.blend` (`16_s3_spirit_outfit_tail_ribbons.py`): halter bodice with collar brooch medallion & sweetheart trim, strapped forearm bracers + upper-arm filigree ring, ornate V-buckle belt, pleated skirt & sharp-pointed split coat-tails, wind-fluted S-curve spirit tail, 6 ultra-smooth wind ribbons.
  - `spirit_v008.blend` (`17_s3_spirit_finalize.py`): applied all modifiers (`cage == evaluated`), cleaned normals.
- **Previews (`art/characters/storm/previews/`):**
  - `spirit_stage3_front.png`, `spirit_stage3_side.png`, `spirit_stage3_rear.png`, `spirit_stage3_tq.png`, `spirit_stage3_head_front.png`, `spirit_stage3_head_tq.png`, `spirit_stage3_game.png` (78 px tall in game cam).

**Measured triangle counts (`spirit_v008.blend` — target 14,000, cap 16,000):**

| Object | Collection | Cage tris | Evaluated tris | Verts | Modifiers |
|---|---|---:|---:|---:|---|
| `storm_spirit_back_mark` | ACCESSORIES | 136 | 136 | 76 | none |
| `storm_spirit_ear_ornament` | ACCESSORIES | 120 | 120 | 66 | none |
| `storm_spirit_hair_tie` | ACCESSORIES | 56 | 56 | 30 | none |
| `storm_spirit_ribbons` | ACCESSORIES | 852 | 852 | 438 | none |
| `storm_spirit_bracers` | ARMOUR | 680 | 680 | 340 | none (applied) |
| `storm_spirit_body` | BODY | 2,992 | 2,992 | 1,500 | none (applied) |
| `storm_spirit_hand_L` | BODY | 296 | 296 | 160 | none |
| `storm_spirit_hand_R` | BODY | 296 | 296 | 160 | none |
| `storm_spirit_ears` | HEAD | 264 | 264 | 140 | none |
| `storm_spirit_eye_L` | HEAD | 140 | 140 | 72 | none |
| `storm_spirit_eye_R` | HEAD | 140 | 140 | 72 | none |
| `storm_spirit_hair` | HEAD | 1,658 | 1,658 | 859 | none |
| `storm_spirit_head` | HEAD | 2,352 | 2,352 | 1,178 | none |
| `storm_spirit_lashes` | HEAD | 76 | 76 | 42 | none |
| `storm_spirit_bodice` | OUTFIT | 660 | 660 | 336 | none (applied) |
| `storm_spirit_skirt_belt` | OUTFIT | 856 | 856 | 432 | none (applied) |
| `storm_spirit_tail` | OUTFIT | 358 | 358 | 181 | none |
| **TOTAL** | | **11,932** | **11,932** | | **Within 14k target / 16k cap** |

---

## 9. Stage 4 — UVs, materials and textures (Ryun & Seren)

Clean non-overlapping UVs generated on every mesh object (Smart UV Project,
padded into dedicated atlas tiles per material) with painterly dark-fantasy
anime PNG textures saved in `art/characters/storm/textures/` (linked via
relative paths). Zero UV seam/border artifacts after visual polish
(`20_s4_texture_polish.py`).

### 9.1 Storm champion (Ryun) — `storm_v012.blend` (22,620 tris)

- **Scripts:** `12_s4_storm_uv_materials.py`, `20_s4_texture_polish.py`
- **Materials (5 export materials + `M_storm_ref` in `REF`):**

| Material | Assigned objects | Textures (in `art/characters/storm/textures/`) | Key settings |
|---|---|---|---|
| `M_storm_skin` | `storm_body`, `storm_head`, `storm_ear_L/R`, `storm_hand_R` | `storm_skin_col.png` (1024×1024) | Roughness 0.58 |
| `M_storm_hair` | `storm_hair`, `storm_hair_tie` | `storm_hair_col.png` (512×512) | Roughness 0.45 |
| `M_storm_outfit` | `storm_blindfold`, `storm_gi_top`, `storm_gi_lapel`, `storm_fur_collar`, `storm_neck_collar`, `storm_back_capelet`, `storm_back_streamer`, `storm_sash`, `storm_beads`, `storm_tabards`, `storm_trousers`, `storm_shoes`, `storm_sleeve_L`, `storm_pauldron_L`, `storm_bracer_L`, `storm_hand_L`, `storm_shin_guards`, `storm_neck_chains` | `storm_outfit_col.png` (2048×2048, 4×4 atlas) | Roughness 0.48, Metallic 0.18 |
| `M_storm_emissive` | `storm_eye_L`, `storm_eye_R` | `storm_emissive_col.png` (512×512), `storm_emissive_mask.png` (512×512) | Emission 2.6 |
| `M_storm_energy` | `storm_arm_shell` | `storm_energy_col.png` (1024×1024), `storm_energy_mask.png` (1024×1024) | Translucent Alpha 0.86, Emission 2.2 (scale seams & dorsal fins) |

- **Previews (`art/characters/storm/previews/`):**
  - EEVEE studio textured: `storm_stage4_mat_front.png`, `storm_stage4_mat_tq.png`, `storm_stage4_mat_rear.png`
  - Turnaround & game cam: `storm_stage4_front.png`, `storm_stage4_side.png`, `storm_stage4_rear.png`, `storm_stage4_tq.png`, `storm_stage4_game.png`

### 9.2 Spirit companion (Seren) — `spirit_v009.blend` (11,932 tris)

- **Scripts:** `18_s4_spirit_uv_materials.py`, `20_s4_texture_polish.py`
- **Materials (4 export materials + `M_spirit_ref` in `REF`):**

| Material | Assigned objects | Textures (in `art/characters/storm/textures/`) | Key settings |
|---|---|---|---|
| `M_storm_spirit_body` | `storm_spirit_body`, `storm_spirit_head`, `storm_spirit_ears`, `storm_spirit_hand_L/R`, `storm_spirit_bodice`, `storm_spirit_bracers`, `storm_spirit_skirt_belt`, `storm_spirit_ear_ornament`, `storm_spirit_hair_tie`, `storm_spirit_lashes` | `spirit_body_col.png` (1024×1024, 3×3 atlas) | Roughness 0.48, Metallic 0.14, soft Emission 0.12 |
| `M_storm_spirit_hair` | `storm_spirit_hair` | `spirit_hair_col.png` (512×512) | Roughness 0.40, soft Emission 0.22 |
| `M_storm_spirit_emissive` | `storm_spirit_eye_L/R`, `storm_spirit_back_mark` | `spirit_emissive_col.png` (256×256), `spirit_emissive_mask.png` (256×256) | Emission 2.8 |
| `M_storm_spirit_energy` | `storm_spirit_tail`, `storm_spirit_ribbons` | `spirit_energy_col.png` (512×512), `spirit_energy_mask.png` (512×512) | Translucent Alpha 0.78, Emission 1.8 |

- **Previews (`art/characters/storm/previews/`):**
  - EEVEE studio textured: `spirit_stage4_mat_front.png`, `spirit_stage4_mat_tq.png`, `spirit_stage4_mat_rear.png`
  - Turnaround & game cam: `spirit_stage4_front.png`, `spirit_stage4_side.png`, `spirit_stage4_rear.png`, `spirit_stage4_tq.png`, `spirit_stage4_game.png`

---

## 10. Stage 5 — Rigging, skin weights & sockets (Ryun & Seren)

Both rigs are saved resting cleanly in neutral A-pose, with max 4 weights per
vertex (normalized), rigid weighting on armour/accessories, smooth capsule
weighting on body/cloth/energy meshes, and zero weight tears across all
EEVEE deformation test poses.

### 10.1 Storm champion (Ryun) — `storm_v013.blend`

- **Script:** `art/characters/storm/scripts/13_s5_storm_rig.py`
- **Armature:** `storm_rig` (in `RIG`) — **41 bones total (31 deforming, 10 non-deforming: `Root` + 9 sockets)**
  - Humanoid core (22 deforming): `Hips`, `Spine`, `Chest`, `UpperChest`, `Neck`, `Head`, `Left/RightShoulder`, `Left/RightUpperArm`, `Left/RightLowerArm`, `Left/RightHand`, `Left/RightUpperLeg`, `Left/RightLowerLeg`, `Left/RightFoot`, `Left/RightToes`
  - Secondary chains (9 deforming): `Ponytail_01..03` (parent `Head`), `TabardFront_01..03` (parent `Hips`), `StreamerBack_01..03` (parent `UpperChest`)
  - **Sockets (9 non-deforming):**
    - `socket_hand_L`, `socket_hand_R` (parent `LeftHand`, `RightHand`)
    - `socket_palm_L`, `socket_palm_R` (parent `LeftHand`, `RightHand`)
    - `socket_dragon_arm` (parent `RightLowerArm`)
    - `socket_shoulder_R` (parent `RightUpperArm`)
    - `socket_spirit_follow` (parent `Root`, at `(+0.85, +0.75, 1.85)`)
    - `socket_feet` (parent `Root`, at `(0.0, 0.0, 0.02)`)
    - `socket_core` (parent `UpperChest`, at `(0.0, -0.22, 1.35)`)
- **Deformation test previews (`22_s5_render_poses.py`):**
  - `art/characters/storm/previews/storm_stage5_pose_run.png`
  - `art/characters/storm/previews/storm_stage5_pose_kick.png`

### 10.2 Spirit companion (Seren) — `spirit_v010.blend`

- **Script:** `art/characters/storm/scripts/21_s5_spirit_rig.py`
- **Armature:** `spirit_rig` (in `RIG`) — **38 bones total (33 deforming, 5 non-deforming: `Root` + 4 sockets)**
  - Floating core & arms (13 deforming): `Hips`, `Spine`, `Chest`, `Neck`, `Head`, `Left/RightShoulder`, `Left/RightUpperArm`, `Left/RightLowerArm`, `Left/RightHand`
  - Secondary chains (20 deforming): `Ponytail_01..04` (parent `Head`), `Tail_01..04` (parent `Hips`), 6 wind ribbon chains `RibbonOR/OL/FR/FL/BR/BL_01..02` (parent `Hips`)
  - **Sockets (4 non-deforming):**
    - `socket_palm_L`, `socket_palm_R` (parent `LeftHand`, `RightHand`)
    - `socket_core` (parent `Chest`)
    - `socket_mark` (parent `Chest`, at back wing-mark emblem)
- **Deformation test preview (`22_s5_render_poses.py`):**
  - `art/characters/storm/previews/spirit_stage5_pose_float.png`

## 11. Stage 6 — Godot 4.8 glTF 2.0 export & starter clips

Both characters exported via Blender 5.3 glTF 2.0 binary (`export_format='GLB'`,
`export_yup=True`, `export_def_bones=False` so all socket bones export into
Godot's `Skeleton3D`, `export_animation_mode='NLA_TRACKS'`, `use_selection=True`,
embedded PBR/emissive textures). Both `.glb` files imported cleanly in Godot 4.8
(`--headless --import`) with zero errors.

### 11.1 Storm champion (Ryun) — `storm_v014.blend` → `assets/characters/storm/storm.glb`

- **Script:** `art/characters/storm/scripts/14_s6_storm_export.py`
- **Exported file:** `assets/characters/storm/storm.glb` (5,585,236 bytes / 5.33 MB; 22,620 tris; 41 bones incl. 9 sockets; 5 materials)
- **Starter NLA clips (30 fps, in-place):**

| Clip | Frames | Duration | Motion summary |
|---|---:|---:|---|
| `idle` | 60 | 2.00 s | Ready martial-arts breathing, subtle guard sway, ponytail & tabard/streamer wind drift |
| `run` | 24 | 0.80 s | Forward-leaning martial-arts sprint stride, counter-swinging arms, trailing ponytail & cloth |
| `attack` | 20 | 0.67 s | Wind-up (f1–6) → dragon-claw right strike & kick (f7–12, impact ~f10) → recover (f13–20) |
| `dash` | 16 | 0.53 s | Low aerodynamic Gale Step forward lean, swept-back hair & cloth |

### 11.2 Spirit companion (Seren) — `spirit_v011.blend` → `assets/characters/storm/spirit.glb`

- **Script:** `art/characters/storm/scripts/23_s6_spirit_export.py`
- **Exported file:** `assets/characters/storm/spirit.glb` (1,828,024 bytes / 1.74 MB; 11,932 tris; 38 bones incl. 4 sockets; 4 materials)
- **Starter NLA clip (30 fps, in-place):**

| Clip | Frames | Duration | Motion summary |
|---|---:|---:|---|
| `idle` | 60 | 2.00 s | Serene floating bob, gentle arm float, sweeping ponytail, S-curve spirit tail wave & 6 billowing wind ribbons |
