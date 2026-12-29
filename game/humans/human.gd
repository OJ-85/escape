class_name Human
extends HumanUnit
## One person who fights. This is the body: its parts, its state and its reactions. What it
## decides is in HumanBrain, what it knows in HumanSenses and how it moves in HumanMover.

signal state_changed(from: State, to: State)

enum State { IDLE, INVESTIGATE, FIGHT, STAGGER, SURRENDER, FLEE, DEAD }

var state: State = State.IDLE
## Combat slows people down through these.
var speed_modifiers: Array[Callable] = []

var brain: HumanBrain = null
var mover: HumanMover = null
## Null for those who fight hand to hand.
var gun: HumanGun = null
## The others it fights with, or null.
var squad: HumanSquad = null

var _torch: HumanTorch = null

var _tuning: TuningTable = Content.tuning(&"humans")
var _think_seconds: float = 0.0
var _corpse_seconds: float = 0.0
var _last_step_at: Vector2 = Vector2.INF
var _since_step: float = 0.0

@onready var attacker: MeleeAttacker = $MeleeAttacker
## Lets the player spare somebody who has surrendered.
@onready var mercy: Interactable = $Mercy
@onready var rig: HumanRig = $Rig


func _ready() -> void:
	mover = HumanMover.new(self, $Agent as NavigationAgent2D)
	brain = HumanBrain.new(self)
	LevelBody.follow(self, mover.apply_level)
	attacker.move_started.connect(_on_move_started)
	super()


func apply_def() -> void:
	super()
	var body: CombatBody = CombatBody.of(self)
	body.profile = def.body
	body.overrides = {
		"poise": def.poise, "stagger_seconds": def.stagger_seconds, "weight": traits.weight
	}
	mover.apply_def(def)
	attacker.team = def.team
	attacker.moveset = MeleeMoveset.new(
		_tuning, traits.damage_type, "movesets.%s." % traits.moveset
	)
	var shooter: WeaponShooter = $WeaponShooter
	shooter.team = def.team
	gun = HumanGun.new(shooter, traits) if traits.has_gun() else null
	rig.dress(def, traits)
	if traits.torch and _torch == null:
		_torch = HumanTorch.new()
		add_child(_torch)


func advance(delta: float) -> void:
	if state == State.DEAD:
		_corpse_seconds -= delta
		if _corpse_seconds <= 0.0:
			queue_free()
		return
	_think_seconds += delta
	if _think_seconds >= _tuning.number("think_seconds"):
		brain.think(_think_seconds)
		_think_seconds = 0.0
	brain.act(delta)
	mover.step(delta, speed_scale())
	_make_steps()


func hear(noise: NoiseEvent, loudness: float) -> void:
	brain.hear(noise, loudness)


func warn(target: Node2D, at: Vector2) -> void:
	if not senses.is_certain():
		senses.alert_to(target, at)
	if state == State.IDLE or state == State.INVESTIGATE:
		set_state(State.FIGHT)


## A line for the subtitles, see HumanVoices.
func say(what: StringName) -> void:
	system.voices.say(self, what)


func is_calm() -> bool:
	return state == State.IDLE and super()


func set_state(to: State) -> void:
	var from: State = state
	if from == State.DEAD or from == to:
		return
	state = to
	brain.enter(to)
	rig.show_mood(self)
	state_changed.emit(from, to)
	_report_hunt(from, to)


## Called by CombatBody, which also stops the feet.
func stagger(seconds: float) -> void:
	if state != State.DEAD:
		if gun != null:
			gun.interrupt()
		brain.stagger(seconds)
		rig.play(&"stagger", seconds)


func speed_scale() -> float:
	var result: float = 1.0
	for modifier: Callable in speed_modifiers:
		result *= modifier.call() as float
	return result


func save_state() -> Dictionary:
	var data: Dictionary = super()
	data["given_up"] = has_given_up
	data["body"] = CombatBody.of(self).save_state()
	return data


func load_state(data: Dictionary) -> void:
	super(data)
	CombatBody.of(self).load_state(data["body"] as Dictionary)
	velocity = Vector2.ZERO
	has_given_up = data["given_up"] as bool
	if has_given_up:
		rig.hold(&"hand_r", &"")
	set_state(State.FLEE if has_given_up else State.IDLE)


func _on_damaged(info: DamageInfo) -> void:
	super(info)
	rig.flinch(info.direction)
	if not health.is_dead():
		brain.hurt(info)


func _on_died(info: DamageInfo) -> void:
	super(info)
	set_state(State.DEAD)
	mover.stop()
	velocity = Vector2.ZERO
	_corpse_seconds = _tuning.number("corpse_s")
	($Agent as NavigationAgent2D).avoidance_enabled = false
	rig.play(&"dead")
	HumanDrops.leave(self, not has_given_up)
	# The dead lie below everything that still moves.
	rig.z_index = -1


func _on_move_started(move: StringName) -> void:
	var seconds: float = 0.0
	for phase: String in ["windup_seconds", "active_seconds", "recovery_seconds"]:
		seconds += attacker.moveset.number(move, phase)
	rig.play(&"attack_light", seconds)


func _make_steps() -> void:
	if def.sound_step == &"":
		return
	if _last_step_at != Vector2.INF:
		_since_step += global_position.distance_to(_last_step_at)
	_last_step_at = global_position
	if _since_step >= Units.m(def.step_m):
		_since_step = 0.0
		play(def.sound_step)


func _report_hunt(from: State, to: State) -> void:
	var prey: Node2D = senses.valid_target()
	if prey == null or not prey.is_in_group(Groups.PLAYER):
		return
	if to == State.FIGHT and from != State.STAGGER:
		Events.senses.player_noticed.emit(self)
	elif from == State.FIGHT and to == State.INVESTIGATE:
		Events.senses.player_lost.emit(self)
