# Archived Godot reference at 389bc1c

Historical run commands and features. For current development see [README](README.md).

PC-first top-down dark fantasy action roguelite built in Godot 4.8 Forward+ and Blender 5.3.
The playable build includes Frozen Alps, Veyrath's v040 weapons and armor,
Susanoo and Kushinadahime, and Twin Dragon Ascension.

## Team handoff

Run `git lfs pull` after cloning. From the repository root run
`godot --headless --path . --import`, then
`godot --headless --path . res://tools/smoke_test.tscn`. Use the Godot 4.8
console executable in [CLAUDE.md](CLAUDE.md) if Godot is outside PATH.
Launch the project with `godot --path .`. In the training room use H for Hollow
Abyss or F for Frozen Alps.

- [Claude](CLAUDE.md) owns gameplay code, algorithms and their tests. Start with GP-01.
- [Gemini](GEMINI.md) generates original visual references, maps and cinematic frames.
- [Codex](AGENTS.md) owns Blender, animation, materials, art integration and technical review.
  Godot animates manga-panel dialogue from Gemini's stills; the user makes short
  Google Flow clips for motion beats, loops, map intros and events.
- Read the [live board](docs/board.md) and [docs index](docs/README.md) before editing.

[Veyrath poses](art/characters/shadow/previews/v040_poses.png) ·
[Storm duo](art/characters/storm/previews/v040_duo.png) ·
[R in game](art/characters/storm/previews/v040_arena_61.png) ·
[Frozen Alps](art/environment/frozen_alps/previews/survey.png)

The designs for the main characters and the production roadmap are
in [docs/champions.md](docs/champions.md).

## Manga cutscenes

When Veyrath enters the Hollow Sovereign arena, combat pauses for a
four-panel page. The arena fades out, then panels and dialogue appear automatically
every two seconds. The clash holds for two seconds before the arena fades back in.
Esc or the right gamepad button skips to combat. Susanoo enters
combat directly until his page is available.

## Main characters

Choose **Veyrath, the Void Ripper**, or **Susanoo**. **Kushinadahime** fights alongside Susanoo as his spirit companion.

## Play

Open the project in Godot and press **F5** (or the ▶ button, top right). The
main character selection screen opens first.

**Select screen:** hover a card to awaken it, click to lock it in, then press the
button at the bottom (or double-click the card). Keyboard and gamepad work too:
left/right to choose, Enter or A once to lock in and again to start. Esc quits.

**In the training room** both playable main characters use the same buttons:

| Slot | Keyboard / mouse | Gamepad |
|---|---|---|
| Move | WASD or arrow keys | Left stick |
| Combo | Left click or J | X / Square |
| Dash (invulnerable, passes through enemies) | Space or Shift | A / Cross |
| Special | Right click or K | Right bumper |
| Second ability | Q | Y / Triangle |
| Back to main character selection | Esc | |

Attacks and abilities aim at the mouse cursor. With a gamepad they aim where you
are moving.

| | Veyrath, the Void Ripper | Susanoo and his spirit companion Kushinadahime |
|---|---|---|
| Style | Fast, fragile assassin | Slow, tough brawler |
| Passive | **Shadow Mark**: the 4th combo hit marks the target. Marked targets take +15% damage and are pulled in by Crimson Pact. | **Wind Charge**: the 3rd combo hit and each dash store a charge (max 3). Spiral Tempest and Dragon's Roar spend them all to grow bigger and hit harder. |
| Combo | Twin Fang: slash, spin, lunge, impale (4 hits) | Tempest Palm: palm, spinning kick, thunder palm (3 hits) |
| Dash | Void Flicker: leaves a shadow remnant that bursts after 0.6 s | Gale Step: an updraft that knocks enemies away |
| Special | Crimson Pact: pay 10% of your health for a blood burst, then 5 s of +35% attack speed and 15% lifesteal | Spiral Tempest: lunge forward into a slam that leaves a lightning vortex pulling enemies in |
| Second ability | Shadow Bolt: a fast piercing bolt | Dragon's Roar (preview): a big piercing lightning blast |

Abilities cost mana (Crimson Pact costs health instead). Mana refills slowly by
itself and faster when your combo hits something, so melee fuels magic.

## Folders

- `core/`: reusable in any future game. Input, health and damage, status effects
  (marks and buffs), abilities and their effects, melee hit detection, camera,
  and game feel (freeze-frames, damage numbers, slash effects, toon shading,
  lightning).
  Nothing in `core/` may refer to anything in `game/`.
- `game/`: this game only. The room, main characters, enemies and UI.
- `tools/`: developer checks.

## Main character data

The two playable main characters have separate data files: `game/champions/shadow/shadow.tres` and
`game/champions/storm/storm.tres`. Click one in Godot's FileSystem panel to edit
it in the Inspector. It holds:

- name, title, role and description (`display_name` and `title` control the UI labels)
- health, speed, mana and the passive's numbers
- the combo: damage, reach, swing width, timing, lunge, knockback, mark and
  charge per hit
- the dash: distance, cooldown and what it leaves behind
- the abilities: costs, cooldown, cast time, lunge, and a list of effects (area
  burst, buff, projectile, vortex, delayed burst) with their own numbers
- colours, and `select_art`: drop a splash image here and the select card shows
  it instead of the live 3D figure

A new ability is mostly a new list of existing effects, not new code.

## Fonts

The UI uses Crimson Pro (headings), Commissioner (body) and Source Code Pro
(labels), in `assets/fonts/`. They come from Google Fonts and are free to use in
a game you sell under the SIL Open Font License. The one condition: the license
files in `assets/fonts/licenses/` must ship with the game (put them next to the
exported game, or add `*.txt` to the export's resource filter). Each font is a
single "variable" file holding every weight; `game/ui/ui_theme.gd` picks the
weight per style. If a file goes missing, the UI falls back to Georgia, Segoe UI
and Consolas.

## Automated test

Runs without a window, then prints PASS or FAIL. It checks the select screen and
every move of both main characters:

```
Godot_v4.8-stable_win64_console.exe --headless --path . res://tools/smoke_test.tscn
```

## Screenshot tour

Plays a short scripted tour of the select screen and both main characters and saves
PNGs to the folder you name (needs a window, so no `--headless`):

```
Godot_v4.8-stable_win64_console.exe --path . res://tools/showcase.tscn -- C:/some/folder
```
