# Champions: design and build plan

> UE5 production follows [the migration plan](unreal.md). Preserve the design and use Godot details only for parity.

Draft 1, 2026-12-19. Two selectable playable champions, each with its own look,
elements, combat style and abilities, in one shared painterly 3D dark-fantasy
anime style. Every number here is a starting point to tune by playing.

> **The Stitch designs come first** (docs/stitch.md). Where the newest Stitch
> pull describes a champion's look, abilities or effects differently (for now
> the ability and effect sheets in `art/reference/stitch/`), follow Stitch. This
> file still holds what is already built and the numbers being tuned.

Names are placeholders until you choose (options in section 0). In code the two
are called `shadow` and `storm`, so a rename never touches the code.

---

## 0. Keeping them ours

The briefs lean on existing characters: Sung Jin-Woo, Sasuke, Riot's Dragonmancer
Lee Sin and Jade Wukong skins, Rasengan, Kamehameha. As private mood references
that's fine. But a game you might sell, and art prompts you give to ChatGPT or
Gemini, should describe your own characters, not name or copy those. The
archetypes underneath are generic and stay: a shadow necromancer-assassin, and a
wind-and-lightning dragon martial artist with a spirit companion.

| Brief says | Problem | Ours |
|---|---|---|
| "Shadow Monarch" | Jin-Woo's exact title | **Veyrath, the Void Ripper** (DEC-0008; also avoids colliding with the Hollow Abyss boss, The Hollow Sovereign) |
| "Arise: Shadow Soldiers" | His catchphrase and signature power | **Shadow Soldiers**: raising the fallen is a general necromancer idea; the name and look are new |
| "Monarch's Severance" | Uses the title | **Void Severance** (DEC-0006) |
| Sasuke-style eye pattern | Specific design | Our own eye sigils (described in 2.1; overridden by DEC-0005 for the Stitch model) |
| "Dragonmancer" | Name of a Riot skin line | **Susanoo** (DEC-0008; public-domain mythology, with spirit companion **Kushinadahime**) |
| Blindfolded dragon monk | Reads as Lee Sin | Approved as drawn in Stitch (DEC-0006) |
| "Rasen-Tempest" | Rasengan in the name | **Spiraling Tempest** |
| Kamehameha cupped-hands beam | Iconic pose | **Dragon's Roar Beam**: the beam fires from his dragon arm as a dragon-head projection, which also fits his theme better |

**Canonical names** (updated in DEC-0008):
- Shadow champion (`shadow`): **Veyrath, the Void Ripper**
- Storm champion (`storm`): **Susanoo**
- Spirit companion: **Kushinadahime**

**Ultimate Skill Tree Progression (Veyrath — Void Severance, 2026-12-20):**
- **Tier 1 (Base):** Bloody-eye anime cut-in (`shadow_ultimate.ogv`) → draws infused Void Katana (`katana.glb`) → Void Severance zig-zag fracture slash & shatter.
- **Tier 2 (Void Blade Stance):** After Void Severance, Veyrath keeps the infused Void Katana drawn in hand for 8 s (`WeaponAura` crimson lightning + shadow corrosion), upgrading basic attacks into wider, longer, harder-hitting crimson Void Katana slashes (+35% reach, +25% arc, +35% damage).
- **Tier 3 (Dimensional Rift Severance):** While slashing in Void Blade Stance, **every 3rd slash** cracks open a glowing **Dimensional Rift** (`DimensionalRift`, reference: `art/reference/vfx/shadow_r_rift.mp4`) that erupts with void lightning damage and disappears after **3 seconds**.

