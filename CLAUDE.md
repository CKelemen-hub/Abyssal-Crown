# Abyssal Crown: rules for every Claude session and agent

Top-down 3D action roguelite in the style of Hades, painterly dark-fantasy anime
look, melee plus magic. Godot 4.8 (GDScript, Forward+), Blender 5.3 for 3D art.
Built so its systems can be reused as a kit for later games.

**Before any task:** read this file, then `docs/README.md` to find the docs your
task needs. Agents start with no memory of earlier work: the docs are the memory.

## Golden rules

1. **Our own characters and names.** Nothing from existing works goes into code,
   assets, file or folder names, art prompts or production docs: no names,
   titles, catchphrases, signature designs or likenesses (Solo Leveling, Naruto,
   League of Legends, Dragon Ball and so on). Briefs and Stitch reference files
   may mention them as mood references; if a design leans on one, flag it and
   the user changes it in Stitch (rule 9). In files the champions are `shadow`
   and `storm`. Their canonical in-game names are set in
   `docs/decisions/0006-storm-controls-and-naming.md` and `docs/champions.md`
   section 0: **Vesper Kael, The Night Regent** (`shadow`) and **Ryun, Gale
   Dragon Disciple** (`storm`, spirit companion **Seren**).
2. **Stay in your lane.** Write only inside the paths your role owns
   (`docs/workflow.md`, section 3). If you need a change elsewhere, say so in
   your report; the Game Director arranges it.
3. **Claim before you write.** Every task has a row on `docs/board.md` naming
   its owner and the files it claims. Never edit files claimed by another open
   task.
4. **Ask before big decisions.** Anything on the approval list
   (`docs/workflow.md`, section 6) needs the user's yes. Write a proposal in
   `docs/decisions/`, mark it Proposed, report it and stop that part of the work.
   Only the user approves; agents never approve each other.
5. **Look before you claim.** Nothing is done until it has been checked: the
   smoke test passes, and visual work has been rendered and looked at
   (screenshots or Blender previews, viewed, not assumed).
6. **Write down what others need.** Decisions, conventions, bone names,
   attachment points and new APIs go into the docs, not only into a report.
