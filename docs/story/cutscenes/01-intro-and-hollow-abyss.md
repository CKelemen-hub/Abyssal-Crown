# Cutscenes 01: Opening Intro & Hollow Abyss

> UE5 production follows [the migration plan](../../unreal.md). Preserve the design and use Godot details only for parity.

> **Status:** Production Script v2.1 (2026-12-21 — split pipeline: **Google Flow** for motion beats/loops/map intros/events; **manga-panel dialogue pages** rendered natively in Godot for character interactions and dialogue).
> **Owner:** Narrative Director (`docs/story/cutscenes/`).
> **Visual Target:** Grim Gothic *Solo Leveling*-style realism (sharp ink linework, dramatic chiaroscuro lighting, heavy shadows, moody dark-fantasy palette — zero childish or cute mobile-game anime rendering).
> **Video Pipeline (Motion beats, loops, map intros & events):** Generate short 5 s–7 s 16:9 clips in **Google Flow** using Gemini's paired **First Frame → Last Frame** PNGs + motion prompts below. Originals live under `art/cutscenes/flow/<CS>/`; Codex rebuilds/integrates in Blender and renders a Godot preview (or converts loops/inserts to Theora `.ogv` for Godot `VideoStreamPlayer`).
> **Manga-Panel Dialogue Pipeline (Interactions & dialogue):** One clean 16:9 room background per page + separate clean panel PNGs (no baked-in speech bubbles, captions, or borders) under `art/visual_dev/<CS>/` with a page manifest. Godot animates sequential panel reveals, dimming/halftone framing, dialogue bubbles, and room-to-room page swaps.
> **IP Rule (`CLAUDE.md` Rule 1):** Original characters, eyes, weapons, and lore only (**Veyrath, the Void Ripper**; **Primordial Aliens**; **Abyssal Crown**).

---

## Cutscene Index

| ID | Title | Trigger | Target Runtime | Format |
|---|---|---|---|---|
| `CS-01` | **Opening — The Sky Falls & Veyrath's Arrival** | Game Opening / First entry into Hollow Abyss (`trigger_hub_enter_hollow_abyss`) | **60 s** (20 s invasion + 40 s detailed fight) | Pre-rendered `.ogv` (**Google Flow** First→Last keyframes) + VO track |
| `CS-02` | **Boss Intro — The Hollow Sovereign** | Entering Boss Arena (`trigger_ha_boss_intro`) | 8 s plus fades | **Manga-panel dialogue page** (Godot UI over boss-room bg) + optional **Google Flow** boss awakening/loop |
| `CS-03` | **Hollow Sovereign Defeat & Frozen Alps Portal** | Boss HP reaches 0 (`trigger_ha_boss_defeat`) | Variable + 18 s beat | **Manga-panel dialogue page** + **Google Flow** portal/defeat motion clip + dual VO track |

---

## CS-01: Opening — The Sky Falls & Veyrath's Arrival (60 s — Google Flow)

**Narrative Arc:**
- **Act I (0:00–0:13) — The Harvest Begins:** Alien meteors tear open the night sky above a gothic metropolis; streets erupt in fire; terrified civilians flee as towering biomechanical Primordial Alien predators burst from the craters and devour the defenseless.
- **Act II (0:13–0:25) — The Rift Opens:** Reality shatters in a blinding nebula-violet spatial crack; **Veyrath, the Void Ripper** steps into the carnage in his spiked dark-violet obsidian plate armor, glowing chest star-core, twin violet-lightning daggers, and back-mounted katana; his heterochromatic crimson-and-violet eyes ignite.
- **Act III (0:25–1:00) — 35-Second Sakuga Fight Showcase:** Full showcase of Veyrath's combat arsenal — **Void Flicker** twin-dagger blitz → **Crimson Dimensional Slashes** → **Void Vortex** black-hole singularity → drawing the **Infused Crimson-Lightning Katana** → **Void Severance** zig-zag dimensional slashes across an Alpha Alien Behemoth → calm katana sheathe as reality shatters behind him.

### Shot-by-Shot Script & Google Flow Prompts (`art/cutscenes/keyframes_v2/`)

