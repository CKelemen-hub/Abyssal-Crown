# Region 1 Story Flow: Hollow Abyss

> **Status:** Canon Draft v1.0 (2026-12-20).
> **Scene:** `game/hollow_abyss.tscn` (entered from Hub: **Blossom Pond**, `game/main.tscn`).
> **Stitch Reference:** `R-9` (`art/environment/hollow_abyss/reference/*/screen.jpeg`) — exact canonical room names: **Start Room**, **Corridor**, **Gauntlet Room**, **Boss Arena**.
> **Boss:** **The Hollow Sovereign** *(Primordial Vanguard Lieutenant)*.
> **Next Region:** **Frozen Alps** *(unlocked via Boss Arena portal after defeating The Hollow Sovereign; boss: **The Black-Ice Matriarch**)*.

---

## 1. Region Narrative Purpose

**Hollow Abyss** is the first Primordial Alien extraction nexus beneath Takamagahara-IX — a sunken pre-invasion archive and ritual complex choked by glowing cyan extraction runes, corrupted roots, and toxic violet seepage.

- **What is happening here:** **The Hollow Sovereign**, a lieutenant of the Primordial Vanguard, has locked the subterranean ley-lines into a siphon grid, guarded by **Abyssal Juggernauts**, **Soul-Flame Revenants**, and **Abyssal Wraiths**, alongside petrified cathedral wardens and warped corridor stalkers. Somewhere ahead in the extraction chain lies **Yamata no Orochi's** trail — and beyond the Sovereign's cathedral waits the glacial breach into the **Frozen Alps**.
- **Dual-Lens Summary:**
  - **`storm` (Susanoo & Kushinadahime):** Tracing a fresh **Cursed Seal / Orochi Scale** signature down from Blossom Pond to break the Vanguard's hold and push toward Orochi before Kushinadahime's spirit thins further.
  - **`shadow` (Veyrath, the Void Ripper):** Following the densest concentration of Primordial Vanguard essence beneath the pond — clearing the fodder packs to claim the lieutenant's core.

---

## 2. Room-by-Room Story Flow & Gameplay Triggers

### Hub Transition: Blossom Pond → Hollow Abyss
- **Trigger:** `trigger_hub_enter_hollow_abyss` (player activates the Hollow Abyss portal / presses `H` from Blossom Pond).
- **Cutscene:** Plays `CS-01: Opening — The Harvest of Takamagahara-IX` (first run only; skippable on repeat runs) → transitions into **Start Room**.

---

### Room 1: Start Room
- **Stitch Layout (`R-9`):** Ruined arches, two chests (rune-sealed supply crates / relic chests), shattered vine archway, arcane stone lectern, iron soul-lantern stands.
- **Narrative Beat:** Establish the ruined pre-invasion sanctuary converted into an alien staging floor. Introduce the first **Shared Item Reaction** (`item_ancient_wind_relic` or `item_human_survivor_relic` near the ruined arches / chests).
- **Room Entry Trigger (`trigger_ha_start_enter`, plays once on spawn):**
  - **`storm`:**
    - *Kushinadahime:* "The roots here are drinking the stone... This was a sanctuary once, before the Crown descended."
    - *Susanoo:* "Orochi's scent runs straight through these arches. Stay close to my shoulder—don't spend your wind until we must."
  - **`shadow`:**
    - *Veyrath:* "Cold stone, stale blood, and alien runes humming beneath the floor. The Vanguard didn't bother cleaning up after the locals. Good—means the lieutenant is still home."
- **Environmental Prop / Pickup Hooks (Level Designer Handoff):**
  - **Chest 1 / Lectern (`item_human_survivor_relic`):** Triggers Item Beat #4 (`champions-voice.md` §3).
  - **Chest 2 / Ruined Arch (`item_ancient_wind_relic`):** Triggers Item Beat #1 (`champions-voice.md` §3).

---

