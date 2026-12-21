class_name VfxPrewarm
extends RefCounted
## Caches heavy VFX PackedScenes/Textures in memory and warms up Vulkan
## shader pipelines off-screen on room boot so the first ability cast never
## freezes the game.

const PRELOAD_SCENES: Array[String] = [
	"res://Vefects/Zap VFX/VFX/Zap/Particles/VFX_Zap_02_Blue.tscn",
	"res://Vefects/Zap VFX/VFX/Zap/Particles/VFX_Zap_05_Purple.tscn",
	"res://Vefects/Zap VFX/VFX/Zap/Particles/VFX_Zap_06_White.tscn",
	"res://Vefects/Wind VFX/VFX/Particles/VFX_Wind_Flows_02_Fast.tscn",
	"res://Vefects/Free Blood VFX/VFX/Blood/Particles/VFX_Splat_01_Floor_Rot_Once.tscn",
	"res://Vefects/Easy Impact Frames/VFX/Particles/VFX_Extra_Eye_Candy_01.tscn",
	"res://assets/models/vfx/storm_dragon_head.glb",
	"res://assets/models/vfx/storm_dragon_coiled.glb",
	"res://assets/models/vfx/lightning_arrow.glb",
	"res://assets/models/vfx/force_field_animated.glb",
	"res://assets/models/vfx/black_hole.glb",
	"res://assets/models/vfx/black_hole_feeding.glb",
	"res://assets/models/vfx/5th_dimension_wormhole_animated.glb",
]

const PRELOAD_TEXTURES: Array[String] = [
	"res://Vefects/Free Fire VFX/Textures/T_VFX_Noise_03.tga",
	"res://Vefects/Free Fire VFX/Textures/T_VFX_Noise_07.tga",
	"res://Vefects/Zap VFX/VFX/Zap/Textures/T_VFX_Zap_Lightning_01_H.tga",
	"res://assets/vfx/textures/starry_nebula_albedo.png",
]

const PRELOAD_SHADERS: Array[String] = [
	"res://core/feel/shaders/energy_beam.gdshader",
	"res://core/feel/shaders/anime_lightning.gdshader",
	"res://core/feel/shaders/fracture.gdshader",
	"res://core/feel/shaders/spirit_body.gdshader",
	"res://core/feel/shaders/wind_ribbon.gdshader",
	"res://core/feel/shaders/aim_indicator.gdshader",
	"res://core/feel/shaders/void_vortex.gdshader",
	"res://core/feel/shaders/void_core.gdshader",
	"res://core/feel/shaders/void_accretion.gdshader",
	"res://core/feel/shaders/crimson_slash.gdshader",
	"res://core/feel/shaders/shadow_soldier.gdshader",
]

static var _scene_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _warmed := false


static func get_scene(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path] as PackedScene
	if not ResourceLoader.exists(path):
		_scene_cache[path] = null
		return null
	var res := load(path) as PackedScene
	_scene_cache[path] = res
	return res


static func get_texture(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		_tex_cache[path] = null
		return null
	var res := load(path) as Texture2D
	_tex_cache[path] = res
	return res


## Call once when a playable room enters the tree. Compiles heavy VFX shaders
## and uploads particle/GLB textures to VRAM off-screen for 3 frames so combat
## casts have zero stutter. Skipped in headless smoke tests.
static func warm_up(host: Node3D) -> void:
	if _warmed or host == null or DisplayServer.get_name() == "headless":
		return
	_warmed = true

	for p in PRELOAD_TEXTURES:
		get_texture(p)

	var rig := Node3D.new()
	rig.name = "VfxPrewarmRig"
	host.add_child(rig)
	# Place far below the floor where the camera never sees it, while still inside the frustum depth.
	rig.global_position = Vector3(0.0, -90.0, 0.0)

	for p in PRELOAD_SCENES:
		var sc := get_scene(p)
		if sc == null:
			continue
		var inst := sc.instantiate()
		if inst is Node3D:
			var n := inst as Node3D
			n.scale = Vector3.ONE * 0.01
			_mute_audio(n)
			rig.add_child(n)
		else:
			inst.queue_free()

	var quad := QuadMesh.new()
	quad.size = Vector2(0.02, 0.02)
	for sp in PRELOAD_SHADERS:
		if not ResourceLoader.exists(sp):
			continue
		var sh := load(sp) as Shader
		if sh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		var sm := ShaderMaterial.new()
		sm.shader = sh
		mi.material_override = sm
		rig.add_child(mi)

	# Keep alive for 3 rendered frames so Vulkan compiles every PSO, then free cleanly.
	var tw := rig.create_tween()
	tw.tween_interval(0.12)
	tw.tween_callback(rig.queue_free)


static func _mute_audio(node: Node) -> void:
	if node is AudioStreamPlayer3D:
		var ap := node as AudioStreamPlayer3D
		ap.autoplay = false
		ap.volume_db = -80.0
	elif node is AudioStreamPlayer:
		var ap2 := node as AudioStreamPlayer
		ap2.autoplay = false
		ap2.volume_db = -80.0
	for child in node.get_children():
		_mute_audio(child)
