# Kushinadahime · v043 Blender review

> UE5 production follows [the migration plan](../unreal.md). Preserve the design and use Godot details only for parity.

[Packed model](../../art/characters/storm/spirit_rebuild/v043/spirit_v043.blend) · [Front](../../art/characters/storm/spirit_rebuild/v043/front.png) · [Portrait](../../art/characters/storm/spirit_rebuild/v043/face.png) · [Builder](../../art/characters/storm/spirit_rebuild/v043/build.py)

The [portrait](../../art/reference/stitch/kushinadahime_face_close_up.jpeg) guides the cyan eyes, brows, lips and hair ornament. The [spectral sheet](../../art/reference/stitch/Susanomodel.zip) guides the new curls and clothing detail. The evaluated mesh totals 22,700 triangles. The packed 2K maps,
skeleton and animation tracks were checked against v042 in Blender 5.3.1.
Run `python tools/duo_rig_audit.py --version v043` with Blender Python for both actors.

Keep the v040 Godot imports until shader details have been baked or ported,
materials consolidated, and clips checked in game. The new UV-less detail
surfaces using procedural or vertex colours need UVs if baked to an atlas.
The builder regenerates this study from the packed v042 file and overwrites
the v043 outputs. Save hand edits separately.

## Previous iteration

### SP-R · Kushinadahime gameplay study

[REF-1 target](../../art/characters/storm/reference/target_duo_front_2026-12-20.webp) · [Front render](../../art/characters/storm/spirit_rebuild/v042/front.png) · [Packed Blender file](../../art/characters/storm/spirit_rebuild/v042/spirit_v042.blend)

Use the right figure in REF-1. The ponytail now arcs to the viewer’s right. The long side panels flare outward and the lower spectral silhouette curves left. Remaining differences include eye definition, the hair ornament, the waist filigree and the distinct translucent curls below the skirt. Disregard the earlier Stitch comparison.

The v040 gameplay copy of r018 contains 46,720 triangles. The v042 study evaluates to 24,344 using reversible decimation before skinning. Six packed maps are 2048 square. All 38 bone names and the idle action name match v040. Start, middle and end samples of idle passed finite-coordinate and triangle-count checks. Inspect the ponytail against the arms in motion and check the spectral material against dark floors before integration.

Run the adjacent build.py with Blender 5.3 Python to regenerate from packed v040. It calls the shared builder in rebuild/v042, overwrites the companion study and renders a rest view with temporary lights. The live mesh remains spirit040.
