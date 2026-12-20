VEFECTS - TRAILS VFX for GODOT
Version 1.0.3

10 trail effects: cosmos, dark, earth, electric, fire, ice, nature, sound, void and water. Each effect is a
set of ribbons (drawn by VFX_Trail_Renderer.gd, a trail renderer) that follow their node as it moves, with a looping
sound; the fire trail adds a screen distortion ribbon. Includes the overview demo scene of the original pack.


REQUIREMENTS
------------
- Godot 4.7 or newer.
- Renderer: Forward+ (recommended).


INSTALLATION
------------
1. Copy the "Vefects" folder into the root of your Godot project (res://).
   The pack must stay at res://Vefects/Trails VFX/.
2. Open the project and let Godot import the files (the first import takes a few minutes).
3. Recommended: Project > Project Settings > Rendering > Textures >
   Anisotropic Filtering Level = 8x
   so the effects stay sharp when seen at grazing angles, as in the original pack.

The Demo Project download already includes this setting and opens the demo scene.


DEMO
----
Open res://Vefects/Trails VFX/Demo/VFX_Demo.tscn and press F6 (Run Current Scene).
  Left / Right (or A / D)  change effect
  Space (or R)             replay
  Right mouse drag         orbit the camera
  Mouse wheel              zoom

The scene res://Vefects/Trails VFX/Demo/Scenes/Vefects Trails VFX Overview Scene.tscn shows every effect at once.
The demo and overview scenes need the Forward+ or Mobile renderer (their post processing).


USING THE EFFECTS
-----------------
Drag any effect scene into your scene, or instance it from code:

    var fx := preload("res://Vefects/Trails VFX/VFX/Particles/VFX_Trail_Fire.tscn").instantiate()
    sword_tip.add_child(fx)  # the trail follows the node it is attached to

All trails follow their node continuously. The demo scene turns every effect around a character
(Demo/Scripts/Demo_TurningAround.gd) and uses Demo/Resources/Post/VFX_URP_Post.gd (a Compositor effect) to reproduce
the bloom, tonemapping and vignette of the original Unity scene; the effects do not need it.
The trails start when the effect enters the scene tree and draw while the effect moves. To cut a trail
(e.g. after a teleport), call clear() on its "<name>_Trail" nodes; set emitting = false to let it fade out.
Each effect plays its looping sound of the original pack (Sounds/) from an audio node inside the scene.

To play, pause, stop or restart many effects at once, attach Shared/Scripts/Vefects_VFX_Controller.gd to any parent node
(an effect's root, a group of effects) and use the Play, Pause / Resume, Stop and Restart buttons in the
Inspector, in the editor and in game; from code call play(), pause(), stop() and restart() on that node.
Auto Replay restarts every particle system under it every Replay Interval seconds, one-shot effects included.


FOLDERS
-------
  VFX/Particles/                    the trail effects (VFX_Trail_*.tscn)
  VFX/Materials/, VFX/Textures/    materials (ShaderMaterial; *_Mesh.tres = for the trail ribbons and other meshes) and textures
  Shared/Shaders/                  shaders (one .gdshaderinc per shader + one .gdshader per variant)
  Shared/Scripts/                  helper scripts (VFX_Trail_Renderer.gd draws the ribbons)
  Sounds/                          looping trail sounds (WAV)
  Demo/Resources/Prefabs/          the effect layout of the overview scene (each trail turns around a character)
  Demo/Scenes/                     the overview scene of the pack
  Demo/Scripts/                    demo scripts (turning pivot, free camera)
  Demo/Resources/                  demo environment (sky, floor, character, lighting, post processing)
  Demo/                            demo scene


CUSTOMIZING
-----------
The effects use the shaders of Shared/Shaders/ (SH_Vefects_VFX_URP_Trail_New for the trail ribbons, SH_Vefects_VFX_URP_Trail_Distortion
for the screen distortion ribbon). Each shader is written once in a .gdshaderinc file; the .gdshader files next to it
only choose its blend mode and culling, and the _Mesh versions draw the trail ribbons and other regular meshes
(MeshInstance3D).
A trail only draws while its node moves: instance an effect as a child of the object that should leave the trail
(a sword, a projectile, a character's hand) or move the effect node itself. On each "<name>_Trail" node: time (seconds a
point lives), min_vertex_distance, width and width_samples (width along the trail), color_samples (color and opacity
along the trail, linear), texture_mode / texture_scale, emitting (stop recording new points, the trail fades out) and
clear(). Duplicate a material and change its colors, textures, pan speeds or emissive intensity, then assign it as
the Material Override of a trail node. Each texture slot has a "_sampling" setting (clamp U, clamp V, sRGB) matching
the texture it holds.
The trail settings of each effect are on its "<name>_Trail" nodes (VFX_Trail_Renderer.gd, see the Inspector).


SUPPORT
-------
Join our Discord server: https://discord.gg/VeRbY8kMaD
Questions: info@vefects.com
More info about our products: https://vefects.com/
Instagram: https://www.instagram.com/vefects/
X / Twitter: https://twitter.com/vefects/
LinkedIn: https://www.linkedin.com/company/vefects
YouTube: https://www.youtube.com/channel/UCC8Ookxa2TOdCoKRT4wLcbA/videos

Have fun! :)
