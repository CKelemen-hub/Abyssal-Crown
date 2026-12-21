class_name StatModifier
extends Resource
## One change to one stat, as data. Items, potions and skill tree nodes are lists of these.
## final = (base + all ADD values) * (1 + all PERCENT values)

enum Op { ADD, PERCENT }

@export var stat: StringName = &""
@export var op: Op = Op.ADD
## ADD: flat amount. PERCENT: 0.15 = +15%, -0.2 = -20%.
@export var value: float = 0.0


static func make(p_stat: StringName, p_op: Op, p_value: float) -> StatModifier:
	var m := StatModifier.new()
	m.stat = p_stat
	m.op = p_op
	m.value = p_value
	return m


static func add(p_stat: StringName, p_value: float) -> StatModifier:
	return make(p_stat, Op.ADD, p_value)


static func percent(p_stat: StringName, p_value: float) -> StatModifier:
	return make(p_stat, Op.PERCENT, p_value)


## "+50 Max Health", "+15% Attack Speed": for tooltips.
func describe() -> String:
	var sign_text := "+" if value >= 0.0 else "-"
	var amount := absf(value)
	var is_share := String(stat).ends_with("_resist") or stat == Stat.LIFESTEAL
	if op == Op.PERCENT or is_share:
		return "%s%d%% %s" % [sign_text, roundi(amount * 100.0), Stat.label(stat)]
	return "%s%s %s" % [sign_text, str(snappedf(amount, 0.01)), Stat.label(stat)]
