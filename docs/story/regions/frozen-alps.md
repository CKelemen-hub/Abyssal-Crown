# Region 2 Story Flow: Frozen Alps

> **Status:** Canon Draft v1.0 (2026-12-20).
> **Scene:** `game/frozen_alps.tscn` (entered from Hollow Abyss Boss Arena portal after defeating **The Hollow Sovereign**).
> **Stitch Reference:** `R-3` — canonical 4-zone progression: **Glacial Entry**, **Icebridge Gorge**, **Runic Frost Gauntlet**, **Black-Ice Citadel**.
> **Boss:** **The Black-Ice Matriarch** *(Primordial Vanguard Lieutenant)*.
> **Next Region:** **Serpent's Crucible** *(working title — unlocked via Black-Ice Citadel breach; boss: **Yamata no Orochi**)*.

---

## 1. Region Narrative Purpose

**Frozen Alps** is the second Primordial Alien extraction nexus on Takamagahara-IX — a high-altitude glacial ridge where ancient mountain shrines and native alpine ley-lines have been flash-frozen into harvestable black-ice crystal lattices.

- **What is happening here:** **The Black-Ice Matriarch**, a coldly surgical lieutenant of the Primordial Vanguard, has turned the mountain range into a cryogenic refinery. Her forces — **Rimeclad Berserkers**, **Frostfang Archers**, and **Glacial Relic-Callers** — herd the ridge's warped mountain predators (**Alpine Chimeras** and **Rime Basilisks**) into siphon traps while a T3 **Glacial Colossus** guards the runic chokepoint. Above her citadel, an ancient **Black-Ice Crystal Wyrm** hangs frozen and chained to the sky-pylons, bled slowly to supercool the Matriarch's extraction spire.
- **Dual-Lens Summary:**
  - **`storm` (Susanoo & Kushinadahime):** The freezing siphon is choking the mountain winds themselves, making Kushinadahime's gale harder to draw. Breaking the Matriarch's glacial seal is the only way to thaw the high pass and reach **Yamata no Orochi**.
  - **`shadow` (Veyrath, the Void Ripper):** Stepping from subterranean stone into sub-zero altitude where the Vanguard's condensed essence runs denser and colder. The Matriarch's citadel — and the bound wyrm hanging over it — promise a far richer hunt than Hollow Abyss.

---

## 2. Zone-by-Zone Story Flow & Gameplay Triggers

### Region Transition: Hollow Abyss → Frozen Alps
- **Trigger:** `trigger_ha_portal_frozen_alps` (player steps through the north gothic arch portal in Hollow Abyss Boss Arena).
- **Quest State:** Advances `Q-05` (*The Frozen Seal* / *Apex of the Frost*).

---

### Zone 1: Glacial Entry
- **Layout (`R-3`):** Wind-scoured glacier landing framed by frost-crusted shrine pillars, buried human expedition gear, glowing cyan ice-pylons, and narrow snowdrifts leading toward the gorge.
- **Narrative Beat:** Contrast the claustrophobic subterranean stone of Hollow Abyss with the biting, open-sky cold of the high peaks. Establish that the Matriarch's siphon has warped local alpine wildlife (**Rime Basilisks** skittering along ice shelves) and frozen the very air.
- **Zone Entry Trigger (`trigger_fa_entry_enter`, plays once on spawn):**
  - **`storm`:**
    - *Kushinadahime:* "The mountain wind is stiff... frozen mid-breath. Whatever rules these peaks is turning the sky itself into crystal."
    - *Susanoo:* "Stay close to my warmth. We cut through the ice, shatter the Matriarch's spire, and keep moving toward Orochi."
  - **`shadow`:**
    - *Veyrath:* "Thin air, black ice, and alien pylons drinking the glacier dry. Even the mountain beasts have turned jagged from the runoff. Good—cold keeps the prey sharp."
- **Environmental Prop / Pickup Hooks (Level Designer Handoff):**
  - **Frozen Shrine Cairn (`item_ancient_wind_relic`):** Restores/triggers a frost-chilled resonance beat if not yet claimed, or grants a Wind/Mobility Shrine boon.
  - **Buried Mountaineer Pack (`item_human_survivor_relic`):** Environmental echo of alpine shrine-keepers who fled the first freeze before the Vanguard sealed the pass.

---

