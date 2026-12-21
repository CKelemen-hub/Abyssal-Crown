# Abyssal Crown | Codex project instructions

The user assigns Codex the Game Director and 3D production roles. Claude
handles gameplay code and algorithms only. Gemini makes visual development
assets under [GEMINI.md](GEMINI.md). The user supplies Google Flow clips.
Match those clips with actual Blender cameras, rigs, lighting and animation.
Preserve originals, track shot IDs and render previews before Godot integration.
Review gameplay and art together. Keep paused rebuild sources untouched.

This repository contains a top-down 3D action roguelite built with Godot 4.8,
GDScript and Forward+. Use Blender 5.3 for 3D art. Keep the painterly
dark-fantasy anime style and the reusable systems in `core/`.

## Start every task

1. Read [CLAUDE.md](CLAUDE.md), including Golden rules, Current state and
   unfinished work. Follow the shared rules even when they refer to Claude.
2. Read [the docs index](docs/README.md) and the documents it assigns to
   the task. Check [workflow section 3](docs/workflow.md) for path ownership
   and [technical standards](docs/technical-standards.md) for code and Git.
3. Before writing, read [the live board](docs/board.md) and run
   `git status --short`. Compare existing changes with claims and handover
   notes. Claude, Gemini, Codex and the user share one working tree.
4. Use the existing task row or record a claim before editing. Include ID,
   goal, owner (Codex and role), status, paths, dependencies, design sources
   and completion criteria. The Game Director maintains the board. Specialists
   report missing claims to the Director. QA may add bugs.

## Work within the claim

- Respect role ownership and open claims, including work paused mid-task.
  Check shared files again before editing. Preserve other contributors' changes.
  If claims conflict, report the overlap and continue independent work.
- Follow CLAUDE.md rule 4 for routine milestones, design decisions, previews
  and implementation. Proceed without extra project approval rounds. Respect
  explicit user limits, tool permissions and the separate Git rules below.
- The user's newest instructions take priority. For looks, descriptions and
  abilities covered by Stitch, use the newest pull. Otherwise follow the most
  specific applicable brief. Report discrepancies for the Director to reconcile.
  Record sources, including user specs, references and original concepts.
- Use original names, silhouettes and designs. Keep borrowed mood references
  in briefs or reference files. Follow DEC-0008 for Veyrath (`shadow`),
  Susanoo (`storm`) and Kushinadahime (`spirit`).
- Never reference `game/` from `core/`. Keep game content in `game/`,
  Blender sources and previews in `art/`, imports in `assets/` and QA in
  `tools/`. Follow [the asset pipeline](docs/asset-pipeline.md) for exports.

## Verify from the repository root

Use the console build and paths in CLAUDE.md under Commands. In PowerShell,
assign those paths to `$godot` and `$blender`. The Godot parent directory
really does end in `.exe`.

```powershell
# After changing imported assets
& $godot --headless --path . --import
# Smoke test, success requires exit code 0
& $godot --headless --path . res://tools/smoke_test.tscn
# Windowed tour with a chosen output directory
& $godot --path . res://tools/showcase.tscn -- $outputDir
# Run a Blender script on a source file
& $blender --background $blendFile --python $script
```

Run the smoke test before declaring completion and before any commit.
Render and inspect visual changes in Godot or Blender. Launch the game
for playtesting after major gameplay, VFX or room milestones. Report failed
or skipped checks explicitly. Never reuse a previous session's test result.

For major visual changes, show the user review screenshots during the work
and link the final captures. Prefer Godot screenshots for live content. Label
Blender studies separately. Use Gemini's current comic pages for story scenes
and keep lettering, dialogue and timing editable in Godot.

## Hand off

- Document decisions, APIs, bone names, sockets and conventions in the
  relevant shared docs. Update the board, CLAUDE.md Current state and
  docs/README.md after changes. Record results, remaining work and any
  uncommitted paths. Preserve earlier handovers and unresolved claims.
- Review the diff. Only the Game Director commits, and only finished task
  files. Follow Git LFS conventions. Specialists never commit, branch, reset
  or push. The user authorizes the Game Director to push reviewed, tested project work to
  `origin/main` without requesting permission again. Follow DEC-0009.
- Keep live status in the shared handover and board so all assistants read
  the same information. Update this file when the shared workflow changes.
