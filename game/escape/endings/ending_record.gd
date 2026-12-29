class_name EndingRecord
extends Node
## What the player has reached over all runs, and what that unlocks. Kept beside the saves, so
## that deleting a run does not take it away. `EndingRecord.current()`.

const SERVICE: StringName = &"ending_record"

## Tests change it.
var path: String = "user://endings.cfg"
## The memento for the next new game, as the short name of an ending, or empty.
var next_memento: StringName = &""

var _file: ConfigFile = ConfigFile.new()
var _is_waiting: bool = false


static func current() -> EndingRecord:
	return Services.other(SERVICE) as EndingRecord


func _ready() -> void:
	load_file()
	Events.app.new_game_started.connect(func(_seed: int) -> void: _is_waiting = true)
	Events.app.flow_changed.connect(_on_flow_changed)


## A missing or damaged file means that nothing was reached yet, never a failed start.
func load_file() -> void:
	_file = ConfigFile.new()
	if _file.load(path) != OK:
		_file.clear()


## Writes an ending down. Returns the mementos that are new because of it.
func note(outcome: EscapeOutcome) -> Array[StringName]:
	var fresh: Array[StringName] = []
	var id: StringName = outcome.ending_id
	var def: EndingDef = EndingDef.find(id)
	if def == null or not def.is_way_out():
		return fresh
	if times(id) == 0 and memento_of(id) != &"":
		fresh.append(id)
	_file.set_value(id, "times", times(id) + 1)
	var best: int = best_day(id)
	_file.set_value(id, "best_day", outcome.day if best == 0 else mini(best, outcome.day))
	var pages: PackedStringArray = []
	for slide: EndingSlide in outcome.slides:
		pages.append(slide.text_key)
	_file.set_value(id, "pages", pages)
	if _file.save(path) != OK:
		push_warning("The endings could not be written to %s" % path)
	return fresh


func times(id: StringName) -> int:
	return _number(id, "times")


## The earliest day on which this ending was reached, or 0.
func best_day(id: StringName) -> int:
	return _number(id, "best_day")


func has_any() -> bool:
	return EndingDef.ways_out().any(func(def: EndingDef) -> bool: return times(def.short_id()) > 0)


func has_escaped() -> bool:
	return EndingDef.ways_out().any(
		func(def: EndingDef) -> bool: return def.escaped and times(def.short_id()) > 0
	)


## The slides of the last time, without any that have since left the game.
func pages_of(id: StringName) -> Array[EndingSlide]:
	var known: Dictionary[StringName, EndingSlide] = {}
	for def: ContentDef in Content.registry(EndingDef.KIND).all():
		for slide: EndingSlide in (def as EndingDef).pages:
			known[slide.text_key] = slide
	var result: Array[EndingSlide] = []
	var keys: Variant = _file.get_value(id, "pages", PackedStringArray())
	if keys is PackedStringArray:
		for key: String in keys as PackedStringArray:
			if known.has(StringName(key)):
				result.append(known[StringName(key)])
	return result


# --- Mementos


## The item that whoever escaped this way may start the next run with, or empty.
static func memento_of(id: StringName) -> StringName:
	var items: Dictionary = Content.tuning(&"endings").table("mementos")
	return StringName(items.get(String(id), "") as String)


func mementos() -> Array[StringName]:
	var result: Array[StringName] = []
	for def: EndingDef in EndingDef.ways_out():
		var id: StringName = def.short_id()
		if times(id) > 0 and memento_of(id) != &"":
			result.append(id)
	return result


func _number(id: StringName, key: String) -> int:
	var value: Variant = _file.get_value(id, key, 0)
	return maxi(value as int, 0) if value is int else 0


## Play begins right before the first save of a run, so the memento is in it.
func _on_flow_changed(_from: StringName, to: StringName) -> void:
	if to == GameFlow.STATE_NAMES[GameFlow.State.MENU]:
		_is_waiting = false
	if not _is_waiting or to != GameFlow.STATE_NAMES[GameFlow.State.PLAYING]:
		return
	_is_waiting = false
	if next_memento in mementos():
		var item: String = String(memento_of(next_memento))
		StoryRules.apply_all([{"do": "give_item", "item": item, "count": 1}])
