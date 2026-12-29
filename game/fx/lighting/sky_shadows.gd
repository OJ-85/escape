class_name SkyShadows
extends CanvasGroup
## Shadows of walls, fences and cars in the light of the sun or the moon. The engine's shadows
## have no length, so these are drawn from the map: each block is pushed along the light. They
## are drawn as one group, so that two shadows on top of each other are not darker than one.

const SHADER: Shader = preload("res://game/fx/lighting/sky_shadows.gdshader")
## Above the ground and the marks on it, below props and walls.
const Z: int = -35
## Drawn this far beyond the screen, so that walking does not draw them again all the time.
const MARGIN_M: float = 8.0
## Drawn again when the light has moved this much, or when the map around may have changed.
const TURN: float = 0.02
const AGAIN_MSEC: int = 1000

var _blocks: Node2D = Node2D.new()
var _material: ShaderMaterial = ShaderMaterial.new()
var _roofs: WeatherCover = WeatherCover.new()
var _area: Rect2 = Rect2()
var _push: Vector2 = Vector2.ZERO
var _level: Layers.Level = Layers.Level.STREET
var _again_at: int = 0
var _tuning: TuningTable = Content.tuning(&"senses")


func _init() -> void:
	top_level = true
	z_as_relative = false
	fit_margin = Units.PER_METRE
	clear_margin = Units.PER_METRE
	_material.shader = SHADER
	material = _material
	add_child(_blocks)
	_blocks.draw.connect(_draw_blocks)


func show_for(sun: SkySun, level: Layers.Level, is_outside: bool) -> void:
	visible = is_outside and sun.share > 0.01
	if not visible:
		return
	z_index = Layers.z_for(level) + Z
	var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	_roofs.follow(get_tree(), view.get_center(), level)
	_material.set_shader_parameter(&"cover", _roofs.texture)
	_material.set_shader_parameter(&"cover_corner", _roofs.corner_m)
	_material.set_shader_parameter(&"per_metre", Units.PER_METRE)
	_material.set_shader_parameter(&"strength", sun.share)
	var push: Vector2 = sun.falls * sun.shadow_length
	var is_old: bool = level != _level or push.distance_to(_push) > TURN
	if is_old or not _area.encloses(view) or Time.get_ticks_msec() >= _again_at:
		_level = level
		_push = push
		_area = view.grow(Units.m(MARGIN_M))
		_again_at = Time.get_ticks_msec() + AGAIN_MSEC
		_blocks.queue_redraw()


## A block pushed along a line covers the hull of its two ends.
static func hull_of(block: Rect2, push: Vector2) -> PackedVector2Array:
	var corners: PackedVector2Array = [
		block.position,
		Vector2(block.end.x, block.position.y),
		block.end,
		Vector2(block.position.x, block.end.y)
	]
	for corner: int in 4:
		corners.append(corners[corner] + push)
	var hull: PackedVector2Array = Geometry2D.convex_hull(corners)
	hull.remove_at(hull.size() - 1)
	return hull


func _draw_blocks() -> void:
	var points: PackedVector2Array = []
	var indices: PackedInt32Array = []
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if not location.bounds().intersects(_area):
			continue
		for chunk: Vector2i in location.chunks():
			if not location.chunk_bounds(chunk).intersects(_area):
				continue
			for part: MapPart in location.parts_in(chunk):
				if part.level == _level:
					_add_part(part, location, points, indices)
	# Walls have windows, but the roof above them lets nothing through.
	for node: Node in get_tree().get_nodes_in_group(InteriorShade.GROUP):
		var room: InteriorShade = node as InteriorShade
		if room.level == _level:
			_add_block(room.area(), Units.m(_tuning.number("sky.wall_m")), points, indices)
	if indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(
		_blocks.get_canvas_item(), indices, points, [Color.BLACK]
	)


func _add_part(
	part: MapPart, location: MapLocation, points: PackedVector2Array, indices: PackedInt32Array
) -> void:
	var corner: Vector2 = location.chunk_bounds(part.chunk).position
	var wall: float = Units.m(_tuning.number("sky.wall_m"))
	for rect: Rect2 in MapPart.rects(part.solid, Units.PER_METRE):
		_add_block(Rect2(corner + rect.position, rect.size), wall, points, indices)
	var low: float = Units.m(_tuning.number("sky.low_m"))
	var post: float = Units.m(_tuning.number("sky.post_m"))
	for rect: Rect2 in MapPart.rects(part.low, Units.PER_METRE):
		# What is one cell wide is a post or a fence, and nothing fills its cells to the edge.
		var is_thin: Vector2 = Vector2(
			rect.size.x <= Units.PER_METRE, rect.size.y <= Units.PER_METRE
		)
		var inset: Vector2 = (Vector2.ONE * 0.3 + is_thin * 0.08) * Units.PER_METRE
		var block: Rect2 = Rect2(corner + rect.position + inset, rect.size - inset * 2.0)
		_add_block(block, post if is_thin == Vector2.ONE else low, points, indices)


func _add_block(
	block: Rect2, tall: float, points: PackedVector2Array, indices: PackedInt32Array
) -> void:
	if not block.grow(tall * _push.length()).intersects(_area):
		return
	var hull: PackedVector2Array = hull_of(block, _push * tall)
	var first: int = points.size()
	points.append_array(hull)
	for corner: int in range(1, hull.size() - 1):
		indices.append_array([first, first + corner, first + corner + 1])
