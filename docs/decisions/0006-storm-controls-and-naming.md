# 0006: Ultimate input, storm Stage 1 gate, and canonical champion names
Status: Accepted (by the user, 2026-12-19)
Date: 2026-12-19
Area: design, art

## Context
Three open items on `docs/board.md` waited for the user:
- **I-1:** Input map change for the new `ultimate` action (`R` on keyboard, `LB`
  on gamepad, replacing `LB+RB` because `RB` already fires the special on press).
- **N-2:** Storm Stage 1 gate (`docs/characters/storm-tech.md`, sections 3 and 5):
  approval to build storm and his spirit companion as drawn in the Stitch
  turnaround, along with the polygon budgets, separate meshes, sockets and
  separate spirit file.
- **N-1:** Borrowed names in the Stitch sheets ("Shadow Monarch", "Arise",
  "Monarch's", "Dragonmancer", "Rasen-", "Storm Dragon") plus the collision
  where shadow's placeholder title "The Hollow Sovereign" became the Hollow
  Abyss boss's name.

## Decision
1. **I-1 approved:** `ultimate` stays on `R` (keyboard) and `LB` (gamepad).
2. **N-2 approved:** Build storm and the spirit companion as drawn in
   `stitch_storm_turnaround`, following the plan in `docs/characters/storm-tech.md`
   section 5 (storm 28k / cap 31k, spirit 14k / cap 16k, separate meshes and
   sockets, spirit as its own file). Resemblance is recorded here and not
   flagged again.
3. **N-1 delegated to the Director ("rename them as you wish, something similar"):**
   Canonical in-game and doc names are now:
   - Shadow champion (`shadow`): **Vesper Kael, The Night Regent** (replaces
     "Shadow Monarch" and "The Hollow Sovereign")
   - Shadow Q: **Shadow Soldiers** (replaces "Arise: Shadow Soldiers")
   - Shadow R: **Void Severance** (replaces "Monarch's Severance")
   - Storm champion (`storm`): **Ryun, Gale Dragon Disciple** (replaces
     "Dragonmancer" and "Storm Dragon Disciple")
   - Storm spirit companion: **Seren**
   - Storm RMB: **Spiraling Tempest** (replaces "Spiraling Rasen-Tempest")
   - Storm Q: **Dragon's Roar Beam** (no borrowed beam name)

## Consequences
- `docs/board.md`: I-1, N-1 and N-2 cleared from "Waiting for the user"; task
  `ST` (storm Stages 2–6) moves to Ready.
- `docs/champions.md`, `game/champions/shadow/shadow.tres`, and
  `game/champions/storm/storm.tres` updated to the canonical names and `LB`
  gamepad binding.
- Stitch remains read-only per `docs/stitch.md`; reference files keep their
  original Stitch text while game files and production docs use these names.
