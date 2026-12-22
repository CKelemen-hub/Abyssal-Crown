# Susanoo · v043 Blender review

> UE5 production follows [the migration plan](../unreal.md). Preserve the design and use Godot details only for parity.

[Packed model](../../art/characters/storm/rebuild/v043/storm_v043.blend) · [Front](../../art/characters/storm/rebuild/v043/front.png) · [Portrait](../../art/characters/storm/rebuild/v043/face.png) · [Builder](../../art/characters/storm/rebuild/v043/build.py)

The blindfold, layered hair, jaw, coat, arm scales and vambrace were revised using the [face and dragon-arm sheets](../../art/reference/stitch/Susanomodel.zip). The evaluated mesh totals 48,072 triangles. The packed 2K maps,
skeleton and animation tracks were checked against v042 in Blender 5.3.1.
Run `python tools/duo_rig_audit.py --version v043` with Blender Python for both actors.

Keep the v040 Godot imports until shader details have been baked or ported,
materials consolidated, and clips checked in game. The new UV-less detail
surfaces using procedural or vertex colours need UVs if baked to an atlas.
The builder regenerates this study from the packed v042 file and overwrites
the v043 outputs. Save hand edits separately.

## Previous iteration

### ST-R · Susanoo gameplay study

[REF-1 target](../../art/characters/storm/reference/target_duo_front_2026-12-20.webp) · [Front render](../../art/characters/storm/rebuild/v042/front.png) · [Packed Blender file](../../art/characters/storm/rebuild/v042/storm_v042.blend)

Use the left figure in REF-1. Retain the closed coat, crossed strap, blindfold and fur collar. The older Stitch robe is obsolete. This study reduces the collar width, adds volume at the knees and lengthens the front panels. It still needs a more legible mouth and jaw, a sculpted gauntlet, clearer sash embroidery and better scale definition on the luminous arm.

The v040 gameplay copy of r006 contains 61,992 triangles. The v042 study evaluates to 45,696 using reversible decimation before skinning. Seven packed maps are 2048 square. The original image names retain the source suffix. All 41 bone names and ten action names match v040. Start, middle and end samples of the seven NLA tracks passed finite-coordinate and triangle-count checks. This test does not check intersections.

Run the adjacent build.py with Blender 5.3 Python to regenerate from packed v040. It overwrites v042 and renders a rest view with temporary lights. Check the collar and sleeve in motion and bake the Blender colour nodes or supply equivalent Godot materials before replacing any GLB. The live mesh remains storm040.
