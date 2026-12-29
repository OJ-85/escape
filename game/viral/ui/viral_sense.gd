class_name ViralSense
extends Control
## Infected that the player feels but does not see, as a slow pulse in bone white at the place
## where they are, also behind walls. How far it reaches is the effect `sense_m`.

const RINGS: int = 2

## Where infected are felt now: x and y in the world, and how strongly in z.
var felt: Array[Vector3] = []

var _clock: float = 0.0
var _tuning: TuningTable = ViralLoad.tuning()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_clock += delta
	var had_any: bool = not felt.is_empty()
	_feel()
	if had_any or not felt.is_empty():
		queue_redraw()


func _feel() -> void:
	felt.clear()
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var viral: ViralLoad = ViralLoad.of(player) if player != null else null
	var senses: SensesSystem = SensesSystem.current(get_tree())
	var reach: float = Units.m(viral.effect(&"sense_m")) if viral != null else 0.0
	if reach <= 0.0 or senses == null:
		return
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or LevelBody.level_of(infected) != LevelBody.level_of(player):
			continue
		var distance: float = infected.global_position.distance_to(player.global_position)
		if distance > reach or senses.player_sees(infected):
			continue
		# Fades towards the edge of the reach instead of popping in.
		var strength: float = clampf((1.0 - distance / reach) * 4.0, 0.0, 1.0)
		if infected.state == Infected.State.DORMANT:
			strength *= _tuning.number("sense.dormant_strength")
		felt.append(Vector3(infected.global_position.x, infected.global_position.y, strength))


func _draw() -> void:
	var to_screen: Transform2D = (
		get_global_transform_with_canvas().affine_inverse() * get_viewport().get_canvas_transform()
	)
	var bone: Color = get_theme_color(&"infection", &"Palette")
	var radius: float = Units.m(_tuning.number("sense.radius_m")) * to_screen.get_scale().x
	var beat: float = _clock / _tuning.number("sense.pulse_seconds")
	for each: Vector3 in felt:
		var centre: Vector2 = to_screen * Vector2(each.x, each.y)
		draw_circle(centre, radius * 0.35, Color(bone, 0.35 * each.z), true, -1.0, true)
		for ring: int in RINGS:
			var share: float = fposmod(beat + float(ring) / RINGS, 1.0)
			var colour: Color = Color(bone, 0.6 * (1.0 - share) * each.z)
			draw_circle(centre, radius * (0.35 + share), colour, false, 2.5, true)
