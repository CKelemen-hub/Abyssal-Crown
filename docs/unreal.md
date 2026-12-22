# UE5 production and migration

[Decision 0010](decisions/0010-unreal-engine-5.md) is final. Follow the
[Windows setup](../README.md) and [live board](board.md). Status is tracked
per feature. An existing Godot feature counts as a reference until UE tests pass.

## First build

1. Build the editor and game targets with the same installed Unreal version.
   Record the exact UE release, compiler and SDK. The project association is
   empty until the first successful Windows build establishes the minor version.
   Keep machine-specific engine GUIDs out of Git.
2. Open the project and inspect the Output Log for module and plugin failures.
   An empty Entry map is expected. No campaign content has been imported.
3. Create the first game map under `Content/AbyssalCrown/Maps`. Set startup
   and game defaults in Config when the map and GameMode both exist.
   Test Play In Editor, standalone and a cooked Win64 Development build.
4. Add Unreal Automation tests under the `AbyssalCrown` prefix with the first
   gameplay systems. Record test count, failures, logs and skipped checks.
   A successful editor launch alone cannot establish gameplay parity.

## Port order and acceptance

| Track | Source behavior | Verify in UE5 |
|---|---|---|
| First playable | Frozen Alps outpost, Susanoo, storm040 rig | Match top-down framing, relaxed idle, movement, dash, three abilities, one enemy group and a test comic sequence. Use keyboard, mouse and controller. |
| Combat and characters | `core/`, `game/player/`, `game/champions/` | Reproduce damage, cooldowns, resources, summoning, Veyrath, Susanoo, Kushinadahime and Twin Dragon Ascension. Compare timings and outcomes with deterministic tests. |
| Run and AI | Blossom Pond, Hollow Abyss, Frozen Alps | Match spawn and restart, gauntlet waves, boss locks, deaths and safe waypoints. A single living player triggers the victory portal exactly once. Carry character and items across regions, clear run state on restart. |
| Items and effects | [GP-01 and ITEM-1](handoff-claude-2026-12-21.md) | Check equipment, modifiers, chill, bleed, burn, curse, cleanse rules and potion use. Keep victory interaction distinct from dash and restart. |
| Presentation | [Manga sequence](story/cutscenes/01-intro-and-hollow-abyss.md), Gemini art, Blender, audio | Rebuild menus, HUD and inventory in UMG, effects in Niagara and materials. Fade, pause combat, reveal one beat every two seconds, hold the clash for two seconds, restore input even after skip. Preserve the Susanoo fallback until his page exists. CS-03 listens for the region event. |
| PC release | [Reference tests](../tools/smoke_test.gd) and chapter routes | Verify both heroes through the campaign in a packaged build. Measure frame times, memory, streaming and spikes under enemy and VFX load. Record hardware and graphics settings at 1440p with a 60 FPS goal. |

## Architecture and assets

- Use `Unreal/Source/AbyssalCrown/` for native code. Keep rules independent of
  widgets and art. Use stable IDs and data assets for tuning. A GameInstance
  subsystem can own run state across travel. Avoid world actor pointers in it.
- Use Enhanced Input actions for player intent. Keep gameplay events separate
  from UMG, animation, Niagara and Sequencer. Preserve controls and the
  `shadow`, `storm`, `spirit` IDs. Compare against the original camera at gameplay zoom.
- In `Unreal/Content/AbyssalCrown/` separate Characters, Environments, Maps,
  Gameplay, Input, UI, FX, Cinematics and Audio. Check imported skeletons,
  sockets, root motion, normals, scale and collisions. UE uses centimetres,
  Z up and X forward. Verify a known 1 m reference measures 100 cm.
- Evaluate Frostscape in an isolated UE project first. Confirm compatible
  version, license and distribution scope before migrating dependencies.
  Use Unreal Migrate for approved assets. Keep raw packs and private sources
  out of Git. Never ship references to ignored local content. Profile Nanite,
  Lumen, foliage wind and snow materials at actual play distance.
- Use Git LFS for Unreal packages and maps. Claim binary paths individually
  before editing. Move assets in the editor and fix redirectors. Keep Config
  and import provenance tracked. Exclude generated caches and cooked builds.

## Reference policy

The root Godot project at `389bc1c` remains playable. Consult its scripts,
tests, maps and art for parity. Keep paused claims and known issues visible.
Godot smoke results apply only to that build. Track missing UE features on
the board until actual UE validation replaces the corresponding reference check.

## Local editor access and Fab

Use Codex locally on the same Windows machine as UE5. The project requests
`ModelContextProtocol` and `AllToolsets` as optional editor plugins. Check
Edit → Plugins for both, then restart if necessary. If absent, check whether
your engine version includes Epic's MCP tooling. Ordinary builds do not
require the server.

1. Open the UE project and enter `ModelContextProtocol.StartServer` in the
   Unreal console. For automatic startup use Editor Preferences and enable
   Auto Start Server for Model Context Protocol on your machine.
2. Enable the bundled Unreal MCP connection in local Codex. The default is
   `http://127.0.0.1:8000/mcp`. If configuring manually instead, enter
   `ModelContextProtocol.GenerateClientConfig Codex` in the Unreal console.
   Avoid duplicate connections. Keep the endpoint local.
3. Refresh the local Codex session. Verify tool discovery and query the
   current level before making edits. A remote Cloud session cannot access
   a Windows loopback address.
4. Fab library ownership is separate. In Epic Games Launcher open Unreal
   Engine → Library → Fab Library. For a compatible pack choose Add to Project.
   If a pack creates a sample project, use Content Browser → Asset Actions →
   Migrate into the target project's Content folder. Use a private staging
   project for license and dependency checks. Verify the imported paths in
   Content Browser before referencing them in a level.
