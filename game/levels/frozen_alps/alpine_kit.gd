extends Node3D
## Frozen Alps kit. Imported scenes are shared between placements. Surface
## overrides stay on the instance so snowy and underground rocks can coexist.
const ROCKS := [
	preload("res://assets/models/frozen_alps/crag_0.glb"),
	preload("res://assets/models/frozen_alps/crag_1.glb"),
	preload("res://assets/models/frozen_alps/crag_2.glb")
]
const FIRS := [
	preload("res://assets/models/frozen_alps/fir_0.glb"),
	preload("res://assets/models/frozen_alps/fir_1.glb")
]
const GRASS := preload("res://assets/models/frozen_alps/tundra_grass.glb")
const SHRUB := preload("res://assets/models/frozen_alps/tundra_shrub.glb")
const FRINGE := preload("res://assets/models/frozen_alps/frozen_fringe.glb")
const BEACON := preload("res://assets/models/frozen_alps/rime_beacon.glb")
const PENNANT := preload("res://assets/models/frozen_alps/trail_pennant.glb")
const GATE := preload("res://assets/models/frozen_alps/frost_gate.glb")
const SPAN := preload("res://assets/models/frozen_alps/rope_span.glb")
const SCREE := preload("res://assets/models/frozen_alps/scree.glb")
const ICE := preload("res://assets/models/frozen_alps/icefall.glb")
const CRACKS := preload("res://assets/environment/pbr/frozen_alps/ice_albedo.jpg")
const FROST := preload("res://assets/environment/pbr/frozen_alps/ice_normal.png")

var rng := RandomNumberGenerator.new()
var granite: Material
var basalt: Material
var wet: Material
var ice := ShaderMaterial.new()
var foliage := StandardMaterial3D.new()
var lantern: OmniLight3D
var span_start: Vector3
var span_end: Vector3
var _tree_index := 0
var board_materials := {}


func setup(exposed: Material, carved: Material, cave: Material) -> void:
	rng.seed = 289127
	granite = exposed
	basalt = carved
	wet = cave
	ice.shader = preload("res://game/levels/frozen_alps/cave_ice.gdshader")
	ice.set_shader_parameter("cracks", CRACKS)
	ice.set_shader_parameter("frost", FROST)
	# The GLBs carry linear blade and leaf pigments in COLOR_0.
	foliage.vertex_color_use_as_albedo = true
	foliage.cull_mode = BaseMaterial3D.CULL_DISABLED
	foliage.roughness = 0.86
	foliage.metallic_specular = 0.15


func _place(scene: PackedScene, pos: Vector3, yaw: float, size: Vector3, mat: Material = null) -> void:
	var module := scene.instantiate() as Node3D
	module.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), pos)
	add_child(module)
	for part: MeshInstance3D in module.find_children("*", "MeshInstance3D"):
		if mat:
			part.material_override = mat
		elif scene == GRASS or scene == SHRUB:
			part.material_override = foliage
		elif scene == FRINGE or scene == BEACON or scene == GATE or scene == ICE:
			for i in part.mesh.get_surface_count():
				var key := part.mesh.surface_get_material(i).resource_name
				if key.begins_with("blue_ice"):
					part.set_surface_override_material(i, ice)
				elif key.begins_with("aether"):
					part.set_surface_override_material(i,Glow.material(Color("517eff"),3.2))
				elif key.begins_with("schist") or key.begins_with("basalt"):
					part.set_surface_override_material(i, basalt if scene == GATE else wet)
		elif scene == SPAN:
			for i in part.mesh.get_surface_count():
				var original := part.mesh.surface_get_material(i) as StandardMaterial3D
				if not original or original.resource_name.begins_with("iron"):
					continue
				var key := original.resource_name
				if not board_materials.has(key):
					var plank := ShaderMaterial.new()
					plank.shader = preload("res://game/levels/frozen_alps/span.gdshader")
					plank.set_shader_parameter("grain",preload("res://assets/environment/pbr/hollow_abyss/dark_rock_albedo.jpg"))
					plank.set_shader_parameter("normal_tex",preload("res://assets/environment/pbr/hollow_abyss/dark_rock_normal.png"))
					plank.set_shader_parameter("tint",original.albedo_color)
					board_materials[key] = plank
				part.set_surface_override_material(i, board_materials[key])
		part.lod_bias = 0.68