### Zone 2: Icebridge Gorge
- **Layout (`R-3`):** Shattered glacial span suspended over a bottomless crevasse, flanked by frost-veined obelisks, sniper ledges for **Frostfang Archers**, and ambush chokepoints held by **Rimeclad Berserkers**, **Glacial Relic-Callers**, and warped **Alpine Chimeras** / **Rime Basilisks**.
- **Narrative Beat:** High-pressure verticality and ranged crossfire showcase how the Matriarch hunts differently from The Hollow Sovereign — pinning targets in place with frost-locks and relic wards while her beasts close the gap.
- **Mid-Gorge Trigger (`trigger_fa_gorge_midpoint`, after first bridge pack & archer perch are cleared):**
  - **`storm`:**
    - *Susanoo:* "Their archers pin the crossings while those relic-callers bind the ice underfoot. They learned from how we broke the Hollow Abyss."
    - *Kushinadahime:* "Even the mountain beasts are twisted by their runes... Watch the ledges—their frost bites straight through my wind."
  - **`shadow`:**
    - *Veyrath:* "Archers on the rim, berserkers on the bridge, warped predators cleaning up the scraps. Disciplined herd-work. Still bleeds the same when you close the distance."
- **Elite Drop Hook (`item_primordial_essence_core`):**
  - First T2 Epic **Glacial Relic-Caller** or **Alpine Chimera** pack leader defeated on the Icebridge drops a frost-condensed Essence Core.

---

### Zone 3: Runic Frost Gauntlet
- **Layout (`R-3`):** Sunken hexagonal ice-amphitheater ringed by cyan runic monoliths and permafrost blast-doors that slam shut with crystalline frost walls. Multi-wave Vanguard assault culminating in the region's T3 Mini-Boss: the **Glacial Colossus / Frost Giant** (`frost_giant.glb`).
- **Narrative Beat:** The Matriarch's outer kill-box. Rather than relying solely on fodder waves, she unleashes a towering **Glacial Colossus** — an ancient mountain titan hollowed out and plated in black-ice armor — to crush intruders before they reach the citadel gates.
- **Lock-In Trigger (`trigger_fa_gauntlet_lock`, when glacial rune barriers seal the amphitheater):**
  - *System Banner:* `[CRYOGENIC LOCKDOWN — SURVIVE THE FROST GAUNTLET]`
  - **`storm`:**
    - *Kushinadahime:* "The monoliths are locking the pass! The frost is pulling at my spirit—don't hold back, Susanoo!"
    - *Susanoo:* "Then strike fast so we don't linger in this cold!"
  - **`shadow`:**
    - *Veyrath:* "Another sealed pit. Let's see if the Matriarch's kennel holds anything heavier than the Sovereign's."
- **T3 Mini-Boss Entrance (`trigger_fa_gauntlet_miniboss`, when the Glacial Colossus breaks through the north ice-wall):**
  - *System Banner:* `[APEX WARDEN DETECTED — GLACIAL COLOSSUS]`
  - **`storm`:**
    - *Susanoo:* "A mountain giant, shackled in black ice... They don't even leave the old titans in peace!"
    - *Kushinadahime:* "Break its rune-plates—my lightning-gale will crack the core!"
  - **`shadow`:**
    - *Veyrath:* "Now that's a proper slab of condensed essence. Come on, giant—show me what the frost fed you."
- **Gauntlet Clear Trigger (`trigger_fa_gauntlet_clear`, ice barriers shatter + Upgrade Picker spawns):**
  - Reveals a frost-preserved **`item_cursed_seal_orochi_scale`** wedged beneath the Colossus's shattered core — confirming **Yamata no Orochi** personally sealed the mountain spirits for the Matriarch before retreating to the Crucible.
  - **`storm`:** *Susanoo:* "Another of Orochi's scales... The serpent helped freeze these peaks before leaving the Matriarch to harvest them."
  - **`shadow`:** *Veyrath:* "Orochi's scent again—cold, ancient, and coiled right behind the next door. The Matriarch is just the appetizer."
  - *System Banner:* `[LOCKDOWN BROKEN — SELECT UPGRADE]`

---

### Zone 4: Black-Ice Citadel
- **Layout (`R-3`):** Crown-shaped obsidian-and-glacier fortress perched at the summit. Jagged black-ice spires encircle the arena floor, glowing with cyan-violet siphon veins. Looming directly above the northern throne-arch hangs the **Black-Ice Crystal Wyrm** (`crystal_dragon.glb`), an ancient alpine dragon frozen mid-roar in glowing siphon chains, feeding crystalline frost down into the arena. **The Black-Ice Matriarch** awaits at the center.
- **Boss Identity:** **The Black-Ice Matriarch** — Primordial Vanguard Lieutenant of the Frozen Alps. Disciplined, aristocratic, and merciless; she views living essence as raw ore that must be chilled to brittle perfection before shattering. Like The Hollow Sovereign, her dialogue addresses any challenger as an "unrefined specimen" or "warm-blooded flaw," allowing identical boss VO for both champions.
- **Boss Intro (`trigger_fa_boss_intro`, arena threshold):**
  - *The Black-Ice Matriarch:* **"Stillness preserves the harvest. Step onto the glacier, little spark, and let the frost measure your worth."**
  - **`storm`:**
    - *Kushinadahime:* "Look above her—an ancient alpine wyrm, frozen alive to power her spire!"
    - *Susanoo:* "Then we break her crown and end this winter right here!"
  - **`shadow`:**
    - *Veyrath:* "Chained a crystal wyrm to the rafters just to chill the room. Ambitious. Let's see if you fight half as well as you decorate."
