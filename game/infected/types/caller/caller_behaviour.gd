class_name CallerBehaviour
extends InfectedAmbusher
## Stands in the dark and calls for help in a borrowed voice. Each Caller knows one sentence and
## never says another, which is how to tell it from a person. Whoever comes to help is seized.
##
## It also comes to doors, see CallerKnock.

const SPEAKER: StringName = &"caller.speaker"
const LINES: int = 5
const DOOR_REACH_M: float = 1.0

## What it says, always the same.
var line: StringName = &""

## Set while somebody else decides when it speaks, such as at a door.
var is_prompted: bool = false

var _lunge_mps: float = 0.0


func setup(infected: Infected) -> void:
	super(infected)
	line = line_for(body.save_id())
	var agent: NavigationAgent2D = body.get_node("Agent")
	agent.max_speed = maxf(agent.max_speed, Units.m(body.def.param("pounce_mps")))


## The sentence of a Caller follows from its ID, so it is the same after loading a save.
static func line_for(save_id: StringName) -> StringName:
	return StringName("caller.line_%d" % (String(save_id).hash() % LINES + 1))


func cry(what: String) -> void:
	if what != "call" or not is_waiting():
		super(what)
	elif not is_prompted and _is_worth_calling():
		speak()


## On its way to a door it follows no other sound, not even that of a door it opened itself.
func hear(noise: NoiseEvent, loudness: float) -> void:
	if not is_prompted or body.state != Infected.State.IDLE:
		super(noise, loudness)


## Says its sentence aloud.
func speak() -> void:
	super.cry("call")
	Events.ui.subtitle_requested.emit(SPEAKER, line, body.def.param("line_seconds"))


## Sends it to a place to lie in wait there. A prompted one is silent unless told to speak.
func wait_at(place: Vector2, prompted: bool = false) -> void:
	is_prompted = prompted
	body.home = place
	body.perception.forget()
	body.set_state(Infected.State.IDLE)


## Only for somebody near enough to come, who has not seen what is calling.
func _is_worth_calling() -> bool:
	for candidate: Node2D in body.system.targets():
		if not candidate.is_in_group(Groups.PLAYER):
			continue
		if LevelBody.level_of(candidate) != LevelBody.level_of(body):
			continue
		if _distance_m(candidate) <= body.def.param("lure_reach_m"):
			return not SensesSystem.current(body.get_tree()).player_sees(body)
	return false


## It still knows what a door is for, as long as it is not locked.
func _think_idle(delta: float) -> void:
	var ahead: Vector2 = Vector2.from_angle(body.global_rotation) * Units.m(DOOR_REACH_M)
	if body.mover.moving:
		var door: MapDoor = barrier_towards(body.global_position + ahead, DOOR_REACH_M) as MapDoor
		if door != null and not door.is_open:
			door.open()
	super(delta)


func _special_begins() -> void:
	# An agent that never had a goal reports no velocity, and then the body would stand still.
	var ahead: Vector2 = Vector2.from_angle(body.global_rotation) * Units.PER_METRE
	(body.get_node("Agent") as NavigationAgent2D).target_position = body.global_position + ahead
	_timer = body.def.param("pounce_seconds")
	_lunge_mps = body.def.param("pounce_mps")
	_strike_with(
		body.def.param("pounce_damage"),
		body.def.attack_type,
		body.def.attack_knockback_m,
		body.def.param("pounce_stagger")
	)


func _special_runs(_delta: float) -> bool:
	if _timer <= 0.0:
		return false
	body.mover.lunge(_lunge_mps)
	return true
