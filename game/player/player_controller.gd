class_name PlayerController
extends CharacterBody2D
## The player character: reads the input actions, moves, aims and makes footstep noise.
## Other features add to it through the `player` extension slot. See docs/features/player.md.

signal gait_changed(gait: PlayerMotor.Gait)
signal dodged(direction: Vector2)

var modifiers: PlayerModifiers = PlayerModifiers.new()
## The speed factors, directly on the root so features can find them without knowing this class.
var speed_modifiers: Array[Callable] = modifiers.speed
var stamina: PlayerStamina = null
var motor: PlayerMotor = null

var _tuning: TuningTable = Content.tuning(&"player")
var _locks: Dictionary[StringName, bool] = {}
var _dodge_buffer: float = 0.0
var _since_step: float = 0.0

@onready var camera: PlayerCamera = $Camera
@onready var _aim: PlayerAim = $Aim
@onready var _health: HealthComponent = $Health
@onready var _stamina_meter: MeterComponent = $Stamina
@onready var _viral_load: MeterComponent = $ViralLoad
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _noise: NoiseEmitter = $NoiseEmitter
@onready var _visual: CanvasItem = $Visual


func _ready() -> void:
	_stamina_meter.maximum = _tuning.number("stamina.maximum")
	_stamina_meter.value = _stamina_meter.maximum
	stamina = PlayerStamina.new(_stamina_meter, modifiers)
	motor = PlayerMotor.new(stamina, modifiers)
	_health.died.connect(_on_died)
	LevelBody.follow(self, _apply_level)
	Extensions.attach(&"player", self)


func _physics_process(delta: float) -> void:
	var active: bool = has_control()
	var move: Vector2 = Vector2.ZERO
	if active:
		move = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	_update_dodge(active, move, delta)
	var before: PlayerMotor.Gait = motor.gait
	var wants_sprint: bool = Input.is_action_pressed(&"sprint")
	velocity = motor.step(velocity, move, wants_sprint, Input.is_action_pressed(&"crouch"), delta)
	if motor.gait != before:
		gait_changed.emit(motor.gait)
	_hurtbox.enabled = not motor.is_invulnerable()
	move_and_slide()
	_after_moving(get_real_velocity().length(), delta)
	if active:
		_turn(move, delta)
	camera.aim_reach = _aim.reach() if active else Vector2.ZERO
	camera.motion = get_real_velocity() / Units.m(_tuning.number("sprint.speed_mps"))


## False while dead or while any lock is held.
func has_control() -> bool:
	return _locks.is_empty() and not _health.is_dead()


## Takes the controls away, for a cutscene, a stagger or a menu that does not pause.
## Control returns when every source has let go.
func set_control_lock(source: StringName, locked: bool) -> void:
	if locked:
		_locks[source] = true
	else:
		_locks.erase(source)


## Moves the player at once, for doors, travel and respawning.
func place(at: Vector2, level: Layers.Level) -> void:
	velocity = Vector2.ZERO
	global_position = at
	var world: WorldRoot = WorldRoot.current(get_tree())
	if world != null:
		world.change_level(self, level)
	else:
		LevelBody.of(self).level = level


func save_state() -> Dictionary:
	return {
		"position": [global_position.x, global_position.y],
		"level": LevelBody.level_of(self),
		"rotation": rotation,
		"health": _health.save_state(),
		"stamina": _stamina_meter.save_state(),
		"viral_load": _viral_load.save_state(),
	}


func load_state(state: Dictionary) -> void:
	_health.load_state(state["health"] as Dictionary)
	_stamina_meter.load_state(state["stamina"] as Dictionary)
	_viral_load.load_state(state["viral_load"] as Dictionary)
	rotation = state["rotation"] as float
	var at: Array = state["position"]
	var level: Layers.Level = int(state["level"] as float) as Layers.Level
	velocity = Vector2.ZERO
	global_position = Vector2(at[0] as float, at[1] as float)
	if level != LevelBody.level_of(self):
		LevelBody.of(self).level = level
		# The tree refuses to move a node that is still being added to it.
		place.call_deferred(global_position, level)


## A press just before a dodge is possible still counts.
func _update_dodge(active: bool, move: Vector2, delta: float) -> void:
	_dodge_buffer = maxf(_dodge_buffer - delta, 0.0)
	if not active:
		_dodge_buffer = 0.0
		return
	if Input.is_action_just_pressed(&"dodge"):
		_dodge_buffer = _tuning.number("dodge.buffer_seconds")
	if _dodge_buffer <= 0.0:
		return
	# Standing still, step back from whatever is in front.
	var direction: Vector2 = move if move != Vector2.ZERO else -transform.x
	if motor.try_dodge(direction):
		_dodge_buffer = 0.0
		_noise.emit_noise(&"noise.player.dodge")
		dodged.emit(direction.normalized())


## Costs and noise follow the distance really covered, so running into a wall is free.
func _after_moving(speed: float, delta: float) -> void:
	if motor.gait == PlayerMotor.Gait.SPRINT and speed > Units.m(_tuning.number("walk.speed_mps")):
		stamina.drain(_tuning.number("sprint.stamina_per_second") * delta)
	stamina.step(delta)
	if motor.gait == PlayerMotor.Gait.IDLE or motor.gait == PlayerMotor.Gait.DODGE:
		_since_step = 0.0
		return
	var gait_name: StringName = PlayerMotor.GAIT_NAMES[motor.gait]
	_since_step += speed * delta
	if _since_step < Units.m(_tuning.number("%s.step_m" % gait_name)):
		return
	_since_step = 0.0
	if motor.gait == PlayerMotor.Gait.SPRINT:
		_noise.emit_noise(&"noise.sprint")
	else:
		_emit_walk(_tuning.number("%s.noise_scale" % gait_name))


## A jog is a louder walk. The scale is put back, because perks and crouching own it.
func _emit_walk(scale_factor: float) -> void:
	var before: float = _noise.radius_scale
	_noise.radius_scale = before * scale_factor
	_noise.emit_noise(&"noise.walk")
	_noise.radius_scale = before


## Faces the aim. Without one, or in a sprint, faces the way it goes.
func _turn(move: Vector2, delta: float) -> void:
	if motor.gait == PlayerMotor.Gait.DODGE:
		return
	var direction: Vector2 = _aim.direction_from(global_position)
	if direction == Vector2.ZERO or motor.gait == PlayerMotor.Gait.SPRINT:
		direction = move
	if direction == Vector2.ZERO:
		return
	var turn: float = deg_to_rad(_tuning.number("turn_degrees_per_second")) * delta
	rotation = rotate_toward(rotation, direction.angle(), turn)


func _on_died(info: DamageInfo) -> void:
	Events.player.died.emit(info)


func _apply_level(level: Layers.Level) -> void:
	_visual.light_mask = Layers.light_bit(level)
