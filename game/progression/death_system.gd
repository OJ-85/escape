class_name DeathSystem
extends Node
## What death costs, and the way back: the player wakes at the next dawn where they last made
## their bed, and the backpack stays where they fell until they die again. A world system, saved
## as the section `death`.

const GROUP: StringName = &"death_system"
const SECTION: StringName = &"death"
const NOWHERE: Vector2 = Vector2.INF
const STAMP: StringName = &"loot"
## The source of the factors in RunRules that make the night after a death a smaller one.
const RELIEF: StringName = &"death_relief"
const NIGHT_BUDGET: Array[String] = ["director.budget.first_night", "director.budget.per_day"]

## Where the player wakes: beside the bed slept in last, or before that in the home claimed
## last, or where the run began.
var wake_at: Vector2 = NOWHERE
var wake_level: Layers.Level = Layers.Level.STREET
## Empty on maps outside the regions.
var wake_region: StringName = &""

## The backpack left behind, or empty.
var _pack_id: StringName = &""
var _pack_at: Vector2 = NOWHERE
var _pack_region: StringName = &""
## Where the player last stood on firm ground, because nobody can fetch a backpack from a gap.
var _footing: Vector2 = NOWHERE
var _footing_level: Layers.Level = Layers.Level.STREET
var _until_footing: float = 0.0
## The run was saved in the moment of death, and the player has not woken since.
var _owes_waking: bool = false
## Such a save has just been opened.
var _was_loaded_dead: bool = false
## The player died in the night or day before, so the next night is a smaller one.
var _has_relief: bool = false


static func current(tree: SceneTree) -> DeathSystem:
	return tree.get_first_node_in_group(GROUP) as DeathSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Events.player.spawned.connect(_on_spawned)
	Events.player.died.connect(_on_died)
	Events.hideout.slept.connect(_on_slept)
	Events.hideout.claimed.connect(_on_claimed)
	Events.world.day_started.connect(func(_day: int) -> void: _set_relief(false))
	_set_relief(false)
	Services.save.register_section(SECTION, save_state, load_state)


func _exit_tree() -> void:
	# The next region may be there already, with a relief of its own.
	if get_tree().get_nodes_in_group(GROUP).all(func(other: Node) -> bool: return other == self):
		RunRules.current().set_factors(RELIEF, {})


func _physics_process(delta: float) -> void:
	if _was_loaded_dead and GameFlow.state == GameFlow.State.PLAYING:
		_was_loaded_dead = false
		wake()
	_until_footing -= delta
	if _until_footing <= 0.0 and _player() != null and not is_player_dead():
		_until_footing = _number("footing_seconds")
		_note_footing()


func is_player_dead() -> bool:
	return _player() != null and HealthComponent.of(_player()).is_dead()


## Whether the player fell at home at night, and the attackers have the house until morning.
func is_home_lost() -> bool:
	return _player() != null and DeathPrice.lost_home(_player()) != null


## Brings the dead player back. Time moves on to the next dawn, with everything it brings.
func wake() -> void:
	if not is_player_dead():
		return
	if GameFlow.state == GameFlow.State.PAUSED:
		GameFlow.change_to(GameFlow.State.PLAYING)
	_owes_waking = false
	DeathPrice.pay(_player())
	_leave_backpack()
	GameClock.advance_to_hour(Content.tuning(&"clock").number("phase_start.dawn"))
	_set_relief(true)
	var player: PlayerController = _player()
	var is_elsewhere: bool = wake_region != RegionService.current().region_id
	if not is_elsewhere:
		var streamer: WorldStreamer = WorldStreamer.current(get_tree())
		if streamer != null:
			streamer.load_now(wake_at)
	player.place(wake_at, wake_level)
	_footing = NOWHERE
	_until_footing = 0.0
	_clear_infected()
	CombatBody.of(player).restore()
	var health: HealthComponent = HealthComponent.of(player)
	health.revive(health.max_health * _number("health_share"))
	var stamina: MeterComponent = MeterComponent.of(player, MeterComponent.STAMINA)
	stamina.value = stamina.maximum
	Events.player.respawned.emit(player)
	if is_elsewhere:
		await _open_region_of_bed()


## Called by the backpack when nothing is left in it.
func forget_backpack() -> void:
	_erase_note()
	_pack_id = &""


func save_state() -> Dictionary:
	return {
		"wake_at": _pair(wake_at),
		"wake_level": wake_level,
		"wake_region": String(wake_region),
		"pack": String(_pack_id),
		"pack_at": _pair(_pack_at),
		"pack_region": String(_pack_region),
		"owes_waking": _owes_waking,
		"has_relief": _has_relief,
	}


func load_state(state: Dictionary) -> void:
	wake_at = _point(state["wake_at"] as Array)
	wake_level = int(state["wake_level"] as float) as Layers.Level
	wake_region = StringName(state["wake_region"] as String)
	_pack_id = StringName(state["pack"] as String)
	_pack_at = _point(state["pack_at"] as Array)
	_pack_region = StringName(state["pack_region"] as String)
	# Older saves do not have it.
	_owes_waking = state.get("owes_waking", false) as bool
	_was_loaded_dead = _owes_waking
	_set_relief(state.get("has_relief", false) as bool)


## Somebody who wakes hurt, without a backpack and with worn weapons would lose the next night
## too, and the one after. A smaller one lets them get up again.
func _set_relief(is_due: bool) -> void:
	_has_relief = is_due
	var factors: Dictionary = {}
	if is_due:
		for path: String in NIGHT_BUDGET:
			factors[path] = 1.0 - _number("night_relief")
	RunRules.current().set_factors(RELIEF, factors)


