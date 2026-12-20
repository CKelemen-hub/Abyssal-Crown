VEFECTS - FREE FIRE VFX for GODOT
Version 1.0.2

15 fire effects: small, medium and big campfires and two floor fires, each one in a full version (flames,
embers, sparks, heat distortion and a flickering light), a Simple version and a Smoke version, with their
looping sounds. Includes the overview scene of the original pack and the Vefects demo environment.


REQUIREMENTS
------------
- Godot 4.7 or newer.
- Renderer: Forward+ (recommended).


INSTALLATION
------------
1. Copy the "Vefects" folder into the root of your Godot project (res://).
   The pack must stay at res://Vefects/Free Fire VFX/.
2. Open the project and let Godot import the files (the first import takes a few minutes).
3. Recommended: Project > Project Settings > Rendering > Textures >
   Anisotropic Filtering Level = 8x
   so the effects stay sharp when seen at grazing angles, as in the original pack.

The Demo Project download already includes this setting and opens the demo scene.


DEMO
----
Open res://Vefects/Free Fire VFX/Demo/VFX_Demo.tscn and press F6 (Run Current Scene).
  Left / Right (or A / D)  change effect
  Space (or R)             replay
  Right mouse drag         orbit the camera
  Mouse wheel              zoom

The overview scene res://Vefects/Free Fire VFX/Scene/Scenes/VFX_Scene_Overview.tscn shows every effect at once.
The demo and overview scenes need the Forward+ or Mobile renderer (their post processing).


USING THE EFFECTS
-----------------
Drag any effect scene into your scene, or instance it from code:

    var fx := preload("res://Vefects/Free Fire VFX/<path to the effect>.tscn").instantiate()
    add_child(fx)
    fx.global_position = hit_position

Every fire loops. _Simple = flames, distortion and light only. _Smoke = with smoke.
The demo and overview scenes use Scene/Post/VFX_URP_Post.gd (a Compositor effect) to reproduce the
bloom, tonemapping, chromatic aberration and vignette of the original Unity scene; the effects do not
need it.
Effects are GPUParticles3D nodes and play automatically when they enter the scene tree.
To play an effect again, call restart() on its GPUParticles3D nodes, or instance the scene again.
The sound of each effect is an audio player node inside the scene.

To play, pause, stop or restart many effects at once, attach Scripts/Vefects_VFX_Controller.gd to any parent node
(an effect's root, a group of effects) and use the Play, Pause / Resume, Stop and Restart buttons in the
Inspector, in the editor and in game; from code call play(), pause(), stop() and restart() on that node.
Auto Replay restarts every particle system under it every Replay Interval seconds, one-shot effects included.


FOLDERS
-------
  Particles/                       effect scenes (VFX_*.tscn)
  Materials/                       materials (ShaderMaterial)
  Shaders/                         shaders (fire, erosion, heat haze, particles)
  Textures/                        textures
  Scripts/                         particle light and audio rolloff scripts
  Lights/                          the point light the fires use
  Audio/                           sound effects (WAV)
  Scene/Scenes/                    overview scene with every effect
  Scene/Environment/               Vefects demo environment (sky, floor, lighting)
  Scene/Post/                      post processing of the demo and overview scenes
  Demo/                            demo scene


CUSTOMIZING
-----------
The effects use the shaders SH_Vefects_VFX_URP_Particles_Erosion_01 (flames, embers, smoke), SH_Vefects_VFX_URP_Fire_Flames_01 (floor
fires) and SH_Vefects_VFX_URP_Heat_Haze_01 (heat distortion).
Change the color, emission intensity, noise and mask textures in the materials, or duplicate a material
and assign it to a duplicated effect scene (Material Override of the GPUParticles3D node).
The flickering light of each fire is its "Light" / "Lights" node (VFX_Particle_Light.gd): adjust its
light intensity, range and color in the Inspector, or delete the node for a fire without light.
The heat distortion ("Distortion" nodes) bends whatever is behind the fire.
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
