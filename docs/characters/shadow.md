# Shadow champion: model brief

> UE5 production follows [the migration plan](../unreal.md). Preserve the design and use Godot details only for parity.

What the Blender Artist builds for the first playable champion. The technical
results (counts, bones, sockets, clips) go in `shadow-tech.md`, written by the
Blender Artist from Stage 1 on.

## 1. Identity

- **Code id:** `shadow`. All files and folders use it.
- **Display name:** placeholder *Vesper Kael, the Hollow Sovereign* until the
  user picks a final name (champions.md section 0). The user's briefs call him
  "Shadow Monarch"; that is another work's title, so it never appears in files,
  prompts or the game.
- **Role:** fast, fragile assassin. Twin daggers for the combo, a sword on the
  back for the ultimate. Kit and numbers: champions.md section 2.

## 2. References

- **Primary (from R-5):** the Stitch shadow turnaround,
  `art/characters/shadow/reference/stitch_shadow_turnaround.jpg`, and the ability
  sheet's in-game model picture (DEC-0005). The concept illustration below,
  `concept_stitch.png`, was removed in R-5 and stays in Git history. It was the
  first primary reference (received 2026-12-19, from the Stitch export). The user's words: "take it as a reference, you can
  customise it". It shows the character plus flames, lightning and a dungeon
  background; only the character is modelled.
- Written look: champions.md section 2.1, and the model-sheet prompt in
  section 6.
- Where sources disagree, the decisions in section 7 win, then the concept
  art; the user decides anything neither settles.

## 3. Look

Dark, intimidating supernatural warrior.

- Male, lean and athletic, pale skin, sharp angular face.
- Spiky black hair shaped as a crown, one swept forelock: a big part of his
  silhouette (section 7).
- Heterochromatic glowing eyes (colours: see section 7).
- Dark, stiff, high collar; black segmented armour; pronounced shoulder and
  forearm armour; layered waist armour and long split coat tails.
- Sword carried on the back, hilt over the right shoulder; shadow-themed weapon
  design. Twin daggers for the combo.
- A magical emblem on the chest: a **separate emissive part**, with an original
  shape.

**Modelling priorities** (from the user's brief): 1. face and eyes · 2. spiky
hair and silhouette · 3. chest armour · 4. shoulder and forearm armour · 5. waist
armour and layered clothing · 6. legs, boots, accessories · 7. sword and other
weapons.

**Palette:** black and charcoal base (`#0B0E15`), deep purple and violet
secondary (`#7C3AED`), cyan-teal accents (`#14B8A6`), crimson used sparingly
(`#E11D48`). Emission only on supernatural parts.

## 4. Proportions and scale

- About **1.85 m** to the top of the head, hair to about 1.95 m. That matches the
  gameplay collision capsule (1.8 m tall, 0.4 m radius) and today's placeholder.
- Heroic anime proportions, 7.5 heads tall (decided at Stage 1; landmark
  heights in shadow-tech.md section 1.5).
- Readable from the game camera: hair spikes, collar, shoulder armour, the sword
  across the back and glowing accents carry the silhouette.

## 5. Model or effect

| In the model | VFX in Godot (VFX Artist) |
|---|---|
| Body, face, eyes (emissive material slot) | Shadow aura, smoke wisps, void distortion |
| Hair, clothing, coat or cloth, armour | Dash silhouette and afterimages |
| Chest emblem (separate emissive object) | Animated eye and emblem glow, cracks of light |
| Sword, scabbard, twin daggers (separate objects, emissive edges) | Dagger and sword trails, slash tears |
| Sockets: eyes, chest emblem, hands, palms, back, hips | Blood ring, marks on the floor, summons |

## 6. Animations (later task, after Stage 6)

Clip names and the gameplay timing they must fit (from `shadow.tres`). Attacks
are fast, so the contact frame matters more than length; Systems can speed clips
up or slow them down.

| Clip | Gameplay | Loop | Timing to fit |
|---|---|---|---|
| `idle` | Standing; chin lowered, still | yes | |
| `run` | 8 m/s | yes | |
| `attack_1` | Cross-slash | | Contact at about 0.04 s, done by about 0.2 s |
| `attack_2` | Spinning slash, hits all around | | Contact about 0.06 s, done about 0.22 s |
| `attack_3` | Shadow-step lunge thrust (gameplay moves 1.6 m) | | Contact about 0.07 s, done about 0.23 s |
| `attack_4` | Twin impale | | Contact about 0.1 s, done about 0.4 s |
| `dash` | Void Flicker, 0.15 s | | Mostly a pose; the effect does the rest |
| `cast_pact` | Crimson Pact | | Release about 0.2 s |
| `cast_bolt` | Shadow Bolt | | Short |
| `hit`, `death` | Taking damage, dying | | |
| `select_idle` | Select-screen pose | yes | |
| Later | Ultimate (sword draw and dash cuts), summon | | |

## 7. Design decided at Stage 1 (DEC-0004, accepted by the user 2026-12-19)

> **Superseded (DEC-0005, 2026-12-19):** the model now follows the Stitch model
> picture exactly. This section is kept as history; where it differs from the
> picture, the picture wins (consequences listed in DEC-0005).

Option B, "Hollow Crown", with every recommended choice. These override the
concept art wherever they differ. Details: shadow-tech.md sections 1.4 and 1.5.

1. **Eyes:** left eye teal with a thin violet outer ring; right eye crimson with
   one fang-shaped sigil inside a broken circle. No concentric rings. The sigil
   stays a single shape.
2. **Weapons:** twin curved daggers ("fang knives", 0.63 m in all) in reverse
   grip for the combo; a 1.30 m single-edged sword in a scabbard clipped to the
   back armour, hilt over the right shoulder. During the ultimate the daggers
   dissolve into shadow (an effect); no sheaths.
3. **Coat and waist:** both layered waist armour and long split coat tails
   (6 panels, about mid-calf) with a jagged, angular hem and no see-through
   holes.
4. **Emblem and motifs:** an inverted hollow crown on the chest (five points
   facing down like fangs, empty centre, a crack through the band). Armour
   plate tips end in downward fang points ("fang crown" motif). Sword guard
   shaped as a broken ring, pommel as a downward fang, crimson tassel cord with
   a dark violet stone.
5. **Hair:** blue-black, a crown of about 7 long blade-like spikes swept up and
   back; shorter sides showing the ear tips; no curtain of bangs between the
   eyes. One long forelock from a left parting sweeps to his right and ends at
   the right cheekbone, with an ash-violet streak.
6. **Collar:** high, stiff and angular, front edges cut into two sharp points,
   crimson lining.
7. **Proportions:** 7.5 heads tall, 1.85 m to the crown, hair tips at 1.95 m.
8. **Glow:** armour seams glow mostly on the chest around the emblem, the
   forearms and the blade edges, with only a few lines on the legs.
9. **Effects:** shadow tears with teal edges and violet cores; no lightning
   (lightning belongs to the storm champion).

## 8. Stages and review

Six stages per [DEC-0003](../decisions/0003-character-modelling-approach.md),
tracked as S-01 to S-06 on the board. The Director reviews Stage 1 (analysis and
plan), Stage 2 (base model) and the Stage 4 final previews before the model
goes into the game. The storm champion's model doesn't start before this one's
Stage 2 is reviewed.
