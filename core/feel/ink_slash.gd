class_name InkSlash
extends Node3D
## A slash drawn as a dark ink ribbon with one crisp glowing edge: it sweeps
## out head-first, then burns away from the tail, throwing sparks off its edge.
## InkSlash.spawn(parent, origin, facing, reach, arc_degrees, ink, edge)

const SHADER := preload("res://core/feel/shaders/ink_ribbon.gdshader")
## Share of the duration spent sweeping out; the rest burns away.
const SWEEP_SHARE := 0.28

var _material: ShaderMaterial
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
	fx._material = FxKit.shader_material(SHADER, {
		"ink_color": ink,
		"edge_color": edge,
		"core_color": core,
		"edge_energy": 3.2,
		"taper": 0.85 if full else 1.0,
		"reveal": 0.0,
		"seed": randf() * 10.0,
		"noise_scale": 4.0 + arc / 60.0,
	})
	parent.add_child(fx)
	fx.global_position = origin + Vector3.UP * height
	fx.rotation.y = FxKit.yaw(facing)
	if mirror:
		fx.scale.x = -1.0
	var segments := clampi(int(arc / 6.0), 12, 60)
	FxKit.mesh_node(fx, FxKit.arc_band(reach * 0.42, reach, arc, segments), fx._material)

	if sparks.a > 0.0:
		var s := FxKit.Burst.new()
		s.amount = 14
		s.lifetime = 0.4
		s.color = FxKit.hdr(sparks, 3.0)
		s.end_color = Color(sparks.r, sparks.g, sparks.b, 0.0)
		s.size = 0.07
		s.speed_min = 2.5
		s.speed_max = 6.0
		s.damping = 4.0
		s.gravity = Vector3(0.0, -6.0, 0.0)
		var dir := FxKit.flat(facing)
		if full:
			s.shape = 1
			s.radius = reach * 0.9
			s.spread = 180.0
			FxKit.burst(parent, origin + Vector3.UP * height, s)
		else:
			s.radius = reach * 0.3
			s.direction = dir
			s.spread = minf(arc * 0.5, 90.0)
			FxKit.burst(parent, origin + dir * reach * 0.8 + Vector3.UP * height, s)
	if lightning.a > 0.0:
		var basis := Basis(Vector3.UP, FxKit.yaw(facing))
		var half := deg_to_rad(arc) * 0.5
		var bolts := 3 if full else 2
		for i in bolts:
			var t0 := lerpf(-half, half, float(i) / bolts)
			var t1 := lerpf(-half, half, float(i + 1) / bolts)
			var r := reach * randf_range(0.76, 0.96)
			var a := origin + Vector3.UP * height + basis * Vector3(-sin(t0) * r, randf_range(-0.1, 0.1), -cos(t0) * r)
			var b := origin + Vector3.UP * height + basis * Vector3(-sin(t1) * r, randf_range(-0.1, 0.1), -cos(t1) * r)
			LightningArc.spawn(parent, a, b, lightning.lerp(Color.WHITE, 0.3), 0.16, 0.055, 0.18)
	return fx


func _process(delta: float) -> void:
	_age += delta
	var t := _age / _duration
	_material.set_shader_parameter("reveal", ease(clampf(t / SWEEP_SHARE, 0.0, 1.0), 0.4))
	_material.set_shader_parameter("dissolve", clampf((t - SWEEP_SHARE) / (1.0 - SWEEP_SHARE), 0.0, 1.0))
	if t >= 1.0:
		queue_free()
