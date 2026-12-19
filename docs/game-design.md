# Game design

**Abyssal Crown** is a top-down 3D action roguelite in the style of Hades, with
an anime "leveling" fantasy: dark dungeons, glowing magic, a "System" window
that hands out quests and level-ups. Combat is mainly melee, with magic as the
payoff.

## Pillars

1. **Fast, readable combat.** Melee hits feel heavy (freeze-frames, shake,
   knockback) and fuel magic (hits refill mana). Everything must read clearly
   from the top-down camera.
2. **Champions that play differently.** Each champion has its own combo, dash,
   resource and abilities, not just new colours. Details in
   [champions.md](champions.md).
3. **The leveling fantasy.** System messages, quests, levels and growing power.
4. **Small game, reusable kit.** The first game stays small. Its systems (input,
   combat, abilities, effects, UI, rooms) live in `core/` so later games can
   reuse them.

## Core loop & map structure (Path of Exile × Hades)

Target (user's direction, 2026-12-19): **pick a champion → run through a connected region map (Path of Exile × Hades traversal)** fighting packs of enemies across linked rooms, corridors, bridges, and courtyards → hit occasional **locked-in arena gauntlets** (5–10 wave holdouts as the story progresses) → pick upgrades along the way → **defeat the region boss to unlock the next region** (Hollow Abyss → Frozen Alps) → die or win → keep progress → go again.

Today: the champion select screen, the Blossom Pond starter room (`game/main.tscn`), and the first playable Hollow Abyss combat arena (`game/hollow_abyss.tscn`, press `H` from Blossom Pond). Next for levels: link the 4 Hollow Abyss Stitch rooms (Sunken Obsidian Sanctum → 2-Lane Corridor → Multi-Level Sunken Archive → Spectral Cathedral Courtyard / Boss Arena) into a traversable connected run rather than a single wave-only circle.

## Enemies and bosses

The user's structure (2026-12-19). Every enemy's look, name, basic attack and
skills come from Stitch ([stitch.md](stitch.md)); files go in
`art/enemies/<map_id>/reference/`.

- **Each map has 3 enemy archetypes.**
- **Each archetype has three tiers.** A tier keeps everything the tier below
  has and adds one skill:

| Tier | Name | Fights with |
|---|---|---|
| T1 | Normal | Basic attack only |
| T2 | Epic | Basic attack + skill 1 |
| T3 | Boss (mini-boss) | Basic attack + skill 1 + skill 2 |

- **So each map has 3 mini-bosses,** one T3 per archetype.
- **Each map ends with a final boss** that has every basic attack and every
  skill of the map's archetypes (3 basic attacks and 6 skills), as its Stitch
  design describes.

How it is built (agents' choice, CLAUDE.md rule 9): each archetype is data, one
basic attack and two skills. A tier is simply how many of them an enemy uses,
and the final boss lists the map's archetypes. The framework is reusable, in
`core/`; the archetypes themselves are game content, in `game/`.

## Scope of the first game

- Two champions (`shadow`, `storm`).
- One dungeon theme (first map: **Hollow Abyss**, user's choice 2026-12-19; rooms in `art/environment/hollow_abyss/reference/`): 3 archetypes (`abyss_juggernaut`, `abyss_revenant`, `abyss_wraith`) × 3 tiers, 3 mini-bosses, 1 final boss (**The Hollow Sovereign**).
- Out of scope: multiplayer, open world, crafting, a story campaign.

## Roadmap

| Phase | Content | Status |
|---|---|---|
| A1 | Two champions playable, select screen, toon look | Done |
| A2 | Full kits: beam, ultimates and gauge, trails, ability icons | Next for Systems and VFX |
| B | Enemies by tier (framework first, then the Stitch designs), mini-bosses and the final boss, death and restart | Framework can start any time; content waits for the user's Stitch pull |
| C | Art: models, animations, key art replace the placeholders | **Shadow champion model started early** (user priority, 2026-12-19): it runs in parallel because it touches different files |
| Later | Dungeon rooms and procedural layouts, upgrades between rooms, boss, saving | |
