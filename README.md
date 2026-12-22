> **Production moved to [CKelemen-hub/Abyssal-Crown-UE5](https://github.com/CKelemen-hub/Abyssal-Crown-UE5) on main.**
> This checkout, including its Unreal/ prototype, is historical. Stop here before editing. The instructions below are archived.
>
> On the production PC, open `C:\Users\Boss\Documents\Unreal Projects\MyProject` as the workspace. In that folder, check `git remote get-url origin` points to CKelemen-hub/Abyssal-Crown-UE5 and run `git status -sb`. On clean main run `git pull --ff-only origin main` and `git lfs pull`. Preserve any local work. Never pull the new repository into the old checkout.
>
> Elsewhere, use Git LFS and `git clone https://github.com/CKelemen-hub/Abyssal-Crown-UE5.git` in a separate directory. If access fails, request access to the private repository before continuing.
>
> Read the new [README](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/README.md) and your current guide. [Claude](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/CLAUDE.md) leads gameplay and tests. [Gemini](https://github.com/CKelemen-hub/Abyssal-Crown-UE5/blob/main/GEMINI.md) leads visual development. Codex coordinates integration. All three may edit designs and 3D models directly in UE5.

# Abyssal Crown

A PC-first, top-down dark fantasy action roguelite in **Unreal Engine 5**.
Veyrath, the Void Ripper, and Susanoo are the playable leads.
Kushinadahime fights alongside Susanoo as his spirit companion.

**Migration status.** The [UE5 project](Unreal/AbyssalCrown.uproject) contains
a native runtime module and Win64 editor and game targets. It opens on the empty
engine Entry map. The playable game still runs in the
[Godot reference](GODOT-REFERENCE.md). The UE5 gameplay port is pending.

## Build on Windows

Install UE5 and the Visual Studio C++ game development workload, including
the Windows SDK supported by your Unreal version. Install Git LFS.
From PowerShell at the repository root run

```powershell
git lfs install
git lfs pull
.\Unreal\Build.ps1 -Launch
```

The script detects a single Epic Launcher UE5 install in the default location.
For multiple or custom installs pass `-EngineRoot` with the folder containing
`Engine`. Omit `-Launch` to build the editor only. Use `-Game` to compile
the Development game target. Packaging is a separate step.

For optional [Unreal MCP and Fab setup](docs/unreal.md#local-editor-access-and-fab)
use a local Codex session on the editor PC.

## Development

- [Migration and testing](docs/unreal.md) covers the port order and parity checks.
- [Board](docs/board.md) records ownership and what actually runs.
- [Docs index](docs/README.md) links design, source art and previous handoffs.
- [Engine decision](docs/decisions/0010-unreal-engine-5.md) records the production switch.

Keep the original Blender files, comic panels and audio. The Unreal project
lives in `Unreal/`. The root `project.godot` and its dependencies remain in
place for comparison with the last playable baseline.
