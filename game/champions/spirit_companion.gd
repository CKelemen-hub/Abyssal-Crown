class_name SpiritCompanion
extends Node3D
## The storm champion's floating spirit. Drifts after a point behind his left
## shoulder with smooth, slightly lagging motion, glows brighter as Wind Charge
## builds, and flares when she feeds wind into his strikes. She can brace right
## behind him (brace) or sink into him (merge) until settle() sends her back.

## Where she floats normally, in the anchor's own space: behind (+Z), left (-X), above.
const REST_OFFSET := Vector3(-0.85, 1.85, 0.75)
## Bracing: straight behind him, close.
const BRACE_OFFSET := Vector3(0.0, 1.6, 0.85)
## Merged: inside his chest.
const MERGE_OFFSET := Vector3(0.0, 1.1, 0.0)
## Assisting palm-to-palm Wind Sphere formation beside Susanoo's right hand.
const PALM_ASSIST_OFFSET := Vector3(0.78, 1.28, -0.62)
const REST_FOLLOW_SPEED := 5.0

## The body she follows. Its forward is -Z.
var anchor: Node3D
## Where she floats, in the anchor's own space.
var offset := REST_OFFSET
var follow_speed := REST_FOLLOW_SPEED

var _time := 0.0
var _power := 0.0
var _flare := 0.0
var _bracing := false
var _merged := false
var _hold_world_left := 0.0
var _visual: Node3D
var _robe_material: StandardMaterial3D
var _glow_material: StandardMaterial3D
var _ribbons: Array[Node3D] = []
var _light: OmniLight3D

const ROBE := Color(0.25, 0.65, 0.95)
const SKIN := Color(0.85, 0.95, 1.0)
const HAIR := Color(0.9, 0.95, 1.0)
const MODEL_PATH := "res://assets/characters/storm/spirit040.glb"


func _ready() -> void:
	top_level = true
	_visual = Node3D.new()
	add_child(_visual)

	if ResourceLoader.exists(MODEL_PATH):
		var scene: PackedScene = load(MODEL_PATH)
		if scene != null:
			var inst := scene.instantiate()
			if inst is Node3D:
				var m := inst as Node3D
				m.rotation_degrees.y = 180.0
				m.scale = Vector3.ONE * 0.85
				m.position.y = -1.01
				_visual.add_child(m)
				var anim := ChampionBody._find_animation_player(m)
				if anim != null and anim.has_animation("idle"):
					anim.play("idle")
	if _visual.get_child_count() == 0:
		_build_placeholder()

	_light = OmniLight3D.new()
	_light.light_color = Color(0.4, 0.85, 1.0)
	_light.light_energy = 0.8
	_light.omni_range = 3.0
	add_child(_light)

	if anchor:
		global_position = anchor.global_transform * offset


func _build_placeholder() -> void:
	# Flowing robe, narrow at the top and fading at the hem.
	var robe := CylinderMesh.new()
	robe.top_radius = 0.11
	robe.bottom_radius = 0.32
	robe.height = 0.85
	_robe_material = Glow.material(ROBE, 0.9, 0.55)
	_part(robe, _robe_material, Vector3(0.0, -0.1, 0.0))

	var head := SphereMesh.new()
	head.radius = 0.12
	head.height = 0.24
	_glow_material = Glow.material(SKIN, 1.4, 0.9)
	_part(head, _glow_material, Vector3(0.0, 0.45, 0.0))

	# Long hair falling behind her.
	var hair := CapsuleMesh.new()
	hair.radius = 0.1
	hair.height = 0.7
	var hair_part := _part(hair, Glow.material(HAIR, 1.1, 0.7), Vector3(0.0, 0.25, 0.1))
	hair_part.rotation.x = deg_to_rad(12.0)

	# Two silk ribbons that sway behind her.
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.18, 0.2, 0.05)
		_visual.add_child(pivot)
		var ribbon := BoxMesh.new()
		ribbon.size = Vector3(0.05, 0.9, 0.01)
		var strip := MeshInstance3D.new()
		strip.mesh = ribbon
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.material_override = Glow.material(Color(0.35, 0.9, 1.0), 1.5, 0.75)
		strip.position = Vector3(0.0, -0.45, 0.0)
		pivot.add_child(strip)
		_ribbons.append(pivot)


func _process(delta: float) -> void:
	_time += delta
	_flare = maxf(_flare - delta * 3.0, 0.8 if _bracing else 0.0)
	var visual_size := 0.35 if _merged else 1.0
	_visual.scale = _visual.scale.lerp(Vector3.ONE * visual_size, 1.0 - exp(-12.0 * delta))
	if _hold_world_left > 0.0:
		_hold_world_left = maxf(_hold_world_left - delta, 0.0)
	elif anchor and is_instance_valid(anchor):
		var bob := Vector3(0.0, sin(_time * 1.6) * 0.08, 0.0)
		var target := anchor.global_transform * offset + bob
		global_position = global_position.lerp(target, 1.0 - exp(-follow_speed * delta))
		rotation.y = lerp_angle(rotation.y, anchor.global_rotation.y, 1.0 - exp(-4.0 * delta))
	for i in _ribbons.size():
		_ribbons[i].rotation.x = deg_to_rad(25.0 + sin(_time * 2.5 + i * 1.3) * 15.0)
		_ribbons[i].rotation.z = deg_to_rad(sin(_time * 1.9 + i) * 10.0) * (1.0 if i == 0 else -1.0)
	var brightness := 1.0 + _power * 0.8 + _flare * 1.5
	if _robe_material != null:
		_robe_material.albedo_color = Color(ROBE.r * 0.9 * brightness, ROBE.g * 0.9 * brightness, ROBE.b * 0.9 * brightness, 0.55)
	_light.light_energy = 0.14 + _power * 0.32 + _flare * 0.67


## 0 to 1: how full Wind Charge is.
func set_power(amount: float) -> void:
	_power = clampf(amount, 0.0, 1.0)


## A bright pulse, as she feeds wind into a strike.
func flare() -> void:
	_flare = 1.0


## Moves right behind him and keeps glowing (Dragon's Roar Beam).
func brace() -> void:
	settle()
	_bracing = true
	_flare = 1.0
	offset = BRACE_OFFSET
	follow_speed = 12.0


## Sinks into his chest and shrinks (Twin Dragon Ascension).
func merge() -> void:
	settle()
	_merged = true
	_flare = 1.0
	offset = MERGE_OFFSET
	follow_speed = 14.0


## Moves right beside Susanoo's extended right palm to co-form the Phantom Wind Sphere.
func assist_palm() -> void:
	settle()
	_bracing = true
	_flare = 1.0
	offset = PALM_ASSIST_OFFSET
	follow_speed = 14.0


## Holds at her current world spot during Susanoo's forward blink-jump (she stays present
## at the launch point with follow-through rather than disappearing or merging).
func hold_launch_spot(seconds: float = 0.75) -> void:
	_hold_world_left = maxf(seconds, 0.1)
	_bracing = false
	_flare = 0.85
	offset = REST_OFFSET
	follow_speed = REST_FOLLOW_SPEED


## Back to her usual place behind his shoulder.
func settle() -> void:
	_bracing = false
	_merged = false
	offset = REST_OFFSET
	follow_speed = REST_FOLLOW_SPEED


func _part(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = pos
	_visual.add_child(part)
	return part
