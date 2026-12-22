# 0010 · Move Abyssal Crown to Unreal Engine 5

**Accepted by user instruction.** UE5 is the production engine for the full
game. Windows PC ships first. The first playable port is a delivery milestone.
There is no pending engine comparison or parallel Godot development track.

Keep the playable Godot project at commit `389bc1c` as a behavioral and art
reference. Leave its paths intact for comparisons. Earlier engine, folder and
test instructions apply only to that reference. Preserve DEC-0008 names,
DEC-0009 authorization, existing role boundaries and paused asset work.

Use native C++ for rules and automated tests. Expose tuning and presentation
to Blueprints and Data Assets. Port gameplay deliberately from the reference.
Reimport source art, rebuild materials, effects and interfaces, and validate
behavior in UE5 before marking a feature complete. Keep licensed pack sources
private. See the [migration plan](../unreal.md) and [board](../board.md).
