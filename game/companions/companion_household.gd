class_name CompanionHousehold
extends RefCounted
## Those who live in the player's hideout: which one it is, where everybody stands, what their
## work brings in and what it does for the house. Part of CompanionSystem.

const HIDEOUT_PREFIX: String = "hideout."

## The hideout where they live: the one that the player slept in last. Empty before the first.
var home_id: StringName = &""

## Made while the stash was out of reach, by item. It is put there later.
var _goods: Dictionary[StringName, int] = {}
var _system: CompanionSystem = null
var _tuning: TuningTable = Content.tuning(&"companions")


func _init(system: CompanionSystem) -> void:
	_system = system


func listen() -> void:
	Events.hideout.claimed.connect(_on_claimed)
	Events.hideout.slept.connect(_on_slept)
	Events.world.hour_passed.connect(_on_hour_passed)
	Events.world.phase_changed.connect(_on_phase_changed)


func exists() -> bool:
	return state() != null


## The hideout, or null while there is none.
func state() -> HideoutState:
	var hideouts: HideoutSystem = HideoutSystem.current(_system.get_tree())
	if home_id == &"" or hideouts == null:
		return null
	var home: HideoutState = hideouts.state_of(home_id)
	return home if home.is_claimed else null


func region() -> StringName:
	if _system.region_now() == &"":
		return &""
	return StringName("region." + String(home_id).get_slice(".", 1))


func covers(point: Vector2, level: Layers.Level) -> bool:
	var home: HideoutState = state()
	return home != null and _is_here() and home.covers(point, level)


## Everybody who is there now and can work.
func members() -> Array[CompanionState]:
	return _system.with_us().filter(
		func(person: CompanionState) -> bool: return person.is_home() and not person.is_down()
	)


func update() -> void:
	if not _goods.is_empty():
		_deliver()


## In-game minutes on foot. Another region counts as a whole day's work of walking.
func travel_minutes(person: CompanionState) -> float:
	if person.region != region():
		return _tuning.number("home.move_hours") * 60.0
	var way: float = Units.to_metres(person.position.distance_to(state().bounds.get_center()))
	# A second of play is a minute in the game.
	return way / _tuning.number("home.travel_mps")


## Gives somebody a spot of their own. False while the house is not there to stand in.
func settle(person: CompanionState, near: Node2D) -> bool:
	var home: HideoutState = state()
	if home == null or not _is_here():
		return false
	if not CompanionSpots.is_area_loaded(_system.get_tree(), home.bounds, home.level):
		return false
	person.region = region()
	person.level = home.level
	person.position = spot_of(person, near)
	return true


## Where they stand when there is nothing to do.
func spot_of(person: CompanionState, near: Node2D) -> Vector2:
	if person.home_spot.is_finite():
		return person.home_spot
	var home: HideoutState = state()
	var free: Array[Vector2] = _free_spots(near)
	if free.is_empty():
		return home.bounds.get_center()
	var apart: float = Units.m(_tuning.number("home.apart_m"))
	var taken: Array[Vector2] = []
	for other: CompanionState in _system.with_us():
		if other != person and other.home_spot.is_finite():
			taken.append(other.home_spot)
	var random: RandomNumberGenerator = Rng.fixed(&"companions.home", person.def.id)
	var first: int = random.randi_range(0, free.size() - 1)
	person.home_spot = free[first]
	for index: int in free.size():
		var at: Vector2 = free[(first + index) % free.size()]
		if taken.all(func(spot: Vector2) -> bool: return spot.distance_to(at) >= apart):
			person.home_spot = at
			break
	return person.home_spot


## The place furthest from every door, and not where somebody else already hides.
func shelter(person: CompanionState, near: Node2D) -> Vector2:
	var best: Vector2 = spot_of(person, near)
	var most: float = -INF
	var ways_in: Array[Vector2] = doors()
	for at: Vector2 in _free_spots(near):
		var distance: float = INF
		for door: Vector2 in ways_in:
			distance = minf(distance, door.distance_to(at))
		for other: CompanionState in members():
			if other != person and other.is_present():
				if other.body.global_position.distance_to(at) < Units.PER_METRE:
					distance -= Units.m(3.0)
		if distance > most:
			best = at
			most = distance
	return best


func barricades() -> Array[HideoutBarricade]:
	return HideoutSystem.current(_system.get_tree()).barricades(home_id)


func doors() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for place: HideoutBarricade in barricades():
		result.append(place.global_position)
	return result


## Whether the night has come for the house, or something has got in.
func is_in_danger() -> bool:
	var hideouts: HideoutSystem = HideoutSystem.current(_system.get_tree())
	return hideouts.is_besieged or not _awake_infected(0.0).is_empty()


