class_name HumanBrain
extends RefCounted
## Decides what one person does. `think` runs a few times a second and makes decisions. `act`
## runs in every physics frame and only does what must be smooth: aiming, shooting, timers.

var body: Human = null
var tuning: TuningTable = Content.tuning(&"humans")
## Seconds in the current state.
var state_seconds: float = 0.0
var gunplay: HumanGunplay = null
var morale: HumanMorale = null
var chant: HumanChant = null

var _timer: float = 0.0
var _looking: bool = false
var _rest: float = 0.0
var _guard: float = 0.0
## Until it calls the others. Below 0 when it has.
var _until_call: float = -1.0


func _init(human: Human) -> void:
	body = human
	gunplay = HumanGunplay.new(human)
	morale = HumanMorale.new(human)
	chant = HumanChant.new(human)
	_timer = _random("idle.pause_min_s", "idle.pause_max_s")
	Events.combat.attack_started.connect(_on_attack_started)


## Called once after every change of state.
func enter(state: Human.State) -> void:
	state_seconds = 0.0
	_looking = false
	body.mover.face(Vector2.INF)
	if state != Human.State.FIGHT:
		body.attacker.set_blocking(false)
	match state:
		Human.State.IDLE:
			body.mover.stop()
			body.senses.forget()
			_timer = _random("idle.pause_min_s", "idle.pause_max_s")
		Human.State.FIGHT:
			body.play(body.def.sound_notice)
			body.mover.stop()
			if body.squad == null:
				gunplay.reset()
				_until_call = body.traits.call_seconds


func think(delta: float) -> void:
	match body.state:
		Human.State.IDLE:
			_think_idle(delta)
		Human.State.INVESTIGATE:
			_think_investigate(delta)
		Human.State.FIGHT:
			_think_fight(delta)
		Human.State.SURRENDER:
			morale.think_surrender(delta)
		Human.State.FLEE:
			morale.think_flee(delta)


func act(delta: float) -> void:
	state_seconds += delta
	match body.state:
		Human.State.FIGHT:
			_act_fight(delta)
		Human.State.STAGGER:
			_timer -= delta
			if _timer <= 0.0:
				_resume()


func hear(noise: NoiseEvent, _loudness: float) -> void:
	match body.state:
		Human.State.IDLE, Human.State.INVESTIGATE:
			investigate(noise.position)
		Human.State.FIGHT:
			var is_target: bool = (
				is_instance_valid(noise.source) and noise.source == body.senses.valid_target()
			)
			if is_target and not body.senses.sees_target:
				body.senses.last_known = noise.position


func hurt(info: DamageInfo) -> void:
	if body.has_given_up or morale.check(info.source as Node2D):
		return
	if body.senses.is_certain() and body.senses.valid_target() != null:
		if body.state != Human.State.STAGGER:
			body.set_state(Human.State.FIGHT)
	elif body.state == Human.State.IDLE:
		# Somebody it cannot see, or fire. It looks where the hit came from.
		var back: Vector2 = -info.direction * Units.m(tuning.number("investigate.after_hit_m"))
		investigate(body.global_position + back)


func stagger(seconds: float) -> void:
	chant.interrupt()
	if body.has_given_up:
		return
	body.set_state(Human.State.STAGGER)
	_timer = seconds


func investigate(point: Vector2) -> void:
	body.set_state(Human.State.INVESTIGATE)
	state_seconds = 0.0
	_looking = false
	body.mover.face(Vector2.INF)
	body.mover.go_to(point, body.def.investigate_speed_mps)


# --- Calm


func _think_idle(delta: float) -> void:
	if _notice(delta) or body.mover.moving:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = _random("idle.pause_min_s", "idle.pause_max_s")
		body.mover.go_to(_next_stop(), body.def.wander_speed_mps)


## Where it strolls next.
func _next_stop() -> Vector2:
	var stop: Vector2 = body.next_on_route()
	if stop.is_finite():
		return stop
	var reach: float = Units.m(tuning.number("idle.wander_radius_m"))
	return body.home + Vector2.from_angle(_draw(0.0, TAU)) * _draw(0.0, reach)


func _think_investigate(delta: float) -> void:
	if _notice(delta):
		return
	if _looking:
		_timer -= delta
		# Looks one way, then the other.
		var side: float = 1.0 if _timer > tuning.number("investigate.look_s") / 2.0 else -1.0
		var angle: float = body.global_rotation + side * PI / 3.0
		body.mover.face(body.global_position + Vector2.from_angle(angle) * Units.PER_METRE)
		if _timer <= 0.0:
			body.set_state(Human.State.IDLE)
	elif not body.mover.moving or state_seconds > tuning.number("investigate.give_up_s"):
		body.mover.stop()
		_looking = true
		_timer = tuning.number("investigate.look_s")


