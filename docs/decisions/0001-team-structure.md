# 0001: Team structure, ownership and approvals

> [DEC-0009](0009-standing-authorization.md) supersedes the approval and publishing rules below.

Status: Accepted (requested by the user, 2026-12-19; the user may amend any part)
Date: 2026-12-19
Area: workflow

## Context

The user asked for a seven-role team (Game Director, Systems Engineer, Blender
Artist, VFX Artist, Level Designer, UI/UX Designer, QA Engineer) with clear
responsibilities, shared standards, no duplicated or conflicting work, and
approval before major architectural or artistic decisions.

What Claude Code can provide:
- The main session can start **subagents** with their own instructions and
  tools, defined as files in `.claude/agents/`. They run in the background and
  report back, but cannot talk to each other, ask the user anything, or start
  other agents.
- **Separate sessions** can run long work streams in parallel; with Git each
  gets its own worktree.
- Available on this PC: Godot 4.8 (scriptable, headless tests, screenshots),
  Blender 5.3 (Python scripting in background mode, glTF export, Rigify), Git.
- No Blender MCP server is connected. Blender work runs as Python scripts
  through the command line, inspected through rendered previews.

## Decision

- Hub and spoke: the main session is the Game Director; the six specialists are
  subagents. All communication goes through the Director.
- Every path has one owner (workflow.md section 3). Tasks claim files on the
  board; claims never overlap.
- Shared docs in `docs/` are the single source of truth; agents read them first.
- An approval list (workflow.md section 6) covers architecture, art direction,
  character stage gates, names, dependencies and destructive changes. The user
  approves; agents never approve each other.
- `art/` (Blender sources, ignored by Godot) is kept apart from `assets/`
  (files Godot imports).

## Consequences

- Specialists depend on current docs, so the Director updates docs after every
  task.
- Parallel work needs separate files, or separate Git worktrees (DEC-0002,
  accepted the same day).
- The agent definitions take effect when Claude Code loads them; a new session
  may be needed before they are listed as agent types.