| Shot | Time | Keyframes (First → Last) | Action, Camera & VO | Google Flow Motion Prompt |
|---|---|---|---|---|
| **01** | 0:00–0:06 (6 s) | `cs01_v2_01_meteors_start.jpg` → `cs01_v2_01_meteors_end.jpg` | Wide tilt-down from a torn violet-black eclipse sky as blazing obsidian-cyan alien meteors slam into a gothic stone city, erupting into firestorms and cracking open alien pods.<br>*Veyrath (VO):* "The sky didn't fall as a warning. It fell as a mouth." | `Theatrical realistic-anime dark-fantasy cinema. Blazing obsidian meteors wrapped in violet-cyan fire scream down from a fractured eclipse sky and slam violently into gothic stone towers, exploding into towering shockwaves of fire, embers, and shattering masonry as camera shakes and tracks downward into the burning plaza.` |
| **02** | 0:06–0:13 (7 s) | `cs01_v2_02_invasion_panic_start.jpg` → `cs01_v2_02_invasion_panic_end.jpg` | Handheld street-level chaos: civilians screaming and running down burning alleys as multi-limbed biomechanical Primordial Alien stalkers lunge from the smoke, unhinging glowing jaws to devour a cornered defender.<br>*Veyrath (VO):* "They don't conquer worlds. They feed on them—until nothing breathes." | `Gritty realistic-anime horror action. Handheld camera rushes backward through a rain-slicked burning gothic street as panicked townsfolk flee in terror; towering chitinous biomechanical alien monsters burst from thick smoke behind them, claws tearing cobblestones as a massive predator lunges down with glowing jaws onto a fallen victim.` |
| **03** | 0:13–0:20 (7 s) | `cs01_v2_03_spatial_crack_start.jpg` → `cs01_v2_03_spatial_crack_end.jpg` | Floating ash freezes in mid-air as a jagged violet-cyan **spatial rift** rips open right in front of the charging alien horde. **Veyrath** steps explosively out of the rift in spiked dark-violet plate armor, glowing chest star-core, billowing tattered coattails, twin violet-lightning daggers drawn.<br>*Veyrath (VO):* "Too bad for them... this city is my hunting ground." | `High-budget anime cinema entrance. Reality fractures in mid-air like shattered black glass, tearing open a blazing nebula-violet and electric-cyan spatial rift; floating embers freeze then explode outward as an armored dark-fantasy warrior with spiky black hair, glowing purple chest core, and twin purple-lightning daggers strides powerfully out of the dimensional crack.` |
| **04** | 0:20–0:25 (5 s) | `cs01_v2_04_eyes_ignite.jpg` | Extreme macro close-up of Veyrath's face: spiky black hair whipped by wind, **right eye glowing crimson** with bladed geometric iris, **left eye glowing electric violet** with abyssal reticle and crackling purple lightning marks flaring across his cheek. | `Extreme anime sakuga macro close-up of a fierce young man's face in heavy chiaroscuro shadows; his right crimson geometric eye and left electric-violet eye snap wide open, pulsing with radiant light as jagged purple lightning arcs crackle across his cheek and black hair whips across frame.` |
| **05** | 0:25–0:32 (7 s) | `cs01_v2_05_dagger_blitz_start.jpg` → `cs01_v2_05_dagger_blitz_end.jpg` | **Void Flicker Blitz:** Veyrath blurs forward in a streak of electric-violet lightning and dark afterimages, vaulting between three lunging alien stalkers and slicing clean through their chitin with twin reverse-grip daggers as violet-black ichor sprays. | `Ultra-fast anime sakuga combat shot. The dark-armored assassin bursts forward in a blinding horizontal streak of purple lightning and shadow afterimages, weaving between three lunging alien monsters and unleashing razor-sharp twin violet dagger slashes that sever chitin and erupt in sparks and dark ichor.` |
| **06** | 0:32–0:39 (7 s) | *(Pending image quota reset: `cs01_v2_06_crimson_slashes_start.jpg` → `end.jpg`)* | **Crimson Dimensional Slashes:** Veyrath drops low, crossing his twin daggers as blood-crimson lightning ignites around his arms, then whips both blades outward—launching colossal crescent waves of crimson energy and black smoke that cleave an entire charging alien pack in half mid-air. | `Dynamic low-angle anime combat shot. The warrior drops into a coiled crouch as blood-crimson lightning and black smoke erupt from his crossed daggers, then violently swings both arms wide, launching massive glowing crimson-red crescent energy slashes that slice straight through a leaping pack of alien beasts.` |
| **07** | 0:39–0:46 (7 s) | `cs01_v2_07_void_vortex_start.jpg` → `cs01_v2_07_void_vortex_end.jpg` | **Void Vortex Singularity:** Veyrath slams his palm downward, tearing open a roaring 3D black-hole Void Vortex in the ruined square; howling gravity rips alien monsters, stone slabs, and fire off the ground into the crushing purple-black singularity. | `Epic dark-fantasy anime VFX shot. The armored warrior slams his hand down and a massive swirling black-hole singularity ringed with glowing violet-cyan accretion energy and purple lightning erupts in the ruined square, violently yanking alien monsters and shattered masonry off the ground into its crushing core.` |
| **08** | 0:46–0:51 (5 s) | `cs01_v2_08_katana_draw.jpg` | **Katana Draw:** A towering 8-meter Alpha Alien Behemoth roars through the smoke. Veyrath reaches over his shoulder and draws his **Infused Void Katana**, the dark blade igniting with furious **crimson-red lightning and black flames**.<br>*Veyrath (VO):* "Void Severance." | `Dramatic over-the-shoulder anime hero shot. As a colossal towering alien behemoth roars in the burning ruins ahead, the dark-armored warrior grips the hilt on his back and smoothly unsheathes a jagged dark katana that bursts into roaring crimson-red lightning and swirling black smoke.` |
| **09** | 0:51–0:56 (5 s) | `cs01_v2_09_void_severance_blitz.jpg` | **Void Severance — Zig-Zag Blitz:** Time slows to a razor beat as Veyrath streaks across the Alpha Behemoth in 5 blinding zig-zag dimensional dashes, carving glowing violet-nebula and crimson spatial cracks across the giant monster's body. | `High-speed anime ultimate attack sakuga. Camera orbits rapidly as the warrior blurs across a colossal alien monster in five blinding zig-zag lightning dashes, carving jagged glowing violet-nebula and crimson-red spatial fracture cracks suspended in mid-air across the beast's body.` |
| **10** | 0:56–1:00 (4 s) | *(Pending image quota reset: `cs01_v2_10_sheathe_shatter.jpg`)* | **The Sheathe & Shatter Finale:** Veyrath lands calmly in the foreground with his back turned, clicking his crimson katana back into its scabbard. On the click, every spatial crack behind him detonates simultaneously, shattering the Alpha Behemoth in a blinding violet-crimson explosion. Title card: **ABYSSAL CROWN**. | `Iconic anime climax shot. The armored warrior lands calmly in foreground with his back to the camera, tattered violet cloak settling as he slides his glowing crimson katana cleanly into his back scabbard; on the click, the towering alien monster and all glowing spatial cracks behind him erupt simultaneously in a blinding violet-and-crimson dimensional shatter.` |