func fir(pos: Vector3, scale_factor: float) -> void:
	_place(FIRS[_tree_index % 2],pos,rng.randf_range(0,TAU),Vector3.ONE * scale_factor)
	_tree_index += 1


func gate(pos: Vector3, yaw: float, width: float, height: float) -> void:
	_place(GATE,pos,deg_to_rad(yaw),Vector3(width/4.04, height/6.1, minf(1.2,width/4.0)))


func rock(pos: Vector3, yaw: float, size: Vector3, cave := false) -> void:
	_place(ROCKS[rng.randi_range(0,2)],pos,yaw,size,wet if cave else granite)


func _pool(pos: Vector3, tint: Color, power: float, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = tint
	light.light_energy = power
	light.omni_range = radius
	light.omni_attenuation = 1.25
	light.light_specular = 0.42
	add_child(light)
	return light


func outdoors() -> void:
	# Broken snow shelves above the switchback and below the outpost.
	for i in 7:
		rock(Vector3(-56.4+cos(i*1.72),0,-22+i*3.6),1.42,Vector3(1.35,1.55+sin(i)*0.49,1.65))
	for i in 7:
		rock(Vector3(-64.6,-2.4,1+i*3.5),1.5,Vector3(1.3,1.22,1.47))
	for i in 5:
		rock(Vector3(-60+i*4.2,-5.8,20.3),0,Vector3(1.2,1.28,1.14))
	for i in 4:
		rock(Vector3(-8.5+i*5.3,-6.1,5.66),0,Vector3(1.33,1.4,1.24))
	for i in range(1,8):
		rock(Vector3(-41+i*5.8,-5,-24-rng.randf_range(0,3)),0,Vector3(2.22,rng.randf_range(1.4,2.85),1.85))
	for p in [Vector3(-53,0,-6),Vector3(-52,0,-12),Vector3(-51,0,-21),Vector3(-58,0,1),
			Vector3(-60,0,4),Vector3(-62,0,15),Vector3(-59,0,20),Vector3(-11,0,-11.8)]:
		fir(p,rng.randf_range(.48,.77))
	for p in [Vector3(-48,0,5),Vector3(-44,0,16),Vector3(-51,0,-10),
			Vector3(-38,0,-18),Vector3(-7,0,-10),Vector3(6,0,-10),Vector3(-10,0,1.4)]:
		_place(SCREE,p,rng.randf_range(0,PI),Vector3.ONE*.85,granite)


# Plants follow the edge of the coping. Leave the stair, seal and exit open.
func dress_outpost() -> void:
	var scatter := RandomNumberGenerator.new()
	scatter.seed = 41605
	# North ledge, cabin foot, lantern, shrine and the two sides of the waypoint.
	_tundra_pocket(scatter, Vector2(-55.4, 5.9), Vector2(2.6, -0.36), 6, 1.18)
	_tundra_pocket(scatter, Vector2(-49.1, 5.6), Vector2(-1.5, 0.45), 3, 0.68)
	_tundra_pocket(scatter, Vector2(-58.9, 13.4), Vector2(0.4, 1.9), 5, 1.12)
	_tundra_pocket(scatter, Vector2(-59.3, 17.3), Vector2(1.15, 1.1), 3, 0.78)
	_tundra_pocket(scatter, Vector2(-45.3, 15.9), Vector2(-0.25, -2.8), 6, 1.23)
	_tundra_pocket(scatter, Vector2(-56.5, 18.9), Vector2(1.75, -0.4), 4, 0.92)
	_tundra_pocket(scatter, Vector2(-47.1, 18.8), Vector2(-1.4, -0.25), 3, 0.74)


func _tundra_pocket(scatter: RandomNumberGenerator, root: Vector2, run: Vector2, count: int, size: float) -> void:
	var base := Vector3(root.x, -0.035, root.y)
	var yaw := -run.angle()
	_place(SHRUB, base, scatter.randf_range(0, TAU), Vector3.ONE * size)
	_place(SCREE, base + Vector3(run.x, 0, run.y) * 0.42, yaw, Vector3(0.62, 0.54, 0.5) * size, granite)
	# Smaller blades trail out from the sheltered side of the shrub.
	var side := run.orthogonal().normalized()
	for i in count:
		var t := (i + scatter.randf_range(0.3, 0.9)) / count
		var offset := run * t + side * scatter.randf_range(-0.36, 0.36)
		var scale_factor := (1.34 - t * 0.57) * scatter.randf_range(0.84, 1.18)
		_place(GRASS, base + Vector3(offset.x, 0, offset.y), scatter.randf_range(0, TAU), Vector3.ONE * scale_factor)


func _icefall(p: Vector3, size: float) -> void:
	_place(ICE,p,rng.randf_range(-.57,.57),Vector3.ONE*size)
	_pool(p+Vector3(0,1.38,.85),Color("6eccea"),1.28,4.35)


func _lake() -> void:
	for layer in 3:
		var surface := PlaneMesh.new()
		surface.size = Vector2(84,62)
		var material := ShaderMaterial.new()
		material.shader = preload("res://game/levels/frozen_alps/underice.gdshader")
		material.set_shader_parameter("cracks",CRACKS)
		material.set_shader_parameter("mist",layer > 0)
		material.render_priority = -3 + layer
		var plane := MeshInstance3D.new()
		plane.mesh = surface
		plane.material_override = material
		plane.position = Vector3(32,[-3.42,.22,.73][layer],28)
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plane)


