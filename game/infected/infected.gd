class_name Infected
extends CharacterBody2D
## One infected. This is the body: its parts, its state and its reactions to hits. What it
## knows is in InfectedPerception, what it decides in InfectedBehaviour and how it moves in
## InfectedMover. InfectedSystem calls `advance`, less often when it is far from the player.

signal state_changed(from: State, to: State)

enum State { DORMANT, IDLE, INVESTIGATE, CHASE, ATTACK, STAGGER, DEAD }

## The gait of those whose legs are broken.
const CRAWL: StringName = &"crawl"

@export var def_id: StringName = &""
@export var start_dormant: bool = false
## When false, hits only cost health, and something else calls stagger() and knock_back().
@export var reacts_to_hits: bool = true

var def: EnemyDef = null
var state: State = State.IDLE
## Where it wanders and sleeps.
var home: Vector2 = Vector2.ZERO
## Each takes no arguments and returns a factor for the movement speed.
var speed_modifiers: Array[Callable] = []
## On a ladder or half way through a window. It neither decides nor strikes until it is over.
var has_hands_full: bool = false
## Runs to where a sprinting player will be, not to where the player is. Set by whoever spawned it.
var cuts_off_runners: bool = false

var system: InfectedSystem = null
var perception: InfectedPerception = null
var behaviour: InfectedBehaviour = null
var mover: InfectedMover = null

var detail: InfectedSystem.Detail = InfectedSystem.Detail.FULL
## Game time that has passed since the last advance. Kept by InfectedSystem.
var pending_seconds: float = 0.0
## Decides in which frames it is advanced. Set by InfectedSystem.
var turn_offset: int = -1

var _tuning: TuningTable = Content.tuning(&"infected")
var _think_seconds: float = 0.0
var _stagger_points: float = 0.0
var _corpse_seconds: float = 0.0
var _visual: Node2D = null
var _last_step_at: Vector2 = Vector2.INF
var _since_step: float = 0.0

@onready var _health: HealthComponent = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _hitbox: Hitbox = $Hitbox
@onready var _saveable: Saveable = $Saveable
@onready var _sensor: LightSensor = $LightSensor


func _ready() -> void:
	home = global_position
	perception = InfectedPerception.new(self)
	mover = InfectedMover.new(self, $Agent as NavigationAgent2D)
	LevelBody.follow(self, mover.apply_level)
	_health.damaged.connect(_on_damaged)
	_health.died.connect(_on_died)
	_hitbox.landed.connect(_on_strike_landed)
	# One created by loading a save gets its definition from load_state instead.
	if def_id != &"":
		_apply_def()
		set_state(State.DORMANT if start_dormant else State.IDLE)


## Moves its life forward. Called by InfectedSystem with the time since the last call.
func advance(delta: float) -> void:
	if def == null:
		return
	if state == State.DEAD:
		_corpse_seconds -= delta
		if _corpse_seconds <= 0.0:
			queue_free()
		return
	_stagger_points = maxf(_stagger_points - _tuning.number("poise_recovery_per_s") * delta, 0.0)
	_think_seconds += delta
	if _think_seconds >= system.think_interval(detail):
		if not has_hands_full:
			behaviour.think(_think_seconds)
		_think_seconds = 0.0
	if not has_hands_full:
		behaviour.act(delta)
	mover.step(delta, speed_scale())
	_make_steps()


func hear(noise: NoiseEvent) -> void:
	if def == null or state == State.DEAD or noise.source == self:
		return
	var loudness: float = perception.loudness_of(noise)
	if loudness > 0.0:
		behaviour.hear(noise, loudness)


func set_state(to: State) -> void:
	var from: State = state
	if from == State.DEAD:
		return
	if from == State.ATTACK and to != State.ATTACK:
		end_strike()
	var was_hunting: bool = _is_hunting(from)
	state = to
	behaviour.enter(to)
	if from == to:
		return
	if _visual != null and _visual.has_method(&"show_state"):
		_visual.call(&"show_state", to)
	if to == State.ATTACK:
		show_swing()
	state_changed.emit(from, to)
	if _is_hunting(to) != was_hunting:
		_report_hunt(not was_hunting)