---

## CS-02: Boss Intro — The Hollow Sovereign

**Live Veyrath timing (CS-02A).** Fade the arena to black and reveal the
manga backdrop over 0.32 seconds each. Show arrival at 0 s, the Sovereign
and his line at 2 s, Veyrath and his reply at 4 s, then the clash at 6 s.
At 8 s fade through black back to the arena. Unpause and spawn the boss
after the fade completes. Esc or B skips through the exit fade. Susanoo
enters combat directly until his page is available.

The earlier 16-second storyboard below is retained for reference.

**Purpose:** Introduce **The Hollow Sovereign** as a Primordial Vanguard Lieutenant and frame the exact same boss encounter through each champion's motivation.

### Shot-by-Shot Script

| Shot | Dur. | Shared Visuals & Camera Blocking | `storm` VO (Susanoo & Kushinadahime) | `shadow` VO (Veyrath, the Void Ripper) | Audio / SFX Cues |
|---|---|---|---|---|---|
| **01** | 5 s | Camera tracks smoothly into the circular **Boss Arena** (`R-9`). Gothic arches flare with cyan fire; horned dragon statues loom in silhouette. At center, **The Hollow Sovereign** rises from a kneeling extraction trance, cyan-violet energy pooling around its blade/halo. | *(Shared Boss Line)* **The Hollow Sovereign:** "You made it this far. Kneel." | *(Shared Boss Line)* **The Hollow Sovereign:** "You made it this far. Kneel." | Heavy iron gate slam behind player; hollow metallic-void boss voice reverb; rising low brass. |
| **02** | 6 s | Tight low-angle orbit around **The Hollow Sovereign** as it sweeps its arm, igniting the arena's outer cyan rune ring and revealing an **Abyssal Crown Fragment** pulsing in its chestplate. | *Kushinadahime:* "That shard in its chest. It is one of them." | *Veyrath:* *(Silent glare. Eyes ignite.)* | High-pitched crystal resonance from the Crown Fragment; cyan flame whoosh. |
| **03** | 5 s | Snap-cut to the champion's combat stance across the arena (swapped rig/VFX), then rapid zoom-out to top-down gameplay camera as the **Boss Health Bar** slams onto the HUD: `THE HOLLOW SOVEREIGN — PRIMORDIAL VANGUARD`. | *Susanoo:* "Move. It ends here." | *Veyrath:* "Try to make me." | Sharp weapon/lightning sting; HUD boss bar slam SFX; Boss BGM kicks in. |

