# Champions Voice, Arcs & Dual-Lens Item Reactions

> **Status:** Canon Draft v1.0 (2026-12-20).
> **Owner:** Narrative Director (`docs/story/`).
> **Code IDs:** `storm` and `shadow` (`GameState.selected_champion`).
> **IP Rule (`CLAUDE.md` Rule 1):** Strictly original IP (`Vesper Kael, The Night Regent`) and public-domain Japanese mythology (`Susanoo`, `Kushinadahime`, `Yamata no Orochi`).

---

## 1. Storm Champion (`storm`) — Susanoo & Kushinadahime

> **DEC-0006 Confirmation Flag:** Code and `docs/champions.md` currently use `Ryun, Gale Dragon Disciple` + `Seren`. This voice bible uses the user's Story Director Bible canon (**Susanoo** & **Kushinadahime**). Confirming this rename will update `game/champions/storm/storm.tres` and UI labels; `champion_id` remains `storm`.

### 1.1 Premise & Personal Arc
- **Who He Is:** **Susanoo**, storm-wielding warrior bound by oath and love to **Kushinadahime**.
- **The Curse:** **Yamata no Orochi**, serving as allied harvester to the Abyssal Crown, laid a binding curse that severed Kushinadahime from her physical form, trapping her as a luminous spirit tethered beside Susanoo's shoulder.
- **The Goal:** Fight through the Primordial Vanguard, hunt down Yamata no Orochi, and slay the eight-headed serpent to break the curse so they can stand together in true form — then shatter the Abyssal Crown so Takamagahara-IX can breathe again.
- **The Tragic Mechanic:** Susanoo wields raw lightning, but it is **Kushinadahime** who channels the wind to weave his strikes into full storms (**Wind Charge**, **Spiraling Tempest**, **Dragon's Roar Beam**, **Twin Dragon Ascension**). Every time he draws on her wind, she **visibly weakens and flickers** — yet she refuses to hold back, insisting on helping him at every step. This creates constant emotional urgency: he wants to protect her from fading, while she will spend her last breath to carry him to Orochi.

### 1.2 Speech Patterns & Dynamic
- **Susanoo:** Direct, grounded, protective. Short, steady sentences in combat; softer, urgent pleas when Kushinadahime overexerts herself. Never boastful — his fury is focused on the curse and the harvesters.
- **Kushinadahime:** Gentle, unwavering, quietly stubborn. Her voice carries a soft breeze-chime resonance that thins slightly as her spirit strain rises. She frames her sacrifice as a choice, never a burden.
- **Forbidden Tone:** No goofy anime banter, no borrowed catchphrases, no helpless-damsel framing — Kushinadahime is an active combat partner who *insists* on fighting beside him.

### 1.3 Combat Barks (`storm`)
| Trigger | Speaker | Line |
|---|---|---|
| **Combo Finisher (`Tempest Palm & Kick`)** | Susanoo | "Break!" / "Thunder answers!" |
| **Dash (`Gale Step`)** | Kushinadahime | "With the wind, my lord!" / "I have your back!" |
| **Special (`Spiraling Tempest`)** | Susanoo | "Pull them in—Kushinada, don't push too far!" |
| **Cast (`Dragon's Roar Beam`)** | Kushinadahime | "Take my gale—strike straight through!" |
| **Ultimate (`Twin Dragon Ascension`)** | Both | Susanoo: "Together—just once more!" / Kushinadahime: "As one storm!" |
| **Low HP Warning** | Kushinadahime | "Stay standing! I still have wind left to give!" |
| **Spirit Strain High (Proposal)** | Susanoo | "You're fading—let me carry the rest!" |
| **Enemy Pack Cleared** | Susanoo | "One step closer to Orochi." |
| **Death / Run Reset** | Kushinadahime | "Not yet... the pond holds our breath. Rise again." |

---

## 2. Shadow Champion (`shadow`) — Vesper Kael, The Night Regent

> **Canonical Naming (`DEC-0006`):** Always **Vesper Kael, The Night Regent** in all scripts, dialogue, UI, and prompts (`champion_id = shadow`). Never use earlier draft placeholder titles.

### 2.1 Premise & Personal Arc
- **Who He Is:** **Vesper Kael, The Night Regent** — a cold, asymmetric-eyed predator who walks between void and blood, raising fallen foes as **Shadow Soldiers** and cutting through ranks with twin daggers and a back-slung katana.
- **The Nature of His Hunger:** Unlike the Primordial Aliens, Vesper Kael **cannot harvest planetary raw materials or ordinary humans**. He is a **hunter, not a farmer**. Weak flesh and raw ore give him nothing; only **condensed, combat-forged essence** from powerful foes (Primordial Vanguard, Yamata no Orochi, the Abyssal King) feeds his ascension.
- **The Goal:** Hunt the strongest beings on Takamagahara-IX — Vanguard elites, region lieutenants, Orochi, and finally the bearer of the Abyssal Crown itself — absorbing their essence to climb to the apex.
- **Moral Alignment:** Neither hero nor villain. He saves humanity purely **incidentally** because killing the alien harvesters is what feeds him. If a survivor is left breathing behind him, it is because they were beneath his notice, not out of altruism.

### 2.2 Speech Patterns & Dynamic
- **Vesper Kael:** Clipped, surgical, unhurried. Speaks in short observations — appraising threats like cuts of meat or whetstones. Dry contempt for "farmers" who strip-mine worlds instead of earning strength. Quiet, razor-edged satisfaction when facing a genuinely dangerous boss.
- **Internal Monologue:** Because he fights alone (surrounded only by silent Shadow Soldiers), his narrative beats are internal appraisals and cold retorts to the System and the environment.
- **Forbidden Tone:** Zero borrowed catchphrases or anime power-up screams. No melodramatic villain monologuing — he isn't evil, he's apex-focused.

### 2.3 Combat Barks (`shadow`)
| Trigger | Speaker | Line |
|---|---|---|
| **Combo Finisher (`Twin Fang Combo` — Mark)** | Vesper Kael | "Marked." / "You're already slow." |
| **Dash (`Void Flicker`)** | Vesper Kael | "Too late." / "Empty air." |
| **Special (`Blood Sacrifice`)** | Vesper Kael | "Blood buys speed." / "A fair trade." |
| **Cast (`Shadow Soldiers`)** | Vesper Kael | "Stand. Your debt isn't paid." / "Serve the stronger hand." |
| **Ultimate (`Void Severance`)** | Vesper Kael | "Severed." / "Everything splits cleanly." |
| **Low HP Warning** | Vesper Kael | "Careless. Take it back in blood." |
| **Essence/Hunt High (Proposal)** | Vesper Kael | "Good. The armor remembers this taste." |
| **Enemy Pack Cleared** | Vesper Kael | "Small yield. Where is the lieutenant?" |
| **Death / Run Reset** | Vesper Kael | "A sloppy hunt. Again." |

---

## 3. Shared Item Reactions (The 6 Canonical Dual-Lens Beats)

Every pickup/event below uses the **exact same world prop, trigger ID, and timing**. Only the UI tooltip flavor text and champion VO/monologue swap on `GameState.selected_champion`.

| # | Item / Beat ID | Shared World Object | `storm` (Susanoo & Kushinadahime) | `shadow` (Vesper Kael, The Night Regent) |
|---|---|---|---|---|
| **1** | `item_ancient_wind_relic` | **Ancient Wind Relic** — weathered jade-and-bronze chime etched with pre-invasion gale glyphs. | **Kushinadahime:** *"This wind remembers the sky before the Crown came... Let me borrow its breath, Susanoo."*<br>**Susanoo:** *"Hold it close. If it eases your strain, even for a moment, it's worth more than gold."* | **Vesper Kael:** *"Old storm-craft. Sentiment wrapped around a kinetic battery. I don't care whose prayer is carved on it—if it sharpens the edge, I'll burn it."* |
| **2** | `item_primordial_essence_core` | **Primordial Essence Core** — pulsing cyan-violet sphere torn from a Vanguard siphon or T2/T3 elite. | **Susanoo:** *"Stolen life, crushed into a crystal. The aliens drain this world like a dry well."*<br>**Kushinadahime:** *"Destroy it—or turn its spark back against their Vanguard before they harvest another valley."* | **Vesper Kael:** *"Now this is worth the walk. Condensed Vanguard essence—pure, violent, refined. Let the aliens farm the planet; I'll farm the aliens."* |
| **3** | `item_cursed_seal_orochi_scale` | **Cursed Seal / Orochi Scale** — iridescent obsidian-jade serpent scale nailed into a runic binding talisman. | **Susanoo:** *"Orochi's scale... still warm with the curse that keeps you from my hands."*<br>**Kushinadahime:** *"It means the serpent's trail is fresh. Follow the rot, Susanoo. End it."* | **Vesper Kael:** *"Eight heads, eight tails, and a leash held by an alien king. An intelligent beast that chose to be a harvester's hound. Its essence will taste better than all of these."* |
| **4** | `item_human_survivor_relic` | **Human Survivor Relic** — cracked lantern-charm or family keepsake left behind in a ransacked alcove. | **Susanoo:** *"Someone sheltered here until the Vanguard broke the arch. We can't let them all vanish into the harvest."*<br>**Kushinadahime:** *"Finish the serpent, and we give them back their sky."* | **Vesper Kael:** *"Fragile. No essence worth taking—nothing here for me. If they survived because I cleared the corridor, that's their luck, not my charity."* |
| **5** | `item_abyssal_crown_fragment` | **Abyssal Crown Fragment** — jagged shard of black-gold alloy humming with the Abyssal King's sovereign frequency. | **Susanoo:** *"A splinter of the Crown itself. Even broken, it weighs on the air like a dying star."*<br>**Kushinadahime:** *"The Destroyer of Galaxies watches through these shards. When Orochi falls, that throne is next."* | **Vesper Kael:** *"The Abyssal Crown. A title worn by something that eats galaxies... Good. A hunter needs a ceiling worth breaking."* |
| **6** | `beat_power_channel_reaction` | **Active Power Channel Beat** — triggered during heavy storm/essence exertion (first major cast or post-Gauntlet surge). | **Kushinadahime's Fading Spirit:** Her silhouette visibly flickers translucent as she feeds wind into Susanoo's lightning.<br>**Susanoo:** *"Kushinada—stop! You're burning through yourself!"*<br>**Kushinadahime:** *"Don't ask me to watch from the sidelines. Use my wind—win!"* | **Vesper Kael's Armor & Essence Thrumming:** His obsidian coat and void-violet plates pulse as he drains the ambient storm/alien relic as raw fuel.<br>**Vesper Kael:** *"The armor hums. Power isn't a partner—it's fuel. Pour it in until the blade sings."* |

---

## 4. UI Tooltip Tone Guide (Handoff for UI/UX Designer)

When displaying the same item in the HUD pickup toast or Upgrade Picker:
- **`storm` accent:** Turquoise Wind `#22D3EE` border, Antique Gold `#F59E0B` header. Subtitle reflects *curse, memory, or Kushinadahime's wind*.
- **`shadow` accent:** Void Violet `#7C3AED` border, Blood Crimson `#E11D48` or Shadow Teal `#14B8A6` header. Subtitle reflects *yield, prey tier, or essence fuel*.
