class_name RegionCrowd
extends Node
## Puts the infected of a RegionPopulation on the streets around the player, always out of
## sight, and turns them back into numbers when the player has moved on.

## Members of a pack stand this close together, in cells.
const PACK_SPREAD: int = 4

var population: RegionPopulation = null
var packs: RegionPacks = null

var _plan: RegionPlan = null
var _fill: RegionFill = null
var _system: InfectedSystem = null
## Where the ones in the blocks near the player are waiting: {type, at}, by block.
var _waiting: Dictionary[Vector2i, Array] = {}
## The ones that are characters: {type, infected}.
var _live: Array[Dictionary] = []
var _until_check: float = 0.0
var _last_minutes: float = 0.0
var _random: RandomNumberGenerator = null
var _tuning: TuningTable = Content.tuning(&"worldgen")


## Call before it enters the tree, which must be when the world is there.
func setup(fill: RegionFill) -> void:
	_fill = fill
	_plan = fill.plan
	_random = Rng.stream(&"population")
	population = RegionPopulation.new(_plan, _random)
	packs = RegionPacks.new(fill)


func _ready() -> void:
	_system = InfectedSystem.current(get_tree())
	_last_minutes = GameClock.total_minutes()
	var state: Dictionary = RegionService.current().open_crowd(self, region_id())
	if state.is_empty() or not population.load_state(state):
		population.populate()
	else:
		_restore(state["live"] as Array)
		_restore_packs(state.get("live_packs", []) as Array)
	if not packs.load_state(state.get("packs", {}) as Dictionary):
		packs.deal(Rng.run_seed, GameClock.day())
	Events.senses.noise_emitted.connect(_on_noise)
	Events.world.day_started.connect(_on_day_started)


func _exit_tree() -> void:
	RegionService.current().close_crowd(self)


func region_id() -> StringName:
	return _plan.def.id


func live_count() -> int:
	return _live.size()


func _physics_process(delta: float) -> void:
	_until_check -= delta
	if _until_check > 0.0:
		return
	_until_check = _tuning.number("crowd.check_seconds")
	var now: float = GameClock.total_minutes()
	population.advance(maxf(now - _last_minutes, 0.0))
	_last_minutes = now
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player != null:
		update_around(player.global_position)


func update_around(at: Vector2) -> void:
	_let_go(at)
	_bring_out_packs(at)
	var reach: float = Units.m(_tuning.number("crowd.appear_max_m"))
	for y: int in _plan.def.blocks.y:
		for x: int in _plan.def.blocks.x:
			var block: Vector2i = Vector2i(x, y)
			var area: Rect2 = _area(block)
			if at.distance_to(at.clamp(area.position, area.end)) > reach:
				_waiting.erase(block)
				continue
			_match_waiting(block)
			_bring_out(block, at)


## Drops the dead, and those that are too far away.
func _let_go(at: Vector2) -> void:
	var limit: float = Units.m(_tuning.number("crowd.vanish_m"))
	for entry: Dictionary in _live.duplicate():
		if entry.has("pack"):
			_let_go_of_pack(entry, at, limit)
			continue
		var type: int = entry["type"]
		if not is_instance_valid(entry["infected"]):
			_live.erase(entry)
			population.lose(type)
			continue
		var infected: Infected = entry["infected"]
		if infected.state == Infected.State.DEAD:
			_live.erase(entry)
			population.lose(type)
		elif infected.global_position.distance_to(at) > limit:
			_live.erase(entry)
			var cell: Vector2i = _plan.world_to_cell(infected.global_position)
			population.put_back(_plan.def.block_at(cell), type)
			infected.queue_free()


## The members of a pack are not part of the population. The dead stay away until morning.
func _let_go_of_pack(entry: Dictionary, at: Vector2, limit: float) -> void:
	var infected: Infected = (
		entry["infected"] as Infected if is_instance_valid(entry["infected"]) else null
	)
	if infected == null or infected.state == Infected.State.DEAD:
		_live.erase(entry)
	elif infected.global_position.distance_to(at) > limit:
		_live.erase(entry)
		if not entry.get("is_old", false):
			var cell: Vector2i = _plan.world_to_cell(infected.global_position)
			packs.put_back(cell, entry["pack"] as StringName)
		infected.queue_free()