7. **`core/` never refers to `game/`.** `core/` is the reusable kit.
8. **Only the Game Director commits.** The project is a Git repository (branch
   `main`, large files through Git LFS, remote `origin` on GitHub; pushing only
   on the user's word). Specialists never commit, branch, reset or push. Rules:
   `docs/technical-standards.md`, "Version control".
9. **Every design comes from Stitch.** Looks, names, descriptions, abilities,
   enemies, bosses, rooms and effects come from the user's newest Stitch pull,
   never from an agent's own ideas. Missing from Stitch? Stop that part and list
   what is missing in your report. Agents decide only how to build things. Rules
   and folders: `docs/stitch.md`.

## Commands

Godot (console build, use it for everything scripted):
`C:\Users\Raiki\Downloads\Claude\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`
(the `.exe` folder in the middle of that path really is a folder).

| What | Command (from the project folder) |
|---|---|
| Smoke test (exit code 0 = pass) | `<godot> --headless --path . res://tools/smoke_test.tscn` |
| Import new or changed assets | `<godot> --headless --path . --import` |
| Screenshot tour (needs a window) | `<godot> --path . res://tools/showcase.tscn -- <output folder>` |
| Boot game for user playtesting | `<godot> --path .` (using the `_console.exe` build *without* `--headless`, launched as a background daemon so the window stays open; boot after major gameplay/VFX/room milestones) |

Blender: `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`

| What | Command |
|---|---|
| Run a script on a file | `<blender> --background <file.blend> --python <script.py>` |
| Run a script on an empty scene | `<blender> --background --factory-startup --python <script.py>` |

## Map

| Folder | What lives there |
|---|---|
| `core/` | Reusable kit: combat, abilities, status, input, camera, feel (shaders, effects) |
| `game/` | This game: champions, player, enemies, UI, rooms |
| `tools/` | Smoke test and screenshot tour |
| `art/` | Blender sources, Stitch references (`art/reference/stitch/`), ability motion reference videos (`art/reference/vfx/*.mp4`, Git LFS), scripts, previews. Godot ignores it (`art/.gdignore`) |
| `assets/` | Files Godot imports: exported models, textures, fonts, audio |
| `docs/` | Design, standards, workflow, task board (`docs/board.md`), VFX catalogue (`docs/vfx.md`), decisions |
| `.agents/` | Antigravity project skills (including `stitch-pull` for read-only Stitch pulls) |

## Current state (2026-12-20)

- **Repo:** `C:\Users\Raiki\Projects\ShadowStorm` (branch `main`, Git LFS active).
- **Stitch pulls (through `R-10`):** Shadow & Storm model/ability sheets, dagger 4-view + infused, katana 4-view (`R-10`: `art/characters/shadow/reference/stitch_katana_4view.jpg`), Shadow Wolf turnaround (`R-8`), Hollow Abyss & Frozen Alps enemies/bosses, and Hollow Abyss zone map, mood board & 3 prop sheets (`R-9`).
- **Models:** **BOTH CHAMPIONS, SPIRIT SEREN & HOLLOW ABYSS ENEMIES/BOSS LIVE IN GODOT!**
  - Shadow (`assets/characters/shadow/shadow.glb`, 20,740 tris, 55 bones, 4 clips), Storm (`assets/characters/storm/storm.glb`, 22,620 tris, 41 bones, 4 clips), and Spirit Seren (`assets/characters/storm/spirit.glb`, 11,932 tris, 38 bones, `idle` clip).
  - Hollow Abyss enemies & boss (`B-2c`): `abyss_juggernaut/juggernaut.glb`, `abyss_revenant/revenant.glb`, `void_wraith/wraith.glb`, and `sovereign/sovereign.glb` live in `assets/characters/`.
  - **In progress (Claude):** Shadow Wolf summon model (`SW-2`, `art/characters/shadow_wolf/blender/shadow_wolf_v005.blend` — body blocked out, moving into fur/claws/armour/flame cards per user's 2026-12-20 call; gameplay fallback wolf already live in `A2-Q`!) and Eastern Storm Dragon VFX mesh (`VX-2a`, `art/vfx/storm_dragon/blender/storm_dragon_v008.blend`).
- **Combat & Abilities (`A2-Q`, `B-2c`, `UI-B1`):**
  - Shadow's `Q` (**Shadow Soldiers**) is playable: raises fallen enemies as violet shadow allies (or fallback Shadow Wolf), verified by the 29-step smoke test (`Q-3`).
  - Run upgrades (`UpgradePicker`), boss health bar, `Player.State.DEAD` + restart, and `FollowCamera.follow_y = false` (`B-1`, `C-1`, `B-2c`) are live.
- **VFX (`VX-1`, `VX-1b`, `VX-2`):** All 10 champion ability VFX in `core/feel/` are wired to `art/reference/vfx/*.mp4` (11 videos, including `shadow_dagger_vfx.mp4`), rendered in `core/feel/gallery/vfx_gallery.tscn`. Open VFX work: `VX-2a`/`VX-2b` (swap in Blender Eastern dragon GLB when ready), `VX-B1` (dummy hit flash vs slash visibility), `VX-B3` (ShadowPortal clearing before soldiers attack).
- **Hollow Abyss Map (`B-2b` → `L-4`):** Connected 4-zone Hollow Abyss map (`game/hollow_abyss.tscn`, press `H` from Blossom Pond) with painterly textures and toon shader (`abyss_surface.gdshader`): Start Room → Corridor → Gauntlet Room (locked-in waves) → Boss Arena (**The Hollow Sovereign** → Frozen Alps region portal). Claude is actively upgrading layout, textures & Stitch props (`L-4` in `game/levels/hollow_abyss/`).
- **Next ready tasks:** see `docs/board.md`.

## Team

The main Claude session is the **Game Director**: it talks to the user, plans,
assigns and integrates. Specialists are subagents defined in `.claude/agents/`:
`systems-engineer`, `blender-artist`, `vfx-artist`, `level-designer`,
`ui-ux-designer`, `narrative-director`, `qa-engineer`. Roles, ownership, briefs, reports and approvals:
`docs/workflow.md`.
