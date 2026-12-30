class_name BalanceSupply
extends RefCounted
## What an average container of a region holds, from the maps and the loot tables of the game.
## Follows the difficulty, because it asks the tables.

const MAPS: String = "res://content/locations"

## Containers by loot table, for each region.
var _tables: Dictionary[String, Dictionary] = {}
var _healing: Dictionary[String, float] = {}
var _cures: Dictionary[String, float] = {}


func _init(regions: Array[String]) -> void:
	for region: String in regions:
		_tables[region] = _count(region)


## Forgets the numbers of another difficulty.
func refresh() -> void:
	_healing.clear()
	_cures.clear()


func containers_in(region: String) -> int:
	var total: int = 0
	for count: int in _tables[region].values():
		total += count
	return total


## Points of health in an average container.
func healing_in(region: String) -> float:
	if not _healing.has(region):
		_healing[region] = _average(region, "heal", 1.0)
	return _healing[region]


## Points of Viral Load that its medicine takes away.
func cure_in(region: String) -> float:
	if not _cures.has(region):
		_cures[region] = _average(region, "viral_load", -1.0)
	return _cures[region]


func _average(region: String, effect: String, direction: float) -> float:
	var sum: float = 0.0
	var scarcity: float = LootTable.scarcity_of(region)
	for id: StringName in _tables[region]:
		var table: LootTable = Content.loot.get_def(id) as LootTable
		for entry: Dictionary in table.rolls:
			if LootTable.is_night_only(entry):
				continue
			var least: float = entry.get("min", 1.0)
			var count: float = (least + maxf(entry.get("max", least) as float, least)) / 2.0
			var points: float = 0.0
			var items: Array[StringName] = LootTable.items_of(entry)
			for item: StringName in items:
				points += maxf(_points(item, effect) * direction, 0.0) / items.size()
			sum += (
				LootTable.chance_of(entry, scarcity) * count * points * (_tables[region][id] as int)
			)
	return sum / maxf(containers_in(region), 1.0)


static func _points(item: StringName, effect: String) -> float:
	var total: float = 0.0
	for use: Dictionary in (Content.items.get_def(item) as ItemDef).use_effects:
		if use["effect"] == effect:
			total += use["amount"] as float
	return total


## Reads the blueprints as text, because compiling a hundred maps takes far longer.
static func _count(region: String) -> Dictionary:
	var result: Dictionary = {}
	var folder: String = MAPS.path_join(region)
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() != "map":
			continue
		var symbols: Dictionary[String, StringName] = {}
		var section: String = ""
		for line: String in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
			if line.begins_with("@"):
				section = line.get_slice(" ", 0)
			elif section == "@legend":
				var loot: String = line.get_slice(" loot=", 1).get_slice(" ", 0)
				if line.substr(1).begins_with(" container ") and Content.loot.has(StringName(loot)):
					symbols[line[0]] = StringName(loot)
			elif section == "@level":
				for symbol: String in symbols:
					var count: int = line.count(symbol)
					if count > 0:
						result[symbols[symbol]] = ((result.get(symbols[symbol], 0) as int) + count)
	return result