# --- Where to wake


## Only the first time in a run. Later the last bed counts.
func _on_spawned(_who: Node2D) -> void:
	if wake_at == NOWHERE:
		note_bed()


func _on_slept(_hideout_id: StringName, _hours: float) -> void:
	note_bed()


## A new home is where the player wakes, until they have slept somewhere.
func _on_claimed(_hideout_id: StringName) -> void:
	var hideouts: HideoutSystem = HideoutSystem.current(get_tree())
	if _player() != null and hideouts != null and hideouts.last_slept == &"":
		note_bed()


func note_bed() -> void:
	wake_at = _player().global_position
	wake_level = LevelBody.level_of(_player())
	wake_region = RegionService.current().region_id


## Saves the player beside the bed and opens the run again, as travelling does.
func _open_region_of_bed() -> void:
	var flow: FlowService = Services.other(&"flow") as FlowService
	RegionService.current().region_id = wake_region
	RegionService.current().arriving_by = &""
	if not flow.autosave.is_running():
		return
	if flow.autosave.save_now():
		await flow.load_save(SaveFiles.autosave_of(flow.current_slot))
	else:
		# The disk is full, say. The player must not be left where the bed is not.
		await flow.reopen()


# --- The end


## At once and not with the death screen, so that closing the game does not save a life.
func _on_died(_info: DamageInfo) -> void:
	var flow: FlowService = Services.other(&"flow") as FlowService
	if RunMode.current().is_one_life() and flow.autosave.is_running():
		(Services.save as SaveFiles).delete_run(flow.current_slot)
	elif RunMode.current().keeps_death() and flow.autosave.is_running():
		_owes_waking = true
		_save_death.call_deferred(flow.current_slot)


## Over the autosave and the save of the last sleep, so that neither undoes the death. Weekly
## saves stay. Not through the autosave, which rests while the player is dead.
func _save_death(slot: StringName) -> void:
	for id: StringName in [slot, SaveFiles.autosave_of(slot)]:
		if id == slot and not Services.save.has_slot(id):
			continue
		if not Services.save.save_game(id):
			Events.ui.toast_requested.emit(&"flow.save.failed", {})


## Those the night sent are gone by morning, and the others have lost the trail.
func _clear_infected() -> void:
	var reach: float = Units.m(_number("clear_m"))
	var director: NightDirector = NightDirector.current(get_tree())
	var sent: Array[Infected] = []
	if director != null:
		sent = director.living()
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.perception == null:
			continue
		if infected in sent and infected.global_position.distance_to(wake_at) <= reach:
			Services.save.mark_destroyed(infected.save_id())
			infected.queue_free()
			continue
		infected.perception.forget()
		if infected.state in [Infected.State.CHASE, Infected.State.ATTACK]:
			infected.set_state(Infected.State.IDLE)


# --- The backpack


## Things needed for the story are never left behind, because a second death would lose them.
func _leave_backpack() -> void:
	_remove_old_backpack()
	var backpack: ItemGrid = InventoryComponent.of(_player()).backpack
	var stacks: Array[ItemStack] = []
	for index: int in backpack.size():
		if backpack.at(index) != null and ItemDef.of(backpack.at(index)).can_drop():
			stacks.append(backpack.take(index))
	if stacks.is_empty():
		return
	if _footing == NOWHERE:
		_note_footing()
	var pack: LostBackpack = LostBackpack.spawn(
		WorldRoot.current(get_tree()), stacks, _footing, _footing_level
	)
	_pack_id = pack.save_id()
	_pack_at = _footing
	_pack_region = RegionService.current().region_id
	_write_note()


## It may lie in a part of the world that is not loaded.
func _remove_old_backpack() -> void:
	if _pack_id == &"":
		return
	Services.save.mark_destroyed(_pack_id)
	for node: Node in get_tree().get_nodes_in_group(LostBackpack.GROUP):
		node.queue_free()
	forget_backpack()


func _note_footing() -> void:
	var traversal: TraversalComponent = TraversalComponent.of(_player())
	if traversal != null and traversal.is_moving():
		return
	_footing = _player().global_position
	_footing_level = LevelBody.level_of(_player())


func _write_note() -> void:
	var def: RegionDef = _region_of_pack()
	if def != null:
		var text: String = Localization.text(&"progression.backpack.note")
		WorldMapService.current().record_of(def).add_note(_cell_of_pack(def), STAMP, text)


func _erase_note() -> void:
	var def: RegionDef = _region_of_pack()
	if def == null:
		return
	var record: WorldMapRecord = WorldMapService.current().record_of(def)
	for index: int in range(record.notes.size() - 1, -1, -1):
		var is_near: bool = _cell_of_pack(def).distance_to(record.notes[index]["cell"]) < 1.0
		# Not by its text, which stays in the language that it was written in.
		if is_near and record.notes[index]["stamp"] == STAMP:
			record.remove_note(index)


func _region_of_pack() -> RegionDef:
	return RegionDef.find(_pack_region) if _pack_id != &"" and _pack_region != &"" else null


func _cell_of_pack(def: RegionDef) -> Vector2:
	return (_pack_at - def.corner()) / Units.PER_METRE


# --- Helpers


func _player() -> PlayerController:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as PlayerController


func _number(key: String) -> float:
	return ProgressionSystem.tuning().number("death." + key)


## An empty list stands for nowhere.
static func _pair(point: Vector2) -> Array[float]:
	var pair: Array[float] = []
	if point.is_finite():
		pair = [point.x, point.y]
	return pair


static func _point(pair: Array) -> Vector2:
	return Vector2(pair[0] as float, pair[1] as float) if pair.size() == 2 else NOWHERE
