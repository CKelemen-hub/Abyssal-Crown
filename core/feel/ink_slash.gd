class_name InkSlash
extends Node3D
## A slash drawn as a dark ink ribbon with one crisp glowing edge: it sweeps
## out head-first, then burns away from the tail, throwing sparks off its edge.
## InkSlash.spawn(parent, origin, facing, reach, arc_degrees, ink, edge)

const SHADER := preload("res://core/feel/shaders/ink_ribbon.gdshader")
const INK_FLIPBOOK_PATH := "res://assets/vfx/flipbooks/shadow_ink_4x4.png"
## Share of the duration spent sweeping out; the rest burns away.
const SWEEP_SHARE := 0.28

var _materials: Array[ShaderMaterial] = []
var _age := 0.0
var _duration := 0.32


## origin: the attacker's feet. facing: where the swing points.
## reach and arc_degrees: the area the swing covers (360 = a full spin).
## core: optional tint inside the ink (alpha = how much), for example violet.
## sparks: spark colour (alpha 0 = no sparks). mirror: sweep the other way.
## height: how far above the floor the ribbon flies.
## lightning: optional crackling arc colour skimming the slash (alpha 0 = none).
static func spawn(parent: Node, origin: Vector3, facing: Vector3, reach: float, arc_degrees: float,
		ink: Color, edge: Color, duration: float = 0.32, core: Color = Color(0.0, 0.0, 0.0, 0.0),
		sparks: Color = Color(0.0, 0.0, 0.0, 0.0), mirror: bool = false, height: float = 0.9,
		lightning: Color = Color(0.0, 0.0, 0.0, 0.0)) -> InkSlash:
	var fx := InkSlash.new()
	fx._duration = maxf(duration, 0.05)
	var arc := clampf(arc_degrees, 10.0, 359.0)
	var full := arc > 300.0
	var primary_mat := FxKit.shader_material(SHADER, {
		"ink_color": ink,
		"edge_color": edge,
		"core_color": core,
		"core_energy": 1.65,
		"edge_energy": 3.0,
		"edge_width": 0.17,
		"taper": 0.85 if full else 1.0,
		"reveal": 0.0,
		"seed": randf() * 10.0,
		"noise_scale": 4.2 + arc / 55.0,
	})
	parent.add_child(fx)
	fx.global_position = origin + Vector3.UP * height
	fx.rotation.y = FxKit.yaw(facing)
	if mirror:
		fx.scale.x = -1.0
	var segments := clampi(int(arc / 6.0), 12, 60)
	FxKit.mesh_node(fx, FxKit.arc_band(reach * 0.38, reach, arc, segments), primary_mat)
	fx._materials.append(primary_mat)

	# Secondary slightly pitched violet/teal energy crescent for 3D anime depth (shadow_lmb.mp4).
	if core.a > 0.0 or lightning.a > 0.0:
		var accent := lightning if lightning.a > 0.0 else core
		var sub_mat := FxKit.shader_material(SHADER, {
			"ink_color": Color(ink.r, ink.g, ink.b, 0.45),
			"edge_color": accent.lerp(edge, 0.35),
			"core_color": Color(accent.r, accent.g, accent.b, 0.4),
			"core_energy": 1.4,
			"edge_energy": 2.4,
			"edge_width": 0.24,
			"taper": 0.9 if full else 1.0,
			"reveal": 0.0,
			"seed": randf() * 10.0,
			"noise_scale": 5.5 + arc / 50.0,
		})
		var sub_node := FxKit.mesh_node(fx, FxKit.arc_band(reach * 0.56, reach * 0.94, arc * 0.94, segments), sub_mat)
		sub_node.position.y = 0.08
		sub_node.rotation.x = -0.14 if not full else 0.06
		fx._materials.append(sub_mat)

	var dir := FxKit.flat(facing)
	if ResourceLoader.exists(INK_FLIPBOOK_PATH):
		FlipbookBurst.spawn_billboard(parent, origin + dir * reach * 0.72 + Vector3.UP * height,
			load(INK_FLIPBOOK_PATH), reach * 1.1, fx._duration * 1.15, edge.lerp(Color.WHITE, 0.25), 0.95, false)
	if sparks.a > 0.0:
		var s := FxKit.Burst.new()
		s.amount = 18
		s.lifetime = 0.42
		s.color = FxKit.hdr(sparks, 3.0)
		s.end_color = Color(sparks.r, sparks.g, sparks.b, 0.0)
		s.size = 0.075
		s.speed_min = 2.8
		s.speed_max = 6.8
		s.damping = 4.0
		s.gravity = Vector3(0.0, -5.5, 0.0)
		if full:
			s.shape = 1
			s.radius = reach * 0.9
			s.spread = 180.0
			FxKit.burst(parent, origin + Vector3.UP * height, s)
		else:
			s.radius = reach * 0.32
			s.direction = dir
			s.spread = minf(arc * 0.5, 90.0)
			FxKit.burst(parent, origin + dir * reach * 0.8 + Vector3.UP * height, s)
	# Dark shadow-corrosion smoke wisps trailing the blade (shadow_dagger_vfx.mp4).
	var wisp := FxKit.Burst.new()
	wisp.amount = 10
	wisp.lifetime = 0.45
	wisp.additive = false
	wisp.color = Color(ink.r, ink.g, ink.b, 0.72)
	wisp.end_color = Color(ink.r, ink.g, ink.b, 0.0)
	wisp.size = 0.28
	wisp.size_end = 0.62
	wisp.radius = reach * (0.75 if full else 0.32)
	wisp.direction = (dir + Vector3.UP * 0.3).normalized()
	wisp.spread = 180.0 if full else minf(arc * 0.55, 85.0)
	wisp.speed_min = 0.8
	wisp.speed_max = 2.4
	wisp.gravity = Vector3(0.0, 0.6, 0.0)
	wisp.damping = 2.0
	FxKit.burst(parent, origin + (Vector3.ZERO if full else dir * reach * 0.65) + Vector3.UP * height, wisp)

	if lightning.a > 0.0:
		var basis := Basis(Vector3.UP, FxKit.yaw(facing))
		var half := deg_to_rad(arc) * 0.5
		var bolts := 4 if full else 3
		for i in bolts:
			var t0 := lerpf(-half, half, float(i) / bolts)
			var t1 := lerpf(-half, half, float(i + 1) / bolts)
			var r := reach * randf_range(0.76, 0.98)
			var a := origin + Vector3.UP * height + basis * Vector3(-sin(t0) * r, randf_range(-0.1, 0.12), -cos(t0) * r)
			var b := origin + Vector3.UP * height + basis * Vector3(-sin(t1) * r, randf_range(-0.1, 0.12), -cos(t1) * r)
			LightningArc.spawn(parent, a, b, lightning.lerp(Color.WHITE, 0.3), 0.16, 0.055, 0.18)
	return fx


func _process(delta: float) -> void:
	_age += delta
	var t := _age / _duration
	var rev := ease(clampf(t / SWEEP_SHARE, 0.0, 1.0), 0.4)
	var dis := clampf((t - SWEEP_SHARE) / (1.0 - SWEEP_SHARE), 0.0, 1.0)
	for mat in _materials:
		mat.set_shader_parameter("reveal", rev)
		mat.set_shader_parameter("dissolve", dis)
	if t >= 1.0:
		queue_free()
