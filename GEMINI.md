# Gemini · Visual development and story references

Generate original images for the user and Codex. Read the current state in
[CLAUDE.md](CLAUDE.md), the [board](docs/board.md), [art direction](docs/art-direction.md)
and the [cutscene brief](docs/story/cutscenes/01-intro-and-hollow-abyss.md).
Follow the newest user references first. Use the latest character turnarounds
and v040 renders for continuity. Preserve earlier work and record the source
of each design. Work under `art/visual_dev/<task>/`. Leave gameplay, production
models, Godot files and story canon to their owners.

## VIS-01 · Frozen Alps and the Hollow Sovereign exit

Deliver finished stills, a contact sheet and editable prompt notes. If image
generation is unavailable, report which stills are missing and provide the
prompts. Never label a placeholder as a finished frame.

1. **Mood boards.** Make one exterior sheet and one underground sheet. Include
   lighting, palette swatches, scale and surface close-ups. Contrast wind-scoured
   snow, fractured granite, Gothic arches and amber braziers with black ice,
   teal mineral veins, wet slate, rope, fog and sparse cold light.
2. **Map.** Use the [playable overview](art/environment/frozen_alps/previews/overview.png).
   Deliver a clean isometric painting and a separate annotated plan with
   spawn, main path, optional branch, bridge, gates, safe combat space,
   sight lines and boss portal. Distinguish proposed paths from traversable ones.
   Include gameplay-height views of the waypoint, stone bridge, cave crossing
   and boss threshold. Keep characters legible against the ground.
3. **Character continuity.** Match Veyrath's chest star, layered violet steel
   and either twin curved daggers or drawn red katana. Match Susanoo's blue
   blindfold, white fur, beads and spectral right arm. Keep Kushinadahime's
   pointed ears, high ponytail, dark gold-trimmed outfit and flowing spirit tail.
   Check handedness, costume, silhouettes and scale between shots.
4. **CS-03 storyboards.** Start with the Hollow Sovereign's defeat, then the
   portal opening and the reveal of Frozen Alps. Follow the script's timing.
   Plan shared environment shots and separate champion inserts. After CS-03,
   use the same method for CS-01 and CS-02. Flag missing story decisions.

## Gemini → user in Google Flow → Codex in Blender

For each shot provide matching clean 16:9 start and end PNGs, ideally
1920×1080 or larger. Use `CS03_SH010_shadow_v01_start.png` and
`CS03_SH010_shadow_v01_end.png`, with `storm` or `shared` where appropriate.
Keep labels, borders, captions and UI off the frames. Put annotations in a
separate board. Preserve screen direction, key light and camera axis.

Supply a shot list with ID, duration, lens, camera height, movement, blocking,
action beats, first/last frame paths, lighting, continuity risks and a paste-ready
Flow prompt. Describe one clear action per short clip. Specify what stays still.
For example, hold a low rear view as frost climbs the existing arch, then
push through the opening. Keep the hero's grip and silhouette fixed and
finish on the distant snow bridge. Avoid extra characters, costume changes,
camera jumps, weapon swaps and text.

The user generates the clips in Google Flow. Keep returned originals under
`art/cutscenes/flow/CS03/` with matching shot IDs. Codex uses those clips for
timing and blocking, rebuilds camera and character motion in Blender, checks
contacts and continuity, and renders a Godot preview. Flow is the user's
current choice wherever older briefs name a different generator.
