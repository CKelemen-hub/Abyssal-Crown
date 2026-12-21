class_name Ailments
extends RefCounted
## Buildup ailments for any fighter (player, enemy, boss): Chill, Bleed, Burn, Curse.
## Every hit adds BUILDUP (0..100) of an ailment. What the buildup does:
##
##  CHILL   slows movement and attack speed (up to CHILL_MAX_SLOW), more with more buildup.
##          At 100 you FREEZE in place for FREEZE_TIME, then thaw with a short immunity.
##  BLEED   a damage-taken multiplier by level: 1.0x, 1.2x, 1.4x, 1.8x, then at 100
##          HEMORRHAGE (2.0x) which also drains health every second until you die or
##          are cleansed. Hemorrhage never fades by itself.
##  BURN    damage over time, stepped up the same ladder as bleed (1.0, 1.2, 1.4, 1.8x,
##          then INFERNO 2.0x at 100, which never fades by itself). Cold items cleanse it.
##  CURSE   blocks healing a little more with every point; at 100 you are CURSED for
##          CURSE_TIME: no health regeneration, lifesteal or healing of any kind.
##
## Players can cleanse ailments with items. Ordinary enemies cannot (their `cleansable`
## is false). Bosses may carry an Ultimate Cleanse (see Enemy and BossData).
## All the numbers below are tuning knobs: change them here, in one place.

signal changed
signal frozen_changed(frozen: bool)
signal cursed_changed(cursed: bool)
## Kinds that were actually removed by cleanse().
signal cleansed(kinds: Array)

const CHILL := &"chill"
const BLEED := &"bleed"
const BURN := &"burn"
const CURSE := &"curse"
const ALL: Array[StringName] = [CHILL, BLEED, BURN, CURSE]

const MAX_BUILDUP := 100.0
## Buildup that starts each level 1..4 (level 0 is below the first).
const LEVEL_AT: Array[float] = [25.0, 50.0, 75.0, 100.0]
## Bleed damage-taken multiplier and burn damage multiplier per level 0..4.
const LADDER: Array[float] = [1.0, 1.2, 1.4, 1.8, 2.0]

## Seconds after the last hit before buildup starts to fade, and how fast (per second).
const DECAY_DELAY := 2.5
const DECAY_RATE := {&"chill": 14.0, &"bleed": 5.0, &"burn": 10.0, &"curse": 4.0}

const CHILL_MAX_SLOW := 0.6
const FREEZE_TIME := 2.5
const THAW_IMMUNITY := 4.0

## Hemorrhage: share of max health lost per second.
const HEMORRHAGE_DPS_FRACTION := 0.03
## Burn: flat damage per second plus a share of max health, times the ladder.
const BURN_DPS_FLAT := 4.0
const BURN_DPS_FRACTION := 0.01

const CURSE_TIME := 20.0
const CURSE_AFTER_IMMUNITY := 2.0
## At 99 buildup healing is cut by this much (the last step to 100 cuts all of it).
const CURSE_MAX_HEAL_PENALTY := 0.5

## False for ordinary enemies: their ailments cannot be removed by anything but
## a boss's own cleanse (cleanse(..., force = true)).
var cleansable := true
## 1.0 = takes full buildup. Bosses use less (0.5 = half). Freeze lasts shorter too.
var buildup_scale := 1.0

var _buildup := {}
var _since_hit := {}
var _immune := {}
var _frozen_left := 0.0
var _cursed_left := 0.0


func _init() -> void:
	for kind in ALL:
		_buildup[kind] = 0.0
		_since_hit[kind] = 0.0


# --- Building up -------------------------------------------------------------------

## Adds buildup. `resist` is the target's resistance share (0.3 = 30% less).
## Returns the buildup that actually went in (0 if immune or already maxed).
func add(kind: StringName, amount: float, resist: float = 0.0) -> float:
	if amount <= 0.0 or not _buildup.has(kind) or is_immune(kind):
		return 0.0
	if (kind == CHILL and is_frozen()) or (kind == CURSE and is_cursed()):
		return 0.0
	var gained := amount * (1.0 - clampf(resist, 0.0, Stat.MAX_RESIST)) * buildup_scale
	var before: float = _buildup[kind]
	_buildup[kind] = minf(before + gained, MAX_BUILDUP)
	_since_hit[kind] = 0.0
	if kind == CHILL and _buildup[kind] >= MAX_BUILDUP:
		_frozen_left = FREEZE_TIME * minf(buildup_scale, 1.0)
		frozen_changed.emit(true)
	elif kind == CURSE and _buildup[kind] >= MAX_BUILDUP:
		_cursed_left = CURSE_TIME
		cursed_changed.emit(true)
	changed.emit()
	return _buildup[kind] - before


