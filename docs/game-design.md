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

## Core loop

Target: pick a champion → enter the dungeon → clear rooms one at a time → pick an
upgrade after each room → fight a boss → die or win → keep some progress →
go again.

Today: the champion select screen and one starter room, the blossom pond (a
shallow pool arena on a cliff-top shrine), with respawning dummies and a
"break 5 dummies" quest.

## Scope of the first game

- Two champions (`shadow`, `storm`).
- One dungeon theme, a handful of enemy types, one boss.
- Out of scope: multiplayer, open world, crafting, a story campaign.

## Roadmap

| Phase | Content | Status |
|---|---|---|
| A1 | Two champions playable, select screen, toon look | Done |
| A2 | Full kits: beam, ultimates and gauge, trails, ability icons | Next for Systems and VFX |
| B | Enemies that fight back, death and restart | After A2 |
| C | Art: models, animations, key art replace the placeholders | **Shadow champion model started early** (user priority, 2026-12-19): it runs in parallel because it touches different files |
| Later | Dungeon rooms and procedural layouts, upgrades between rooms, boss, saving | |
