# Shadow champion: model brief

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

- **Primary:** the user's concept illustration (`image_1.png`). **Not received
  yet**; it goes into `art/characters/shadow/reference/`.
- Written look: champions.md section 2.1, and the model-sheet prompt in
  section 6.
- Where sources disagree, the concept art wins for appearance and the user
  decides anything it doesn't settle (section 7).

## 3. Look

Dark, intimidating supernatural warrior.

- Male, lean and athletic, pale skin, sharp angular face.
- Spiky black hair: a big part of his silhouette.
- Heterochromatic glowing eyes (colours: see section 7).
- Dark high-collared clothing; black segmented armour; pronounced shoulder and
  forearm armour; layered waist armour with flowing dark cloth (long coat tails
  in the earlier design).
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
- Heroic anime proportions, around 7 to 7.5 heads tall. Stage 1 confirms them
  from the concept art.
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

## 7. Open questions for Stage 1

The sources disagree here. Stage 1 says what the concept art shows; the user
decides the rest.

1. **Eye colours:** the Blender brief says one red, one violet; champions.md
   says left teal with a violet ring, right crimson.
2. **Weapons:** the brief mentions a sword on the back. The game's combo uses
   twin daggers, and the ultimate the sword. If the art shows no daggers, either
   daggers are added (worn at the hips) or the combo changes to the sword, which
   is a design decision.
3. **Coat or waist cloth:** long split coat tails (earlier design) or layered
   waist armour with flowing cloth (brief), or both.
4. **Emblem and armour motifs:** must be original shapes, not borrowed symbols.

## 8. Stages and approvals

Six stages per [DEC-0003](../decisions/0003-character-modelling-approach.md),
tracked as S-01 to S-06 on the board. The user approves Stage 1 (analysis and
plan), Stage 2 (base model) and the Stage 4 final previews before the model
goes into the game. The storm champion's model doesn't start before this one's
Stage 2 is approved.
