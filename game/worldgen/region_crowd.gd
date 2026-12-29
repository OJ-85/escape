class_name RegionCrowd
extends Node
## Puts the infected of a RegionPopulation on the streets around the player, always out of
## sight, and turns them back into numbers when the player has moved on.

var population: RegionPopulation = null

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


func _ready() -> void:
	_system = InfectedSystem.current(get_tree())
	_last_minutes = GameClock.total_minutes()
	var state: Dictionary = RegionService.current().open_crowd(self, region_id())
	if state.is_empty() or not population.load_state(state):
		population.populate()
	else:
		_restore(state["live"] as Array)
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
		var infected: Infected = _spawn(entry["type"] as int, at)
		infected.global_rotation = _random.randf() * TAU


func _spawn(type: int, at: Vector2) -> Infected:
	var asleep: bool = _system.sunlight > 0.5
	var infected: Infected = _system.spawn(
		population.types[type], at, Layers.Level.STREET, &"", asleep
	)
	# This class saves them, so the save must not know them one by one.
	var saveable: Saveable = infected.get_node("Saveable") as Saveable
	saveable.remove_from_group(Groups.SAVEABLE)
	saveable.save_id = &""
	saveable.respawn_scene = ""
	_live.append({"type": type, "infected": infected})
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
	if noise.team == &"infected" or noise.radius_m < _tuning.number("population.lure_min_m"):
		return
	population.hear(_plan.def.block_at(_plan.world_to_cell(noise.position)), noise.radius_m)


func _on_day_started(_day: int) -> void:
	population.refill()


# --- Saving


func save_state() -> Dictionary:
	var live: Array[Array] = []
	for entry: Dictionary in _live:
		if not is_instance_valid(entry["infected"]):
			continue
		var infected: Infected = entry["infected"]
		if infected.state != Infected.State.DEAD:
			var at: Vector2 = infected.global_position
			var health: float = HealthComponent.of(infected).health
			live.append([String(population.types[entry["type"]]), at.x, at.y, health])
	var state: Dictionary = population.save_state()
	state["live"] = live
	return state


## Those near the player were there before, so they come back even within sight.
func _restore(live: Array) -> void:
	for saved: Array in live:
		var type: int = population.types.find(StringName(saved[0] as String))
		if type >= 0:
			population.add_away(type)
			var infected: Infected = _spawn(type, Vector2(saved[1] as float, saved[2] as float))
			HealthComponent.of(infected).health = saved[3] as float
