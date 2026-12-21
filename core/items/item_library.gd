class_name ItemLibrary
## Every item in the game, built from data. Numbers are first-pass: tune them here.
## Find one with ItemLibrary.find(&"id"); list all with ItemLibrary.all().
## Item names are our own (golden rule 1).

static var _items: Array[ItemData] = []
static var _by_id := {}


static func all() -> Array[ItemData]:
	_build()
	return _items


static func find(id: StringName) -> ItemData:
	_build()
	return _by_id.get(id)


static func _build() -> void:
	if not _items.is_empty():
		return
	# --- Amulets ---
	_equip(&"cinderward_amulet", "Cinderward Amulet", ItemData.Slot.AMULET, ItemData.Rarity.RARE,
		"A cold stone set in black iron. Fire slides off it.",
		[StatModifier.add(Stat.BURN_RESIST, 0.35), StatModifier.add(Stat.MAX_HEALTH, 40.0)])
	_equip(&"lantern_of_warding", "Lantern of Warding", ItemData.Slot.AMULET, ItemData.Rarity.UNCOMMON,
		"A tiny lantern whose light curses cannot swallow.",
		[StatModifier.add(Stat.CURSE_RESIST, 0.30)])
	_equip(&"crimson_fang", "Crimson Fang", ItemData.Slot.AMULET, ItemData.Rarity.RARE,
		"Every wound you deal feeds you.",
		[StatModifier.add(Stat.LIFESTEAL, 0.05), StatModifier.percent(Stat.BLOOD_GAIN, 0.30)])
	_equip(&"stormglass_charm", "Stormglass Charm", ItemData.Slot.AMULET, ItemData.Rarity.RARE,
		"Holds one more breath of the gale.",
		[StatModifier.add(Stat.MAX_WIND, 1.0), StatModifier.percent(Stat.WIND_GAIN, 0.25)])
	# --- Rings ---
	_equip(&"rimeward_band", "Rimeward Band", ItemData.Slot.RING, ItemData.Rarity.UNCOMMON,
		"Warm to the touch in the deepest cold.",
		[StatModifier.add(Stat.CHILL_RESIST, 0.30)])
	_equip(&"clotting_ring", "Clotting Ring", ItemData.Slot.RING, ItemData.Rarity.UNCOMMON,
		"Wounds close faster around it.",
		[StatModifier.add(Stat.BLEED_RESIST, 0.30), StatModifier.add(Stat.HEALTH_REGEN, 1.0)])
	_equip(&"vital_signet", "Vital Signet", ItemData.Slot.RING, ItemData.Rarity.COMMON,
		"A plain signet that hums with life.",
		[StatModifier.percent(Stat.MAX_HEALTH, 0.10), StatModifier.add(Stat.HEALTH_REGEN, 1.5)])
	_equip(&"prism_ring", "Prism Ring", ItemData.Slot.RING, ItemData.Rarity.COMMON,
		"Bends stray magic back to you.",
		[StatModifier.add(Stat.MAX_MANA, 30.0), StatModifier.add(Stat.MANA_REGEN, 2.0)])
	_equip(&"thrifty_sigil", "Thrifty Sigil", ItemData.Slot.RING, ItemData.Rarity.UNCOMMON,
		"Spells cost less to speak.",
		[StatModifier.percent(Stat.MANA_COST, -0.15)])
	_equip(&"bloodpact_band", "Bloodpact Band", ItemData.Slot.RING, ItemData.Rarity.RARE,
		"Blood magic bites less, and the Blood meter fills faster.",
		[StatModifier.percent(Stat.HEALTH_COST, -0.20), StatModifier.percent(Stat.BLOOD_GAIN, 0.25)])
	# --- Bracers ---
	_equip(&"swiftgrip_bracer", "Swiftgrip Bracer", ItemData.Slot.BRACER, ItemData.Rarity.UNCOMMON,
		"Faster hands, faster steel.",
		[StatModifier.percent(Stat.ATTACK_SPEED, 0.12)])
	_equip(&"rimebite_bracer", "Rimebite Bracer", ItemData.Slot.BRACER, ItemData.Rarity.RARE,
		"Hits bite harder and ailments set in deeper.",
		[StatModifier.percent(Stat.DAMAGE, 0.08), StatModifier.percent(Stat.BUILDUP_POWER, 0.25)])
	# --- Boots ---
	_equip(&"gale_treads", "Gale Treads", ItemData.Slot.BOOTS, ItemData.Rarity.UNCOMMON,
		"Light as a gust.",
		[StatModifier.percent(Stat.MOVE_SPEED, 0.10), StatModifier.percent(Stat.WIND_GAIN, 0.20)])
	# --- Legendary ---
	_equip(&"crown_shard", "Crown Shard", ItemData.Slot.AMULET, ItemData.Rarity.LEGENDARY,
		"A splinter of the Abyssal Crown. It wants a wearer.",
		[StatModifier.percent(Stat.MAX_HEALTH, 0.20), StatModifier.percent(Stat.DAMAGE, 0.10),
		StatModifier.percent(Stat.ATTACK_SPEED, 0.10), StatModifier.add(Stat.CHILL_RESIST, 0.15),
		StatModifier.add(Stat.BLEED_RESIST, 0.15), StatModifier.add(Stat.BURN_RESIST, 0.15),
		StatModifier.add(Stat.CURSE_RESIST, 0.15)])

	# --- Consumables ---
	var heal := _use(&"healing_draught", "Healing Draught", ItemData.Rarity.COMMON, "Restores a third of your health.")
	heal.heal_fraction = 0.35
	var mana := _use(&"mana_tonic", "Mana Tonic", ItemData.Rarity.COMMON, "Restores mana.")
	mana.mana_amount = 60.0
	var wind := _use(&"gale_tonic", "Gale Tonic", ItemData.Rarity.UNCOMMON, "Fills two Wind Charges.")
	wind.wind_amount = 2.0
	var blood := _use(&"blood_vial", "Blood Vial", ItemData.Rarity.UNCOMMON, "Fills part of the Blood meter.")
	blood.blood_amount = 40.0
	var ice := _use(&"ice_elixir", "Ice Elixir", ItemData.Rarity.UNCOMMON, "Cold as a glacier. Puts out burning and keeps flame off you for a while.")
	ice.cleanse = [Ailments.BURN]
	ice.immunity = {Ailments.BURN: 10.0}
	var thaw := _use(&"thawing_draught", "Thawing Draught", ItemData.Rarity.UNCOMMON, "Melts chill and breaks ice.")
	thaw.cleanse = [Ailments.CHILL]
	thaw.immunity = {Ailments.CHILL: 8.0}
	var salve := _use(&"clotting_salve", "Clotting Salve", ItemData.Rarity.UNCOMMON, "Stops bleeding, even a Hemorrhage.")
	salve.cleanse = [Ailments.BLEED]
	salve.immunity = {Ailments.BLEED: 6.0}
	var immune := _use(&"immune_potion", "Immune Potion", ItemData.Rarity.RARE, "Breaks a curse and shields you from the next one for a while.")
	immune.cleanse = [Ailments.CURSE]
	immune.immunity = {Ailments.CURSE: 10.0}
	var haste := _use(&"haste_tonic", "Haste Tonic", ItemData.Rarity.UNCOMMON, "Quickens every swing for a short time.")
	haste.modifiers = [StatModifier.percent(Stat.ATTACK_SPEED, 0.25)]
	haste.buff_seconds = 20.0
	var ultimate := _use(&"ultimate_cleanse", "Ultimate Cleanse", ItemData.Rarity.LEGENDARY, "Wipes every ailment, even Hemorrhage and Inferno, and shields you from all of them briefly.")
	ultimate.ultimate_cleanse = true
	ultimate.immunity = {Ailments.CHILL: 5.0, Ailments.BLEED: 5.0, Ailments.BURN: 5.0, Ailments.CURSE: 5.0}


static func _equip(id: StringName, title: String, slot: ItemData.Slot, rarity: ItemData.Rarity, text: String, mods: Array) -> ItemData:
	var item := ItemData.new()
	item.id = id
	item.display_name = title
	item.slot = slot
	item.rarity = rarity
	item.description = text
	var typed: Array[StatModifier] = []
	for m in mods:
		typed.append(m)
	item.modifiers = typed
	return _register(item)


static func _use(id: StringName, title: String, rarity: ItemData.Rarity, text: String) -> ItemData:
	var item := ItemData.new()
	item.id = id
	item.display_name = title
	item.slot = ItemData.Slot.CONSUMABLE
	item.rarity = rarity
	item.description = text
	return _register(item)


static func _register(item: ItemData) -> ItemData:
	_items.append(item)
	_by_id[item.id] = item
	return item
