class_name WorldMapService
extends Node
## Fills in the maps of the run while the player walks. `WorldMapService.current()`.

const SECTION: StringName = &"world_map"
const REACH_KEYS: Dictionary[Layers.Level, String] = {
	Layers.Level.BELOW: "explore.below_m",
	Layers.Level.STREET: "explore.street_m",
	Layers.Level.ROOF: "explore.roof_m",
}

## The region the player is in, or null where there is no map.
var plan: RegionPlan = null:
	get:
		return plan if is_instance_valid(player) else null
var player: Node2D = null

## As saved, or as a WorldMapRecord once it has been needed. By region ID.
var _saved: Dictionary[String, Dictionary] = {}
var _records: Dictionary[String, WorldMapRecord] = {}
var _wait: float = 0.0


static func current() -> WorldMapService:
	return Services.other(&"world_map") as WorldMapService


func _ready() -> void:
	Services.save.register_section(SECTION, save_state, load_state)
	Events.app.new_game_started.connect(func(_run_seed: int) -> void: reset())
	Events.app.flow_changed.connect(_on_flow_changed)
	(Events.domain(&"regions") as RegionEvents).region_entered.connect(_on_region_entered)
	(Events.domain(&"regions") as RegionEvents).region_moved.connect(_on_region_moved)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = Content.tuning(&"worldmap").number("explore.check_seconds")
		look_around()


func reset() -> void:
	_saved.clear()
	_records.clear()


## Shows the map of a region for as long as its player exists.
func open(region: RegionPlan, who: Node2D) -> void:
	plan = region
	player = who
	look_around()


## The map of the open region, or null.
func record() -> WorldMapRecord:
	return null if plan == null else record_of(plan.def)


func record_of(def: RegionDef) -> WorldMapRecord:
	var id: String = String(def.id)
	if not _records.has(id):
		var made: WorldMapRecord = WorldMapRecord.new(def.size_cells())
		if _saved.has(id):
			made.load_dict(_saved[id])
		_records[id] = made
	return _records[id]


## Where the player is, in cells of the region.
func player_cell() -> Vector2:
	return (player.global_position - plan.def.corner()) / Units.PER_METRE


func look_around() -> void:
	# The player is outside the tree for a moment while changing level.
	if plan == null or not player.is_inside_tree():
		return
	var at: Vector2 = player_cell()
	var reach: String = REACH_KEYS[LevelBody.level_of(player)]
	record().explore(at, Content.tuning(&"worldmap").number(reach))
	for place: RegionPlace in plan.places:
		if place.area().has_point(Vector2i(at.floor())):
			record().visit(place.location_id)


func save_state() -> Dictionary:
	for id: String in _records:
		_saved[id] = _records[id].to_dict()
	return {"regions": _saved.duplicate(true)}


func load_state(state: Dictionary) -> void:
	reset()
	_saved.assign(state["regions"] as Dictionary)


func _on_region_entered(_region_id: StringName) -> void:
	var play: RegionPlay = RegionPlay.current(get_tree())
	open(play.plan, play.player as Node2D)


## What was seen of the old streets says nothing about the new ones.
func _on_region_moved(region_id: StringName, move: RegionMove) -> void:
	var id: String = String(region_id)
	_records.erase(id)
	if _saved.has(id):
		_saved[id]["size"] = [0, 0]
		_saved[id]["notes"] = move.moved_notes(_saved[id]["notes"] as Array)


## An older save has no maps, and must not inherit those of another run.
func _on_flow_changed(from: StringName, _to: StringName) -> void:
	if from == GameFlow.STATE_NAMES[GameFlow.State.MENU]:
		reset()
