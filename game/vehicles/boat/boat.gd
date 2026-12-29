class_name Boat
extends CharacterBody2D
## A boat that the player steers. The hull takes the hits for everybody aboard. The left stick
## points the bow, `sprint` opens the engine up and `crouch` stops it. See docs/features/boat.md.

signal wrecked
## Ran into something, at this speed in metres per second.
signal bumped(speed_mps: float)

const SCENE: String = "res://game/vehicles/boat/boat.tscn"
const LOCK: StringName = &"boat"

var motor: BoatMotor = null
## Movement of the water, in world units per second.
var current: Vector2 = Vector2.ZERO
## Rain covers up the engine. A factor on how far it is heard.
var noise_scale: float = 1.0
var is_wrecked: bool = false
var tuning: TuningTable = Content.tuning(&"boat")

var _player: PlayerController = null
var _voice: int = AudioService.NO_VOICE
var _shown_gear: BoatMotor.Gear = BoatMotor.Gear.DRIFT
var _until_noise: float = 0.0
var _until_bump: float = 0.0

@onready var health: HealthComponent = $Health
@onready var look: BoatLook = $Look


func _ready() -> void:
	motor = BoatMotor.new(tuning.table("handling"))
	motor.heading = rotation
	health.max_health = tuning.number("hull")
	health.health = health.max_health
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_add_moonlight()
	_change_voice()


func _exit_tree() -> void:
	Services.audio.stop(_voice, 0.3)


func has_helmsman() -> bool:
	return is_instance_valid(_player)


## The player takes the helm, and cannot walk or fight until `leave`.
func board(player: PlayerController) -> void:
	_player = player
	_player.set_control_lock(LOCK, true)
	_carry()


func leave() -> void:
	if has_helmsman():
		_player.set_control_lock(LOCK, false)
	_player = null


func _physics_process(delta: float) -> void:
	var wish: Vector2 = Vector2.ZERO
	var gear: BoatMotor.Gear = BoatMotor.Gear.DRIFT
	if has_helmsman() and not is_wrecked and not HealthComponent.of(_player).is_dead():
		wish = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		gear = _wanted_gear()
	velocity = motor.step(wish, gear, current, delta)
	rotation = motor.heading
	_until_bump -= delta
	var before: Vector2 = velocity
	if move_and_slide():
		_hit(before)
	if has_helmsman():
		_carry()
	_sound(delta)


func _wanted_gear() -> BoatMotor.Gear:
	if Input.is_action_pressed(&"crouch"):
		return BoatMotor.Gear.DRIFT
	return BoatMotor.Gear.FULL if Input.is_action_pressed(&"sprint") else BoatMotor.Gear.SLOW


## What eyes that are used to the dark make out on open water. It is a plain light outside the
## group of light sources, so it gives nobody away.
func _add_moonlight() -> void:
	var glow: PointLight2D = PointLight2D.new()
	glow.texture = LightShape.texture(PI, 0.0)
	glow.texture_scale = (
		Units.m(tuning.number("moonlight.radius_m")) * 2.0 / LightShape.TEXTURE_SIZE
	)
	glow.energy = tuning.number("moonlight.energy")
	glow.color = Color(0.55, 0.7, 1.0)
	glow.height = WorldLight.HEIGHT
	glow.range_item_cull_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(glow)


## The helmsman stands behind the wheelhouse, and looks ahead unless the player aims.
func _carry() -> void:
	_player.velocity = Vector2.ZERO
	_player.global_position = to_global(Vector2(Units.m(tuning.number("helm_m")), 0.0))
	var aim: Vector2 = (_player.get_node("Aim") as PlayerAim).direction_from(
		_player.global_position
	)
	_player.rotation = aim.angle() if aim != Vector2.ZERO else rotation


func _hit(before: Vector2) -> void:
	var normal: Vector2 = get_last_slide_collision().get_normal()
	var speed_mps: float = Units.to_metres(maxf(-before.dot(normal), 0.0))
	motor.stop_against(normal)
	var flotsam: Flotsam = get_last_slide_collision().get_collider() as Flotsam
	if flotsam != null:
		flotsam.shove(before, global_position)
	if _until_bump > 0.0 or speed_mps < tuning.number("bump.from_mps"):
		return
	_until_bump = tuning.number("bump.rest_seconds")
	Services.audio.play_at(&"sfx.boat.bump", global_position, LevelBody.level_of(self))
	Events.fx.shake_requested.emit(tuning.number("bump.shake"), 0.3)
	_make_noise(&"noise.boat.bump")
	bumped.emit(speed_mps)
	var harm: float = (speed_mps - tuning.number("bump.from_mps")) * tuning.number("bump.damage")
	health.apply_damage(DamageInfo.create(harm, DamageInfo.BLUNT))


func _sound(delta: float) -> void:
	if motor.gear != _shown_gear:
		_change_voice()
	look.show_way(motor, velocity)
	_until_noise -= delta
	if _until_noise > 0.0 or motor.gear == BoatMotor.Gear.DRIFT:
		return
	_until_noise = tuning.number("noise_seconds")
	_make_noise(StringName("noise.boat.%s" % BoatMotor.GEAR_NAMES[motor.gear]))


## Made by the helmsman, because everybody listens for the player and nobody for a boat.
func _make_noise(noise_id: StringName) -> void:
	if not has_helmsman():
		return
	var emitter: NoiseEmitter = NoiseEmitter.of(_player)
	var usual: float = emitter.radius_scale
	emitter.radius_scale = noise_scale
	emitter.emit_noise(noise_id)
	emitter.radius_scale = usual


func _change_voice() -> void:
	_shown_gear = motor.gear
	Services.audio.stop(_voice, 0.35)
	var sound: StringName = StringName("sfx.boat.%s" % BoatMotor.GEAR_NAMES[motor.gear])
	_voice = Services.audio.play_on(sound, self)


func _on_damaged(info: DamageInfo) -> void:
	look.flinch()
	if info.type != DamageInfo.BLUNT:
		Services.audio.play_at(&"sfx.boat.hit", info.position, LevelBody.level_of(self))
		Events.fx.shake_requested.emit(tuning.number("hit_shake"), 0.2)


func _on_died(_info: DamageInfo) -> void:
	is_wrecked = true
	Services.audio.play_at(&"sfx.boat.wreck", global_position, LevelBody.level_of(self))
	wrecked.emit()