- **Mid-Fight Phase Shift (`trigger_fa_boss_hp_50`, Matriarch at 50% HP — draws a surge of frost directly from the bound Black-Ice Crystal Wyrm overhead, shattering outer ice-pillars):**
  - *The Black-Ice Matriarch:* **"The wyrm's marrow belongs to the Crown! Freeze, fracture, and yield!"**
  - **`storm`:** *Susanoo:* "Kushinada—with me! Melt her cage with thunder!"
  - **`shadow`:** *Veyrath:* "Borrowing a dragon's blood to stay upright? Good—makes your core worth twice as much."
- **Boss Defeat & Region Outro (`trigger_fa_boss_defeat`):**
  - The Matriarch shatters into black-ice splinters; the siphon chains overhead crack, releasing the **Black-Ice Crystal Wyrm's** trapped frost-energy in a silent aurora across the summit.
  - Drops a second **`item_abyssal_crown_fragment`**.
  - A fractured rift ignites at the north citadel arch, radiating the unmistakable crimson-jade miasma of **Serpent's Crucible**.
  - **Portal Approach Bark (`trigger_fa_portal_crucible`):**
    - **`storm`:**
      - *Kushinadahime:* "The mountain wind is moving again... and through that rift, I can hear all eight voices of the serpent."
      - *Susanoo:* "Hold on just a little longer, Kushinada. Orochi's debt ends next."
    - **`shadow`:**
      - *Veyrath:* "Two lieutenants down. Ahead lies the collared serpent itself—eight heads of ancient essence waiting to be carved. Time to collect."

---

## 3. Canonical Bestiary & Enemy Archetypes (Frozen Alps)

### 3.1 Core Primordial Vanguard Roster (`R-3`)

| Archetype ID | Name | Model Asset | Tier | Role under the Abyssal Crown |
|---|---|---|---|---|
| `alps_berserker` | **Rimeclad Berserker** | `assets/characters/alps_berserker/berserker.glb` | T1 / T2 | Frost-armored Vanguard shock-trooper who charges across narrow icebridges with heavy cleaving swings to break defensive formations. |
| `alps_archer` | **Frostfang Archer** | `assets/characters/alps_archer/archer.glb` | T1 / T2 | High-perch glacial marksman firing crystalline siphon bolts that chill movement and pin targets inside gorge kill-zones. |
| `alps_relic_caller` | **Glacial Relic-Caller** | `assets/characters/alps_relic_caller/relic_caller.glb` | T2 | Runic frost-caster channeling cyan extraction wards, buffing nearby Vanguard troops, and raising temporary black-ice hazards. |
| `alps_matriarch` | **The Black-Ice Matriarch** | `assets/characters/alps_matriarch/matriarch.glb` | Region Boss | Primordial Vanguard Lieutenant of the Frozen Alps. Commands the cryogenic ley-line refinery from the **Black-Ice Citadel** and guards the breach to **Yamata no Orochi**. |

### 3.2 Alpine Bestiary & Guardians

| Creature ID | Name | Model Asset | Tier / Role | Lore & Tactical Function |
|---|---|---|---|---|
| `glacial_colossus` | **Glacial Colossus / Frost Giant** | `assets/models/creatures/frost_giant.glb` *(3.6 m)* | T3 Mini-Boss | Ancient alpine titan hollowed out and bound in black-ice armor by the Matriarch's runes. Guards the **Runic Frost Gauntlet** as the final test before the citadel gates. |
| `black_ice_wyrm` | **Black-Ice Crystal Wyrm** | `assets/models/creatures/crystal_dragon.glb` *(4.2 m)* | Citadel Guardian / Boss Setpiece | Primordial alpine dragon frozen and suspended in siphon chains above the **Black-Ice Citadel**. The Matriarch drains its crystalline marrow during her 50% HP phase shift to supercharge her frost storms. |
| `alpine_chimera` | **Alpine Chimera** | `assets/models/creatures/chimera.glb` *(2.4 m)* | T2 Wild Predator | Multi-limbed mountain apex beast warped by leaking violet siphon runoff; stalks the **Icebridge Gorge** and lunges indiscriminately at anything radiating warm essence. |
| `rime_basilisk` | **Rime Basilisk** | `assets/models/creatures/basilisk.glb` *(1.9 m)* | T1 / T2 Wild Predator | Frost-scaled ridge reptile mutated by cryogenic extraction veins; ambushes from snowdrifts across **Glacial Entry** and **Icebridge Gorge**, spitting petrifying rime. |
