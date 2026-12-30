class_name EncounterSmoke
extends CPUParticles2D
## Smoke that rises from a far encounter and drifts over the player, who can follow it back to
## where it comes from. Only a picture: nobody sees worse in it.

## Above roofs and lamps.
const HIGH_Z: int = 70
const SPREAD_DEGREES: float = 4.0

var _tuning: TuningTable = Content.tuning(&"encounters")


func _init(colour: Color, from: Vector2, towards: Vector2) -> void:
	var seconds: float = _tuning.number("smoke.seconds")
	texture = Assets.texture(&"sprite.fx.particle_soft")
	z_index = HIGH_Z
	amount = _tuning.integer("smoke.puffs")
	lifetime = seconds
	# It has burned for a while, but its head is still outside the picture.
	preprocess = _tuning.number("smoke.already_seconds")
	gravity = Vector2.ZERO
	var aside: float = deg_to_rad(_tuning.number("smoke.aside_degrees"))
	direction = from.direction_to(towards).rotated(aside)
	spread = SPREAD_DEGREES
	initial_velocity_min = Units.m(_tuning.number("smoke.speed_mps")) * 0.85
	initial_velocity_max = Units.m(_tuning.number("smoke.speed_mps")) * 1.15
	var size: float = Units.m(_tuning.number("smoke.narrow_m")) / texture.get_height()
	scale_amount_min = size * 0.7
	scale_amount_max = size * 1.3
	scale_amount_curve = _growing(_tuning.number("smoke.wide"))
	angle_max = 360.0
	color_ramp = _thinning(Color(colour, _tuning.number("smoke.opacity")))


## The fire is out. What hangs in the air drifts away.
func fade() -> void:
	emitting = false
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"modulate:a", 0.0, 4.0)
	tween.tween_callback(queue_free)


static func _growing(to: float) -> Curve:
	var curve: Curve = Curve.new()
	curve.max_value = to
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, to))
	return curve


static func _thinning(colour: Color) -> Gradient:
	var clear: Color = Color(colour, 0.0)
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, clear)
	gradient.set_color(1, clear)
	gradient.add_point(0.015, colour)
	gradient.add_point(0.65, Color(colour, colour.a * 0.6))
	return gradient