## Looks for foes. Returns true when that changed what it is doing.
func _notice(delta: float) -> bool:
	var senses: HumanSenses = body.senses
	senses.look(delta)
	if senses.is_certain() and senses.sees_target:
		body.set_state(Human.State.FIGHT)
		return true
	if senses.sees_target and senses.awareness >= tuning.number("sense.suspicious_at"):
		# Stops and stares, which is the player's moment to get away.
		body.mover.stop()
		body.mover.face(senses.last_known)
		return true
	if body.state == Human.State.IDLE and senses.awareness >= tuning.number("sense.curious_at"):
		investigate(senses.last_known)
		return true
	if body.state == Human.State.IDLE:
		body.mover.face(Vector2.INF)
	return false


# --- Fighting


func _think_fight(delta: float) -> void:
	var senses: HumanSenses = body.senses
	senses.look(delta)
	if senses.valid_target() == null:
		senses.forget()
		body.set_state(Human.State.IDLE)
	elif not senses.sees_target and senses.awareness <= 0.0:
		investigate(senses.last_known)
	elif body.gun != null:
		gunplay.move(delta)
	elif not chant.think(delta):
		_move_brawler()


func _move_brawler() -> void:
	var senses: HumanSenses = body.senses
	var close: float = body.traits.strike_range_m * tuning.number("fight.close_share")
	body.mover.face(senses.last_known if senses.sees_target else Vector2.INF)
	body.mover.go_to(
		senses.last_known, body.def.chase_speed_mps, close if senses.sees_target else -1.0
	)


func _act_fight(delta: float) -> void:
	_rest -= delta
	_guard -= delta
	body.attacker.set_blocking(_guard > 0.0)
	if _until_call >= 0.0:
		_until_call -= delta
		if _until_call < 0.0 and body.squad == null:
			body.system.raise_alarm(body)
			NoiseEmitter.of(body).emit_noise(&"noise.humans.shout")
			body.say(&"contact")
	var target: Node2D = body.senses.valid_target()
	if target == null:
		return
	# Between two looks the eyes follow, but not to the other end of the street.
	var jump: float = body.senses.last_known.distance_to(target.global_position)
	var sees: bool = body.senses.sees_target and jump < Units.m(1.5)
	if sees:
		body.senses.last_known = target.global_position
	if sees and not chant.is_going() and _strike(target):
		return
	if body.gun != null:
		var on_target: bool = sees and body.mover.is_facing(target.global_position, 8.0)
		if not on_target and gunplay.is_suppressing():
			on_target = body.mover.is_facing(body.senses.last_known, 8.0)
		var was_loaded: bool = not body.gun.is_reloading()
		body.gun.advance(delta, on_target, body.senses.last_known)
		if was_loaded and body.gun.is_reloading():
			body.say(&"reload")


## Hits somebody within reach. A gun is a club at that distance.
func _strike(target: Node2D) -> bool:
	if body.global_position.distance_to(target.global_position) > _strike_range():
		return false
	if _rest <= 0.0 and body.mover.is_facing(target.global_position, 35.0):
		if body.attacker.attack_light():
			_rest = body.traits.strike_rest_s * _draw(0.8, 1.4)
	return body.gun == null or body.attacker.is_busy()


func _strike_range() -> float:
	return Units.m(body.traits.strike_range_m)


## Raises the guard against a swing that is aimed at it.
func _on_attack_started(attacker: Node, kind: StringName) -> void:
	if not is_instance_valid(body) or body.state != Human.State.FIGHT or kind == &"shoot":
		return
	if attacker != body.senses.valid_target() or body.attacker.is_busy():
		return
	var gap: float = body.global_position.distance_to((attacker as Node2D).global_position)
	if gap <= _strike_range() * 1.5 and _draw(0.0, 1.0) < body.traits.block_chance:
		_guard = tuning.number("fight.guard_s")


func _resume() -> void:
	if body.senses.valid_target() != null and body.senses.awareness > 0.0:
		body.set_state(Human.State.FIGHT)
	else:
		body.set_state(Human.State.IDLE)


# --- Helpers


func _random(from_key: String, to_key: String) -> float:
	return _draw(tuning.number(from_key), tuning.number(to_key))


func _draw(from: float, to: float) -> float:
	return Rng.stream(&"humans").randf_range(from, to)
