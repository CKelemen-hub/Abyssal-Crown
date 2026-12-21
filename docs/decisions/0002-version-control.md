# 0002: Put the project under Git version control

> [DEC-0009](0009-standing-authorization.md) supersedes the approval and publishing rules below.

Status: Accepted (by the user, 2026-12-19): option A, local only
Date: 2026-12-19
Area: workflow, architecture

## Context

Seven roles will change the project, Blender files will go through many
versions, and the user wants no conflicting changes and no lost approved work.
Right now there is no history: an overwritten file is gone. Git 2.x is installed
on this PC.

## Options

A. **Git, local only.** Every finished task becomes one commit with a clear
   message. Any earlier state can be restored. Parallel sessions each get their
   own worktree, so they can't overwrite each other. Large binary files
   (`.blend`, `.glb`, textures) go through Git LFS (included with Git for
   Windows) so the history stays small. No account and nothing leaves the PC.
B. **Git plus a private GitHub repository.** Same as A, plus an off-PC backup and
   access from other machines. Needs a GitHub account, and pushing sends the
   project to GitHub, so it's a separate yes.
C. **No version control.** Rely on versioned file names only. Simple, but no
   undo for code, and parallel work stays risky.

## Recommendation

A now; B later if the user wants a backup off this PC.

## Consequences

- Adds a `.git` folder and a `.gitattributes` file for LFS rules; `.godot/`
  stays ignored, as today.
- The Director commits after each accepted task; nothing is ever pushed
  anywhere without the user's yes.
- Allows worktree isolation for parallel sessions (workflow.md section 9).

## How it is set up

- Repository in the project folder, main branch `main`, no remote. Update,
  2026-12-19: the user connected a GitHub remote (`origin`) and had it pushed,
  so option B is now in use; pushes happen only on the user's word.
- Git LFS enabled for this repository only (`git lfs install --local`); the
  file types it handles are listed in `.gitattributes`. Text files are stored
  with LF line endings.
- `.gitignore` leaves out Godot's `.godot/` cache, builds, Blender backup files
  and personal Claude Code settings.
- Commit rules: technical-standards.md, "Version control".
