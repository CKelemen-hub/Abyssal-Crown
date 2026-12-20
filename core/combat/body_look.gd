class_name BodyLook
extends RefCounted
## How a body is drawn: its model (or a grey-box shape) and size. Lets one effect
## copy another body's look, for example a shade raised from a fallen enemy
## (FallenLog, SummonEffect). Bodies that want to be copied exactly expose a
## `body_look: BodyLook` property (Enemy does); anything else is read from its
## collision capsule.

const DEFAULT_HEIGHT := 1.8
const DEFAULT_RADIUS := 0.4

## Model scene (.glb / .tscn). Null means a grey-box stand-in is built instead.
var model_scene: PackedScene
var model_yaw_degrees: float = 180.0
var model_scale: float = 1.0
## Standing height and body radius before model_scale.
var height: float = DEFAULT_HEIGHT
var radius: float = DEFAULT_RADIUS
## Grey-box only: a four-legged shape instead of an upright one.
var quadruped: bool = false


func scaled_height() -> float:
	return height * model_scale


func scaled_radius() -> float:
	return radius * model_scale


## The look of `body`: its own `body_look` if it has one, otherwise an upright
## grey-box the size of its first capsule collision shape.
static func from_body(body: Node) -> BodyLook:
	if body == null or not is_instance_valid(body):
		return BodyLook.new()
	var given: Variant = body.get(&"body_look")
	if given is BodyLook:
		return given as BodyLook
	var look := BodyLook.new()
	for child in body.get_children():
		var shape := child as CollisionShape3D
		if shape and shape.shape is CapsuleShape3D:
			var capsule := shape.shape as CapsuleShape3D
			look.height = capsule.height
			look.radius = capsule.radius
			break
	return look
