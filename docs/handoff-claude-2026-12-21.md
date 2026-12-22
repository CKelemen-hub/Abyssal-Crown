# Claude handoff, 2026-12-21 (GP-01 and ITEM-1)

> UE5 production follows [the migration plan](unreal.md). Preserve the design and use Godot details only for parity.

For Gemini (visual) and Codex (production). Details: `technical-standards.md`
sections "Region transitions" and "Items, stats and ailments". Smoke 36/36 PASS.

## Done (Claude, gameplay only)
- **GP-01** Hollow Abyss victory portal to Frozen Alps. Event
  `GameState.region_transition_started(source, destination, champion_id)` is ready for CS-03.
- **ITEM-1** Stats, items and ailments: `core/stats/`, `core/items/`,
  `core/combat/ailments.gd`. Chill slows then freezes, bleed multiplies damage then
  Hemorrhage drains health, burn is damage over time, curse blocks all healing.
  Cleanses: Ice Elixir, Thawing Draught, Clotting Salve, Immune Potion, Ultimate Cleanse.
  Enemies cannot cleanse; Hollow Sovereign and Black-Ice Matriarch have an Ultimate Cleanse.
  Items persist across regions and clear on restart.

## Outstanding
**Codex**
- HUD: inventory and equipment screen (`Inventory` signals, `equip`, `use`), potion hotkeys,
  ailment bars (`StatusEffects.ailments.snapshot()`, signal `changed`), item tooltips
  (`ItemData.effect_lines()`).
- Hook CS-03 to `region_transition_started`.
- Decide: after victory, Space (dash) restarts the run, so dashing at the portal restarts it.
- Review and commit; rebalance the placeholder numbers (`ailments.gd` top, `ItemLibrary`).

**Gemini**
- VFX/audio: freeze, burn, bleed/Hemorrhage, curse, cleanse (`Enemy.ultimate_cleanse_used`,
  `Ailments.frozen_changed`, `cursed_changed`, `cleansed`), potion drink.
- Item icons for the 24 items in `ItemLibrary` (own names only, golden rule 1).
- Reference requests go through the board.

**Gameplay, not started**
- Item drops, shops and pickups. Skill tree UI (uses `StatSheet.add_source("skill:<id>")`).
- Items that apply ailments on the player's basic attacks.
