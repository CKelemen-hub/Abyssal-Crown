class_name ItemData
extends Resource
## An item described as data. Equipment gives stats while worn (modifiers).
## Consumables do something once (heal, refill, cleanse, a timed buff).
## New items are new entries in ItemLibrary, or new .tres files.

enum Slot { AMULET, RING, BRACER, BOOTS, CONSUMABLE }
enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

## How many of each equipment slot can be worn at once.
const SLOT_CAPACITY := {Slot.AMULET: 1, Slot.RING: 2, Slot.BRACER: 1, Slot.BOOTS: 1}
const RARITY_NAMES := ["Common", "Uncommon", "Rare", "Epic", "Legendary"]
const SLOT_NAMES := ["Amulet", "Ring", "Bracer", "Boots", "Consumable"]

@export var id: StringName = &""
@export var display_name: String = "Item"
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var slot: Slot = Slot.RING
@export var rarity: Rarity = Rarity.COMMON

@export_group("Equipment")
## Stat changes while worn (or, for a consumable with buff_seconds, while the buff lasts).
@export var modifiers: Array[StatModifier] = []

@export_group("Consumable")
@export var heal_amount: float = 0.0
## Share of max health healed (0.35 = 35%).
@export_range(0.0, 1.0) var heal_fraction: float = 0.0
@export var mana_amount: float = 0.0
## Wind Charge stacks (Susanoo).
@export var wind_amount: float = 0.0
## Blood meter (Veyrath).
@export var blood_amount: float = 0.0
## Ailment kinds removed (Ailments.CHILL, BLEED, BURN, CURSE).
@export var cleanse: Array[StringName] = []
## Removes every ailment, even Hemorrhage and Inferno, then blocks new buildup briefly.
@export var ultimate_cleanse: bool = false
## Blocks new buildup of a kind for some seconds after use: {&"burn": 10.0}.
@export var immunity: Dictionary = {}
## Seconds the `modifiers` of a consumable last (0 = they do not apply).
@export var buff_seconds: float = 0.0


func is_equipment() -> bool:
	return slot != Slot.CONSUMABLE


func is_consumable() -> bool:
	return slot == Slot.CONSUMABLE


## True if the item's only use is restoring health (a curse makes it useless).
func only_heals() -> bool:
	return is_consumable() and (heal_amount > 0.0 or heal_fraction > 0.0) \
		and cleanse.is_empty() and not ultimate_cleanse and mana_amount <= 0.0 \
		and wind_amount <= 0.0 and blood_amount <= 0.0 and buff_seconds <= 0.0


func rarity_name() -> String:
	return RARITY_NAMES[rarity]


## One line per effect, for tooltips.
func effect_lines() -> Array[String]:
	var lines: Array[String] = []
	for m in modifiers:
		if m:
			lines.append(m.describe())
	if heal_fraction > 0.0:
		lines.append("Heals %d%% of max health" % roundi(heal_fraction * 100.0))
	if heal_amount > 0.0:
		lines.append("Heals %d health" % roundi(heal_amount))
	if mana_amount > 0.0:
		lines.append("Restores %d mana" % roundi(mana_amount))
	if wind_amount > 0.0:
		lines.append("Gives %d Wind Charge" % roundi(wind_amount))
	if blood_amount > 0.0:
		lines.append("Gives %d Blood" % roundi(blood_amount))
	if ultimate_cleanse:
		lines.append("Cleanses every ailment, even Hemorrhage and Inferno")
	for kind in cleanse:
		lines.append("Cleanses %s" % String(kind).capitalize())
	for kind in immunity:
		lines.append("Immune to %s for %ds" % [String(kind).capitalize(), roundi(float(immunity[kind]))])
	if buff_seconds > 0.0:
		lines.append("Lasts %d s" % roundi(buff_seconds))
	return lines
