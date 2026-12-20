VEFECTS - TENTACLES VFX for GODOT
Version 1.0.3

Living goo for your scenes: 4 goo monster blobs (two greens, purple and pink) that wobble and bulge
on their own, 4 goo tentacle arms that sway and pulse, and 6 goo splashes (3 colors, each as a one-shot burst and as a
looping version). Everything is animated in the shader, so the monsters and arms are just meshes you can place,
scale and duplicate. Includes the overview demo scene of the original pack and its tentacle sounds.


REQUIREMENTS
------------
- Godot 4.7 or newer.
- Renderer: Forward+ (recommended).


INSTALLATION
------------
1. Copy the "Vefects" folder into the root of your Godot project (res://).
   The pack must stay at res://Vefects/Tentacles VFX/.
2. Open the project and let Godot import the files (the first import takes a few minutes).
3. Recommended: Project > Project Settings > Rendering > Textures >
   Anisotropic Filtering Level = 8x
   so the effects stay sharp when seen at grazing angles, as in the original pack.

The Demo Project download already includes this setting and opens the demo scene.


DEMO
----
Open res://Vefects/Tentacles VFX/Demo/VFX_Demo.tscn and press F6 (Run Current Scene).
  Left / Right (or A / D)  change effect
  Space (or R)             replay
  Right mouse drag         orbit the camera
  Mouse wheel              zoom

The scene res://Vefects/Tentacles VFX/Demo/Scenes/Vefects Tentacles VFX.tscn is the overview scene of the original pack: the goo monsters, the
tentacle arms and the splashes side by side.


USING THE EFFECTS
-----------------
Drag any effect scene into your scene, or instance it from code:

    var fx := preload("res://Vefects/Tentacles VFX/<path to the effect>.tscn").instantiate()
    add_child(fx)
    fx.global_position = hit_position

Monsters and arms animate forever. VFX_Splash_0X plays once; VFX_Splash_0X_Loop keeps splashing.
The overview scene renders without post processing, like the original scene.
Effects are GPUParticles3D nodes and play automatically when they enter the scene tree.
To play an effect again, call restart() on its GPUParticles3D nodes, or instance the scene again.
The tentacle sounds of the original pack are in Audio/WAV/ (activation, explosion, two body loops, in and out);
play them with an AudioStreamPlayer3D next to the effect.

To play, pause, stop or restart many effects at once, attach Shared/Scripts/Vefects_VFX_Controller.gd to any parent node
(an effect's root, a group of effects) and use the Play, Pause / Resume, Stop and Restart buttons in the
Inspector, in the editor and in game; from code call play(), pause(), stop() and restart() on that node.
Auto Replay restarts every particle system under it every Replay Interval seconds, one-shot effects included.


FOLDERS
-------
  VFX/Goo/Prefabs/                 the goo monster scenes (VFX_Goo_Monster_01-04.tscn)
  VFX/Tentacles/Prefabs/           the tentacle arm scenes (VFX_Goo_Tentacle_Arm_01-04.tscn)
  VFX/Splash/Prefabs/              the splash effects (VFX_Splash_0X.tscn, _Loop versions) and "_ Splashes" (all of them)
  VFX/<group>/Materials/, Meshes/  materials (ShaderMaterial; *_Mesh.tres = for regular meshes) and meshes
  VFX/Shared/Textures/             noise, normal and splash textures
  Shared/Shaders/                  shaders (one .gdshaderinc per shader + one .gdshader per variant)
  Audio/WAV/                       tentacle sound effects (WAV)
  Demo/Scenes/                     the overview scene of the pack
  Demo/Resources/, Demo/Scene/     demo environment (sky, floor, lighting, demo character)
  Demo/                            demo scene


CUSTOMIZING
-----------
The effects use the shaders of Shared/Shaders/: SH_Vefects_VFX_URP_Goo_01 for the monsters and SH_Vefects_VFX_URP_Goo_Arm_01 for the arms
(opaque, lit, cast shadows; the surface is pushed along its normal by panning noise and bobs with a sine wave),
SH_Vefects_VFX_URP_Goo_Splash_01 for the splashes (lit, alpha blended, eroded by the particle custom data). All three
shift the hue, mix three goo colors and add a fresnel rim color. Each shader is written once in a .gdshaderinc file;
the .gdshader files next to it only choose the variant, and the _Mesh versions draw regular meshes (MeshInstance3D)
instead of particles.
Recolor a monster or an arm by duplicating its material (VFX/Goo/Materials/*_Mesh.tres,
VFX/Tentacles/Materials/*_Mesh.tres) and changing Color 01-03, Color Fresnel or Hue Shift, then assign it as the
Surface Material Override of the "Goo Mesh" node. WPO Intensity, WPO Min / Max and WPO Sine Intensity control how much
the goo moves; on the arms, WPO Collapse Lerp below 1 collapses the arm from its tip into its base (animate it from 0 to
1 to make the arm grow, back to 0 to retract it). The goo meshes work on any mesh with UVs. Each texture slot has a "_sampling" setting (clamp U,
clamp V, sRGB) matching the texture it holds.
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