### Google Flow Video Prompt (`CS-02`)

- **Flow Clip `cs02_sovereign_awakening.mp4` (8 s — Shared Boss Insert):**
  > `Cinematic low-angle orbit inside a round subterranean gothic stone arena lined with glowing cyan fire braziers and horned dragon statues. In the center, a towering armored dark-fantasy void knight lieutenant rises slowly from a kneeling trance, tattered obsidian cloak drifting, electric cyan and toxic violet energy surging from a jagged black-gold crown shard embedded in its chestplate as circular runes ignite on the cracked stone floor. Painterly dark-fantasy anime style, bold ink outlines, 16:9 widescreen, no text.`

---

## CS-03: Hollow Sovereign Defeat & Frozen Alps Portal (18 s)

**Purpose:** Pay off the first boss victory, deliver **Item Beat #5 (Abyssal Crown Fragment)**, and transition cleanly into **Region 2: Frozen Alps** (and the overarching hunt for Yamata no Orochi / Abyssal King).

### Shot-by-Shot Script

| Shot | Dur. | Shared Visuals & Camera Blocking | `storm` VO (Susanoo & Kushinadahime) | `shadow` VO (Veyrath, the Void Ripper) | Audio / SFX Cues |
|---|---|---|---|---|---|
| **01** | 6 s | **The Hollow Sovereign** drops to one knee, obsidian armor fracturing into cyan ash. Its chestplate splits, ejecting a jagged black-gold **Abyssal Crown Fragment** onto the cracked floor. | *(Shared Boss Line)* **The Hollow Sovereign:** "Impossible. How did I lose to you?" | *(Shared Boss Line)* **The Hollow Sovereign:** "Impossible. How did I lose to you?" | Armor shatter SFX; fading echo reverb; boss BGM drops to solemn ambient pad. |
| **02** | 6 s | Close-up on the pulsing **Abyssal Crown Fragment** as the champion claims it (`item_abyssal_crown_fragment` — **Item Beat #5**).<br>- *`storm`:* Kushinadahime's hand hovers near the shard, wind flickering warily.<br>- *`shadow`:* Veyrath crushes/absorbs the shard's violet-gold vapor into his gauntlet. | *Susanoo:* "Just a scratch. And it still feels like this."<br>*Kushinadahime:* "The Crown is watching." | *Veyrath:* "Too weak." | Resonant low bell + crystalline absorption hum (wind-chime tint for `storm`, void-pulse tint for `shadow`). |
| **03** | 6 s | The northern gothic arch tears open into a howling blizzard rift — the **Frozen Alps Region Portal**, frost creeping across the obsidian tiles. Camera pulls back to gameplay control. | *Kushinadahime:* "It leads up into the ice. Stay ready." | *Veyrath:* "Next one." | Blizzard wind gust; ice-crack crystal chime; portal loop idle SFX. |

### Google Flow Video Prompt (`CS-03`)

- **Flow Clip `cs03_crown_fragment_and_portal.mp4` (8 s — Shared Finale Insert):**
  > `Close-up on a cracked obsidian dungeon floor where a jagged black-and-gold alien crown shard pulses with dark violet and cyan energy amidst drifting ash; camera tilts up as a towering gothic stone archway in the background tears open into a swirling icy blue-white blizzard portal, frost spreading rapidly across the dark stone tiles. Painterly dark-fantasy anime style, bold ink outlines, deep black, electric cyan, and glacial ice blue palette, 16:9 widescreen, no text.`