func _bring_out_packs(player_at: Vector2) -> void:
	var is_dark: bool = _system.sunlight < 0.5
	var near: Array[Dictionary] = packs.take_near(
		Vector2(_plan.world_to_cell(player_at)),
		_tuning.number("crowd.appear_min_m"),
		_tuning.number("crowd.vanish_m") - PACK_SPREAD,
		is_dark
	)
	for pack: Dictionary in near:
		for type: int in pack["members"]:
			_bring_out_member(pack["cell"] as Vector2i, packs.types[type], false)
		if is_dark:
			for type: int in packs.night_members():
				_bring_out_member(pack["cell"] as Vector2i, packs.types[type], true)


## `is_old` is for those who do not go back to their pack.
func _bring_out_member(middle: Vector2i, id: StringName, is_old: bool) -> void:
	if _live.size() < _tuning.integer("crowd.most"):
		var infected: Infected = _spawn_one(id, _plan.cell_to_world(_cell_beside(middle)), false)
		_make_hunter(infected)
		_live.append({"pack": id, "infected": infected, "is_old": is_old})


func _make_hunter(infected: Infected) -> void:
	infected.cuts_off_runners = true
	infected.speed_modifiers.append(func() -> float: return packs.speed_scale(_system.sunlight))


func _cell_beside(middle: Vector2i) -> Vector2i:
	for _try: int in 12:
		var off: Vector2i = Vector2i(
			_random.randi_range(-PACK_SPREAD, PACK_SPREAD),
			_random.randi_range(-PACK_SPREAD, PACK_SPREAD)
		)
		if _fill.cell_kind(middle + off) == RegionFill.Cell.OPEN:
			return middle + off
	return middle


## By day most of them hide in the dark, where nobody sees them.
func _share_outdoors() -> float:
	return lerpf(1.0, _tuning.number("crowd.outdoors_by_day"), _system.sunlight)


## Gives everyone who is outdoors in a block a place to wait, and nobody else.
func _match_waiting(block: Vector2i) -> void:
	var waiting: Array = _waiting.get_or_add(block, [])
	for type: int in population.types.size():
		var wanted: int = roundi(population.count(block, type) * _share_outdoors())
		var mine: Array = waiting.filter(
			func(entry: Dictionary) -> bool: return entry["type"] == type
		)
		for index: int in range(wanted, mine.size()):
			waiting.erase(mine[index])
		for _index: int in range(mine.size(), wanted):
			var cell: Vector2i = _free_cell(block)
			if cell != -Vector2i.ONE:
				waiting.append({"type": type, "at": _plan.cell_to_world(cell)})


func _bring_out(block: Vector2i, player_at: Vector2) -> void:
	var nearest: float = Units.m(_tuning.number("crowd.appear_min_m"))
	var farthest: float = Units.m(_tuning.number("crowd.appear_max_m"))
	for entry: Dictionary in _waiting[block].duplicate():
		var at: Vector2 = entry["at"]
		var distance: float = at.distance_to(player_at)
		if distance < nearest or distance > farthest:
			continue
		if _live.size() >= _tuning.integer("crowd.most"):
			return
		_waiting[block].erase(entry)
		population.take(block, entry["type"] as int)
		_spawn(entry["type"] as int, at)


func _spawn(type: int, at: Vector2) -> Infected:
	var infected: Infected = _spawn_one(population.types[type], at, _system.sunlight > 0.5)
	_live.append({"type": type, "infected": infected})
	return infected


func _spawn_one(id: StringName, at: Vector2, asleep: bool) -> Infected:
	var infected: Infected = _system.spawn(id, at, Layers.Level.STREET, &"", asleep)
	# This class saves them, so the save must not know them one by one.
	var saveable: Saveable = infected.get_node("Saveable") as Saveable
	saveable.remove_from_group(Groups.SAVEABLE)
	saveable.save_id = &""
	saveable.respawn_scene = ""
	infected.global_rotation = _random.randf() * TAU
	return infected


