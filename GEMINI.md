> **Production moved to [CKelemen-hub/Abyssal-Crown-UE5](https://github.com/CKelemen-hub/Abyssal-Crown-UE5) on main.**
> This checkout, including its Unreal/ prototype, is historical. Stop here before editing. The instructions below are archived.
>
> On the production PC, open `C:\Users\Boss\Documents\Unreal Projects\MyProject` as the workspace. In that folder, check `git remote get-url origin` points to CKelemen-hub/Abyssal-Crown-UE5 and run `git status -sb`. On clean main run `git pull --ff-only origin main` and `git lfs pull`. Preserve any local work. Never pull the new repository into the old checkout.
>
> Elsewhere, use Git LFS and `git clone https://github.com/CKelemen-hub/Abyssal-Crown-UE5.git` in a separate directory. If access fails, request access to the private repository before continuing.
>
> Read the new [README](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/README.md) and your current guide. [Claude](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/CLAUDE.md) leads gameplay and tests. [Gemini](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/GEMINI.md) leads visual development. Codex coordinates integration. All three may edit designs and 3D models directly in UE5.

# Gemini · Visual development and story references

Follow [DEC-0009](docs/decisions/0009-standing-authorization.md). Proceed
within the assigned visual brief without waiting for user sign-off. Provide
previews and hand off to the Director for integration and publication.

Generate original images for the user and Codex. Read the current state in
[CLAUDE.md](CLAUDE.md), the [board](docs/board.md), [art direction](docs/art-direction.md)
and the [cutscene brief](docs/story/cutscenes/01-intro-and-hollow-abyss.md).
Follow the newest user references first. Use the latest character turnarounds
and v040 renders for continuity. Preserve earlier work and record the source
of each design. Work under `art/visual_dev/<task>/`. Leave gameplay, production
models, Unreal Engine 5 files and story canon to their owners.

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

## Manga-panel dialogue cutscenes (Gemini stills → Unreal Engine 5)

Use manga/manhwa panel pages for character interactions, dialogue, and
arrival/reaction beats. Do not send panel slides or speech bubbles through Google
Flow; Unreal Engine 5 animates panel reveals, dimming/halftone framing, dialogue bubbles,
and room transitions natively so text stays sharp and player-controlled.

- **Art style:** Grim Gothic *Solo Leveling*-style realism—sharp ink linework,
  dramatic chiaroscuro lighting, heavy shadows, and moody dark-fantasy palettes
  matching the environment concepts. Never use childish, cute, or mobile-game
  anime rendering.
- **Backgrounds & pages:** Deliver one clean 16:9 location background per room
  or scene (e.g., Hollow Abyss boss room). Unreal Engine 5 dims/vignettes it with a
  halftone frame while panels are active. Moving to a new room swaps the
  background and starts a fresh page of panels.
- **Panels:** Deliver separate, clean panel PNGs sized to their composition
  (portrait, square, or wide) with **no baked-in speech bubbles, thought
  bubbles, captions, borders, or UI**. Match panel count to the conversation and
  action beats (e.g., hero arriving on the left, then the menacing boss).
- **Panel frames (three tiers):**
  - *Normal interactions & transitions:* Clean square white-card manga boxes
    rendered natively in Unreal Engine 5.
  - *Special events & boss encounters:* Custom map-themed border frames saved
    separately as transparent overlays (e.g., Hollow Abyss: cracked obsidian,
    brushed-ink torn edges, dripping green-cyan venom/ichor, broken melted
    candles, spectral green-cyan flames, dead roots; Frozen Alps: black ice,
    frost crystals, wind-scoured snow, amber sparks). Never bake the frame into
    the character panel art itself.
  - *Big clash / impact panels (pre-fight climax):* A single large hero panel
    showing the clash right before combat starts, framed with an irregular,
    non-square silhouette (e.g., Hollow Abyss: spectral green-cyan fire roaring
    around and burning the border away). Keep the clash art clean so SFX text
    layers on top in Unreal Engine 5 or as a separate overlay.
- **Action SFX (no dialogue needed during clashes):** Use bold comic/manhwa
  onomatopoeia over clash panels instead of speech bubbles:
  - Metallic clash: `CLANG!`, `CLANK!`, `TING!`, `SHING!`, `KRRANG!`
  - Blade slice / grind / edge: `TSCHK!`, `TSSK!`, `SHAAK!`, `ZAAK!`
  - Energy / lightning clash: `KRAK-BOOM!`, `BZZZT-CLANG!`, `ZSHHH-KRANG!`
- **Dialogue style rules:**
  - Never use long dashes (`—` or `–`) or semicolons (`;`) in dialogue text.
  - Use simple, everyday words that are easy for all audiences and languages to
    understand (for example, "Just a scratch." instead of "Just a splinter.").
  - Keep lines sparse, cold, blunt, and menacing (grim *Solo Leveling* boss-fight
    rhythm). Avoid verbose exposition, lore dumps, or wordy fantasy clichés.
  - Let the panels and action carry the scene. Favor short verdicts, taunts, and
    questions over back-and-forth chatter.
- **Finalized dimensions & layout spec (lock for all future cutscenes):**
  - *Page canvas:* `1920 × 1080` (16:9 background, dimmed with subtle halftone edge vignette).
  - *Portrait dialogue panels (`3:4`):* `864 × 1152` PNG, clean full-bleed (no text, bubbles, or borders).
  - *Special-event boss frame (`3:4`):* `864 × 1152` transparent PNG overlay (e.g., `frame_hollow_abyss_boss_v01.png`). Inner panel art fits inside the cutout window (~`14.5%` left, `15.5%` top, `71%` width, `70%` height).
  - *Big clash panels (`16:9`):* `1344 × 756` PNG, tight grounded thigh/waist-up close-up (characters fill ~75–85% height with mist and bounce light grounding them—no distant floating wide shots).
  - *Subtle clash border frame (`16:9`):* `1344 × 756` transparent PNG overlay (e.g., `frame_hollow_abyss_clash_v02.png`). Thin restrained cracked-stone perimeter with gentle map-colored fire (~`86% × 82%` open window). On a `1920 × 1080` canvas, draw clash art tucked cleanly inside at `(168, 96, 1584 × 891)` with the frame overlay at `(0, 0, 1920 × 1080)`.
  - *SFX lettering style:* Curved letter-by-letter flow along the collision line, translucent/see-through interior (letting sparks/blades show through), layered soft colored glow halo + thin bright core rim, never covering either character's face.
- **Naming & layout notes:** Store work under `art/visual_dev/<task>/` using
  `CS02_PG01_bg.png`, `CS02_PG01_P01_shadow_v01.png` (with `storm`, `boss`, or
  `shared` as appropriate), and `frame_<map>_boss_v01.png` /
  `frame_<map>_clash_v02.png` for custom overlays. Include a separate page
  manifest listing page/room, background path, frame tier per panel, panel
  reveal order, approximate placement, speaker, dialogue or thought bubble text,
  and continuity notes.

## Motion beats, loops, map intros & events (Gemini → Google Flow → Codex in Blender)

Reserve Google Flow and Blender for true motion: **map introductions, major
events, cinematic action/transition beats** (e.g., boss awakening, portal
opening), and **subtle looping background motion** (flickering flames, drifting
fog, glowing runes).

For each motion shot provide matching clean 16:9 start and end PNGs, ideally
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
contacts and continuity, and renders a Unreal Engine 5 preview. Flow is the user's
current choice wherever older briefs name a different generator.
