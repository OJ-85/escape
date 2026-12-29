class_name NightDirector
extends Node
## Runs the night: plans it at nightfall, lets waves in from the dark, starts events and
## clears up at dawn. Created with every run through the `play_systems` slot. A sandbox that
## wants one contains night_director.tscn.

const GROUP: StringName = &"night_director"
const SECTION: StringName = &"night_director"
const STREAM: StringName = &"night_director"
const OWN_ORDERS: StringName = &"own_orders"
const SLOW_TICK_SECONDS: float = 1.0

## The night in progress, or null.
var plan: NightPlan = null
## Events going on now.
var active_events: Array[NightEvent] = []
var siege: NightSiege = NightSiege.new()
var roof_watch: NightRoofWatch = NightRoofWatch.new()

## The hideout may disappear with its chunk, so its name is kept apart. Empty when no siege.
var _siege_id: StringName = &""
var _heat: Dictionary[String, float] = {}
var _recent_events: Array[StringName] = []
## Total clock minutes at which the planned night began.
var _nightfall: float = 0.0
## Save IDs of the infected it sent.
var _owned: Dictionary[StringName, bool] = {}
## Enemies that have not appeared yet, each {"enemy": ID, "at": Vector2}.
var _queue: Array[Dictionary] = []
var _entry: NightEntry = null
var _until_spawn: float = 0.0
var _until_orders: float = 0.0
var _until_slow_tick: float = 0.0
var _tuning: TuningTable = Content.tuning(&"director")


static func current(tree: SceneTree) -> NightDirector:
	return tree.get_first_node_in_group(GROUP) as NightDirector


static func events() -> DirectorEvents:
	return Events.domain(&"director") as DirectorEvents


func _enter_tree() -> void:
	add_to_group(GROUP)
	Events.world.phase_changed.connect(_on_phase_changed)
	Events.hideout.heat_changed.connect(_on_heat_changed)


func _ready() -> void:
	Services.save.register_section(SECTION, save_state, load_state)
	Events.player.spawned.connect(_on_player_spawned)


func _exit_tree() -> void:
	Events.world.phase_changed.disconnect(_on_phase_changed)
	Events.player.spawned.disconnect(_on_player_spawned)
	Events.hideout.heat_changed.disconnect(_on_heat_changed)
	_finish_events()


func player() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


func random() -> RandomNumberGenerator:
	return Rng.stream(STREAM)


## Minutes since nightfall.
func minute() -> float:
	return GameClock.total_minutes() - _nightfall


## In-game minutes until the next wave or event of this night, or INF when nothing is left.
func minutes_to_next() -> float:
	var result: float = INF
	if plan != null:
		for planned: Dictionary in plan.waves + plan.events:
			var ahead: float = (planned["minute"] as float) - minute()
			if ahead > 0.0:
				result = minf(result, ahead)
	return result


## A wave is due, on its way in, or still alive. Hordes and hunters that only pass do not count.
func is_attacking() -> bool:
	if plan == null:
		return false
	var is_due: Callable = func(wave: Dictionary) -> bool:
		return not wave["done"] as bool and (wave["minute"] as float) <= minute()
	return plan.waves.any(is_due) or is_waiting_to_spawn() or not attackers().is_empty()


func is_waiting_to_spawn() -> bool:
	return not _queue.is_empty()


## The infected it sent that are still alive.
func living() -> Array[Infected]:
	var result: Array[Infected] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected != null and has_sent(infected):
			result.append(infected)
	return result


## Whether the night has sent this one, and not the map.
func has_sent(infected: Infected) -> bool:
	return _owned.has(infected.save_id())


## Those that search for the player or attack the hideout on its orders. Hordes and hunters
## follow a will of their own.
func attackers() -> Array[Infected]:
	return living().filter(
		func(infected: Infected) -> bool: return not infected.def.has_tag(OWN_ORDERS)
	)


## The conditions of a night that begins now.
func conditions() -> NightConditions:
	var load_share: float = 0.0
	var someone: Node2D = player()
	if someone != null:
		var meter: MeterComponent = MeterComponent.of(someone, MeterComponent.VIRAL_LOAD)
		if meter != null:
			load_share = meter.value / meter.maximum
	var hottest: float = 0.0
	for heat: float in _heat.values():
		hottest = maxf(hottest, heat)
	return NightConditions.create(GameClock.day(), region(), hottest, load_share * 100.0)


