# Cutscenes 01: Opening Intro & Hollow Abyss

> **Status:** Production Script v1.0 (2026-12-20).
> **Owner:** Narrative Director (`docs/story/cutscenes/`).
> **Dual-Lens Rule:** Every cutscene below uses **one shared visual video/blocking track** (or one shared environment base + champion swap shot) with **swapped VO/monologue audio & subtitle tracks** keyed to `GameState.selected_champion` (`storm` or `shadow`).
> **Video Pipeline:** Generate `.mp4` clips in Google Flow using the prompts below → convert to Theora `.ogv` (`ffmpeg -i input.mp4 -c:v libtheora -q:v 8 -c:a libvorbis -q:a 6 output.ogv`) → play via Godot `VideoStreamPlayer` with `CanvasLayer` subtitle & champion-accent overlay.
> **IP Rule (`CLAUDE.md` Rule 1):** Zero borrowed copyrighted names or likenesses in any dialogue or Google Flow prompt.

---

## Cutscene Index

| ID | Title | Trigger | Target Runtime | Format |
|---|---|---|---|---|
| `CS-01` | **Opening — The Harvest of Takamagahara-IX** | First entry from Blossom Pond into Hollow Abyss (`trigger_hub_enter_hollow_abyss`) | 34 s | Pre-rendered `.ogv` (Google Flow) + dual VO track |
| `CS-02` | **Boss Intro — The Hollow Sovereign** | Entering Boss Arena (`trigger_ha_boss_intro`) | 16 s | In-engine camera pan OR `.ogv` insert + dual VO track |
| `CS-03` | **Hollow Sovereign Defeat & Frozen Alps Portal** | Boss HP reaches 0 (`trigger_ha_boss_defeat`) | 18 s | In-engine + `.ogv` portal flare + dual VO track |

---

## CS-01: Opening — The Harvest of Takamagahara-IX (34 s)

**Purpose:** Establish the planetary harvest by the Primordial Aliens, the **Abyssal Crown** emblem in the fractured sky, **Yamata no Orochi** as an intelligent allied harvester, and immediately lock in the chosen champion's personal lens before dropping the player into **Start Room**.

### Shot-by-Shot Script

| Shot | Dur. | Shared Visuals & Camera Blocking | `storm` VO (Susanoo & Kushinadahime) | `shadow` VO (Veyrath, the Void Ripper) | Audio / SFX Cues |
|---|---|---|---|---|---|
| **01** | 6 s | Orbital wide push-in on **Takamagahara-IX**. Massive obsidian-and-cyan harvesting spires pierce the cloud layer. High in the void, a colossal burning black-gold sigil forms the **Abyssal Crown** against dying stars. | *Susanoo (VO):* "They came from beyond the dark—harvesters wearing a crown of dead galaxies." | *Veyrath (VO):* "The Primordial Aliens don't conquer worlds. They farm them. Strip the marrow, leave the husk." | Deep sub-bass orbital drone; resonant metallic chime as the Abyssal Crown ignites. |
| **02** | 6 s | Fast tilt-down through stormy clouds into shattered mountain shrines. A colossal silhouette of **Yamata no Orochi** — eight horned serpent heads with cold, calculating eyes and eight coiling tails — winds around a glowing cyan extraction pillar, sealing native spirit light beneath runic chains. | *Kushinadahime (VO, soft wind-chime):* "And Yamata no Orochi bowed to their harvest... binding my true form behind its curse so the planet could not fight back." | *Veyrath (VO):* "Even the eight-headed serpent took a collar. An intelligent apex predator choosing to play hound for an alien king... pathetic." | Low serpentine hiss layered with resonant temple-bell fracture; electric cyan rune hum. |
| **03** | 7 s | Match-cut down to **Blossom Pond** at twilight. Pale petals drift over still water, then shudder as dark cyan-veined roots crack the outer stone rim, opening the subterranean stairwell into **Hollow Abyss**. | *Susanoo (VO):* "Every storm I call drains more of you, Kushinada. I swear it—I will sever all eight of Orochi's heads before you fade." | *Veyrath (VO):* "I can't harvest stone or weak mortals like they do. I am a hunter, not a farmer. And their Vanguard just marched straight into my hunting ground." | Gentle water trickle interrupted by stone cracking and subterranean wind rush. |
| **04** | 8 s | **Champion-Swapped Hero Shot (same 3/4 low-angle camera dolly):**<br>- *`storm` variant:* **Susanoo** steps to the ruined threshold, turquoise dragon-scale lightning crackling over his right arm; luminous spirit **Kushinadahime** drifts behind his shoulder, feeding wind ribbons into his stance — her outline flickers subtly as the storm builds.<br>- *`shadow` variant:* **Veyrath** steps to the exact same threshold, high-collared obsidian coat billowing, asymmetric teal-violet and blood-crimson eyes igniting as shadow wisps coil around his twin daggers. | *Kushinadahime (VO):* "Then don't hold back on my account. Take my wind—and break their Vanguard." | *Veyrath (VO):* "First the Vanguard lieutenants. Then the serpent. Then whatever sits beneath that Crown." | *`storm`:* Crackling thunder + airy ribbon swell.<br>*`shadow`:* Twin dagger steel draw + low void-bass thrum. |
| **05** | 7 s | Camera sweeps past the champion down into the **Hollow Abyss Start Room** — ruined gothic arches, glowing cyan braziers, tangled roots, and the distant silhouette of **The Hollow Sovereign**'s citadel. Title card flashes in brush-stroke lettering: **HOLLOW ABYSS**. Hard cut to playable gameplay. | *(Silent beat — wind exhales into room ambience)* | *(Silent beat — shadow wisps settle into room ambience)* | Brush-stroke title impact boom → seamless crossfade to Hollow Abyss dungeon BGM. |

