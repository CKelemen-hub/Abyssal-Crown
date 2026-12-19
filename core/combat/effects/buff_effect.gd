class_name BuffEffect
extends AbilityEffect
## Powers up the caster for a while (attack speed, lifesteal).

@export var buff_name: String = "Buff"
@export var duration: float = 5.0
## 0.35 = attacks 35% faster.
@export var attack_speed_bonus: float = 0.0
## 0.15 = heal for 15% of the damage you deal.
@export var lifesteal: float = 0.0


func apply(ctx: AbilityContext) -> void:
	var status := StatusEffects.of(ctx.caster)
	if status:
		status.add_buff(StringName(buff_name), duration, attack_speed_bonus, lifesteal, ctx.color)