## The region the player is in, or an empty name outside all maps.
func region() -> StringName:
	var someone: Node2D = player()
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if someone != null and location.bounds().has_point(someone.global_position):
			return StringName(location.region())
	return &""


func begin_night(with: NightPlan = null) -> void:
	end_night()
	var clock: TuningTable = Content.tuning(&"clock")
	var since: float = fposmod(
		GameClock.hour() - clock.number("phase_start.night"), GameClock.HOURS
	)
	_nightfall = GameClock.total_minutes() - since * 60.0
	plan = with
	if plan == null:
		var key: StringName = StringName("night_%d" % GameClock.day())
		plan = NightPlan.make(conditions(), Rng.fixed(STREAM, key), _recent_events)
	_recent_events.clear()
	for planned: Dictionary in plan.events:
		_recent_events.append(StringName(planned["id"] as String))
	_prepare_climbers()
	events().night_planned.emit(plan)


## Works out the climbing routes while the loading screen is up. For a whole region it takes
## far longer than a frame.
func _prepare_climbers() -> void:
	if player() == null:
		return
	var here: MapLocation = NightMapGrid.location_at(get_tree(), player().global_position)
	if here != null:
		NightjarClimbMap.of(here)


func end_night() -> void:
	plan = null
	_queue.clear()
	_finish_events()
	_set_siege(null)


## Lets enemies in, a few at each entry point. They appear one after another. Returns false
## when there is no hidden way in at the moment.
func send(enemies: Array[StringName]) -> bool:
	var per_entry: int = _tuning.integer("spawn.units_per_entry")
	var at: Vector2 = NightEntry.NOWHERE
	var ready_units: Array[Dictionary] = []
	for index: int in enemies.size():
		if index % per_entry == 0:
			at = _find_entry()
			if at == NightEntry.NOWHERE:
				return false
		ready_units.append({"enemy": enemies[index], "at": at})
	_queue.append_array(ready_units)
	return true


## Puts one infected into the world at once and gives it orders until dawn.
func spawn(enemy: StringName, at: Vector2, level: Layers.Level) -> Infected:
	var infected: Infected = InfectedSystem.current(get_tree()).spawn(enemy, at, level)
	if infected != null:
		_owned[infected.save_id()] = true
		events().infected_sent.emit(infected)
	return infected


## Starts an event now, whatever the plan says. Returns null when it cannot happen.
func start_event(def: NightEventDef) -> NightEvent:
	if player() == null or def.needs_home and NightSiege.home_around(player()) == null:
		return null
	var event: NightEvent = def.create()
	event.director = self
	if not event.begin():
		return null
	active_events.append(event)
	events().event_started.emit(def.id)
	return event


func save_state() -> Dictionary:
	var owned: Array[String] = []
	for infected: Infected in living():
		owned.append(String(infected.save_id()))
	var recent: Array[String] = []
	recent.assign(_recent_events)
	var planned: Variant = null
	if plan != null:
		planned = plan.to_dict()
	return {
		"heat": _heat.duplicate(),
		"nightfall": _nightfall,
		"owned": owned,
		"plan": planned,
		"recent_events": recent,
	}


func load_state(state: Dictionary) -> void:
	end_night()
	_heat.assign(state["heat"] as Dictionary)
	_nightfall = state["nightfall"] as float
	_owned.clear()
	for id: String in state["owned"]:
		_owned[StringName(id)] = true
	_recent_events.assign(state["recent_events"] as Array)
	if state["plan"] is Dictionary:
		plan = NightPlan.from_dict(state["plan"] as Dictionary)


func _physics_process(delta: float) -> void:
	if player() == null:
		return
	_until_slow_tick -= delta
	if _until_slow_tick <= 0.0:
		_until_slow_tick = SLOW_TICK_SECONDS
		_slow_tick()
	if plan == null:
		return
	_release_waves()
	_start_events()
	_spawn_next(delta)
	for event: NightEvent in active_events.duplicate():
		event.tick(delta)
		if event.is_over:
			_finish_event(event)
	_until_orders -= delta
	if _until_orders <= 0.0:
		_until_orders = _tuning.number("orders.every_seconds")
		siege.command(attackers(), player(), random())