### Google Flow Video Prompts (`CS-01`)

> **First Frame → Last Frame Keyframes (`art/cutscenes/keyframes/`):**
> For stronger motion and dramatic action in Google Flow, drop each shot's `*_start.jpg` into **First Frame** and `*_end.jpg` into **Last Frame**:
> - **Shot 02 (Orochi):** `cs01_shot02_orochi_harvester_start.jpg` → `cs01_shot02_orochi_harvester_end.jpg`
> - **Shot 03 (Pond → Abyss):** `cs01_shot03_pond_to_abyss_start.jpg` → `cs01_shot03_pond_to_abyss_end.jpg`
> - **Shot 04 (Shadow):** `cs01_shot04_hero_shadow_start.jpg` → `cs01_shot04_hero_shadow_end.jpg`
> - **Shot 04 (Storm):** `cs01_shot04_hero_storm_start.jpg` → `cs01_shot04_hero_storm_end.jpg`
> - **Shot 05 (Hollow Abyss Reveal):** `cs01_shot05_hollow_abyss_reveal_start.jpg` → `cs01_shot05_hollow_abyss_reveal_end.jpg`

> **Style Lock (append to every Flow generation for visual cohesion with `R-9` Mood Board):**
> *Painterly dark-fantasy anime style, Hades-inspired bold ink outlines, stepped cel-shaded lighting, deep abyssal black shadows with electric cyan and toxic violet rim lights, cinematic 16:9 widescreen, 24fps, no text or watermarks.*

- **Flow Clip `cs01_shot01_crown_orbital.mp4` (6 s — Shared):**
  > `Slow cinematic orbital push-in on a dark fantasy planet with fractured cloud layers pierced by colossal obsidian alien harvesting spires glowing with electric cyan runes. Floating in deep space above the planet, a giant ominous black-and-gold celestial crown sigil burns against dying stars. Painterly dark-fantasy anime style, bold ink outlines, stepped lighting, deep abyssal black and electric cyan palette, dramatic rim lighting, 16:9 widescreen, no text.`

- **Flow Clip `cs01_shot02_orochi_harvester.mp4` (6 s — Shared):**
  > `Dramatic low-angle camera pan across ruined ancient mountain shrines wrapped in glowing cyan alien runes. A colossal, intelligent eight-headed, eight-tailed dark-scaled mythological serpent coils calmly around a towering obsidian extraction monolith, its cold glowing eyes looking down as it seals golden spirit light beneath runic chains. Painterly dark-fantasy anime style, bold ink outlines, storm clouds, electric cyan and toxic violet accents, 16:9 widescreen, no text.`

