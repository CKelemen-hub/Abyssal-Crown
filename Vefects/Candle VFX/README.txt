VEFECTS - CANDLE VFX for GODOT
Version 1.0.4

2 candle particle effects (a flickering flame and a thin smoke wisp) and 13 ready candle
prefabs: classic candles, glass jar candles, melted candles, cloud and bubble shaped candles, each with its wick,
flame, smoke, warm point light and sound, plus the candle stand model. The "Candle Colors" and "Candle Types" prefabs show
the color and shape variations side by side. Includes the overview demo scene of the original pack.


REQUIREMENTS
------------
- Godot 4.7 or newer.
- Renderer: Forward+ (recommended).


INSTALLATION
------------
1. Copy the "Vefects" folder into the root of your Godot project (res://).
   The pack must stay at res://Vefects/Candle VFX/.
2. Open the project and let Godot import the files (the first import takes a few minutes).
3. Recommended: Project > Project Settings > Rendering > Textures >
   Anisotropic Filtering Level = 8x
   so the effects stay sharp when seen at grazing angles, as in the original pack.

The Demo Project download already includes this setting and opens the demo scene.


DEMO
----
Open res://Vefects/Candle VFX/Demo/VFX_Demo.tscn and press F6 (Run Current Scene).
  Left / Right (or A / D)  change effect
  Space (or R)             replay
  Right mouse drag         orbit the camera
  Mouse wheel              zoom

The scene res://Vefects/Candle VFX/Demo/Scenes/VFX_Candle_Scene_Overview.tscn shows every effect at once.
The demo and overview scenes need the Forward+ or Mobile renderer (their post processing).


USING THE EFFECTS
-----------------
Drag any effect scene into your scene, or instance it from code:

    var fx := preload("res://Vefects/Candle VFX/<path to the effect>.tscn").instantiate()
    add_child(fx)
    fx.global_position = hit_position

Flame and smoke loop. The demo scene uses Demo/Resources/Post/VFX_URP_Post.gd (a Compositor effect) to
reproduce the bloom, tonemapping and vignette of the original Unity scene; the effects do not need it.
Effects are GPUParticles3D nodes and play automatically when they enter the scene tree.
To play an effect again, call restart() on its GPUParticles3D nodes, or instance the scene again.
Every candle prefab plays the crackling loop of the original pack (Audio/) from an audio node inside the scene.

To play, pause, stop or restart many effects at once, attach Shared/Scripts/Vefects_VFX_Controller.gd to any parent node
(an effect's root, a group of effects) and use the Play, Pause / Resume, Stop and Restart buttons in the
Inspector, in the editor and in game; from code call play(), pause(), stop() and restart() on that node.
Auto Replay restarts every particle system under it every Replay Interval seconds, one-shot effects included.


FOLDERS
-------
  Flames/Particles/, Smoke/Particles/   the flame and smoke effects (VFX_Candle_Flame_01, VFX_Candle_Smoke_01)
  Flames/Prefabs/                  the warm point light placed over every flame
  Candles/Prefabs/                 the 13 candle prefabs (Vefects Candle 01-10, Vefects Candle Prefab, Candle Colors, Candle Types)
  Candles/<model>/                 candle, glass jar, wick and candle stand meshes with their materials
  Shared/Materials/                wax materials (one per color; *_Mesh.tres = for regular meshes)
  Shared/Shaders/                  shaders (one .gdshaderinc per shader + one .gdshader per variant)
  Audio/                           the candle crackling loop (WAV) and its audio scene
  Demo/Scenes/                     the overview scene of the pack
  Demo/Resources/                  demo environment (sky, floor, lighting, post processing, demo character)
  Demo/                            demo scene


CUSTOMIZING
-----------
The effects use the shaders of Shared/Shaders/: SH_Vefects_URP_Candle_Flame_01 and SH_Vefects_URP_Candle_Smoke_01 for the particles,
SH_Vefects_Candle_Wax_01 / SH_Vefects_Candle_Wax_VC_01 for the wax (lit, with a subsurface tint on the side facing away
from the lights; the VC version makes the melted wax glossy through the mesh vertex colors), SH_Vefects_VFX_Wick_01
and SH_Vefects_VFX_Glass_01 for the wick and the glass jars. Each shader is written once in a .gdshaderinc file; the
.gdshader files next to it only choose its blend mode and culling, and the _Mesh versions draw regular meshes
(MeshInstance3D) instead of particles.
To make a new candle color, duplicate a wax material of Shared/Materials/ and change Wax Color and Wax SSS
Color, then assign it to the candle mesh (Surface Material Override). The flame and smoke scenes can be placed on any
wick on their own; add Flames/Prefabs/Candle Point Light.tscn for the warm light on the wax. Each texture slot has a
"_sampling" setting (clamp U, clamp V, sRGB) matching the texture it holds.
The particle settings of each effect are in the process material of its GPUParticles3D node
(Inspector > Process Material).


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
