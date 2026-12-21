class_name Inventory
extends Node
## What a fighter carries and wears. Add as a child node named "Inventory" next to
## a StatSheet named "Stats". Worn equipment feeds the StatSheet; consumables act
## on the owner's Health, Mana and ailments. No UI in here: the HUD listens to the
## signals and calls equip() / use().
##
## The owner (parent) may have these properties, which consumables fill:
## `mana`, `charges` (Wind Charge) and `blood`, all Mana nodes.

signal bag_changed
signal equipment_changed
signal item_used(item: ItemData)
## Why a use() was refused (for a HUD toast).
signal use_refused(item: ItemData, reason: String)

## item id -> count (consumables stack; equipment is count 1 each).
var _bag := {}
var _equipped: Array[ItemData] = []


static func of(node: Object) -> Inventory:
	if node == null or not is_instance_valid(node) or not node is Node:
		return null
	return (node as Node).get_node_or_null("Inventory") as Inventory


# --- Bag ------------------------------------------------------------------------------

func add_item(id: StringName, count: int = 1) -> bool:
	if ItemLibrary.find(id) == null or count <= 0:
		return false
	var item := ItemLibrary.find(id)
	if item.is_equipment() and (_bag.has(id) or is_equipped(id)):
		return false
	_bag[id] = (_bag.get(id, 0) + count) if item.is_consumable() else 1
	bag_changed.emit()
	return true


func count_of(id: StringName) -> int:
	return int(_bag.get(id, 0))


## Everything in the bag as [ItemData, count] pairs.
func bag_items() -> Array:
	var list := []
	for id in _bag:
		list.append([ItemLibrary.find(id), _bag[id]])
	return list


# --- Equipment ------------------------------------------------------------------------

func equipped() -> Array[ItemData]:
	return _equipped


func is_equipped(id: StringName) -> bool:
	for item in _equipped:
		if item.id == id:
			return true
	return false


func _count_in_slot(slot: ItemData.Slot) -> int:
	var total := 0
	for item in _equipped:
		if item.slot == slot:
			total += 1
	return total


## Wears an item from the bag. A full slot swaps out its oldest item back into the bag.
func equip(id: StringName) -> bool:
	var item := ItemLibrary.find(id)
	if item == null or not item.is_equipment() or not _bag.has(id):
		return false
	var capacity: int = ItemData.SLOT_CAPACITY[item.slot]
	if _count_in_slot(item.slot) >= capacity:
		for worn in _equipped:
			if worn.slot == item.slot:
				_remove_worn(worn)
				_bag[worn.id] = 1
				break
	_bag.erase(id)
	_equipped.append(item)
	_sync_stats()
	bag_changed.emit()
	equipment_changed.emit()
	return true


func unequip(id: StringName) -> bool:
	for worn in _equipped:
		if worn.id == id:
			_remove_worn(worn)
			_bag[id] = 1
			_sync_stats()
			bag_changed.emit()
			equipment_changed.emit()
			return true
	return false


func _remove_worn(item: ItemData) -> void:
	_equipped.erase(item)
	var stats := StatSheet.of(get_parent())
	if stats:
		stats.remove_source(_source_id(item))


static func _source_id(item: ItemData) -> StringName:
	return StringName("item:" + String(item.id))


func _sync_stats() -> void:
	var stats := StatSheet.of(get_parent())
	if stats == null:
		return
	for item in _equipped:
		stats.add_source(_source_id(item), item.modifiers)


# --- Using consumables ----------------------------------------------------------------------

## "" if the item can be used now, otherwise why not.
func can_use(id: StringName) -> String:
	var item := ItemLibrary.find(id)
	if item == null or not item.is_consumable():
		return "Not a consumable"
	if count_of(id) <= 0:
		return "None left"
	var status := StatusEffects.of(get_parent())
	if item.only_heals() and status and status.ailments.is_cursed():
		return "Cursed: healing is blocked"
	return ""


## Drinks one. Returns false (and says why through use_refused) if it can't be used.
func use(id: StringName) -> bool:
	var reason := can_use(id)
	var item := ItemLibrary.find(id)
	if not reason.is_empty():
		use_refused.emit(item, reason)
		return false
	var body := get_parent()
	_bag[id] = count_of(id) - 1
	if _bag[id] <= 0:
		_bag.erase(id)
	var status := StatusEffects.of(body)
	# Cleanse first, so a curse-breaking potion that also heals can heal.
	if status:
		if item.ultimate_cleanse:
			status.ultimate_cleanse()
		elif not item.cleanse.is_empty():
			status.cleanse(item.cleanse)
		for kind in item.immunity:
			status.ailments.grant_immunity(kind, float(item.immunity[kind]))
	var health := Health.of(body)
	if health:
		if item.heal_fraction > 0.0:
			health.heal(health.max_health * item.heal_fraction)
		if item.heal_amount > 0.0:
			health.heal(item.heal_amount)
	_gain(body.get(&"mana"), item.mana_amount)
	_gain(body.get(&"charges"), item.wind_amount)
	_gain(body.get(&"blood"), item.blood_amount)
	var stats := StatSheet.of(body)
	if stats and item.buff_seconds > 0.0 and not item.modifiers.is_empty():
		stats.add_source(StringName("potion:" + String(item.id)), item.modifiers, item.buff_seconds)
	bag_changed.emit()
	item_used.emit(item)
	return true


func _gain(pool: Variant, amount: float) -> void:
	if amount > 0.0 and pool is Mana:
		(pool as Mana).gain(amount)


# --- Saving ---------------------------------------------------------------------------------

## Plain data (ids and counts) so a run or a save file can keep it.
func export_data() -> Dictionary:
	var worn := []
	for item in _equipped:
		worn.append(String(item.id))
	var bag := {}
	for id in _bag:
		bag[String(id)] = _bag[id]
	return {"equipped": worn, "bag": bag}


func import_data(data: Dictionary) -> void:
	for item in _equipped.duplicate():
		_remove_worn(item)
	_bag.clear()
	for id in data.get("bag", {}):
		add_item(StringName(id), int(data["bag"][id]))
	for id in data.get("equipped", []):
		add_item(StringName(id))
		equip(StringName(id))
	bag_changed.emit()
	equipment_changed.emit()
