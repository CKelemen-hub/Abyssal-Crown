# Docs index

One place for the game's design, look and technical rules, so every agent works
from the same picture. Read `CLAUDE.md` first, then the docs your task needs.

| Doc | Settles | Who edits |
|---|---|---|
| [stitch.md](stitch.md) | **Where every design comes from:** the user's Stitch project, the rules for using it, where pulls are filed, the pull log | Game Director |
| [workflow.md](workflow.md) | Team roles, file ownership, briefs, reports, approvals | Game Director |
| [board.md](board.md) | Live task list: who does what, which files are claimed | Game Director (QA may add bugs) |
| [decisions/](decisions/README.md) | Numbered decision records, Proposed until the user approves | Game Director; any agent may draft one |
| [game-design.md](game-design.md) | Pillars, core loop, scope, roadmap | Game Director |
| [story/README.md](story/README.md) | Story, lore bible, cutscene scripts/prompts, dialogue, quests & player choices | Narrative Director |
| [champions.md](champions.md) | Both champions: look, kit, numbers, canonical names (DEC-0006) | Game Director; Systems Engineer tunes numbers |
| [characters/shadow_wolf-tech.md](characters/shadow_wolf-tech.md) | The Shadow Wolf summon: analysis, plan, budget, rig, clips | Blender Artist |
| [vfx.md](vfx.md) | All 10 champion ability VFX (`core/feel/`), spawn APIs, gallery command, and motion reference videos (`art/reference/vfx/*.mp4`) | VFX Artist / Game Director |
| [art-direction.md](art-direction.md) | Style, palettes, shading, silhouettes, effect colours | Game Director, with the user's approval |
| [technical-standards.md](technical-standards.md) | Code style, folders, data, signals, performance, testing | Game Director |
| [asset-pipeline.md](asset-pipeline.md) | Blender to Godot: folders, units, rig, sockets, animation, export, import | Blender Artist drafts, Game Director approves |
| [characters/shadow.md](characters/shadow.md) | The shadow champion's model brief: what to build | Game Director |
| [characters/shadow-tech.md](characters/shadow-tech.md) | The shadow champion's analysis and technical report (Stages 1–6 complete: `assets/characters/shadow/shadow.glb` live in Godot with 4 clips) | Blender Artist |
| [characters/storm-tech.md](characters/storm-tech.md) | The storm champion and spirit companion technical report (Stages 1–6 complete: `assets/characters/storm/storm.glb` & `spirit.glb` live in Godot) | Blender Artist |

**The newest Stitch pull beats every doc** on looks, descriptions and
abilities ([stitch.md](stitch.md)). **When docs disagree** otherwise, the more
specific one wins (a character brief beats
art-direction.md, which beats game-design.md). Whoever notices reports it, and
the Game Director fixes the other doc.
