class_name CompanionChores
extends RefCounted
## What one companion does inside the hideout: stand about by day, work and take cover at night.

const WOOD: StringName = &"item.wood"
const REPAIR: StringName = &"repair"
const WATCH: StringName = &"watch"

var _brain: CompanionBrain = null
var _until_think: float = 0.0
var _goal: Vector2 = Vector2.INF
var _place: HideoutBarricade = null
var _mending: float = 0.0
var _call_rest: float = 0.0
var _is_in_shelter: bool = false
var _tuning: TuningTable = Content.tuning(&"companions")


func _init(brain: CompanionBrain) -> void:
	_brain = brain


func work(delta: float) -> void:
	_call_rest -= delta
	_until_think -= delta
	if _until_think <= 0.0:
		_until_think = 0.5
		_think()
	if is_instance_valid(_place):
		_mend(delta)
		return
	if not _goal.is_finite():
		return
	if _brain.is_at(_goal, 0.6):
		_brain.stop()
		_brain.sneak(_is_in_shelter)
	else:
		_brain.sneak(false)
		var speed: String = "follow.jog_mps" if _is_in_shelter else "follow.walk_mps"
		_brain.walk(_goal, _tuning.number(speed))


func _think() -> void:
	var home: CompanionHousehold = _brain.system.household
	var state: CompanionState = _brain.state
	if state.role == WATCH:
		_look_out(home)
	_place = null
	var is_danger: bool = home.is_in_danger()
	var is_breached: bool = home.intruder(0.0) != null
	if state.role == REPAIR and not is_breached:
		_place = _damaged(home)
		if _place != null:
			_is_in_shelter = false
			_goal = Vector2.INF
			return
	# The lookout stays up as long as the house holds.
	var takes_cover: bool = is_breached or (is_danger and state.role != WATCH)
	if takes_cover:
		if not _is_in_shelter or not _goal.is_finite():
			_goal = home.shelter(state, _brain.npc)
	else:
		_goal = home.spot_of(state, _brain.npc)
	_is_in_shelter = takes_cover


## The boards that need it most, or null.
func _damaged(home: CompanionHousehold) -> HideoutBarricade:
	var worst: HideoutBarricade = null
	var least: float = Content.tuning(&"hideout").number("barricade.repair_below")
	for place: HideoutBarricade in home.barricades():
		var health: HealthComponent = HealthComponent.of(place)
		# Whoever has begun goes on until it is whole.
		if place.is_built and health.health / health.max_health < least:
			worst = place
			least = health.health / health.max_health
	return worst


func _mend(delta: float) -> void:
	var home: CompanionHousehold = _brain.system.household
	var inside: Rect2 = home.state().bounds.grow(-Units.m(0.5))
	var at: Vector2 = _place.global_position.clamp(inside.position, inside.end)
	if not _brain.is_at(at, 0.9):
		_mending = 0.0
		_brain.walk(at, _tuning.number("follow.jog_mps"))
		return
	_brain.stop()
	_brain.npc.face(_place.global_position)
	_mending += delta * home.skill_factor(_brain.state)
	if _mending < _tuning.number("home.mend_seconds"):
		return
	_mending = 0.0
	var amount: float = _tuning.number("home.mend_health")
	if not home.take_from_stash(WOOD):
		# With what lies around, which does not hold as well.
		amount *= _tuning.number("home.mend_without_wood")
	HealthComponent.of(_place).heal(amount)
	_brain.play_work(0.4)
	var level: Layers.Level = LevelBody.level_of(_brain.npc)
	Services.audio.play_at(&"sfx.hideout.hammer", _place.global_position, level)
	_until_think = 0.0


## Calls out from which side they come.
func _look_out(home: CompanionHousehold) -> void:
	if _call_rest > 0.0 or not GameClock.is_night():
		return
	var infected: Infected = home.intruder(_tuning.number("home.watch_m"))
	if infected == null:
		return
	_call_rest = _tuning.number("home.watch_rest_seconds")
	var way: Vector2 = infected.global_position - home.state().bounds.get_center()
	var side: String = "east" if way.x > 0.0 else "west"
	if absf(way.y) > absf(way.x):
		side = "south" if way.y > 0.0 else "north"
	var text_key: StringName = StringName("companions.watch." + side)
	var seconds: float = NpcRadio.reading_seconds(text_key)
	Events.ui.subtitle_requested.emit(_brain.state.def.name_key(), text_key, seconds)
