class_name EncounterPicker
extends RefCounted
## Decides which encounter comes next. Plain data, so that whole runs can be simulated.

const KIND: StringName = &"encounters"

## In-game minute at which each was last set up.
var last_minute: Dictionary[StringName, float] = {}
## Those the player has come close to.
var met: Dictionary[StringName, bool] = {}
var next_at: float = 0.0

var _tuning: TuningTable = Content.tuning(&"encounters")


func _init() -> void:
	next_at = _tuning.number("first_after_minutes")


## Null when nothing fits. `allows` asks the world, for conditions such as flags.
func choose(
	region: StringName, minute: float, random: RandomNumberGenerator, allows: Callable
) -> EncounterDef:
	var day: int = GameClock.day()
	var hour: float = GameClock.hour()
	var choices: Array[EncounterDef] = []
	var total: float = 0.0
	for each: ContentDef in Content.registry(KIND).all():
		var def: EncounterDef = each as EncounterDef
		if not def.is_open(day, region, hour) or _is_spent(def, minute):
			continue
		if not allows.call(def) as bool:
			continue
		choices.append(def)
		total += _weight(def, region)
	var left: float = random.randf() * total
	for def: EncounterDef in choices:
		left -= _weight(def, region)
		if left <= 0.0:
			return def
	return null


func note(def: EncounterDef, minute: float, random: RandomNumberGenerator) -> void:
	last_minute[def.id] = minute
	var least: float = _tuning.number("gap_minutes.least")
	# Whole minutes come back from a save as they were.
	next_at = roundf(minute + random.randf_range(least, _tuning.number("gap_minutes.most")))


func save_state() -> Dictionary:
	var minutes: Dictionary = {}
	for id: StringName in last_minute:
		minutes[String(id)] = last_minute[id]
	return {
		"last": minutes,
		"met": met.keys().map(func(id: StringName) -> String: return String(id)),
		"next_at": next_at,
	}


func load_state(state: Dictionary) -> void:
	last_minute.clear()
	met.clear()
	var minutes: Dictionary = state["last"]
	for id: String in minutes:
		last_minute[StringName(id)] = minutes[id] as float
	for id: String in state["met"]:
		met[StringName(id)] = true
	next_at = state["next_at"] as float


## What belongs to the region comes more often than what can happen anywhere.
func _weight(def: EncounterDef, region: StringName) -> float:
	return def.weight * (_tuning.number("local_weight") if region in def.regions else 1.0)


func _is_spent(def: EncounterDef, minute: float) -> bool:
	if def.once and met.has(def.id):
		return true
	var rest: float = _tuning.number("rest_days") * GameClock.HOURS * 60.0
	return last_minute.has(def.id) and minute - last_minute[def.id] < rest
