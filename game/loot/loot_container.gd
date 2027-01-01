class_name LootContainer
extends MapContainer
## A container on a map that holds items, filled from the loot table named in the blueprint.
##
## The first search takes time and makes noise. After that it opens at once, until night brings
## something that was not there before.

const SEARCH: StringName = &"world.container.search"
const OPEN: StringName = &"loot.open"
const EMPTY: StringName = &"loot.empty"
const LOCKED: StringName = &"world.door.locked"
const HOME: StringName = &"hideout"

## The loot of the night has been put in.
var has_night_loot: bool = false

## Opens with a lockpick only. See LockpickSystem.
var is_locked: bool = false

var _table: LootTable = null
var _until_noise: float = 0.0
var _search_noise: StringName = &"noise.loot.search"
var _search_seconds: float = 0.0

@onready var _storage: ItemStorage = $Storage


## A container without a map, for sandboxes and tests.
static func create(table: StringName, kind_name: String, save_id: StringName) -> LootContainer:
	var scene: PackedScene = load("res://game/loot/loot_container.tscn")
	var container: LootContainer = scene.instantiate() as LootContainer
	var from: MapMarker = MapMarker.new()
	from.save_id = save_id
	from.props = {"kind": kind_name, "loot": String(table)}
	container.map_setup(from)
	(container.get_node("Saveable") as Saveable).save_id = save_id
	return container


func _ready() -> void:
	super()
	# Sandbox maps may name tables that do not exist yet.
	if Content.loot.has(loot()):
		_table = Content.loot.get_def(loot()) as LootTable
		is_locked = is_meant_to_be_locked(marker, _table)
		_put_in(_table.roll(marker.save_id, scarcity(), is_locked))
	_read_kind()
	# The night's loot has to be in before the storage announces that it was opened.
	interactable.interacted.disconnect(_storage.open)
	interactable.focus_changed.connect(_on_focus_changed)
	_storage.grid.changed.connect(_refresh_search)
	Events.world.phase_changed.connect(_on_phase_changed)
	_refresh_search()


func _physics_process(delta: float) -> void:
	var searcher: Node = _searcher()
	if searcher == null:
		_until_noise = 0.0
		return
	# The pace may have changed since the last look.
	interactable.hold_seconds = _seconds_to_search()
	_until_noise -= delta
	if _until_noise > 0.0:
		return
	_until_noise = Content.tuning(&"loot").number("search.noise_every_seconds")
	var emitter: NoiseEmitter = NoiseEmitter.of(searcher)
	if emitter != null:
		emitter.emit_noise(_search_noise)


## Decided here and not on the maps, so that every new map has its share of locks. Nobody finds
## their own home locked up, and sandboxes have no locks of this sort.
static func is_meant_to_be_locked(at: MapMarker, table: LootTable) -> bool:
	if at.location == null or at.location.tags.has(String(HOME)):
		return false
	var numbers: TuningTable = Content.tuning(&"loot")
	if not numbers.table("scarcity").has(at.location.region()) or not table.can_be_locked():
		return false
	var share: float = numbers.table("lock.containers").get(at.text("kind"), 0.0) as float
	return Rng.fixed(&"loot_lock", at.save_id).randf() < share


## How much is missing here, from 0 to 1.
func scarcity() -> float:
	if marker.location != null:
		return LootTable.scarcity_of(marker.location.region())
	return LootTable.scarcity_of(String(marker.save_id).get_slice(".", 0))


## Whether it has to be searched, and is not just opened.
func needs_search() -> bool:
	return not is_opened or _night_waits()


func unlock() -> void:
	is_locked = false
	_refresh_search()


func save_state() -> Dictionary:
	var state: Dictionary = super()
	state["locked"] = is_locked
	state["items"] = _storage.save_state()
	state["night"] = has_night_loot
	return state


func load_state(state: Dictionary) -> void:
	super(state)
	has_night_loot = state.get("night", false) as bool
	# Saves from before containers had locks.
	is_locked = state.get("locked", false) as bool
	if state.has("items"):
		_storage.load_state(state["items"] as Dictionary)
	_refresh_search(false)


func _on_interacted(actor: Node) -> void:
	if is_locked:
		var picking: LockpickSystem = LockpickSystem.current(get_tree())
		if picking == null or not picking.try_on(self, actor):
			Events.ui.toast_requested.emit(&"loot.lock.needs_pick", {})
		return
	is_opened = true
	if _night_waits():
		has_night_loot = true
		_put_in(_table.roll_night(marker.save_id, scarcity()))
	_refresh_search()
	_storage.open(actor)


func _night_waits() -> bool:
	return (
		_table != null and not has_night_loot and _table.has_night_rolls() and GameClock.is_night()
	)


func _put_in(stacks: Array[ItemStack]) -> void:
	for stack: ItemStack in stacks:
		_storage.grid.add(stack)


func _read_kind() -> void:
	var values: TuningTable = Content.tuning(&"loot")
	var own: Dictionary = values.table("search.kinds").get(String(kind()), {})
	_search_seconds = own.get("seconds", values.number("search.seconds")) as float
	if own.get("loud", false) as bool:
		_search_noise = &"noise.loot.search_loud"


func _seconds_to_search() -> float:
	return _search_seconds * Content.tuning(&"loot").number("search.pace")


func _refresh_search(animate: bool = true) -> void:
	var searching: bool = needs_search() and not is_locked
	set_physics_process(searching)
	_look.pose(self, is_locked, searching, _storage.grid.is_empty(), animate)
	if is_locked:
		interactable.hold_seconds = 0.0
		interactable.prompt_key = LOCKED
		return
	if searching:
		interactable.hold_seconds = _seconds_to_search()
		interactable.prompt_key = SEARCH
		return
	interactable.hold_seconds = Content.tuning(&"loot").number("search.reopen_seconds")
	interactable.prompt_key = EMPTY if _storage.grid.is_empty() else OPEN


## The player, while they are holding the button to search this. Null otherwise.
func _searcher() -> Node:
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	var interactor: Interactor = Interactor.of(player) if player != null else null
	if interactor == null or interactor.target != interactable or interactor.hold_progress <= 0.0:
		return null
	return player


func _on_focus_changed(_focused: bool) -> void:
	_refresh_search()


func _on_phase_changed(_from: StringName, _to: StringName) -> void:
	_refresh_search()
