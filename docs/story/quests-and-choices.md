# Quests, Narrative Choices & Gameplay/UI Handoffs

> **Status:** Production Spec v1.0 (2026-12-20).
> **Owner:** Narrative Director (`docs/story/`).
> **Scope:** Connects the Dual-Lens Story Director Bible directly to Godot gameplay systems (`core/`, `game/`), level triggers (`game/levels/hollow_abyss/`), and System UI (`game/ui/`).

---

## 1. Main Campaign Quest Chain (Shared Structure, Dual-Lens Framing)

Both champions progress through the **exact same `quest_id` sequence and objective logic**. Only the displayed quest title, System objective flavor text, and completion VO swap based on `GameState.selected_champion` (`storm` or `shadow`).

| Quest ID | Region / Room | Mechanical Objective (Shared) | `storm` Quest Title & Objective Text | `shadow` Quest Title & Objective Text |
|---|---|---|---|---|
| `Q-01` | Hub → **Hollow Abyss: Start Room** | Enter Hollow Abyss from Blossom Pond and inspect/loot the Start Room relics | **Trail of the Serpent** — *Follow Orochi's curse into the sunken sanctuary.* | **Enter the Hunting Ground** — *Descend into the Vanguard extraction ruin.* |
| `Q-02` | **Hollow Abyss: Corridor** | Clear Vanguard enemy packs and defeat the Corridor T2 Epic elite | **Break the Siphon Guard** — *Push past the Vanguard scouts holding the corridor.* | **Test the Prey** — *Cut through the corridor packs and harvest an Essence Core.* |
| `Q-03` | **Hollow Abyss: Gauntlet Room** | Survive the locked-in north/south rune gauntlet waves and claim the Upgrade | **Shatter the Extraction Cage** — *Endure the lockdown without letting Kushinadahime fade.* | **Clear the Killing Floor** — *Slaughter every wave trapped inside the octagon.* |
| `Q-04` | **Hollow Abyss: Boss Arena** | Defeat **The Hollow Sovereign** and claim the **Abyssal Crown Fragment** | **Sever the First Conduit** — *Defeat The Hollow Sovereign to open the path toward Orochi.* | **Claim the Lieutenant** — *Kill The Hollow Sovereign and absorb its Crown Fragment.* |
| `Q-05` | **Frozen Alps** *(Region 2)* | Enter the Frozen Alps portal and defeat **The Black-Ice Matriarch** | **The Frozen Seal** — *Break the Black-Ice Matriarch's hold on the mountain ley-lines.* | **Apex of the Frost** — *Hunt down the Frozen Alps lieutenant.* |
| `Q-06` | **Late Campaign A** | Confront and slay **Yamata no Orochi** *(Allied Harvester)* | **Eight Heads, One Oath** — *Slay Yamata no Orochi and break Kushinadahime's curse.* | **The Collared Serpent** — *Devour the allied harvester's ancient essence.* |
| `Q-07` | **Late Campaign B** | Defeat **The Abyssal King, Destroyer of Galaxies** *(Final Boss)* | **Shatter the Abyssal Crown** — *End the planetary harvest of Takamagahara-IX.* | **Usurp the Apex** — *Kill the Destroyer of Galaxies and break the ceiling.* |

---

## 2. Run-Time Narrative Choices (Upgrade & Relic Micro-Choices)

To preserve Hades-style combat flow without halting pacing, narrative choices are embedded directly into **Relic Shrines / Upgrade Picker nodes** between rooms (Start Room chests, post-Gauntlet Upgrade Picker, Boss Arena Fragment). Each choice offers a mechanical trade-off framed through the active champion's philosophy:

| Choice ID | Location | Mechanical Choice A | Mechanical Choice B | `storm` Framing | `shadow` Framing |
|---|---|---|---|---|---|
| `CH-01` | **Start Room** *(Relic Pedestal)* | **Burst Power:** +20% ability damage in Hollow Abyss, -10% max HP / higher strain | **Endurance:** +20 max HP & steady mana regen | *A: "Channel her gale harder"* vs. *B: "Shield Kushinadahime's strength"* | *A: "Pay blood for faster kills"* vs. *B: "Conserve fuel for the lieutenant"* |
| `CH-02` | **Gauntlet Room** *(Post-Clear Obelisk)* | **Purge / Absorb Core:** Immediate +1 Upgrade rarity roll | **Follow the Seal:** Reveals bonus elite spawn in next run / bonus essence yield | *A: "Shatter the Vanguard core"* vs. *B: "Trace Orochi's scale"* | *A: "Crack the core now"* vs. *B: "Lure stronger prey"* |

---

## 3. Approval-Gated Gameplay Proposal: Dual Narrative-Combat Meter

> [!IMPORTANT]
> **APPROVAL-GATED PROPOSAL (`docs/workflow.md` Section 6):** Adding a new core HUD meter and combat resource hook requires the user's explicit approval (and a `docs/decisions/NNNN-*.md` record) before Systems Engineer or UI/UX Designer implement it.

