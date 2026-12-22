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