**Ultimate Skill Tree Progression (Susanoo — Twin Dragon Ascension, 2026-12-20):**
- **Tier 1 (Base):** Ultimate cut-in (planned) → leaps into Twin Dragon Ascension coiled storm dragon & lightning vortex.
- **Tier 2:** Empowered storm state after Twin Dragon Ascension (mirrors Veyrath's Tier 2 skill-tree slot).
- **Tier 3 (Azure Dimensional Rifts, reference: `art/reference/vfx/storm_r_rift.jpg`):** Every **5th basic attack** cracks open an electric-blue **Dimensional Rift** (3 s), and casting **Twin Dragon Ascension (`R`)** cracks open **3 to 5 electric-blue Dimensional Rifts** around the arena. Currently graphical (`DimensionalRift` in blue/teal); planned future systems upgrade: rifts pull/suck nearby enemies into the void.

---

## 1. Shared rules

**Controls (both champions):** LMB attack combo · Space dash · RMB special ·
Q cast · R ultimate. Gamepad: X attack · A dash · RB special · Y cast · LB ultimate (DEC-0006).

**Ultimate gauge (new, shared):** 0–100. Fills +1 per 3 damage you deal and +5
each time you're hit. Press R at 100. Both ultimates open with a short slow-motion
beat. This makes ultimates something you earn rather than a cooldown you wait out.

**Two playstyles that feel different:**

| | Shadow | Storm |
|---|---|---|
| Role | Fast assassin: single targets, marks, risk | Heavy brawler: crowds, pulls, area control |
| Health | 90 | 120 |
| Move speed | 8.0 m/s | 7.0 m/s |
| Combo | 4 quick, light dagger hits | 3 slow, heavy martial-arts hits |
| Own resource | **Health as fuel**: Blood abilities cost HP, lifesteal wins it back | **Wind Charge** stacks (0–3) that power up his lightning |
| Mana | 100, as now | 100, as now |

**Unified look:** one toon shader for every character and enemy (stepped light,
painterly roughness, coloured rim light), an outline in deep ink (`#090B10`, not
pure black), and each champion's palette below. Strong shapes and palettes are
what keep AI-made models looking like one game.

---

## 2. Shadow champion

### 2.1 Look

- **Silhouette:** tall and narrow. Long high-collared coat with angular split
  tails. A sheathed katana diagonal across the back, hilt over the right
  shoulder. Twin reverse-grip daggers.
- **Palette:** Obsidian `#0B0E15` · Shadow Teal `#14B8A6` · Void Violet `#7C3AED` · Blood Crimson `#E11D48`.
- **Eyes, his signature:** asymmetric. **Left (Void):** teal iris with a thin
  violet ring that cracks open like a fracture when he summons. **Right (Blood):**
  crimson iris with an original sigil, a downward fang shape inside a broken
  circle, that flares whenever he spends HP.
- **Idle:** still, chin lowered, coat tails drifting with shadow wisps.

### 2.2 Kit

| Input | Ability | What it does | Starting numbers |
|---|---|---|---|
| Passive | **Shadow Mark** | The 4th hit of the combo marks every enemy it hits (a teal-crimson sigil on the floor under them). Marked enemies take +15% damage from his abilities, get pulled by Blood Sacrifice, and are the ultimate's targets. | Lasts 6 s |
| LMB | **Twin Fang Combo** | 4-hit dagger combo: cross-slash → spinning slash (hits all around) → shadow-step lunge → twin impale (narrow, strong, applies Mark). | 6 / 6 / 8 / 18 damage; very short windups (0.04–0.10 s) |
| Space | **Void Flicker** | Dash as a black-teal silhouette, through enemies. Leaves a **Shadow Remnant** where he started, which explodes 0.6 s later. | 5 m; remnant 12 damage, 2.5 m radius |
| RMB | **Blood Sacrifice** | Pays 10% of *current* HP (so it can never kill him). A blood ring bursts around him and pulls Marked enemies in. For 5 s: +35% attack speed and 15% lifesteal. | Ring 10 damage, 5 m; cooldown 10 s |
| Q | **Shadow Soldiers** | Drives a dagger into the floor. Up to 2 shades rise from enemies killed in the last 8 s nearby (or 2 shadow wolves if none) and fight for 10 s. | 40 mana; cooldown 14 s. Needs enemy AI, so it comes in Phase B |
| R | **Void Severance** | Slow-motion beat, draws the katana, then zig-zags through up to 6 Marked (or nearest) enemies within 10 m, slicing each. The cuts burst again as he sheathes. | 25 per slice + 20 delayed burst |

**How he plays:** dart in, combo to Mark, Pact to pull the Marked together and
speed up, finish with Severance. Low health, high reward.

**Effects (VFX):** teal-edged dagger trails · black smoke dash silhouette with
afterimages · crimson ring expanding on the floor (dissolve shader) · floor sigil
under Marked enemies · katana slash as a jagged black-teal tear in the air.

---

## 3. Storm champion and spirit companion

### 3.1 Look

- **Silhouette:** athletic, wide open stance. Sleeveless storm-navy martial-arts
  gi with gold trim, prayer beads at the waist, windswept white hair, jade-and-gold
  dragon-horn circlet, glowing turquoise eyes.
- **Signature:** his right arm is sheathed in translucent turquoise dragon-scale
  energy with blue lightning crawling over it.
- **Palette:** Storm Slate `#1E293B` · Turquoise Wind `#22D3EE` · Electric Blue `#3B82F6` · Antique Gold `#F59E0B`.
- **Spirit companion:** a serene, luminous woman spirit (gentle, not a scary
  ghost). Silver-white hair, turquoise-indigo robes, long drifting silk ribbons.
  She floats behind his left shoulder, follows smoothly, and visibly feeds wind
  into his fists when he attacks.

### 3.2 Kit

| Input | Ability | What it does | Starting numbers |
|---|---|---|---|
| Passive | **Wind Charge** | The spirit builds stacks (max 3): +1 per combo finisher that hits, +1 per dash. His next lightning ability (Spiraling Tempest, Dragon's Roar) uses them all: each stack gives +25% size and chains lightning to 1 extra enemy. | Stacks shown as 3 pips by the mana bar |
| LMB | **Tempest Palm & Kick** | 3-hit chain: dragon-claw jab → roundhouse kick (wide arc of wind) → thunder palm (short forward shockwave, big knockback). | 12 / 14 / 30 damage; heavier windups (0.08–0.16 s) |
| Space | **Gale Step** | Dash wrapped in a wind spiral. Leaves a small updraft that knocks enemies back (and later deflects enemy projectiles). Gives +1 Wind Charge. | 5 m; updraft 4 damage, 2 m radius |
| RMB | **Spiraling Tempest** | Charges a spinning sphere of wind and lightning in the dragon palm, lunges forward and slams it down, leaving an **electrified vortex** that pulls enemies to its centre and shocks them. | Charge 0.35 s, lunge 4 m; vortex 3 m for 2 s, 6 damage every 0.25 s; 30 mana; cooldown 6 s |
| Q | **Dragon's Roar Beam** | The spirit braces behind him; he thrusts the dragon arm and a beam bursts out, shaped like a roaring dragon head, piercing everything in a line. It leaves electrified ground. | Charge 0.4 s; beam 14 m × 1.2 m for 0.6 s, 10 damage every 0.1 s; ground 3 s; 45 mana; cooldown 8 s |
| R | **Twin Dragon Ascension** | He leaps up (can't be hurt) and merges with the spirit. A huge coiled dragon of wind and lightning dives across the arena and leaves a storm vortex that lifts and shocks everything inside. | Vortex 6 m for 4 s, 8 damage every 0.25 s, plus a pull |

**How he plays:** build stacks with heavy combos and dashes, spend them on a big
Tempest or Roar, group enemies with vortexes, then wipe them with the ultimate.

**Effects (VFX):** wind ribbon trails on his fists and the spirit's sleeves ·
jagged lightning arcs (generated by code each frame) · spinning sphere (two
layered spheres with scrolling-noise shaders plus sparks) · beam (cylinder with
scrolling energy shader, dragon-head mesh at the front) · flat vortex discs with
swirl shaders plus debris particles.

---

## 4. Character select screen

Hades-style "still, then alive on hover." Two cards side by side:

- **Card art: 2D key art you make with ChatGPT or Gemini.** This is where AI image
  tools are strongest, and it ships fastest. A glow shader on the card animates
  only on hover: flowing aura, eyes lighting up, rising particles.
- On hover the card lifts slightly and shows name, title, role and the 5 abilities
  with icons. Click (or A on a gamepad) to choose, and you enter the Training Gate
  as that champion.
- Later, once the 3D models exist, the cards can show the live model (one
  `SubViewport` per card, rendering only while hovered so idle cards cost nothing).
  That's an upgrade, not a requirement.

---

## 5. How it fits the Godot code

This builds on what exists. The sword, spells, mana, hits and display already
work this way.

**New core pieces (reusable in later games):**
- `ChampionData` (data file): name, title, palette, health, speed, weapon combo,
  dash settings, the 3 abilities, passive, and later the model scene. One file per champion.
- `AbilityData` plus small **effect** classes: an ability is costs and timings
  (mana, HP %, gauge, cooldown, charge time) plus a list of effects. Effects
  planned: projectile (exists), area burst with optional pull (exists as Nova),
  delayed blast (remnant), vortex zone, beam, lunge strike, chain dash (Severance),
  self-buff, summon. A new ability usually means a new data file, sometimes one
  small new effect class.
- `StatusEffects` component: marks, buffs (attack speed, lifesteal), shocks over
  time, pulls, knock-ups.
- Resource pools reuse the existing `Mana` class: Wind Charge is a pool of 3 with
  no regen, the ultimate gauge is a pool of 100 with no regen.
- `GameState` autoload: remembers which champion was chosen.

**Game side:** `game/champions/shadow/` and `game/champions/storm/`, each holding
its `ChampionData`, ability files and (later) model. `game/ui/character_select.gd`.
The current `Player` becomes a champion that reads its `ChampionData`.

**Corrections to the pasted guide:**
- Godot 4 has **no built-in `Trail3D` node**. We write a small ribbon-trail script
  (a mesh rebuilt each frame from recent positions). Easy, and it goes in `core/feel/`.
- **`SpringArm3D` isn't for companions**; it keeps cameras out of walls. The spirit
  just follows a point behind his shoulder with smoothing, plus a gentle bob.
- **Inherited `.tscn` scenes** (`base_champion.tscn` etc.) only pay off once there
  are real models with bones and attachment points. Until then everything stays
  built in code, which is how I can change it without the editor. When models
  arrive, each champion gets a small scene for its model and weapon sockets.
- Its hit-stop and screen-shake "CombatJuice" already exists here as `HitStop`
  plus `FollowCamera.add_shake()`.

**Shaders to write:** toon plus rim (all characters) · ink outline · noise dissolve
(shadow flames, blood ring) · scrolling energy (beam, sphere) · swirl (vortex
discs) · card hover glow (2D).

---

## 6. Art pipeline and prompts

For each champion:
1. **Key art** for the select card (ChatGPT/Gemini).
2. **Model sheet:** full body, front view, A-pose, plain light background, even
   light, no weapon. This is what image-to-3D tools need.
3. **3D model:** Meshy, Tripo or Hunyuan3D from the front image. Weapons separately.
4. **Rig and animation:** Mixamo. It has dual-dagger attacks and plenty of punch
   and kick animations for the martial artist.
5. **Ability icons:** 5 per champion, square, on a dark background.

Prompts describe the character, never name existing ones. Starting points:

> **Shadow, model sheet:** Full-body front view of an original anime-style young
> man for a 3D game, tall and lean, long high-collared black coat with angular
> split coat-tails, dark violet armour plates on the forearms and shins, short
> messy black hair, asymmetric glowing eyes (left teal with a thin violet ring,
> right crimson with a fang-shaped sigil), standing in A-pose, neutral expression,
> painterly dark-fantasy anime style, plain light grey background, even lighting,
> no weapon.

> **Storm, model sheet:** Full-body front view of an original anime-style martial
> artist for a 3D game, athletic build, sleeveless storm-navy martial-arts gi with
> gold trim, prayer beads at the waist, windswept white hair, jade-and-gold
> dragon-horn circlet, glowing turquoise eyes, right arm covered in translucent
> turquoise dragon-scale energy with small blue lightning arcs, wrapped shins,
> barefoot, standing in A-pose, painterly dark-fantasy anime style, plain light grey
> background, even lighting.

> **Spirit companion:** Full-body front view of a serene floating celestial woman
> spirit, flowing silver-white hair, soft turquoise and indigo robes with long
> drifting silk ribbons, softly luminous, gentle expression, hands relaxed,
> painterly dark-fantasy anime style, plain light grey background.

> **Select-card key art:** add "dramatic three-quarter pose, dark dungeon
> background, glowing [teal and crimson / turquoise and electric blue] energy,
> vertical card composition" to the descriptions above.

---

## 7. Build order

| Phase | What gets built | Done when |
|---|---|---|
| **A1: Two champions playable** | `ChampionData`, select screen (placeholder cards), `GameState`. Both combos, both dashes (remnant, updraft), both passives (Mark, Wind Charge), Blood Sacrifice, Spiraling Tempest. Distinct placeholder bodies (tall dark one with glowing eyes and twin daggers; broad one with glowing dragon arm and a floating spirit orb). Toon shader and outline. | You can pick either champion and they feel clearly different on the dummies |
| **A2: Full kits** | Dragon's Roar beam, both ultimates plus the gauge, ribbon trails, lightning arcs, ability icons in the slots | All 5 abilities per champion work and look distinct |
| **B: Enemies** | Enemies that chase, attack and hurt you; death and restart. Shadow Legion reuses the same AI with the sides swapped. | A real fight in the Training Gate |
| **C: Art** | Models, animations and key art replace the placeholders | It looks like the game |

Until A2/B, the Shadow champion's Q slot can keep the current Shadow Bolt, so his
kit is never empty.