func tick(delta: float) -> void:
	var dirty := false
	for kind in _immune.keys():
		_immune[kind] -= delta
		if _immune[kind] <= 0.0:
			_immune.erase(kind)
	if _frozen_left > 0.0:
		_frozen_left -= delta
		if _frozen_left <= 0.0:
			_frozen_left = 0.0
			_buildup[CHILL] = 0.0
			_immune[CHILL] = THAW_IMMUNITY
			frozen_changed.emit(false)
			dirty = true
	if _cursed_left > 0.0:
		_cursed_left -= delta
		if _cursed_left <= 0.0:
			_cursed_left = 0.0
			_buildup[CURSE] = 0.0
			_immune[CURSE] = CURSE_AFTER_IMMUNITY
			cursed_changed.emit(false)
			dirty = true
	for kind in ALL:
		if _buildup[kind] <= 0.0 or _is_locked(kind):
			continue
		_since_hit[kind] += delta
		if _since_hit[kind] > DECAY_DELAY:
			_buildup[kind] = maxf(_buildup[kind] - float(DECAY_RATE[kind]) * delta, 0.0)
			dirty = true
	if dirty:
		changed.emit()


## At full buildup these never fade: freeze and curse run their timers, hemorrhage
## and inferno last until cleansed.
func _is_locked(kind: StringName) -> bool:
	return _buildup[kind] >= MAX_BUILDUP


# --- Reading the state ---------------------------------------------------------------

func buildup(kind: StringName) -> float:
	return _buildup.get(kind, 0.0)


## 0 (below 25) up to 4 (full buildup).
func level(kind: StringName) -> int:
	var amount := buildup(kind)
	var lv := 0
	for threshold in LEVEL_AT:
		if amount >= threshold:
			lv += 1
	return lv


func is_active(kind: StringName) -> bool:
	return buildup(kind) > 0.0


func is_frozen() -> bool:
	return _frozen_left > 0.0


func is_cursed() -> bool:
	return _cursed_left > 0.0


func is_immune(kind: StringName) -> bool:
	return _immune.has(kind)


## True while bleed or burn is at full buildup (Hemorrhage / Inferno).
func is_terminal(kind: StringName) -> bool:
	return (kind == BLEED or kind == BURN) and buildup(kind) >= MAX_BUILDUP


## Multiply every non-ailment hit this fighter takes by this (bleed).
func damage_taken_multiplier() -> float:
	if buildup(BLEED) <= 0.0:
		return 1.0
	return LADDER[level(BLEED)]


## 1.0 free, down to 0.4 at 99 chill, 0.0 frozen. For movement and attack speed.
func speed_multiplier() -> float:
	if is_frozen():
		return 0.0
	return 1.0 - CHILL_MAX_SLOW * clampf(buildup(CHILL) / MAX_BUILDUP, 0.0, 1.0)


## 1.0 free, falling with curse buildup, 0.0 while cursed. For all healing.
func heal_multiplier() -> float:
	if is_cursed():
		return 0.0
	return 1.0 - CURSE_MAX_HEAL_PENALTY * clampf(buildup(CURSE) / MAX_BUILDUP, 0.0, 1.0)


## Health lost per second right now from burn and hemorrhage (for a given max health).
func damage_per_second(max_health: float) -> float:
	var total := 0.0
	if buildup(BURN) > 0.0:
		total += (BURN_DPS_FLAT + BURN_DPS_FRACTION * max_health) * LADDER[level(BURN)]
	if is_terminal(BLEED):
		total += HEMORRHAGE_DPS_FRACTION * max_health
	return total


## Rough danger score for bosses deciding to cleanse: each ailment counts up to 1.
func severity() -> float:
	var total := 0.0
	for kind in ALL:
		total += buildup(kind) / MAX_BUILDUP
	return total + (1.0 if is_frozen() else 0.0) + (1.0 if is_cursed() else 0.0)


func any_active() -> bool:
	for kind in ALL:
		if is_active(kind):
			return true
	return false


# --- Removing -----------------------------------------------------------------------

## Removes the given kinds (default: all). Does nothing and returns [] when this
## fighter is not `cleansable`, unless `force` (a boss cleansing itself).
## Returns the kinds that really had something to remove.
func cleanse(kinds: Array = [], force: bool = false) -> Array:
	if not cleansable and not force:
		return []
	var targets: Array = kinds if not kinds.is_empty() else ALL
	var removed := []
	for kind in targets:
		if not _buildup.has(kind):
			continue
		var had: bool = _buildup[kind] > 0.0 or (kind == CHILL and is_frozen()) or (kind == CURSE and is_cursed())
		_buildup[kind] = 0.0
		_since_hit[kind] = 0.0
		if kind == CHILL and is_frozen():
			_frozen_left = 0.0
			frozen_changed.emit(false)
		if kind == CURSE and is_cursed():
			_cursed_left = 0.0
			cursed_changed.emit(false)
		if had:
			removed.append(kind)
	if not removed.is_empty():
		cleansed.emit(removed)
		changed.emit()
	return removed


## Blocks new buildup of `kind` for a while (an elixir's protection).
func grant_immunity(kind: StringName, seconds: float) -> void:
	if _buildup.has(kind) and seconds > 0.0:
		_immune[kind] = maxf(float(_immune.get(kind, 0.0)), seconds)
		changed.emit()


## Plain data for the HUD: one entry per ailment that is on the fighter.
func snapshot() -> Array:
	var list := []
	for kind in ALL:
		if is_active(kind):
			list.append({"kind": kind, "buildup": buildup(kind), "level": level(kind),
				"terminal": is_terminal(kind), "frozen": kind == CHILL and is_frozen(),
				"cursed": kind == CURSE and is_cursed()})
	return list
