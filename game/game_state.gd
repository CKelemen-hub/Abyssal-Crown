extends Node
## Remembers choices between scenes, such as which champion is being played.
## Autoload: reach it from anywhere as GameState.

const CHAMPIONS: Array[ChampionData] = [
	preload("res://game/champions/shadow/shadow.tres"),
	preload("res://game/champions/storm/storm.tres"),
]

var champion: ChampionData = CHAMPIONS[0]


func select(id: StringName) -> void:
	champion = find(id)


func find(id: StringName) -> ChampionData:
	for data in CHAMPIONS:
		if data.id == id:
			return data
	return CHAMPIONS[0]