func _slow_tick() -> void:
	if GameClock.phase() != GameClock.DAY:
		roof_watch.tick(self, SLOW_TICK_SECONDS)
	if GameClock.is_night():
		# A run may begin in the middle of a night.
		if plan == null:
			begin_night()
		siege.knows_roof = roof_watch.is_known
		var is_attacked: bool = is_waiting_to_spawn() or not attackers().is_empty()
		_set_siege(NightSiege.home_around(player()) if is_attacked else null)
	else:
		_clear_up()


## After dawn they vanish as soon as the player cannot see it.
func _clear_up() -> void:
	var near: float = Units.m(_tuning.number("dawn.remove_beyond_m"))
	for infected: Infected in living():
		var distance: float = infected.global_position.distance_to(player().global_position)
		if distance > near and entry_finder().is_hidden(infected.global_position):
			Services.save.mark_destroyed(infected.save_id())
			infected.queue_free()


func entry_finder() -> NightEntry:
	if _entry == null:
		_entry = NightEntry.new(WorldRoot.current(get_tree()))
	return _entry


## Nobody finds the player below the ground, so a wave would only fill the street above.
func _find_entry() -> Vector2:
	if LevelBody.level_of(player()) == Layers.Level.BELOW:
		return NightEntry.NOWHERE
	return entry_finder().find(player().global_position, random())


## Time that was slept through brings nothing: only waves from a moment ago still come.
func _release_waves() -> void:
	for index: int in plan.waves.size():
		var wave: Dictionary = plan.waves[index]
		if wave["done"] as bool or minute() < (wave["minute"] as float):
			continue
		var is_late: bool = (
			minute() > (wave["minute"] as float) + _tuning.number("waves.late_minutes")
		)
		if is_late or send(_enemies_in(wave)):
			wave["done"] = true
		if wave["done"] as bool and not is_late:
			events().wave_released.emit(index, NightPlan.units_in(wave))
		# At most one search for an entry in a frame.
		return


func _enemies_in(wave: Dictionary) -> Array[StringName]:
	var result: Array[StringName] = []
	var units: Dictionary = wave["units"]
	for id: String in units:
		var def: NightSpawnDef = (
			Content.registry(&"night_spawns").get_def(StringName(id)) as NightSpawnDef
		)
		for _unit: int in (units[id] as int) if def != null else 0:
			result.append(def.enemy)
	return result


func _start_events() -> void:
	for planned: Dictionary in plan.events:
		var late: float = minute() - (planned["minute"] as float)
		if planned["done"] as bool or late < 0.0:
			continue
		var def: NightEventDef = (
			Content.registry(&"night_events").get_def(StringName(planned["id"] as String))
			as NightEventDef
		)
		if def == null or late > _tuning.number("events.late_minutes"):
			planned["done"] = true
		elif start_event(def) != null:
			planned["done"] = true


func _spawn_next(delta: float) -> void:
	_until_spawn -= delta
	if _queue.is_empty() or _until_spawn > 0.0:
		return
	_until_spawn = _tuning.number("spawn.gap_seconds")
	if attackers().size() >= _tuning.integer("spawn.live_limit"):
		return
	var at: Vector2 = _queue[0]["at"]
	if not entry_finder().is_hidden(at):
		# The player came closer meanwhile, so everyone from there takes another way.
		var other: Vector2 = _find_entry()
		if other != NightEntry.NOWHERE:
			for unit: Dictionary in _queue:
				if unit["at"] == at:
					unit["at"] = other
		return
	spawn(_queue[0]["enemy"] as StringName, at, Layers.Level.STREET)
	_queue.pop_front()


func _set_siege(home: Node2D) -> void:
	siege.home = home
	var id: StringName = NightSiege.id_of(home) if home != null else &""
	if id == _siege_id:
		return
	var old: StringName = _siege_id
	_siege_id = id
	if old != &"":
		Events.hideout.siege_ended.emit(old)
	if id != &"":
		Events.hideout.siege_started.emit(id)


func _finish_event(event: NightEvent) -> void:
	active_events.erase(event)
	event.finish()
	events().event_ended.emit(event.def.id)


func _finish_events() -> void:
	for event: NightEvent in active_events.duplicate():
		_finish_event(event)


func _on_player_spawned(_player: Node2D) -> void:
	_prepare_climbers()


func _on_phase_changed(_from: StringName, to: StringName) -> void:
	if to == GameClock.NIGHT and player() != null:
		begin_night()
	elif to != GameClock.NIGHT:
		end_night()


func _on_heat_changed(hideout_id: StringName, heat: float) -> void:
	_heat[String(hideout_id)] = heat
