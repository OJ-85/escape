class_name RegionService
extends Node
## Remembers the regions of the run: how each is laid out, which one the player is in and
## which crossings are open. `RegionService.current()`.

const SECTION: StringName = &"regions"

## Empty while no region has been entered in this run.
var region_id: StringName = &""
## The crossing the player is about to arrive by. Empty when the run is simply loaded.
var arriving_by: StringName = &""

## The layouts as saved, by region ID.
var _plans: Dictionary[String, Dictionary] = {}
var _opened: Dictionary[StringName, bool] = {}
## The infected that roam a region, by region ID. The crowd of the open region keeps its own.
var _crowds: Dictionary[String, Dictionary] = {}
var _crowd: RegionCrowd = null
## For `has_place`: the places of each region, by region ID and the seed they were asked for.
var _known_places: Dictionary[String, Dictionary] = {}


static func current() -> RegionService:
	return Services.other(&"regions") as RegionService


func _ready() -> void:
	Services.save.register_section(SECTION, save_state, load_state)
	Events.app.new_game_started.connect(func(_run_seed: int) -> void: reset())
	Events.app.flow_changed.connect(_on_flow_changed)


func reset() -> void:
	region_id = &""
	arriving_by = &""
	_plans.clear()
	_opened.clear()
	_crowds.clear()
	_known_places.clear()


## The layout of a region in this run. It is made on the first visit and then kept. When an
## update has changed the region, the run moves to a new layout, so ask before building the world.
func plan_of(id: StringName) -> RegionPlan:
	var def: RegionDef = RegionDef.find(id)
	if def == null:
		return null
	var plan: RegionPlan = null
	if _plans.has(String(id)):
		plan = RegionPlan.from_dict(def, _plans[String(id)])
	if plan == null:
		plan = RegionGenerator.generate(def, Rng.run_seed)
		if plan != null and _plans.has(String(id)):
			_move_run(id, RegionMove.new(_plans[String(id)], plan))
	if plan != null:
		_plans[String(id)] = plan.to_dict()
		_known_places.clear()
	return plan


## Whether a location stands in this run. A run shows only some of the places of a region. This
## also works for regions the player has not been to, and never lays out a saved one anew.
func has_place(location_id: StringName) -> bool:
	var region: String = "region.%s" % String(location_id).get_slice(".", 1)
	if not RegionDef.exists(StringName(region)):
		return RegionPlaceInfo.exists(location_id)
	var key: String = "%s:%d" % [region, Rng.run_seed]
	if not _known_places.has(key):
		var ids: Dictionary[String, bool] = {}
		if _plans.has(region):
			for saved: Array in _plans[region]["places"]:
				ids[saved[0] as String] = true
		else:
			for place: RegionPlace in (
				RegionGenerator.generate(RegionDef.find(StringName(region)), Rng.run_seed).places
			):
				ids[String(place.location_id)] = true
		_known_places[key] = ids
	return _known_places[key].has(String(location_id))


func _move_run(id: StringName, move: RegionMove) -> void:
	(Services.save as SaveFiles).edit_loaded(move.apply)
	# They roamed streets that are gone.
	_crowds.erase(String(id))
	(Events.domain(&"regions") as RegionEvents).region_moved.emit(id, move)


# --- Crossings


## A crossing is open from both sides as soon as it is open from one.
func is_open(crossing_id: StringName) -> bool:
	if _opened.has(crossing_id):
		return true
	var here: Dictionary = _crossing(region_id, crossing_id)
	if here.is_empty():
		return false
	return (
		(
			here.get("open", false) as bool
			or _crossing(StringName(here["to"] as String), crossing_id).get("open", false)
		)
		as bool
	)


## For story gates. It stays open for the rest of the run.
func open_crossing(crossing_id: StringName) -> void:
	if not is_open(crossing_id):
		_opened[crossing_id] = true
		(Events.domain(&"regions") as RegionEvents).crossing_opened.emit(crossing_id)


## Takes the player to the other end of a crossing. The run is saved and opened again on the
## other side, so nothing of the old region stays behind. Returns false if it does not work.
func travel(crossing_id: StringName) -> bool:
	var flow: FlowService = Services.other(&"flow") as FlowService
	var entry: Dictionary = _crossing(region_id, crossing_id)
	if entry.is_empty() or not is_open(crossing_id) or not flow.autosave.is_running():
		return false
	var from: StringName = region_id
	region_id = StringName(entry["to"] as String)
	arriving_by = crossing_id
	if not flow.autosave.save_now():
		region_id = from
		arriving_by = &""
		return false
	await flow.load_save(SaveFiles.autosave_of(flow.current_slot))
	return true


func _crossing(of_region: StringName, crossing_id: StringName) -> Dictionary:
	if of_region == &"" or not RegionDef.exists(of_region):
		return {}
	return RegionDef.find(of_region).crossing(crossing_id)


# --- The infected that roam


## Called by the crowd of a region when it opens. Returns what it was like at the last visit.
func open_crowd(crowd: RegionCrowd, id: StringName) -> Dictionary:
	_crowd = crowd
	return _crowds.get(String(id), {})


func close_crowd(crowd: RegionCrowd) -> void:
	if _crowd == crowd:
		_store_crowd()
		_crowd = null


func _store_crowd() -> void:
	if is_instance_valid(_crowd):
		_crowds[String(_crowd.region_id())] = _crowd.save_state()


# --- Saving


func save_state() -> Dictionary:
	_store_crowd()
	return {
		"region": String(region_id),
		"arriving_by": String(arriving_by),
		"plans": _plans.duplicate(true),
		"opened": _opened.keys().map(func(id: StringName) -> String: return String(id)),
		"crowds": _crowds.duplicate(true),
	}


func load_state(state: Dictionary) -> void:
	reset()
	region_id = StringName(state["region"] as String)
	arriving_by = StringName(state["arriving_by"] as String)
	_plans.assign(state["plans"] as Dictionary)
	_crowds.assign(state["crowds"] as Dictionary)
	for id: String in state["opened"]:
		_opened[StringName(id)] = true


## An older save has no such section, and must not inherit the regions of another run.
func _on_flow_changed(from: StringName, _to: StringName) -> void:
	if from == GameFlow.STATE_NAMES[GameFlow.State.MENU]:
		reset()
