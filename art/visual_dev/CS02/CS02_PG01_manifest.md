# CS-02 Page 01 — Boss Arrival: The Hollow Sovereign (`shadow` route)

- **Status:** **Finalized (`shadow` route)** — approved clash composite: `CS02_PG01_P04_clash_preview_v03.png`
- **Cutscene ID:** `CS-02`
- **Page:** `PG01` (Hollow Abyss Boss Arena)
- **Canvas:** `1920 × 1080` (16:9)
- **Room / Background:** `art/visual_dev/CS02/CS02_PG01_bg.jpg` (16:9 full-bleed; Godot dims and vignettes with halftone framing when panels are active)
- **Frame Tiers (locked specs):**
  - *Dialogue / boss panels (`P01`–`P03`):* `864 × 1152` (`3:4`) clean PNG inside `frame_hollow_abyss_boss_v01.png` (`864 × 1152` transparent overlay; inner window `14.5%` L, `15.5%` T, `71%` W, `70%` H). Standard white-card square boxes reserved for normal interactions and room transitions.
  - *Big clash panel (`P04`):* `1344 × 756` (`16:9`) clean PNG tucked at `(168, 96, 1584 × 891)` inside `frame_hollow_abyss_clash_v02.png` (`1344 × 756` transparent overlay at `0, 0, 1920 × 1080`, subtle ~50%-reduced cracked-stone & green-fire perimeter).
- **SFX Overlay Style (`P04`):** Curved letter-by-letter arc down the blade collision line (`KRRANG!`), see-through interior (alpha ~24%), soft cyan-emerald glow halo + thin bright white core rim (alpha ~86%). Never covers either face.
- **Trigger:** `trigger_ha_boss_intro`
- **Art Style:** Grim Gothic *Solo Leveling*-style realism (sharp black ink linework, heavy chiaroscuro, cool slate/cyan torchlight vs. dark violet accents). No baked-in text, speech bubbles, or panel borders.
- **Room Transition Rule:** If characters move to a new room, swap the background and begin `PG02`.

## Panel Sequence & Dialogue Bubbles

| Order | Panel File | Aspect | Placement (16:9 Canvas) | Reveal / Motion Hint | Speaker | Bubble Type | Dialogue Text |
|---|---|---|---|---|---|---|---|
| 1 | `CS02_PG01_P01_shadow_v01.png` | 3:4 | Left (x ≈ 0.06–0.32, y ≈ 0.22–0.78) | Slide slightly up + fade in (0.25 s) | *(None)* | None | *(Silent arrival beat. Heavy iron gate slams behind player.)* |
| 2 | `CS02_PG01_P02_boss_v01.png` | 3:4 | Center (x ≈ 0.36–0.64, y ≈ 0.14–0.78) | Snap fade + subtle zoom-in + light screen shake (0.30 s) | **The Hollow Sovereign** | Speech (top-left of panel, sharp gothic tail) | "You made it this far. Kneel." |
| 3 | `CS02_PG01_P03_shadow_v01.png` | 3:4 | Right (x ≈ 0.68–0.94, y ≈ 0.18–0.82) | Slide slightly left + fade in (0.25 s) | **Veyrath** | Speech (bottom-right) | "Try to make me." |
| 4 | `CS02_PG01_P04_clash_shadow_v02.png` | 16:9 | Full-focus center burst (replaces P01–P03 right before combat starts) | Hard smash zoom-in + heavy screen shake + flash (0.45 s) | *(Action clash. No speech.)* | **SFX Overlay** (curved, see-through, glowing outline along the clash spark) | **`KRRANG!`** or **`ZSHHH-KRANG!`** (custom burning green-fire frame: `frame_hollow_abyss_clash_v02.png`) |

> **Dialogue rule:** Never use long dashes or semicolons in dialogue. Keep lines sparse, cold, and sharp so the art and action carry the tension.

## Optional Google Flow Motion Companion

- Use Flow only for motion beats/loops behind or around this page (not for animating the panel slides or speech bubbles):
  - **Ambient bg loop (`cs02_bg_loop.mp4`):** Subtle flickering cyan brazier flames and drifting abyss fog over `CS02_PG01_bg.jpg`.
  - **Optional awakening beat (`cs02_sovereign_awakening.mp4`):** Existing prompt in `docs/story/cutscenes/01-intro-and-hollow-abyss.md`.

## Continuity Checklist

- **Veyrath (`shadow`):** Reference `art/characters/shadow/previews/v040_front.png` — spiky jet-black hair, **right eye crimson red / left eye electric violet**, glowing violet-white chest star emblem, layered spiked dark-violet obsidian plate armor, high collar, diagonal back katana hilt, twin curved violet-edged daggers.
- **The Hollow Sovereign (`boss`):** Reference `art/enemies/hollow_abyss/reference/stitch_sovereign_front.jpg` — pale ashen skin, white hair in high topknot, glowing cyan crescent crown, ornate dark iron eye-mask with pinpoint glowing cyan eyes, open-chest dark cropped jacket with void-vein torso markings, billowing teal-black mist tendrils, massive glowing spectral cyan-teal crescent-guard greatsword in **right** hand.
- **Screen Direction:** `P01` Veyrath looks **right** toward `P02` Sovereign; `P03` Veyrath faces slightly **left** back toward `P02`.
