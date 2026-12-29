extends CharacterBody2D
## Stands in for the player until the player feature registers its own scene. It has every
## component the contracts promise, so other features can be built against it.

var _speed: float = 0.0
var _step_length: float = 0.0
var _walked: float = 0.0


func _ready() -> void:
	var tuning: TuningTable = Content.tuning(&"core")
	_speed = Units.m(tuning.number("placeholder.speed_mps"))
	_step_length = Units.m(tuning.number("placeholder.step_m"))
	Extensions.attach(&"player", self)


func _physics_process(delta: float) -> void:
	var direction: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = direction * _speed
	if direction != Vector2.ZERO:
		rotation = direction.angle()
	move_and_slide()
	_walked += get_real_velocity().length() * delta
	if _walked >= _step_length:
		_walked = 0.0
		NoiseEmitter.of(self).emit_noise(&"noise.walk")
