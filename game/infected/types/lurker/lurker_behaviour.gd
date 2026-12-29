extends InfectedAmbusher
## Clings to the ceiling of a dark room, unseen, and drops on whoever walks below. Held in a beam
## of light it loses its grip and falls, stunned. On the ground it is weak.

## How long light has been on it.
var _lit_seconds: float = 0.0


func enter(state: Infected.State) -> void:
	super(state)
	_lit_seconds = 0.0
	# Nothing on the ground reaches the ceiling. The dead have theirs turned off already.
	if state != Infected.State.DEAD:
		(body.get_node("Hurtbox") as Hurtbox).enabled = state != Infected.State.DORMANT


func act(delta: float) -> void:
	super(delta)
	if not is_waiting():
		return
	var is_lit: bool = LightSensor.of(body).exposure >= body.def.param("reveal_exposure")
	_lit_seconds = _lit_seconds + delta if is_lit else 0.0
	if _lit_seconds >= body.def.param("grip_seconds"):
		_fall()


func _special_begins() -> void:
	_timer = body.def.attack_active_s
	_land()
	_strike_with(
		body.def.param("drop_damage"),
		body.def.attack_type,
		body.def.attack_knockback_m,
		body.def.param("drop_stagger")
	)


func _special_runs(_delta: float) -> bool:
	return _timer > 0.0


## Only for somebody who is there to shine at it. Daylight alone does not bring it down.
func _fall() -> void:
	_lit_seconds = 0.0
	var prey: Node2D = nearest_prey(body.def.param("fall_notice_m"))
	if prey == null:
		return
	_land()
	body.perception.alert_to(prey)
	CombatBody.of(body).stagger(body.def.param("fall_stagger_s"))


func _land() -> void:
	NoiseEmitter.of(body).emit_noise(&"noise.infected.land")
	var level: Layers.Level = LevelBody.level_of(body)
	Events.fx.effect_requested.emit(&"fx.dust", body.global_position, level, {})