## Factor on its speed from sunlight, wounds and effects.
func speed_scale() -> float:
	var scale_now: float = lerpf(1.0, def.daylight_speed, system.sunlight * _sensor.exposure)
	for modifier: Callable in speed_modifiers:
		scale_now *= modifier.call() as float
	return scale_now


## Interrupts whatever it does.
func stagger(seconds: float) -> void:
	if state != State.DEAD:
		_stagger_points = 0.0
		behaviour.stagger(seconds)


## Holds up the blow it is winding up.
func delay_attack(seconds: float) -> void:
	if state == State.ATTACK:
		behaviour.delay_attack(seconds)


## Its body made of parts, or null while a placeholder stands in for it.
func rig() -> ArtRig:
	return _visual as ArtRig


## Whether its legs are broken and it drags itself along. Creatures without a crawl, such as the
## brute, only slow down.
func is_crawling() -> bool:
	return rig() != null and rig().has_animation(CRAWL) and _has_broken_legs()


func _has_broken_legs() -> bool:
	return CombatBody.of(self).is_broken(CombatDamage.LEGS)


func _on_limb_broken(limb: StringName) -> void:
	if limb != CombatDamage.LEGS or not is_crawling() or state == State.DEAD:
		return
	rig().set_only_gait(CRAWL)
	# It goes down before it comes on again.
	CombatBody.of(self).stagger.call_deferred(_tuning.number("crawl.fall_seconds"))


## Has its rig show the attack that its behaviour winds up.
func show_swing() -> void:
	var look: ArtRig = rig()
	if look == null:
		return
	var clip: StringName = behaviour.attack_animation()
	if look.has_animation(clip):
		look.swing(clip, behaviour.seconds_to_blow(), behaviour.seconds_after_blow())


func knock_back(direction: Vector2, metres: float) -> void:
	if state != State.DEAD and metres > 0.0:
		mover.knock_back(direction, metres)


## Makes the attack dangerous until end_strike.
func strike() -> void:
	var info: DamageInfo = DamageInfo.create(def.attack_damage, def.attack_type, self, def.team)
	info.direction = Vector2.from_angle(global_rotation)
	info.knockback = def.attack_knockback_m
	info.stagger = def.attack_stagger
	info.amount *= CombatBody.of(self).damage_multiplier()
	info.meta[&"enemy"] = def.id
	_hitbox.activate(info)


func end_strike() -> void:
	_hitbox.deactivate()


func play(sound: StringName) -> void:
	if sound != &"":
		Services.audio.play_at(sound, global_position, LevelBody.level_of(self))


func save_id() -> StringName:
	return _saveable.save_id


func save_state() -> Dictionary:
	return {
		"def": String(def_id),
		"health": _health.health,
		"dormant": state == State.DORMANT,
		"position": [global_position.x, global_position.y],
		"rotation": global_rotation,
		"home": [home.x, home.y],
		"body": CombatBody.of(self).save_state(),
	}


## A chase is not saved. It wakes up idle where it stood, which is kinder to the player.
func load_state(data: Dictionary) -> void:
	def_id = StringName(data["def"] as String)
	_apply_def()
	_health.health = data["health"] as float
	global_position = _to_vector(data["position"] as Array)
	global_rotation = data["rotation"] as float
	home = _to_vector(data["home"] as Array)
	velocity = Vector2.ZERO
	if data.has("body"):
		CombatBody.of(self).load_state(data["body"] as Dictionary)
		if is_crawling():
			rig().set_only_gait(CRAWL)
	perception.forget()
	var dormant: bool = data["dormant"] as bool
	set_state(State.DORMANT if dormant else State.IDLE)