## A random cell of open ground between the places of a block, or (-1, -1).
func _free_cell(block: Vector2i) -> Vector2i:
	var corner: Vector2i = Vector2i.ONE * RegionDef.MARGIN + block * _plan.def.pitch()
	var last: int = _plan.def.pitch() - 1
	for _try: int in 12:
		var cell: Vector2i = (
			corner + Vector2i(_random.randi_range(0, last), _random.randi_range(0, last))
		)
		if _fill.cell_kind(cell) == RegionFill.Cell.OPEN:
			return cell
	return -Vector2i.ONE


func _area(block: Vector2i) -> Rect2:
	var pitch: int = _plan.def.pitch()
	var cells: Rect2 = Rect2(
		Vector2.ONE * RegionDef.MARGIN + Vector2(block * pitch), Vector2.ONE * pitch
	)
	return Rect2(
		_plan.def.corner() + cells.position * Units.PER_METRE, cells.size * Units.PER_METRE
	)


func _on_noise(noise: NoiseEvent) -> void:
	if noise.id == &"noise.sprint" and noise.source is Node2D:
		_call_packs(noise)
	if noise.team == &"infected" or noise.radius_m < _tuning.number("population.lure_min_m"):
		return
	population.hear(_plan.def.block_at(_plan.world_to_cell(noise.position)), noise.radius_m)


## A pack hears a runner from much farther away than others do, and comes. Whoever walks gets by.
func _call_packs(noise: NoiseEvent) -> void:
	var reach: float = Units.m(packs.hearing_m(_system.sunlight))
	for entry: Dictionary in _live:
		if not entry.has("pack") or not is_instance_valid(entry["infected"]):
			continue
		var infected: Infected = entry["infected"]
		if infected.global_position.distance_to(noise.position) > reach:
			continue
		match infected.state:
			Infected.State.IDLE, Infected.State.INVESTIGATE:
				infected.perception.alert_to(noise.source as Node2D)
				infected.set_state(Infected.State.CHASE)
			Infected.State.CHASE:
				infected.perception.alert_to(noise.source as Node2D)


func _on_day_started(day: int) -> void:
	population.refill()
	packs.deal(Rng.run_seed, day)
	# Those who are out already would otherwise be there twice.
	for entry: Dictionary in _live:
		entry["is_old"] = true


# --- Saving


func save_state() -> Dictionary:
	var live: Array[Array] = []
	var live_packs: Array[Array] = []
	for entry: Dictionary in _live:
		if not is_instance_valid(entry["infected"]):
			continue
		var infected: Infected = entry["infected"]
		if infected.state != Infected.State.DEAD and entry.has("pack"):
			var at: Vector2 = infected.global_position
			var left: float = HealthComponent.of(infected).health
			live_packs.append([String(entry["pack"] as StringName), at.x, at.y, left])
		elif infected.state != Infected.State.DEAD:
			var at: Vector2 = infected.global_position
			var health: float = HealthComponent.of(infected).health
			live.append([String(population.types[entry["type"]]), at.x, at.y, health])
	var state: Dictionary = population.save_state()
	state["live"] = live
	state["packs"] = packs.save_state()
	state["live_packs"] = live_packs
	return state


## Those near the player were there before, so they come back even within sight.
func _restore(live: Array) -> void:
	for saved: Array in live:
		var type: int = population.types.find(StringName(saved[0] as String))
		if type >= 0:
			population.add_away(type)
			var infected: Infected = _spawn(type, Vector2(saved[1] as float, saved[2] as float))
			HealthComponent.of(infected).health = saved[3] as float


func _restore_packs(live: Array) -> void:
	for saved: Array in live:
		var id: StringName = StringName(saved[0] as String)
		if packs.types.has(id):
			var at: Vector2 = Vector2(saved[1] as float, saved[2] as float)
			var infected: Infected = _spawn_one(id, at, false)
			HealthComponent.of(infected).health = saved[3] as float
			_make_hunter(infected)
			_live.append({"pack": id, "infected": infected})
