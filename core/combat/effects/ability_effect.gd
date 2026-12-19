class_name AbilityEffect
extends Resource
## One thing an ability does: fire a bolt, blast an area, buff the caster...
## Abilities list several effects. Each kind of effect is a small subclass.


func apply(_ctx: AbilityContext) -> void:
	pass


## Why this effect can't go off right now ("" if it can), for example "no target in
## range". Asked before the ability is paid for, from physics processing.
func check(_ctx: AbilityContext) -> String:
	return ""