func caves(hub: Vector3, room: Vector3, arena: Vector3) -> void:
	_lake()
	var dir := (arena-hub).normalized()
	span_start = hub + dir*5.14
	span_end = arena - dir*8.69
	var length := span_start.distance_to(span_end)
	var yaw := atan2(-dir.z,dir.x)
	var side := Vector3(-dir.z,0,dir.x)
	_place(SPAN,(span_start+span_end)*.5 + Vector3.UP*.012,yaw,Vector3(length/12,1,1))
	for p in [span_start,span_end]:
		for signum: float in [-1,1]:
			_place(SCREE,p+side*signum*1.88,yaw,Vector3.ONE*.68,wet)
		_pool(p+Vector3(0,2.1,0),Color("698afa"),2.85,6)
	for mark in [span_start-side*1.94-dir*.66, span_end+side*1.96+dir*.87]:
		_place(BEACON,mark,yaw,Vector3.ONE*.87)
		_pool(mark+Vector3.UP*2.2,Color("406bff"),6.8,5.6)
	for pos in [Vector3(9.5,0,17),Vector3(10.63,0,17.84),Vector3(16.46,0,24.2)]:
		_place(PENNANT,pos,.28,Vector3.ONE*.78)
	for i in 6:
		_place(FRINGE,Vector3(17.6+i*3.92,2.47+sin(i)*.65,10.69+i*.43),-.1,Vector3.ONE*1.25)
	for i in 3:
		_place(FRINGE,arena+Vector3((i-1)*4,2.35,-8.21),0,Vector3.ONE*1.42)
	# Dark rock breaks the lake surface without blocking the suspended crossing.
	for i in 7:
		var p := span_start.lerp(span_end,i/6.0)
		var offset := -6.75 if i%2 else 7.9
		rock(p+side*offset-Vector3.UP*2.25,yaw,Vector3(.63,rng.randf_range(.53,1.41),.78),true)
	# Deep side walls and a low foreground lip for the fixed camera.
	for i in 7:
		var theta := -2.37 + i*.46
		var p := room+Vector3(8.47*cos(theta),-1,7.64*sin(theta))
		if p.distance_to(hub)>6.4:
			rock(p,-theta-PI/2,Vector3(.94,1.3,.97),true)
	for i in 16:
		var theta := TAU*i/16
		var p := arena+Vector3(cos(theta),0,sin(theta))*10.55
		if p.distance_to(span_end)<4.65:
			continue
		var h := rng.randf_range(.91,1.63) if sin(theta)<.2 else .52
		rock(p-Vector3.UP*1.32,-theta-PI/2,Vector3(1.07,h,1.13),true)
	for i in 6:
		rock(Vector3(3.58,-.75,11+i*3.6),PI*.5,Vector3(1.13,1.42,1.33),true)
	for i in 4:
		rock(Vector3(7+i*3.92,-2.16,28.25),0,Vector3(1,.74,1.0),true)
	for i in 3:
		rock(Vector3(14.53+i*3.47,-.63,7.75+i*.65),-.38,Vector3(.99,1.34,1.15),true)
	for i in range(2):
		rock(Vector3(5.1+i*2.45,-.86,10.75+i*1.83),-.62,Vector3(.75,.71,.68),true)
	for i in 4:
		rock(Vector3(23.2+i*4.7,-1.9,8.8),0,Vector3(1.38,1.26,.89),true)
	for p in [Vector3(7.3,0,18.5),Vector3(8.2,0,22),Vector3(11,0,15.6),
			Vector3(18.9,0,22.65),Vector3(16.3,0,26),Vector3(19,0,10.1),
			arena+Vector3(3,0,-7.7),arena+Vector3(7.9,0,3.5),arena+Vector3(-6.5,0,4.9)]:
		_icefall(p,rng.randf_range(.68,1.17))
	for center: Vector3 in [room,arena]:
		for i in 28:
			var a := i*TAU/28
			var r := (6.0 if center==room else 8.1)*rng.randf_range(.79,1.09)
			var p := center+Vector3(cos(a),0,sin(a))*r
			_place(SCREE,p,-a+PI*.5,Vector3.ONE*rng.randf_range(.42,1.04),wet)
		_pool(center+Vector3(0,4,0), Color("9ccdeb"),5.4,10)
	# A sparse drift of cold glints around each illuminated seam.
	for pos in [room, (span_start+span_end)*.5, arena]:
		var motes := GPUParticles3D.new()
		motes.amount = 74
		motes.lifetime = 6
		motes.preprocess = 4
		motes.position = pos+Vector3.UP*.5
		motes.visibility_aabb = AABB(Vector3(-10,-2,-10),Vector3(20,8,20))
		var drift := ParticleProcessMaterial.new()
		drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		drift.emission_box_extents = Vector3(7,1,6)
		drift.gravity = Vector3(.05,.056,0)
		drift.scale_min = .36
		motes.process_material = drift
		var dot := SphereMesh.new()
		dot.radius = .018
		dot.height = .036
		dot.radial_segments = 5
		dot.rings = 2
		dot.material = Glow.material(Color("88d5fc"),1.4)
		motes.draw_pass_1 = dot
		add_child(motes)
	lantern = _pool(Vector3.ZERO,Color("ffdfb2"),4.2,5.2)
	lantern.shadow_enabled = false


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera or not lantern:
		return
	var ray := -camera.global_basis.z
	var target := camera.global_position + ray * (-camera.global_position.y / minf(-.01,ray.y))
	var weight := smoothstep(6,12,target.z) * smoothstep(2,8,target.x)
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		weight = 0.0
	var snowfall := get_parent().get_node_or_null("AlpineSnowfall") as GPUParticles3D
	if snowfall:
		snowfall.visible = weight < .5
	lantern.visible = weight > .01
	lantern.light_energy = 4.2 * weight
	lantern.global_position = target + Vector3(-.48,2.16,.42)
