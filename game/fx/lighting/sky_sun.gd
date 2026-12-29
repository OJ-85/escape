class_name SkySun
extends DirectionalLight2D
## The sun by day and the moon by night. It takes its light out of the ambient light, so level
## ground is exactly as bright as without it, and only slopes and shadows show where it stands.

## Which way its light falls, seen from above.
var falls: Vector2 = Vector2.LEFT
## Metres of shadow behind one metre of wall.
var shadow_length: float = 0.0
## Share of the sky's light that comes from it, from 0 to 1.
var share: float = 0.0

var _tuning: TuningTable = Content.tuning(&"senses")


func _init() -> void:
	shadow_enabled = false
	range_z_min = -4096
	range_z_max = 4096
	range_item_cull_mask = (
		Layers.light_bit(Layers.Level.STREET) | Layers.light_bit(Layers.Level.ROOF)
	)


## Moves it to where it stands now, and returns what is left for the ambient light.
func take_from(sky: Color, clear: float) -> Color:
	var hour: float = GameClock.hour()
	var rise: float = _tuning.number("sky.rises")
	var length: float = fposmod(_tuning.number("sky.sets") - rise, 24.0)
	var since: float = fposmod(hour - rise, 24.0)
	var body: String = "sun"
	if since >= length:
		body = "moon"
		since -= length
		length = 24.0 - length
	var way: float = since / length
	var elevation: float = sin(way * PI) * deg_to_rad(_tuning.number("sky.highest_degrees"))
	# It comes up on the right, passes below the screen and goes down on the left.
	falls = Vector2.from_angle(PI + way * PI)
	shadow_length = minf(1.0 / maxf(tan(elevation), 0.01), _tuning.number("sky.longest_shadow"))
	share = _tuning.number("sky.%s.share" % body) * clear
	share *= smoothstep(0.0, deg_to_rad(_tuning.number("sky.full_from_degrees")), elevation)
	enabled = share > 0.0
	if not enabled:
		return sky
	# Low light would leave level ground dark, so it is never drawn lower than this.
	var drawn: float = maxf(elevation, deg_to_rad(_tuning.number("sky.least_degrees")))
	rotation = falls.angle() - PI / 2.0
	height = sin(drawn) / (sin(drawn) + cos(drawn))
	var colour: Color = Color.html(_tuning.table("sky")[body]["colour"] as String)
	var taken: Color = Color(sky.r * colour.r, sky.g * colour.g, sky.b * colour.b) * share
	color = Color(taken, 1.0)
	energy = 1.0 / sin(drawn)
	return Color(sky.r - taken.r, sky.g - taken.g, sky.b - taken.b, 1.0)