To mechanically reinforce the Dual Champion Perspective Swap during combat (especially **Beat #6**), the Story Director Bible proposes a **shared-slot champion narrative meter** rendered in the same HUD anchor (`game/ui/`) with two completely different meanings:

| Property | `storm` — **Kushinadahime Spirit Strain Meter** | `shadow` — **Essence / Hunt Meter** |
|---|---|---|
| **Visual Location** | Same secondary HUD bar beside Mana/Wind Charge | Same secondary HUD bar beside Mana/Blood indicator |
| **Palette** | Luminous Turquoise `#22D3EE` fading toward pale translucent white-gold at high strain | Deep Void Violet `#7C3AED` igniting into Blood Crimson `#E11D48` at peak hunt |
| **How It Fills** | Rises each time Susanoo spends **Wind Charge** or casts **Spiraling Tempest / Dragon's Roar Beam / Twin Dragon Ascension** | Rises each time Vesper Kael kills **T2/T3 elites**, **Bosses**, or consumes **Primordial Essence Cores** (does *not* fill from weak/environmental objects) |
| **Visual / Narrative Payoff** | At >70% strain, Kushinadahime's 3D spirit model visibly flickers/fades slightly and triggers urgent caring barks (Beat #6), yet grants **overcharged storm radius** because she refuses to hold back | At >70% hunt, Vesper Kael's armor/eyes visibly thrum with violet-crimson energy (Beat #6), granting **escalating apex damage & attack speed** against high-tier targets |
| **Reset / Relief** | Decays out of combat or via melee-only combos / **Ancient Wind Relic** | Decays slowly between rooms; spikes sharply on elite/boss kills |

**Options for the User:**
1. **Option A (Full Mechanic + HUD Bar):** Approve as a new lightweight `core/` resource bar + HUD widget (requires `DEC-000X` approval).
2. **Option B (Narrative/VFX Only — Zero New Core Mechanics):** Tie the visual flickering (`storm`) and armor thrumming (`shadow`) directly to existing **Wind Charge / Ultimate Gauge** thresholds (`champions.md` §1) with zero new HUD meters.

---

## 4. Production Handoff Specifications

### 4.1 Systems Engineer Handoff (`core/`, `game/`)
- **Champion Lens Lookup:** All narrative dialogue, item descriptions, and quest strings resolve via a lightweight data dictionary keyed by `GameState.selected_champion` (`"storm"` or `"shadow"`). Never branch room logic or enemy spawns on `selected_champion`.
- **Proposed Signals (`NarrativeBus` or `GameState` signal additions — flag if new autoload):**
  - `narrative_trigger_fired(trigger_id: String)` — emitted by room/combat triggers (`trigger_ha_start_enter`, `trigger_ha_corridor_midpoint`, `trigger_ha_gauntlet_lock`, `trigger_ha_gauntlet_wave_3`, `trigger_ha_gauntlet_clear`, `trigger_ha_boss_intro`, `trigger_ha_boss_hp_50`, `trigger_ha_boss_defeat`).
  - `narrative_item_inspected(item_id: String)` — emitted on pickup/interaction for the 6 canonical beats (`item_ancient_wind_relic`, `item_primordial_essence_core`, `item_cursed_seal_orochi_scale`, `item_human_survivor_relic`, `item_abyssal_crown_fragment`, `beat_power_channel_reaction`).
  - `cutscene_requested(cutscene_id: String)` — hands off to cutscene player (`CS-01`, `CS-02`, `CS-03`), pauses enemy AI, plays shared `.ogv` + champion-matched VO audio stream, and resumes gameplay on completion or skip (`Esc` / `Space` hold).
- **DEC-0006 Rename Pending:** Do not edit `game/champions/storm/storm.tres` (`Ryun` / `Seren` → `Susanoo` / `Kushinadahime`) until the user confirms the rename.

### 4.2 Level Designer Handoff (`game/levels/hollow_abyss/`)
Place non-blocking `Area3D` trigger volumes / interactables in `game/hollow_abyss.tscn` matching `R-9` rooms:
- **Start Room:** `trigger_ha_start_enter` (on spawn), Chest 1 (`item_human_survivor_relic`), Chest 2 (`item_ancient_wind_relic`), optional Relic Pedestal (`CH-01`).
- **Corridor:** `trigger_ha_corridor_midpoint` (after Pack 1 clear), T2 Elite drop (`item_primordial_essence_core`).
- **Gauntlet Room:** `trigger_ha_gauntlet_lock` (north/south rune gate seal), `trigger_ha_gauntlet_wave_3` (Beat #6), `trigger_ha_gauntlet_clear` (north waystone obelisk reveals `item_cursed_seal_orochi_scale` + `CH-02`).
- **Boss Arena:** `trigger_ha_boss_intro` (arena threshold), `trigger_ha_boss_hp_50` (connected to Sovereign HP signal), `trigger_ha_boss_defeat` (`item_abyssal_crown_fragment` + Frozen Alps portal activation), `trigger_ha_portal_frozen_alps` (portal approach).

### 4.3 UI/UX Designer Handoff (`game/ui/`)
- **System Dialogue / Bark Toast:** Non-blocking bottom-center or portrait-corner toast (`CanvasLayer`) supporting speaker name, 1–2 line subtitle, and champion-accent border:
  - `storm`: Turquoise Wind `#22D3EE` + Antique Gold `#F59E0B`.
  - `shadow`: Void Violet `#7C3AED` + Blood Crimson `#E11D48` / Shadow Teal `#14B8A6`.
- **Cutscene Overlay:** Fullscreen `VideoStreamPlayer` (`.ogv`) with localized subtitle strip, dual-VO audio player, and `[HOLD SPACE / ESC TO SKIP]` prompt.
- **Boss Health Bar Subtitle:** Displays `THE HOLLOW SOVEREIGN — PRIMORDIAL VANGUARD` (shared across both champions).
- **Conditional HUD Meter:** Hold layout work on the **Spirit Strain / Essence Hunt Meter** (§3) until the user chooses Option A vs. Option B.
