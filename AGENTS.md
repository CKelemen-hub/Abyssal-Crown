> **Production moved to [CKelemen-hub/Abyssal-Crown-UE5](https://github.com/CKelemen-hub/Abyssal-Crown-UE5) on main.**
> This checkout, including its Unreal/ prototype, is historical. Stop here before editing. The instructions below are archived.
>
> On the production PC, open `C:\Users\Boss\Documents\Unreal Projects\MyProject` as the workspace. In that folder, check `git remote get-url origin` points to CKelemen-hub/Abyssal-Crown-UE5 and run `git status -sb`. On clean main run `git pull --ff-only origin main` and `git lfs pull`. Preserve any local work. Never pull the new repository into the old checkout.
>
> Elsewhere, use Git LFS and `git clone https://github.com/CKelemen-hub/Abyssal-Crown-UE5.git` in a separate directory. If access fails, request access to the private repository before continuing.
>
> Read the new [README](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/README.md) and your current guide. [Claude](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/CLAUDE.md) leads gameplay and tests. [Gemini](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/GEMINI.md) leads visual development. Codex coordinates integration. All three may edit designs and 3D models directly in UE5.

# Abyssal Crown | Codex project instructions

The user assigns Codex the Game Director and 3D production roles. Claude
handles gameplay code and algorithms only. Gemini makes visual development
assets under [GEMINI.md](GEMINI.md). The user supplies Google Flow clips.
Match those clips with actual Blender cameras, rigs, lighting and animation.
Preserve originals, track shot IDs and render previews before UE5 integration.
Review gameplay and art together. Keep paused rebuild sources untouched.

Production uses UE5, C++ and Blueprints for Windows PC first. Read
[DEC-0010](docs/decisions/0010-unreal-engine-5.md) and [the port guide](docs/unreal.md).
Keep the Godot project intact for parity checks. Historical instructions in
the handovers are reference material only.

## Start every task

1. Read [CLAUDE.md](CLAUDE.md), including Golden rules, Current state and
   unfinished work. Respect the gameplay-only scope of Claude assignments.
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
- Follow DEC-0009 for routine milestones, design decisions, previews
  and implementation. Proceed without extra project approval rounds. Respect
  explicit user limits, tool permissions and the separate Git rules below.
- The user's newest instructions take priority. For looks, descriptions and
  abilities covered by Stitch, use the newest pull. Otherwise follow the most
  specific applicable brief. Report discrepancies for the Director to reconcile.
  Record sources, including user specs, references and original concepts.
- Use original names, silhouettes and designs. Keep borrowed mood references
  in briefs or reference files. Follow DEC-0008 for Veyrath (`shadow`),
  Susanoo (`storm`) and Kushinadahime (`spirit`).
- Keep production under Unreal/, reusable sources under art/ and the existing
  reference game intact. Follow [the asset pipeline](docs/asset-pipeline.md).

## Verify from the repository root

Use [the Windows build guide](README.md) and [UE tests](docs/unreal.md).
Run relevant tests and inspect visual work in Unreal or Blender. Record any
missing tools or unexecuted tests. Run reference smoke when comparing the
Godot baseline. Its results cannot certify an Unreal build.

For major visual changes, show the user review screenshots during the work
and link the final captures. Prefer Unreal screenshots for live content. Label
Blender studies separately. Use Gemini's current comic pages for story scenes
and keep lettering, dialogue and timing editable in UMG.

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
