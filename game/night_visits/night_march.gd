extends NightEvent
## People come through in the dark: scavengers who want what is in the hideout, soldiers on
## their way somewhere, or the Choir with its lamps. Each fights whom it always fights.
##
## Params: `enemies`, `line_key`, `lasts_seconds`, `to_home` for those who come for the player,
## and `pass_m` for the others: how far from the player their way leads.

const ORDERS_SECONDS: float = 6.0

var _people: Array[HumanUnit] = []
var _goals: Array[Vector2] = []
var _next_goal: int = 0
var _until_orders: float = 0.0
var _seconds: float = 0.0


func begin() -> bool:
	var from: Vector2 = director.entry_finder().find(
		director.player().global_position, director.random()
	)
	if from == NightEntry.NOWHERE:
		return false
	var here: Vector2 = director.player().global_position
	if def.params.get("to_home", false):
		var step: NightDoorstep = NightDoorstep.of_home(NightSiege.home_around(director.player()))
		if step == null:
			return false
		_goals = [step.outside]
	else:
		var side: Vector2 = from.direction_to(here).orthogonal() * Units.m(def.param("pass_m"))
		_goals = [here + side, here + (here - from) + side]
	var index: int = 0
	for id: String in def.params["enemies"]:
		var aside: Vector2 = Vector2.from_angle(index * 2.4) * Units.m(0.5) * sqrt(index)
		var unit: HumanUnit = HumanSystem.current(director.get_tree()).spawn(
			StringName(id), from + aside, Layers.Level.STREET
		)
		EncounterStage.forget_in_saves(unit)
		_people.append(unit)
		index += 1
	var line: StringName = StringName(def.params["line_key"] as String)
	Events.ui.subtitle_requested.emit(&"", line, NpcRadio.reading_seconds(line))
	return true


func tick(delta: float) -> void:
	_seconds += delta
	_until_orders -= delta
	if _until_orders <= 0.0:
		_until_orders = ORDERS_SECONDS
		_command()
	if _seconds >= def.param("lasts_seconds") or _standing().is_empty():
		end()


## Whoever is out of sight is gone, and the others run until they are.
func finish() -> void:
	if not director.is_inside_tree() or director.player() == null:
		return
	for unit: HumanUnit in _standing():
		if director.entry_finder().is_hidden(unit.global_position):
			unit.queue_free()
		elif unit is Human and not unit.has_given_up:
			(unit as Human).brain.morale.flee(director.player())


func _command() -> void:
	var has_arrived: bool = false
	for unit: HumanUnit in _standing():
		var human: Human = unit as Human
		if human == null or not human.is_calm():
			continue
		human.brain.investigate(_goals[_next_goal])
		if human.global_position.distance_to(_goals[_next_goal]) < Units.m(3.0):
			has_arrived = true
	if has_arrived and _next_goal + 1 < _goals.size():
		_next_goal += 1


func _standing() -> Array[HumanUnit]:
	return _people.filter(
		func(unit: Variant) -> bool:
			return is_instance_valid(unit) and (unit as HumanUnit).is_active()
	)
