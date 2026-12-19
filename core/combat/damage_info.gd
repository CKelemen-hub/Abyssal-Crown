class_name DamageInfo
extends RefCounted
## Everything one hit carries. Deal it with Hits.deal(target, info).

var amount: float = 0.0
var knockback: Vector3 = Vector3.ZERO
var source: Node = null
var is_critical: bool = false
## Extra damage if the target is marked (0.15 = +15%).
var bonus_vs_marked: float = 0.0
## False for hits that shouldn't charge the attacker's ultimate gauge (the ultimate's own hits).
var fills_gauge: bool = true


func _init(p_amount: float = 0.0, p_knockback: Vector3 = Vector3.ZERO, p_source: Node = null) -> void:
	amount = p_amount
	knockback = p_knockback
	source = p_source