- **Flow Clip `cs01_shot03_pond_to_abyss.mp4` (7 s — Shared):**
  > `Tranquil twilight blossom pond with pale drifting petals reflected on dark water; suddenly, glowing cyan-veined black roots crack the ancient stone edge, splitting open a jagged subterranean stairwell descending into a dark dungeon ruin. Camera pushes smoothly toward the glowing chasm. Painterly dark-fantasy anime style, bold ink outlines, dark teal and obsidian stone, 16:9 widescreen, no text.`

- **Flow Clip `cs01_shot04_hero_storm.mp4` (8 s — `storm` Variant):**
  > `Dramatic low-angle 3/4 dolly shot of an original anime-style storm martial artist standing at a ruined stone dungeon threshold: windswept white hair, sleeveless storm-navy gi with gold trim, jade-gold circlet, right arm sheathed in translucent turquoise dragon-scale energy crackling with blue lightning. Behind his shoulder floats a serene, luminous silver-haired woman spirit in turquoise-indigo robes with drifting silk ribbons channeling wind into his stance, her luminous form briefly flickering translucent from effort. Painterly dark-fantasy anime style, bold ink outlines, 16:9 widescreen, no text.`

- **Flow Clip `cs01_shot04_hero_shadow.mp4` (8 s — `shadow` Variant):**
  > `Dramatic low-angle 3/4 dolly shot of an original anime-style shadow assassin standing at a ruined stone dungeon threshold: tall and lean, messy black hair, long high-collared obsidian coat with split tails, dark violet forearm armor, sheathed katana across his back, gripping twin reverse-grip daggers. Asymmetric glowing eyes—left teal with a violet ring, right blood-crimson—flare brightly as dark shadow wisps coil around his blades. Painterly dark-fantasy anime style, bold ink outlines, 16:9 widescreen, no text.`

- **Flow Clip `cs01_shot05_hollow_abyss_reveal.mp4` (7 s — Shared):**
  > `Sweeping high-angle crane shot descending into a subterranean ruined obsidian cathedral dungeon: broken gothic stone arches, cracked stone floor tangled with dark roots, glowing cyan braziers, thorny shadow foliage, and electric cyan runes pulsing along the walls in deep mist. Painterly dark-fantasy anime style, bold ink outlines, deep abyssal black, dark teal, and electric cyan palette, 16:9 widescreen, no text.`

---

## CS-02: Boss Intro — The Hollow Sovereign (16 s)

**Purpose:** Introduce **The Hollow Sovereign** as a Primordial Vanguard Lieutenant and frame the exact same boss encounter through each champion's motivation.

### Shot-by-Shot Script

| Shot | Dur. | Shared Visuals & Camera Blocking | `storm` VO (Susanoo & Kushinadahime) | `shadow` VO (Veyrath, the Void Ripper) | Audio / SFX Cues |
|---|---|---|---|---|---|
| **01** | 5 s | Camera tracks smoothly into the circular **Boss Arena** (`R-9`). Gothic arches flare with cyan fire; horned dragon statues loom in silhouette. At center, **The Hollow Sovereign** rises from a kneeling extraction trance, cyan-violet energy pooling around its blade/halo. | *(Shared Boss Line)* **The Hollow Sovereign:** "An unharvested anomaly breaches the conduit." | *(Shared Boss Line)* **The Hollow Sovereign:** "An unharvested anomaly breaches the conduit." | Heavy iron gate slam behind player; hollow metallic-void boss voice reverb; rising low brass. |
| **02** | 6 s | Tight low-angle orbit around **The Hollow Sovereign** as it sweeps its arm, igniting the arena's outer cyan rune ring and revealing an **Abyssal Crown Fragment** pulsing in its chestplate. | *Kushinadahime:* "That core in its chest—it's a Vanguard lieutenant! Break it, and the path past this ruin opens!" | *Veyrath:* "Finally—a lieutenant. You can smell the condensed essence from ten paces." | High-pitched crystal resonance from the Crown Fragment; cyan flame whoosh. |
| **03** | 5 s | Snap-cut to the champion's combat stance across the arena (swapped rig/VFX), then rapid zoom-out to top-down gameplay camera as the **Boss Health Bar** slams onto the HUD: `THE HOLLOW SOVEREIGN — PRIMORDIAL VANGUARD`. | *Susanoo:* "Stand aside, servant of the Crown. Your harvest ends in this room!" | *Veyrath:* "Don't disappoint me. Show me what a Vanguard lieutenant is worth." | Sharp weapon/lightning sting; HUD boss bar slam SFX; Boss BGM kicks in. |

