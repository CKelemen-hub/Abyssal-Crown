class_name Stat
## Names of every stat an item, potion or skill tree node can change.
## A StatSheet turns (base value + modifiers) into the final number.
##
## Kinds of stat, so you know what a modifier means:
## - POOLS and RATES start from the champion's own number (max health, regen...):
##   use ADD for "+50 max health", PERCENT for "+10% max health".
## - MULTIPLIERS start from 1.0 (attack speed, damage, move speed, costs, gains):
##   use PERCENT for "+15% attack speed" or "-20% mana cost" (value -0.20).
## - RESISTANCES start from 0.0 and are a share (0.3 = 30% less buildup), capped at 0.9.

# --- Pools: health, mana, wind (Susanoo's charges), blood (Veyrath's meter) ---------
const MAX_HEALTH := &"max_health"
const MAX_MANA := &"max_mana"
const MAX_WIND := &"max_wind"
const MAX_BLOOD := &"max_blood"

# --- Rates: refilling over time -------------------------------------------------------
## Health per second. Cursed targets get none.
const HEALTH_REGEN := &"health_regen"
const MANA_REGEN := &"mana_regen"

# --- Multipliers (base 1.0) -------------------------------------------------------------
const ATTACK_SPEED := &"attack_speed"
const MOVE_SPEED := &"move_speed"
const DAMAGE := &"damage"
## How much Wind Charge / Blood a hit or kill gives.
const WIND_GAIN := &"wind_gain"
const BLOOD_GAIN := &"blood_gain"
## Resource usage: how much abilities cost (0.8 = 20% cheaper).
const MANA_COST := &"mana_cost"
const HEALTH_COST := &"health_cost"
## How strongly your hits build up ailments on enemies.
const BUILDUP_POWER := &"buildup_power"

# --- Share of damage dealt that comes back as health (base 0.0) -----------------------
const LIFESTEAL := &"lifesteal"

# --- Ailment resistances (base 0.0, a share, capped at 0.9) ------------------------------
const CHILL_RESIST := &"chill_resist"
const BLEED_RESIST := &"bleed_resist"
const BURN_RESIST := &"burn_resist"
const CURSE_RESIST := &"curse_resist"

const ALL: Array[StringName] = [
	MAX_HEALTH, MAX_MANA, MAX_WIND, MAX_BLOOD, HEALTH_REGEN, MANA_REGEN,
	ATTACK_SPEED, MOVE_SPEED, DAMAGE, WIND_GAIN, BLOOD_GAIN, MANA_COST, HEALTH_COST,
	BUILDUP_POWER, LIFESTEAL, CHILL_RESIST, BLEED_RESIST, BURN_RESIST, CURSE_RESIST,
]

const MAX_RESIST := 0.9


## The resistance stat that guards against an ailment kind (Ailments.CHILL...).
static func resist_for(kind: StringName) -> StringName:
	return StringName(String(kind) + "_resist")


## Short readable name for tooltips and the stat list.
static func label(stat: StringName) -> String:
	return String(stat).replace("_", " ").capitalize()
