class_name MapChunk
extends Node2D
## The nodes of one MapPart: tiles, collision, shadows, walkable area, props and things.
## Built in small steps, so that streaming never costs a whole frame.

const MARKER_SLOT: StringName = &"map_markers"
const GROUND_Z: int = -50
const TOP_Z: int = -30
const PROP_Z: int = -20
const PROPS_IN_A_STEP: int = 12

var location: MapLocation = null
var part: MapPart = null
var markers: Array[MapMarker] = []
var is_built: bool = false

var _steps: Array[Callable] = []


func _init(owner_location: MapLocation, source: MapPart) -> void:
	location = owner_location
	part = source
	name = (
		"%s_%d_%d" % [String(location.location_id).get_slice(".", 2), part.chunk.x, part.chunk.y]
	)
	z_index = Layers.z_for(part.level)
	z_as_relative = false
	_steps = [
		_add_ground,
		_add_tiles.bind(part.top, TOP_Z),
		_add_bodies,
		_add_shadows,
		_add_walkable_area
	]
	for first: int in range(0, part.prop_cells.size(), PROPS_IN_A_STEP):
		_steps.append(_add_props.bind(first))
	for data: Dictionary in part.markers:
		var marker: MapMarker = MapMarker.from_data(data, part, location)
		markers.append(marker)
		_steps.append(_add_thing.bind(marker))


func _ready() -> void:
	global_position = location.global_position + Vector2(part.chunk) * Units.m(MapPart.CELLS)


## Does the next piece of work. The chunk must be in the tree.
func build_step() -> void:
	if not _steps.is_empty():
		(_steps.pop_front() as Callable).call()
	is_built = _steps.is_empty()


func _add_ground() -> void:
	if location.ground_look == null or part.level != Layers.Level.STREET:
		_add_tiles(part.ground, GROUND_Z)
		return
	var area: Vector2i = (location.size_cells - part.chunk * MapPart.CELLS).min(
		Vector2i.ONE * MapPart.CELLS
	)
	var sheet: Polygon2D = Polygon2D.new()
	var end: Vector2 = Vector2(area) * Units.PER_METRE
	sheet.polygon = [Vector2.ZERO, Vector2(end.x, 0.0), end, Vector2(0.0, end.y)]
	sheet.material = location.ground_look
	# Above the tiles of the places, whose open ground it joins to its own.
	sheet.z_index = GROUND_Z + 1
	sheet.light_mask = Layers.light_bit(part.level)
	add_child(sheet)


func _add_tiles(rows: PackedStringArray, z: int) -> void:
	var tiles: MapTiles = MapTiles.of(location.region())
	var layer: TileMapLayer = TileMapLayer.new()
	layer.tile_set = tiles.tile_set
	layer.scale = Vector2.ONE * Units.PER_METRE / MapTiles.PIXELS
	layer.z_index = z
	layer.light_mask = Layers.light_bit(part.level)
	layer.collision_enabled = false
	layer.navigation_enabled = false
	layer.occlusion_enabled = false
	var sources: Array[int] = []
	for tile: String in part.palette:
		sources.append(tiles.source(tile))
	for y: int in rows.size():
		for x: int in rows[y].length():
			var code: int = rows[y].unicode_at(x)
			if code != MapPart.NO_TILE:
				var source: int = sources[code - MapPart.FIRST_TILE]
				var cell: Vector2i = part.chunk * MapPart.CELLS + Vector2i(x, y)
				layer.set_cell(Vector2i(x, y), source, tiles.piece(source, cell))
	add_child(layer)


func _add_bodies() -> void:
	_add_body(StaticBody2D.new(), Layers.Category.SOLID, part.solid)
	_add_body(StaticBody2D.new(), Layers.Category.LOW, part.low)
	_add_body(StaticBody2D.new(), Layers.Category.GAP, part.gap)
	# Sight is blocked by areas too, and characters must be able to walk through.
	var veil: Area2D = Area2D.new()
	veil.monitoring = false
	_add_body(veil, Layers.Category.VEIL, part.veil)


func _add_body(
	body: CollisionObject2D, category: Layers.Category, numbers: PackedInt32Array
) -> void:
	if numbers.is_empty():
		body.free()
		return
	body.collision_layer = Layers.bit(category, part.level)
	body.collision_mask = 0
	for rect: Rect2 in MapPart.rects(numbers, Units.PER_METRE):
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = rect.size
		var holder: int = body.create_shape_owner(body)
		body.shape_owner_set_transform(holder, Transform2D(0.0, rect.get_center()))
		body.shape_owner_add_shape(holder, shape)
	add_child(body)


func _add_shadows() -> void:
	for rect: Rect2 in MapPart.rects(part.solid, Units.PER_METRE):
		var occluder: LightOccluder2D = LightOccluder2D.new()
		occluder.occluder = OccluderPolygon2D.new()
		# Only the far side of a wall casts the shadow, so light falls on the wall itself.
		occluder.occluder.cull_mode = OccluderPolygon2D.CULL_COUNTER_CLOCKWISE
		occluder.occluder.polygon = [
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y)
		]
		occluder.occluder_light_mask = Layers.light_bit(part.level)
		add_child(occluder)


func _add_walkable_area() -> void:
	if part.walk_polygons.is_empty():
		return
	var area: NavigationPolygon = NavigationPolygon.new()
	area.vertices = part.walk_points
	for polygon: PackedInt32Array in part.walk_polygons:
		area.add_polygon(polygon)
	var region: NavigationRegion2D = NavigationRegion2D.new()
	region.navigation_polygon = area
	region.navigation_layers = Layers.nav_bit(Layers.NavKind.WALK, part.level)
	add_child(region)


func _add_props(first: int) -> void:
	for index: int in range(first, mini(first + PROPS_IN_A_STEP, part.prop_cells.size())):
		var sprite: Sprite2D = Assets.sprite(StringName(part.prop_assets[index]))
		sprite.position = Units.PER_METRE * (Vector2(part.prop_cells[index]) + Vector2.ONE * 0.5)
		if index < part.prop_angles.size():
			sprite.rotation_degrees = part.prop_angles[index]
		if index < part.prop_offsets.size():
			sprite.position += part.prop_offsets[index] * Units.PER_METRE
		sprite.z_index = PROP_Z
		sprite.light_mask = Layers.light_bit(part.level)
		add_child(sprite)


## Creates the scene registered for the marker's type. Types nobody registered stay data.
func _add_thing(marker: MapMarker) -> void:
	var entry: ExtensionEntry = Extensions.pick(MARKER_SLOT, marker.type)
	if entry == null:
		return
	var thing: Node2D = entry.create() as Node2D
	if thing == null:
		return
	for node: Node in thing.find_children("*", "LevelBody", true, false):
		(node as LevelBody).level = part.level
	for node: Node in thing.find_children("*", "Saveable", true, false):
		(node as Saveable).save_id = marker.save_id
	if thing.has_method(&"map_setup"):
		thing.call(&"map_setup", marker)
	thing.position = marker.global_position() - global_position
	add_child(thing)
