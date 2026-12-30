class_name ReplayPrint
extends RefCounted
## A fingerprint of everything that a seed lays out: the regions, what is in every container, the
## hearts of the dens and the places of the key items. Two computers with the same lines have the
## same state in front of them. For the tests and for the console.

const LETTERS: int = 10


## One line for each region, part by part, one for the dens and one for the quests.
static func lines(run_seed: int) -> PackedStringArray:
	var usual: int = Rng.run_seed
	# Only `Rng.fixed` is asked below, so the running streams of a run stay as they are.
	Rng.run_seed = run_seed
	var result: PackedStringArray = []
	for def: ContentDef in Content.registry(&"regions").all():
		var parts: Dictionary[String, Array] = _region(def as RegionDef, run_seed)
		var words: PackedStringArray = [String(def.id)]
		for part: String in parts:
			words.append("%s %s" % [part, _short(parts[part])])
		result.append(" ".join(words))
	result.append("dens %s" % _short(_dens()))
	result.append("quests %s" % _short(_quests()))
	Rng.run_seed = usual
	return result


static func _short(what: Array) -> String:
	return var_to_str(what).sha256_text().left(LETTERS)


static func _region(def: RegionDef, run_seed: int) -> Dictionary[String, Array]:
	var plan: RegionPlan = RegionGenerator.generate(def, run_seed)
	var fill: RegionFill = RegionFill.new(plan, run_seed)
	var packs: RegionPacks = RegionPacks.new(fill)
	packs.deal(run_seed, 1)
	var loot: Array = []
	for place: RegionPlace in plan.places:
		var map: Node = RegionPlaceInfo.load_scene(place.location_id).instantiate()
		loot.append(loot_in(map as MapLocation))
		map.free()
	return {
		"plan": [JSON.stringify(plan.to_dict())],
		"cells": [fill.cells, fill.tiles],
		"props": fill.props.map(_prop),
		"markers": fill.markers,
		"traces": fill.traces,
		"roofs": fill.roofways.walk.keys(),
		"packs": packs.packs,
		"loot": loot,
	}


## Angles to a tenth of a degree: the last digits of an arc tangent differ between a browser and
## a desktop, and nobody can see them.
static func _prop(prop: Dictionary) -> Array:
	return [prop["cell"], prop["asset"], roundi((prop["angle"] as float) * 10.0)]


## What every container of a map holds, as [save ID, locked, items, items of the night].
static func loot_in(location: MapLocation) -> Array:
	var result: Array = []
	for marker: MapMarker in location.markers(&"container"):
		var id: StringName = StringName(marker.text("loot"))
		if not Content.loot.has(id):
			continue
		var table: LootTable = Content.loot.get_def(id) as LootTable
		var is_locked: bool = LootContainer.is_meant_to_be_locked(marker, table)
		var scarcity: float = LootTable.scarcity_of(location.region())
		(
			result
			. append(
				[
					String(marker.save_id),
					is_locked,
					_items(table.roll(marker.save_id, scarcity, is_locked)),
					_items(table.roll_night(marker.save_id, scarcity)),
				]
			)
		)
	return result


static func _items(stacks: Array[ItemStack]) -> Array:
	return stacks.map(
		func(stack: ItemStack) -> Array: return [String(stack.item_id), stack.count, stack.state]
	)


static func _dens() -> Array:
	var result: Array = []
	for def: ContentDef in Content.registry(&"dens").all():
		var map: Node = (def as DenDef).load_map().instantiate()
		var location: MapLocation = map as MapLocation
		result.append([String(def.id), DenLayout.spot_in_run(def.id, location), loot_in(location)])
		map.free()
	return result


static func _quests() -> Array:
	var result: Array = []
	for def: ContentDef in Content.registry(&"quests").all():
		for stage: Dictionary in (def as QuestDef).stages:
			for data: Dictionary in stage["objectives"]:
				if data.has("places"):
					var placed: Dictionary = (def as QuestDef).placed(data)
					result.append([String(def.id), data["id"], placed.get("at", "")])
	return result
