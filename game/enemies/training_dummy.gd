class_name TrainingDummy
extends CharacterBody3D
## A practice target. Flinches and shows damage numbers when hit, breaks at 0 HP,
## then rebuilds itself after a short delay.

signal broken

@export var max_health: float = 60.0
@export var respawn_delay: float = 2.0

var health: Health
var status: StatusEffects
var _home := Vector3.ZERO
var _knockback := Vector3.ZERO
var _visual: Node3D
var _material: ShaderMaterial
var _flash_tween: Tween
var _squash_tween: Tween


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = PhysicsLayers.ENEMY
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.PLAYER
	_home = global_position
	health = Health.new()
	health.name = "Health"
	health.max_health = max_health
	add_child(health)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	status = StatusEffects.new()
	status.name = "Status"
	add_child(status)
	_build_body()


func _physics_process(delta: float) -> void:
	_knockback = _knockback.move_toward(Vector3.ZERO, Hits.KNOCKBACK_DECEL * delta)
	var to_home := _home - global_position
	to_home.y = 0.0
	velocity = _knockback + to_home * 4.0
	velocity.y = 0.0
	move_and_slide()


func _on_damaged(info: DamageInfo) -> void:
	_knockback = info.knockback
	var big := info.amount >= 20.0
	var color := Color(1.0, 0.85, 0.4) if big else Color.WHITE
	DamageNumber.spawn(get_parent(), global_position + Vector3.UP * 2.3, info.amount, color, big)
	_flash()
	_squash(Vector3(1.2, 0.8, 1.2))


func _on_died(_info: DamageInfo) -> void:
	collision_layer = 0
	status.clear_mark()
	broken.emit()
	if _squash_tween:
		_squash_tween.kill()
	_squash_tween = create_tween()
	_squash_tween.tween_property(_visual, "scale", Vector3(1.4, 0.05, 1.4), 0.15).set_ease(Tween.EASE_IN)
	_squash_tween.tween_callback(_visual.hide)
	await get_tree().create_timer(respawn_delay).timeout
	if not is_inside_tree():
		return
	health.revive()
	global_position = _home
	_knockback = Vector3.ZERO
	collision_layer = PhysicsLayers.ENEMY
	_visual.show()
	_visual.scale = Vector3(0.01, 0.01, 0.01)
	_squash_tween = create_tween()
	_squash_tween.tween_property(_visual, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _flash() -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	# Kept below bloom blowout so dark ink slashes and cyan claw trails stay crisp on impact (VX-B1).
	_flash_tween.tween_method(func(energy: float) -> void: _material.set_shader_parameter("emission_energy", energy), 1.1, 0.0, 0.11)


func _squash(amount: Vector3) -> void:
	if _squash_tween:
		_squash_tween.kill()
	_visual.scale = amount
	_squash_tween = create_tween()
	_squash_tween.tween_property(_visual, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 2.0
	shape.shape = capsule
	shape.position.y = 1.0
	add_child(shape)

	# Same toon look as the champions. The emission flashes white when hit.
	_material = Toon.glowing(Color(0.42, 0.33, 0.24), Color.WHITE, 0.0, Color(1.0, 0.75, 0.5))
	_material.set_shader_parameter("rim_strength", 0.35)

	# The visual's origin sits on the floor, so squashing it flattens toward the ground.
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)

	var base := CylinderMesh.new()
	base.top_radius = 0.4
	base.bottom_radius = 0.45
	base.height = 0.1
	_add_part(base, 0.05)

	var post := CylinderMesh.new()
	post.top_radius = 0.07
	post.bottom_radius = 0.07
	post.height = 1.0
	_add_part(post, 0.5)

	var torso := CylinderMesh.new()
	torso.top_radius = 0.32
	torso.bottom_radius = 0.36
	torso.height = 0.9
	_add_part(torso, 1.25)

	var head := SphereMesh.new()
	head.radius = 0.25
	head.height = 0.5
	_add_part(head, 1.95)


func _add_part(mesh: Mesh, height: float) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position.y = height
	part.material_override = _material
	_visual.add_child(part)
