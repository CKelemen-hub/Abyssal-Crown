# 0008: Updated canonical champion names & Kushinadahime Wind Meter
Status: Accepted (by the user, 2026-12-20)
Date: 2026-12-20
Area: design

## Context
Following the user's Story Director Bible (2026-12-20), the two playable champions share a single campaign with a dual-lens perspective swap (mythic devotion & sacrifice vs. predatory cosmic hunter). The user chose final canonical names and requested replacing Storm's circular wind-charge pips ("balls") on the HUD with a clean Wind Meter.

## Decisions
1. **Canonical champion names (supersedes the champion-naming part of DEC-0006):**
   - Shadow champion (`shadow`): **Veyrath, the Void Ripper** (replaces Vesper Kael, The Night Regent).
   - Storm champion (`storm`): **Susanoo** (replaces Ryun, Gale Dragon Disciple).
   - Spirit companion: **Kushinadahime** (replaces Seren). Both Susanoo and Kushinadahime (and antagonist Yamata no Orochi) are public-domain Japanese mythology.
2. **Wind Meter replaces charge pips on the HUD:**
   - Replace the 3 circular Wind Charge pip panels under Storm's mana bar in `game/ui/hud.gd` with a clean cyan **Kushinadahime Wind** meter (`ProgressBar` matching the HP/MP bars). No separate secondary narrative meter is added, keeping the HUD clean.

## Consequences
- `game/champions/shadow/shadow.tres` and `game/champions/storm/storm.tres` updated with the new display names, titles, and descriptions (`id` fields stay `&"shadow"` and `&"storm"`).
- `CLAUDE.md`, `docs/champions.md`, and `docs/story/**` updated to use **Veyrath, the Void Ripper** and **Susanoo + Kushinadahime**.
- `game/ui/hud.gd` replaces `_charge_pips` with a smooth cyan `_charge_bar` (`ProgressBar`) displaying `KUSHINADAHIME WIND  <current> / <max>`.