### Room 2: Corridor
- **Stitch Layout (`R-9`):** Broken abyssal stone pillars, cracked rubble clusters, iron-banded barrels, archive bookshelves, enemy packs (T1/T2 **Abyssal Juggernaut**, **Soul-Flame Revenant**, **Abyssal Wraith**), plus elite **Abyssal Hound / Three-Headed Maw** stalkers patrolling the deeper alcoves.
- **Narrative Beat:** First sustained clash with Primordial Vanguard troops; showcases the champions' contrasting philosophies mid-combat.
- **Mid-Corridor Trigger (`trigger_ha_corridor_midpoint`, after first enemy pack is cleared):**
  - **`storm`:**
    - *Susanoo:* "These aren't ordinary beasts—they're forged to herd and harvest."
    - *Kushinadahime:* "I feel a heavy seal pulsing past the broken pillars. Let me lend you my gale!"
    - *Susanoo:* "Not yet. Save your strength for what waits behind the gate."
  - **`shadow`:**
    - *Veyrath:* "Foot soldiers. Thin essence, brittle bones—barely an appetizer. Still, they make decent Shadow Soldiers."
- **Elite Drop Hook (`item_primordial_essence_core`):**
  - First T2 Epic enemy defeated in Corridor drops/triggers Item Beat #2 (`champions-voice.md` §3).

---

### Room 3: Gauntlet Room
- **Stitch Layout (`R-9`):** Octagonal chamber, **rune gauntlet triggers north and south**, jagged iron-bound doors that seal on entry, glowing cyan braziers, runic waystone obelisks, four packs / locked-in wave holdout (including T3 Mini-Boss appearances as progression scales).
- **Narrative Beat:** The Vanguard's automated extraction trap locks the champion inside to harvest them. Forces heavy ability usage, directly firing **Beat #6** (Kushinadahime's Fading Spirit vs. Veyrath's Armor/Essence Thrumming).
- **Lock-In Trigger (`trigger_ha_gauntlet_lock`, when north/south rune doors slam shut):**
  - *System Banner:* `[EXTRACTION LOCKDOWN — PURGE VANGUARD WAVES]`
  - **`storm`:**
    - *Kushinadahime:* "The runes sealed the doors! They're trying to drain us here—take my wind, Susanoo, all of it!"
    - *Susanoo:* "Hold on—we break this cage together!"
  - **`shadow`:**
    - *Veyrath:* "They locked the door from the outside. Thoughtful of them—saves me the trouble of chasing the stragglers."
