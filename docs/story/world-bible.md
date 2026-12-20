# Abyssal Crown — World Bible

> **Status:** Canon Draft v1.0 (assembled from the user's Story Director Bible, 2026-12-20).
> **Owner:** Narrative Director (`docs/story/`).
> **IP Rule (`CLAUDE.md` Rule 1):** Strictly original IP + public-domain Japanese mythology. Zero borrowed copyrighted names, titles, or catchphrases.

---

## 1. High-Concept Premise

**Takamagahara-IX** *(working planet title)* is being systematically harvested.

Above its fractured skies hangs the dominion of the **Primordial Aliens** — an interstellar harvesting empire led by the **Abyssal King, Destroyer of Galaxies**, whose sovereign rank and sigil is the **Abyssal Crown** (the literal emblem of the game's title and logo). They do not conquer worlds out of malice or ideology; they strip-mine civilizations, ecosystems, and living essence down to bare bedrock before moving to the next star.

Bound to the Crown's harvesting machinery is **Yamata no Orochi** — an intelligent, eight-headed, eight-tailed primordial serpent acting as an **allied harvester**, not a mindless beast. Orochi oversees the extraction conduits across the world's corrupted shrines and ancient ley-lines, sealing local spirits and breaking planetary resistance in exchange for its share of the harvest.

Caught in this planetary extraction is **one unbroken campaign** experienced through **two mutually exclusive lenses** — a **Dual Champion Perspective Swap**:

- **`storm` — Susanoo & Kushinadahime** *(public-domain Japanese mythology; see Naming Note below)*: A personal mythic quest of devotion and sacrifice to slay Yamata no Orochi and break the curse binding Kushinadahime out of her true form.
- **`shadow` — Vesper Kael, The Night Regent** *(canonical DEC-0006 original name)*: A predatory hunt of cold self-interest to slaughter the strongest alien harvesters, absorb their condensed essence, and ascend to the apex of the food chain.

---

## 2. The Dual-Lens Structural Rule (Canon)

This is the foundational narrative and production pillar of *Abyssal Crown*:

1. **One Campaign, Two Perspectives:** Both champions traverse the exact same hub, regions, connected room layouts, enemy placements, locked-in gauntlets, mini-bosses, and final bosses.
2. **They Never Meet In-World:** Susanoo/Kushinadahime and Vesper Kael exist in parallel playthroughs of the same invasion. Neither references the other, nor do they cross paths in cutscenes or combat.
3. **Shared Visual Blocking, Swapped Audio & UI Lens:** Cutscenes share identical camera blocking, enemy animations, lighting, and timing. Only the champion rig/VFX, voiceover/monologue track, HUD accent palette, and item/quest framing swap based on `GameState.selected_champion` (`storm` or `shadow`).
4. **Identical Actions, Opposing Meaning:** Clearing a room of Primordial Vanguard saves trapped human survivors — for Susanoo, it is a side-effect of urgency and compassion; for Vesper Kael, it is pure incidental byproduct because humans hold no essence worth taking while alien elites are feast-grade prey.

> **Naming Confirmation Note (`DEC-0006` Alignment):**
> - **`shadow` (`Vesper Kael, The Night Regent`):** Locked canonical name per `docs/decisions/0006-storm-controls-and-naming.md` and `CLAUDE.md` Rule 1. Replaces all earlier draft placeholder titles.
> - **`storm` (`Susanoo` + `Kushinadahime`):** Public-domain Japanese mythology specified in the user's Story Director Bible. **Approval Note:** Updating `game/champions/storm/storm.tres`, `docs/champions.md`, and `DEC-0006` from `Ryun, Gale Dragon Disciple` / `Seren` to `Susanoo` / `Kushinadahime` requires the user's quick confirmation before Systems/UI touch code or data files.

---

## 3. Factions & Cosmic Hierarchy

### 3.1 The Abyssal Crown (Primordial Alien Empire)
- **Nature:** Ancient cosmic harvesters who treat inhabited worlds as essence farms.
- **Visual Language:** Obsidian monoliths, electric cyan extraction runes, toxic violet corruption veins, cracked stone strangled by alien-corrupted roots (`R-9` Hollow Abyss Mood Board).
- **Hierarchy:**
  1. **The Abyssal King, Destroyer of Galaxies** *(Final Boss)* — Sovereign bearer of the **Abyssal Crown**. Commands the fleet from the apex rift. The game's logo is literally his crown and rank.
  2. **Yamata no Orochi** *(Late-Campaign Boss — Allied Harvester)* — Eight-headed, eight-tailed serpent strategist and planetary enforcer. Coldly articulate, ancient, and calculating. Maintains the spiritual seals (including Kushinadahime's curse) that keep Takamagahara-IX's native power suppressed while the Primordial Aliens siphon the planet dry.
  3. **Primordial Vanguard Lieutenants** *(Region Bosses)*:
     - **The Hollow Sovereign** *(Region 1: Hollow Abyss)* — Warden of the subterranean extraction cathedral; oversees the first major essence siphon.
     - **The Black-Ice Matriarch** *(Region 2: Frozen Alps)* — Glacial commander freezing planetary ley-lines into harvestable crystal lattices.
  4. **Vanguard Troops & Constructs** *(Region Archetypes, T1 Normal / T2 Epic / T3 Mini-Boss)*:
     - *Hollow Abyss:* **Abyss Juggernaut**, **Abyss Revenant**, **Void Wraith**.
     - *Frozen Alps:* **Frost Archer**, **Glacial Berserker**, **Relic Caller** *(working names pending Frozen Alps Stitch pull confirmation)*.

### 3.2 Humanity (The Harvested)
- **Status:** Scattered, hiding in ruined archives, subterranean sanctums, and mountain shrines across Takamagahara-IX.
- **Role in Story:** Present primarily through environmental storytelling, survivor relics, distress echoes, and System logs — keeping the Hades-style combat loop tight and uninterrupted while grounding the stakes of the planetary harvest.

### 3.3 The System (Diegetic UI Interface)
- **Role:** The translucent arcane/cosmic interface (`game/ui/`) that issues quests, room alerts, upgrade picks, and level-up banners.
- **Dual-Lens Framing:**
  - For **Susanoo (`storm`)**, the System's prompts read like resonant shrine omens / tactical spirit-sight readings anchored by Kushinadahime's fading wind-sense.
  - For **Vesper Kael (`shadow`)**, the System's prompts read like a cold hunter's ledger — cataloging prey tiers, essence yields, and apex targets.

---

## 4. Campaign Progression & Regions

| Stage | Location | Role in Campaign | Boss / Climax |
|---|---|---|---|
| **Hub** | **Blossom Pond** (`game/main.tscn`) | Tranquil sanctuary untouched by the first wave of roots; starting point, champion prep, shrine/portal entry. | — |
| **Region 1** | **Hollow Abyss** (`game/hollow_abyss.tscn`) | Connected 4-zone subterranean ruin (`Start Room` → `Corridor` → `Gauntlet Room` → `Boss Arena`). First Vanguard extraction site. | **The Hollow Sovereign** *(Primordial Vanguard Lieutenant)* |
| **Region 2** | **Frozen Alps** *(unlocked via Boss Arena portal)* | High-altitude glacial extraction ridge where planetary ley-lines are frozen into essence spires. | **The Black-Ice Matriarch** *(Primordial Vanguard Lieutenant)* |
| **Late Campaign A** | **Serpent's Crucible** *(working title)* | Ancient shrine-complex twisted into Orochi's harvesting nexus. | **Yamata no Orochi** *(Allied Harvester)* |
| **Late Campaign B** | **Throne of the Abyssal Crown** *(working title)* | Orbital/rift sanctum above Takamagahara-IX. | **The Abyssal King, Destroyer of Galaxies** *(Final Boss)* |

---

## 5. Tone & Pillar Guardrails

| Pillar | `storm` (Susanoo & Kushinadahime) | `shadow` (Vesper Kael, The Night Regent) |
|---|---|---|
| **Core Emotion** | Devotion, grief-tinged urgency, mutual sacrifice | Predatory calm, meritocratic hunger, cold clarity |
| **Stakes** | Every storm cast drains Kushinadahime a little more; he must kill Orochi before she fades completely | Every Vanguard elite is a stepping stone; stopping the harvest is incidental to devouring the harvesters |
| **Moral Alignment** | Mythic protector driven by personal love | Neither hero nor villain; a hunter, not a farmer |
| **Voice Cadence** | Earnest, resonant, warm toward Kushinadahime, fierce toward Orochi's servants | Clipped, analytical, dryly contemptuous of weak prey, quietly exhilarated by apex threats |
| **Color / UI Accent** | Turquoise Wind `#22D3EE`, Electric Blue `#3B82F6`, Antique Gold `#F59E0B` | Obsidian `#0B0E15`, Shadow Teal `#14B8A6`, Void Violet `#7C3AED`, Blood Crimson `#E11D48` |
