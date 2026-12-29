class_name TraversalLink
extends MapLink
## A ladder, pipe, ledge, staircase, hatch or cable. The player climbs or rides it, with the
## traverse or the interact button. Everyone else is moved at once.

const GROUP: StringName = &"traversal_links"
const METAL: Color = Color(0.35, 0.37, 0.38)
const EDGE: Color = Color(0.83, 0.72, 0.42)
const CABLE: Color = Color(0.09, 0.1, 0.11)
## Kinds that the world feature has a picture and a text for.
const OLD_KINDS: Array[StringName] = [&"ladder", &"stairs", &"hatch"]


## The closest one within reach on a level, or null.
static func nearest(
	tree: SceneTree, at: Vector2, level: Layers.Level, reach: float
) -> TraversalLink:
	var best: TraversalLink = null
	var best_distance: float = reach
	for node: Node in tree.get_nodes_in_group(GROUP):
		var link: TraversalLink = node as TraversalLink
		var distance: float = link.global_position.distance_to(at)
		if distance <= best_distance and LevelBody.level_of(link) == level:
			best = link
			best_distance = distance
	return best


func _ready() -> void:
	add_to_group(GROUP)
	super()
	# The climb itself takes the time.
	interactable.hold_seconds = 0.0
	interactable.enabled = true
	if kind() not in OLD_KINDS:
		interactable.prompt_key = StringName("traversal.link.%s" % kind())


## Where it leads, in the world.
func landing() -> Vector2:
	if kind() != &"zipline":
		return global_position
	var cell: PackedStringArray = marker.text("land").split(" ")
	return marker.location.cell_to_world(Vector2i(cell[0].to_int(), cell[1].to_int()))


func use(actor: Node2D) -> void:
	var traversal: TraversalComponent = TraversalComponent.of(actor)
	if traversal != null:
		traversal.use_link(self)
	elif kind() != &"zipline":
		super(actor)


func _refresh() -> void:
	if kind() in OLD_KINDS:
		super()
		return
	light_mask = Layers.light_bit(LevelBody.level_of(self))
	# Below whoever stands on it.
	z_index = Layers.z_for(LevelBody.level_of(self)) - 10
	queue_redraw()


func _draw() -> void:
	match kind():
		&"pipe":
			draw_circle(Vector2(1.5, 2.0), 7.0, Color(0.0, 0.0, 0.0, 0.35))
			draw_circle(Vector2.ZERO, 6.0, METAL)
			draw_circle(Vector2.ZERO, 3.5, METAL.darkened(0.6))
			for side: float in [-1.0, 1.0]:
				draw_line(
					Vector2(side * 6.0, 0.0), Vector2(side * 11.0, 0.0), METAL.darkened(0.3), 3.0
				)
		&"ledge":
			# Worn paint on the edge, the sign for a place that hands can reach.
			for stripe: int in 4:
				var x: float = -14.0 + stripe * 8.0
				draw_line(Vector2(x, 5.0), Vector2(x + 5.0, -5.0), EDGE, 2.5)
		&"zipline":
			_draw_cable()


func _draw_cable() -> void:
	var end: Vector2 = landing() - global_position
	var side: Vector2 = end.normalized().orthogonal()
	draw_line(side * 1.0 + Vector2(6.0, 9.0), end, Color(0.0, 0.0, 0.0, 0.25), 2.0, true)
	draw_line(Vector2.ZERO, end, CABLE, 2.5, true)
	draw_line(Vector2.ZERO, end, METAL.lightened(0.2), 0.8, true)
	draw_rect(Rect2(-6.0, -6.0, 12.0, 12.0), METAL.darkened(0.2))
	draw_rect(Rect2(-6.0, -6.0, 12.0, 12.0), EDGE, false, 1.5)
	draw_circle(end, 5.0, METAL)
