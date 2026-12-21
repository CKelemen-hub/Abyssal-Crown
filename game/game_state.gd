extends Node
## Remembers choices between scenes, such as which champion is being played
## and Veyrath's absorbed T2 Epic / Boss trophy roster.
## Autoload: reach it from anywhere as GameState.

signal trophies_changed
## Fired once when a region portal starts moving the player to the next region
## (GP-01). Plain data only, so a cinematic hook (CS-03) can listen across the
## scene change. Gameplay never waits on a listener.
signal region_transition_started(source: StringName, destination: StringName, champion_id: StringName)

const CHAMPIONS: Array[ChampionData] = [
	preload("res://game/champions/shadow/shadow.tres"),
	preload("res://game/champions/storm/storm.tres"),
]

var champion: ChampionData = CHAMPIONS[0]

## Absorbed T2 Epic monsters & Bosses kept across rooms for Veyrath's Blood Summon.
var absorbed_trophies: Array[TrophyEntry] = []
var equipped_trophy_id: StringName = &""

## The region transition in flight: set by begin_region_transition(), read once
## by the destination run through consume_arrival(). Empty when none.
## What the hero carries and wears (Inventory.export_data()). Kept across regions,
## cleared when a run ends or restarts.
var inventory_data: Dictionary = {}

var arrival_source: StringName = &""
var arrival_destination: StringName = &""


func select(id: StringName) -> void:
	champion = find(id)


func find(id: StringName) -> ChampionData:
	for data in CHAMPIONS:
		if data.id == id:
			return data
	return CHAMPIONS[0]


## Stores a slain T2 Epic or Boss trophy. Auto-equips if none is equipped yet.
## Returns true if this trophy was newly added to the collection.
func absorb_trophy(entry: TrophyEntry) -> bool:
	if entry == null or entry.id.is_empty():
		return false
	var is_new := true
	for i in absorbed_trophies.size():
		if absorbed_trophies[i].id == entry.id:
			absorbed_trophies[i] = entry
			is_new = false
			break
	if is_new:
		absorbed_trophies.append(entry)
	if equipped_trophy_id.is_empty():
		equipped_trophy_id = entry.id
	trophies_changed.emit()
	return is_new


func equip_trophy(id: StringName) -> void:
	for t in absorbed_trophies:
		if t.id == id:
			equipped_trophy_id = id
			trophies_changed.emit()
			return


func get_equipped_trophy() -> TrophyEntry:
	if absorbed_trophies.is_empty():
		return null
	for t in absorbed_trophies:
		if t.id == equipped_trophy_id:
			return t
	equipped_trophy_id = absorbed_trophies[0].id
	return absorbed_trophies[0]


func has_trophy(id: StringName) -> bool:
	for t in absorbed_trophies:
		if t.id == id:
			return true
	return false


## Starts a region transition: keeps the champion by ID, remembers where the
## player came from and fires region_transition_started. Run state that is not
## kept here (health, upgrades, live nodes) is rebuilt by the destination run.
func begin_region_transition(source: StringName, destination: StringName, champion_id: StringName) -> void:
	select(champion_id)
	arrival_source = source
	arrival_destination = destination
	region_transition_started.emit(source, destination, champion.id)


## Drops a transition that did not happen (the scene change failed).
func cancel_region_transition() -> void:
	arrival_source = &""
	arrival_destination = &""


## Returns the region the player arrived from if the pending transition targets
## `destination`, else &"". Always clears the pending transition.
func consume_arrival(destination: StringName) -> StringName:
	var source := arrival_source if arrival_destination == destination else &""
	cancel_region_transition()
	return source


func clear_inventory() -> void:
	inventory_data = {}


func clear_trophies() -> void:
	absorbed_trophies.clear()
	equipped_trophy_id = &""
	trophies_changed.emit()