## The first infected who is awake within a distance of the house, or null.
func intruder(within_m: float) -> Infected:
	var found: Array[Infected] = _awake_infected(within_m)
	return found[0] if not found.is_empty() else null


## Takes one from the stash, if it is there.
func take_from_stash(item: StringName) -> bool:
	var grid: ItemGrid = _stash()
	return grid != null and grid.remove(item, 1) > 0


## How much better than others somebody is at the work that they do.
func skill_factor(person: CompanionState) -> float:
	return _tuning.number("home.skilled_factor") if person.role == person.def.skill else 1.0


func save_state() -> Dictionary:
	var goods: Dictionary = {}
	for item: StringName in _goods:
		goods[String(item)] = _goods[item]
	return {"home": String(home_id), "goods": goods}


func load_state(data: Dictionary) -> void:
	home_id = StringName(data["home"] as String)
	_goods.clear()
	var goods: Dictionary = data["goods"]
	for item: String in goods:
		if Content.items.has(StringName(item)):
			_goods[StringName(item)] = int(goods[item] as float)


# --- Inside


func _is_here() -> bool:
	return region() == _system.region_now()


func _free_spots(near: Node2D) -> Array[Vector2]:
	var home: HideoutState = state()
	return CompanionSpots.indoors(near, home.bounds, home.level, doors())


func _awake_infected(within_m: float) -> Array[Infected]:
	var result: Array[Infected] = []
	var home: HideoutState = state()
	if home == null:
		return result
	for node: Node in _system.get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.state == Infected.State.DORMANT:
			continue
		if home.covers(infected.global_position, LevelBody.level_of(infected), within_m):
			result.append(infected)
	return result


func _on_claimed(hideout_id: StringName) -> void:
	if home_id == &"":
		home_id = hideout_id


## They move in where the player sleeps now, and take some hours for it.
func _on_slept(hideout_id: StringName, _hours: float) -> void:
	if hideout_id == home_id:
		return
	if not HideoutSystem.current(_system.get_tree()).state_of(hideout_id).is_claimed:
		return
	home_id = hideout_id
	for person: CompanionState in _system.with_us():
		if person.order == CompanionState.HOME:
			_system.remove_body(person)
			person.home_spot = Vector2.INF
			person.arrives = (GameClock.total_minutes() + _tuning.number("home.move_hours") * 60.0)


func _on_hour_passed(_day: int, _hour: int) -> void:
	if not exists():
		return
	var healed: float = _tuning.number("home.heal_per_hour")
	var watched: float = 0.0
	for person: CompanionState in members():
		if person.role == &"nurse":
			healed *= _tuning.number("home.nurse_factor")
		elif person.role == &"watch":
			watched += _tuning.number("home.watch_heat_per_hour") * skill_factor(person)
	for person: CompanionState in members():
		_system.heal(person.def.npc, healed)
	# At night the size of the siege has been decided.
	if watched > 0.0 and not GameClock.is_night():
		state().set_heat(state().heat - watched)


## The work of a day is in the stash in the morning.
func _on_phase_changed(_from: StringName, to: StringName) -> void:
	if to != GameClock.DAWN or not exists():
		return
	var names: PackedStringArray = []
	for person: CompanionState in members():
		var kinds: Dictionary = _tuning.table("home.goods")
		if not kinds.has(String(person.role)):
			continue
		var random: RandomNumberGenerator = Rng.stream(&"companions")
		var choices: Array = kinds[String(person.role)]
		var chosen: Dictionary = choices[random.randi_range(0, choices.size() - 1)]
		var item: StringName = StringName(chosen["item"] as String)
		var count: int = roundi((chosen["count"] as float) * skill_factor(person))
		_goods[item] = _goods.get(item, 0) + count
		names.append(Localization.text(person.def.name_key()))
	if not names.is_empty():
		Events.ui.toast_requested.emit(&"companions.toast.goods", {"names": ", ".join(names)})


func _deliver() -> void:
	var grid: ItemGrid = _stash()
	if grid == null:
		return
	for item: StringName in _goods.keys():
		var left: int = grid.add(ItemStack.create(item, _goods[item]))
		if left > 0:
			_goods[item] = left
		else:
			_goods.erase(item)


func _stash() -> ItemGrid:
	var home: HideoutState = state()
	if home == null or not _is_here():
		return null
	for node: Node in _system.get_tree().get_nodes_in_group(Groups.SAVEABLE):
		var box: HideoutStash = node.get_parent() as HideoutStash
		if box != null and home.covers(box.global_position, LevelBody.level_of(box)):
			return ItemStorage.of(box).grid
	return null