- **Mid-Gauntlet Power Surge (`trigger_ha_gauntlet_wave_3`, fires Beat #6):**
  - **`storm`:** Kushinadahime's spirit model flickers/fades briefly (`spirit_strain` visual cue) while boosting Susanoo's lightning → plays Beat #6 (`champions-voice.md` §3).
  - **`shadow`:** Veyrath's armor/eyes flare violet-crimson as he drains ambient rune-energy as fuel → plays Beat #6 (`champions-voice.md` §3).
- **Gauntlet Clear Trigger (`trigger_ha_gauntlet_clear`, doors unlock + Upgrade Picker spawns):**
  - Drops/reveals **`item_cursed_seal_orochi_scale`** nailed to the northern waystone obelisk → plays Item Beat #3 (`champions-voice.md` §3).
  - *System Banner:* `[LOCKDOWN BROKEN — SELECT UPGRADE]`

---

### Room 4: Boss Arena
- **Stitch Layout (`R-9`):** Round cathedral arena, gothic arches, glowing cyan flames/braziers, horned dragon statues, cracked stone floor with roots, **The Hollow Sovereign** waiting in the center.
- **Boss Identity:** **The Hollow Sovereign** — Primordial Vanguard Lieutenant overseeing the Hollow Abyss siphon. Wields the combined moveset of all three Hollow Abyss archetypes (Juggernaut, Revenant, Wraith). Speaks in hollow, resonant cadence (processed metallic-void reverb) — addresses whoever enters simply as an "anomaly" or "unharvested vessel," allowing the exact same boss lines to work seamlessly for both champions!
- **Boss Intro Cutscene (`trigger_ha_boss_intro`):** Plays `CS-02: Boss Intro — The Hollow Sovereign` (see `cutscenes/01-intro-and-hollow-abyss.md`).
- **Mid-Fight Phase Shift (`trigger_ha_boss_hp_50`, Sovereign at 50% HP):**
  - *The Hollow Sovereign:* **"The Crown claims this world's marrow. Kneel and be refined."**
  - **`storm`:** *Susanoo:* "Tell your Crown and your serpent—you take nothing else from us!"
  - **`shadow`:** *Veyrath:* "Refine *me*? You're the one bleeding condensed essence onto my floor."
- **Boss Defeat & Region Outro (`trigger_ha_boss_defeat`):**
  - Plays `CS-03: Hollow Sovereign Defeat & Frozen Alps Portal` (see `cutscenes/01-intro-and-hollow-abyss.md`).
  - Drops **`item_abyssal_crown_fragment`** → plays Item Beat #5 (`champions-voice.md` §3).
  - **Frozen Alps Region Portal** ignites at the north gothic arch.
  - **Portal Approach Bark (`trigger_ha_portal_frozen_alps`):**
    - **`storm`:** *Kushinadahime:* "Cold wind... another Vanguard lieutenant holds the peaks ahead. And beyond the ice—Orochi."
    - **`shadow`:** *Veyrath:* "Frozen Alps. Another lieutenant waiting to be carved open. Let's keep moving."

---

## 3. Canonical Bestiary, Summons & Ambient Fauna (Hollow Abyss)

### 3.1 Core Primordial Vanguard Roster

| Archetype ID | Name | Model Asset | Tier | Role under the Abyssal Crown |
|---|---|---|---|---|
| `abyss_juggernaut` | **Abyssal Juggernaut** | `assets/characters/abyss_juggernaut/juggernaut.glb` | T1 / T2 | Heavy breach-hulk grown from compressed obsidian and harvested bone; crushes native resistance around extraction pylons. |
| `abyss_revenant` | **Soul-Flame Revenant** | `assets/characters/abyss_revenant/revenant.glb` | T1 / T2 | Husk of a fallen planetary defender rewired by cyan soul-flame runes to patrol corridors and guard supply crates. |
| `abyss_wraith` | **Abyssal Wraith** | `assets/characters/abyss_wraith/wraith.glb` | T1 / T2 | Siphon-wisp that flays ambient essence from sanctuaries and funnels it back toward the Boss Arena core. |
| `sovereign` | **The Hollow Sovereign** | `assets/characters/sovereign/sovereign.glb` | Region Boss | Primordial Vanguard Lieutenant. Warden of Hollow Abyss; holds an **Abyssal Crown Fragment** and guards the ley-line conduit to the **Frozen Alps**. |

### 3.2 Bestiary, Summons & Ambient Fauna

| Creature ID | Name | Model Asset | Role / Placement | Lore & Tactical Function |
|---|---|---|---|---|
| `abyssal_stone_wolf` | **Abyssal Stone Wolf** | `assets/characters/cindergate/sol_brute.glb` | Shadow Summon / Pack Hound | Chiseled obsidian-and-ash hound manifested as **Veyrath's** fallback **Shadow Soldier** summon (and encountered as stray Vanguard pack-hounds in ruined halls); tears through staggered flanks in silence. |
| `cathedral_stone_gargoyle` | **Cathedral Stone Gargoyle** | `assets/models/creatures/stone_gargoyle.glb` *(2.4 m)* | Petrified Warden (Gauntlet / Boss Arena) | Pre-invasion archive statues hijacked by Vanguard cyan runes; perch motionless atop broken arches and gothic columns until extraction lockdowns wake them to dive on intruders. |
| `abyssal_hound_maw` | **Abyssal Hound / Three-Headed Maw** | `assets/models/creatures/cerberus.glb` *(2.0 m)* | T2/T3 Elite Corridor Stalker | Three-headed siphon beast bred by the Vanguard to hunt survivors through the **Corridor** and **Gauntlet Room**; snaps at fleeing targets from three angles to prevent escape. |
| `dusk_raven` | **Dusk Raven** | `assets/characters/cindergate/volant_corbeau.glb` | Ambient Fauna / Omen | Shadow-feathered carrion bird roosting among the **Start Room** arches and **Corridor** bookshelves; scatters silently when a champion enters, echoing the sanctuary's fall. |
| `soul_lantern_wisp` | **Soul Lantern Wisp** | `assets/characters/cindergate/volant_lanterne.glb` | Ambient / Sentinel Spirit | Pale, flickering remnant of a harvested shrine-keeper bound to iron soul-lantern stands and arcane lecterns; drifts along safe thresholds and dims whenever the Vanguard siphon surges. |