func _apply_def() -> void:
	def = Content.enemies.get_def(def_id) as EnemyDef
	_health.max_health = def.health
	_health.health = def.health
	_hurtbox.team = def.team
	_hitbox.team = def.team
	var combat_body: CombatBody = CombatBody.of(self)
	combat_body.profile = def.body
	if not combat_body.limb_broken.is_connected(_on_limb_broken):
		combat_body.limb_broken.connect(_on_limb_broken)
	combat_body.overrides = {"poise": def.poise, "stagger_seconds": def.stagger_seconds}
	# Shapes are shared between instances of a scene, so each body gets its own.
	var body_shape: CircleShape2D = CircleShape2D.new()
	body_shape.radius = Units.m(def.radius_m)
	($Shape as CollisionShape2D).shape = body_shape
	($Hurtbox/Shape as CollisionShape2D).shape = body_shape
	var reach: float = Units.m(def.attack_range_m)
	var hit_shape: CircleShape2D = CircleShape2D.new()
	hit_shape.radius = reach * 0.4
	var hit_node: CollisionShape2D = $Hitbox/Shape
	hit_node.shape = hit_shape
	hit_node.position.x = reach * 0.7
	mover.apply_def(def)
	# A loaded game builds the behaviour anew. What the old one added to the health has to go
	# with it, because a modifier without its owner stops every hit from counting.
	behaviour = null
	_health.modifiers.assign(
		_health.modifiers.filter(func(modifier: Callable) -> bool: return modifier.is_valid())
	)
	behaviour = InfectedBehaviour.new()
	if def.behaviour != "":
		behaviour = (load(def.behaviour) as GDScript).new() as InfectedBehaviour
	behaviour.setup(self)
	_show_visual()


func _show_visual() -> void:
	if _visual != null:
		_visual.queue_free()
	if def.visual != "":
		_visual = (load(def.visual) as PackedScene).instantiate() as Node2D
	else:
		_visual = InfectedVisual.new(def)
	add_child(_visual)


func _on_damaged(info: DamageInfo) -> void:
	play(def.sound_hurt)
	if _visual != null and _visual.has_method(&"flinch"):
		_visual.call(&"flinch", info.direction)
	if _health.is_dead():
		return
	if is_instance_valid(info.source) and info.source is Node2D and info.team != def.team:
		perception.alert_to(info.source as Node2D)
		if state != State.ATTACK and state != State.STAGGER:
			set_state(State.CHASE)
	elif state == State.DORMANT:
		# Pain without a culprit, such as fire, still wakes it.
		behaviour.investigate(global_position)
	if not reacts_to_hits:
		return
	knock_back(info.direction, info.knockback)
	_stagger_points += info.stagger
	if _stagger_points >= def.poise:
		stagger(def.stagger_seconds)


func _on_died(info: DamageInfo) -> void:
	play(def.sound_death)
	set_state(State.DEAD)
	CombatFall.start(rig(), info)
	# The dead lie below everything that still moves.
	_visual.z_index = -1
	_corpse_seconds = _tuning.number("corpse_s")
	remove_from_group(Groups.INFECTED)
	add_to_group(InfectedSystem.CORPSES)
	_hurtbox.enabled = false
	($Shape as CollisionShape2D).set_deferred(&"disabled", true)
	($Agent as NavigationAgent2D).avoidance_enabled = false
	_saveable.mark_destroyed()


func _on_strike_landed(hurtbox: Hurtbox, info: DamageInfo) -> void:
	var target: Node = Components.entity_of(hurtbox)
	CombatImpact.show(self, target, info, _tuning.number("strike_hit_stop_s"))


## Only near the player, because nobody hears the rest.
func _make_steps() -> void:
	if def.sound_step == &"" or detail != InfectedSystem.Detail.FULL:
		_last_step_at = Vector2.INF
		return
	if _last_step_at != Vector2.INF:
		_since_step += global_position.distance_to(_last_step_at)
	_last_step_at = global_position
	if _since_step >= Units.m(def.step_m):
		_since_step = 0.0
		play(def.sound_step)


func _is_hunting(in_state: State) -> bool:
	return in_state == State.CHASE or in_state == State.ATTACK or in_state == State.STAGGER


func _report_hunt(started: bool) -> void:
	var prey: Node2D = perception.target if is_instance_valid(perception.target) else null
	if prey == null or not prey.is_in_group(Groups.PLAYER):
		return
	if started:
		Events.senses.player_noticed.emit(self)
	else:
		Events.senses.player_lost.emit(self)


func _to_vector(pair: Array) -> Vector2:
	return Vector2(pair[0] as float, pair[1] as float)
