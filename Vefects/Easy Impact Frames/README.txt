VEFECTS - EASY IMPACT FRAMES for GODOT
Version 1.0.3

An anime style impact frame: for a fraction of a second the whole view turns into a high contrast black and
white (then inverted) frame with radial speed lines, drawn on top of everything. Includes an extra hit effect (lightning
strike, flash, sparks, scorch mark, screen distortion shockwave and a light flash), extra lightning materials, and the
overview demo scene of the original pack.


REQUIREMENTS
------------
- Godot 4.7 or newer.
- Renderer: Forward+ (recommended).


INSTALLATION
------------
1. Copy the "Vefects" folder into the root of your Godot project (res://).
   The pack must stay at res://Vefects/Easy Impact Frames/.
2. Open the project and let Godot import the files (the first import takes a few minutes).
3. Recommended: Project > Project Settings > Rendering > Textures >
   Anisotropic Filtering Level = 8x
   so the effects stay sharp when seen at grazing angles, as in the original pack.

The Demo Project download already includes this setting and opens the demo scene.


DEMO
----
Open res://Vefects/Easy Impact Frames/Demo/VFX_Demo.tscn and press F6 (Run Current Scene).
  Left / Right (or A / D)  change effect
  Space (or R)             replay
  Right mouse drag         orbit the camera
  Mouse wheel              zoom

The scene res://Vefects/Easy Impact Frames/Demo/Scenes/Vefects Easy Impact Frames Overview Scene.tscn shows every effect at once.
The demo and overview scenes need the Forward+ or Mobile renderer (their post processing).


USING THE EFFECTS
-----------------
Drag any effect scene into your scene, or instance it from code:

    var fx := preload("res://Vefects/Easy Impact Frames/<path to the effect>.tscn").instantiate()
    add_child(fx)
    fx.global_position = hit_position

Both effects play once (the impact frame lasts 0.3 seconds, the hit effect about 1 second; the scorch mark
stays 3 seconds). The demo scene uses Demo/Resources/Post/VFX_URP_Post.gd (a Compositor effect) to reproduce the
post processing of the original demo scene; the effects do not need it.
Effects are GPUParticles3D nodes and play automatically when they enter the scene tree.
To play an effect again, call restart() on its GPUParticles3D nodes, or instance the scene again.
The pack has no sounds.

To play, pause, stop or restart many effects at once, attach Shared/Scripts/Vefects_VFX_Controller.gd to any parent node
(an effect's root, a group of effects) and use the Play, Pause / Resume, Stop and Restart buttons in the
Inspector, in the editor and in game; from code call play(), pause(), stop() and restart() on that node.
Auto Replay restarts every particle system under it every Replay Interval seconds, one-shot effects included.


FOLDERS
-------
  VFX/Impact Frames/Particles/       the impact frame (VFX_Impact_Frame_01.tscn)
  VFX/Impact Frames/Materials/, Textures/   its material, noise textures and LUTs
  VFX/Extra/Particles/               the extra hit effect (VFX_Extra_Eye_Candy_01.tscn)
  VFX/Extra/Materials/, Textures/, Meshes/  lightning, flash, spark, scorch and shockwave materials, textures and meshes
  Shared/Shaders/                  shaders (one .gdshaderinc per shader + one .gdshader per variant)
  Shared/Scripts/                  helper scripts (VFX_Particle_Light.gd: the light flash of the hit)
  Demo/Resources/Prefabs/          the effect layout of the overview scene
  Demo/Scenes/                     the overview scene of the pack
  Demo/Resources/                  demo environment (sky, floor, lighting, post processing, character models)
  Demo/                            demo scene


CUSTOMIZING
-----------
The effects use the shaders of Shared/Shaders/ (SH_Vefects_Impact_Frame_Advanced_01_Always for the impact frame; SH_Vefects_Zap_URP for the
lightning bolts; SH_Vefects_Extra_Particles_URP for the flash, sparks and scorch mark; SH_Vefects_VFX_Easy_Shockwave_URP
and SH_Vefects_VFX_Easy_Shockwave_Distortion_URP for the shockwave ring and its screen distortion). Each shader is
written once in a .gdshaderinc file; the .gdshader files next to it only choose its blend mode and culling, and the
_Mesh versions draw regular meshes (MeshInstance3D) instead of particles.
The impact frame is one huge camera facing particle that ignores the depth buffer, so it covers the screen
wherever it is placed in front of the camera: spawn VFX_Impact_Frame_01.tscn at the hit point. It reads the screen
texture (the opaque scene) and turns it into the frame; the per particle Custom Data curves of the "Impact Frame" node
drive contrast, invert, boost, desaturation and the speed lines over its 0.3 second life. In its material,
"contrast_erosion" sets the black / white threshold, "lut_color_lerp" swaps black / white for a color gradient
(lut_color: one of the T_VFX_LUT_* textures), "lut_core_color" / "lut_core_color_inverted" color the speed lines and
"radial_distortion_amount" warps the image around the centre. Each texture slot has a "_sampling" setting (clamp U,
clamp V, sRGB) matching the texture it holds. Only opaque geometry shows in the frame (Godot's screen texture holds the
opaque scene).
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
