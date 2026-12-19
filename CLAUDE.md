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
   the user changes it in Stitch (rule 9). In files the champions
   are `shadow` and `storm`; their display names are placeholders until the user
   picks final ones (`docs/champions.md` section 0).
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
| `art/` | Blender sources, references, scripts, previews. Godot ignores it (`art/.gdignore`) |
| `assets/` | Files Godot imports: exported models, textures, fonts, audio |
| `docs/` | Design, standards, workflow, task board, decisions |

## Team

The main Claude session is the **Game Director**: it talks to the user, plans,
assigns and integrates. Specialists are subagents defined in `.claude/agents/`:
`systems-engineer`, `blender-artist`, `vfx-artist`, `level-designer`,
`ui-ux-designer`, `qa-engineer`. Roles, ownership, briefs, reports and approvals:
`docs/workflow.md`.