### Google Flow Video Prompt (`CS-02`)

- **Flow Clip `cs02_sovereign_awakening.mp4` (8 s — Shared Boss Insert):**
  > `Cinematic low-angle orbit inside a round subterranean gothic stone arena lined with glowing cyan fire braziers and horned dragon statues. In the center, a towering armored dark-fantasy void knight lieutenant rises slowly from a kneeling trance, tattered obsidian cloak drifting, electric cyan and toxic violet energy surging from a jagged black-gold crown shard embedded in its chestplate as circular runes ignite on the cracked stone floor. Painterly dark-fantasy anime style, bold ink outlines, 16:9 widescreen, no text.`

---

## CS-03: Hollow Sovereign Defeat & Frozen Alps Portal (18 s)

**Purpose:** Pay off the first boss victory, deliver **Item Beat #5 (Abyssal Crown Fragment)**, and transition cleanly into **Region 2: Frozen Alps** (and the overarching hunt for Yamata no Orochi / Abyssal King).

### Shot-by-Shot Script

| Shot | Dur. | Shared Visuals & Camera Blocking | `storm` VO (Susanoo & Kushinadahime) | `shadow` VO (Veyrath, the Void Ripper) | Audio / SFX Cues |
|---|---|---|---|---|---|
| **01** | 6 s | **The Hollow Sovereign** drops to one knee, obsidian armor fracturing into cyan ash. Its chestplate splits, ejecting a jagged black-gold **Abyssal Crown Fragment** onto the cracked floor. | *(Shared Boss Line)* **The Hollow Sovereign:** "One conduit... falls. The Crown... still harvests... above..." | *(Shared Boss Line)* **The Hollow Sovereign:** "One conduit... falls. The Crown... still harvests... above..." | Armor shatter SFX; fading echo reverb; boss BGM drops to solemn ambient pad. |
| **02** | 6 s | Close-up on the pulsing **Abyssal Crown Fragment** as the champion claims it (`item_abyssal_crown_fragment` — **Item Beat #5**).<br>- *`storm`:* Kushinadahime's hand hovers near the shard, wind flickering warily.<br>- *`shadow`:* Veyrath crushes/absorbs the shard's violet-gold vapor into his gauntlet. | *Susanoo:* "A splinter of the Crown itself. Even broken, it weighs on the air like a dying star."<br>*Kushinadahime:* "The Destroyer of Galaxies watches through these shards. When Orochi falls, that throne is next." | *Veyrath:* "The Abyssal Crown. A title worn by something that eats galaxies... Good. A hunter needs a ceiling worth breaking." | Resonant low bell + crystalline absorption hum (wind-chime tint for `storm`, void-pulse tint for `shadow`). |
| **03** | 6 s | The northern gothic arch tears open into a howling blizzard rift — the **Frozen Alps Region Portal**, frost creeping across the obsidian tiles. Camera pulls back to gameplay control. | *Kushinadahime:* "The siphon leads upward—into the Frozen Alps. Hold fast, Susanoo." | *Veyrath:* "Next lieutenant is up in the ice. Let's see if the Frozen Alps feed better than this pit." | Blizzard wind gust; ice-crack crystal chime; portal loop idle SFX. |

### Google Flow Video Prompt (`CS-03`)

- **Flow Clip `cs03_crown_fragment_and_portal.mp4` (8 s — Shared Finale Insert):**
  > `Close-up on a cracked obsidian dungeon floor where a jagged black-and-gold alien crown shard pulses with dark violet and cyan energy amidst drifting ash; camera tilts up as a towering gothic stone archway in the background tears open into a swirling icy blue-white blizzard portal, frost spreading rapidly across the dark stone tiles. Painterly dark-fantasy anime style, bold ink outlines, deep black, electric cyan, and glacial ice blue palette, 16:9 widescreen, no text.`
