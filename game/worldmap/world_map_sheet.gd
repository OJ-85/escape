class_name WorldMapSheet
extends Node2D
## The printed side of the map and what the player has seen, in cells of the region. It is
## drawn once and then only moved and scaled.

const PAPER: Shader = preload("res://game/worldmap/world_map_paper.gdshader")
## Trails are narrower, in cells.
const THINNEST_PRINTED: float = 4.0
const TYPE: StringName = &"MapPaper"

var plan: RegionPlan = null
var record: WorldMapRecord = null

var _theme: Theme = null
var _veil: ShaderMaterial = null


func _init(region: RegionPlan, known: WorldMapRecord, look: Theme) -> void:
	plan = region
	record = known
	_theme = look
	_add_paper(false)
	_add_drawing(_draw_seen)
	_veil = _add_paper(true)
	_add_drawing(_draw_print)
	refresh()


## Shows what has been explored since.
func refresh() -> void:
	_veil.set_shader_parameter(&"explored", ImageTexture.create_from_image(record.picture()))


## The stretches of road between two crossroads that are not built over, as {area, piece}.
## `piece` is in the format of RegionPlan.closed.
static func roads(region: RegionPlan) -> Array[Dictionary]:
	var def: RegionDef = region.def
	if region.drawing != null:
		return []
	var corner: Vector2i = def.inner().position
	var width: int = def.road_cells
	var result: Array[Dictionary] = []
	for y: int in def.blocks.y + 1:
		for x: int in def.blocks.x + 1:
			var at: Vector2i = corner + Vector2i(x, y) * def.pitch()
			var south: Rect2i = Rect2i(at + Vector2i(0, width), Vector2i(width, def.block_cells))
			var east: Rect2i = Rect2i(at + Vector2i(width, 0), Vector2i(def.block_cells, width))
			if y < def.blocks.y and not _is_built_over(region, south):
				result.append({"area": south, "piece": Vector3i(x, y, 0)})
			if x < def.blocks.x and not _is_built_over(region, east):
				result.append({"area": east, "piece": Vector3i(x, y, 1)})
	return result


static func _is_built_over(region: RegionPlan, area: Rect2i) -> bool:
	return region.places.any(
		func(place: RegionPlace) -> bool: return region.def.block_area(place.blocks).encloses(area)
	)


func _colour(id: StringName) -> Color:
	return _theme.get_color(id, TYPE)


func _add_paper(is_veil: bool) -> ShaderMaterial:
	var rect: ColorRect = ColorRect.new()
	rect.size = Vector2(plan.def.size_cells())
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = PAPER
	look.set_shader_parameter(&"pulp", Assets.texture(&"sprite.plates.folds"))
	look.set_shader_parameter(&"cells", rect.size)
	look.set_shader_parameter(&"paper", _colour(&"paper"))
	look.set_shader_parameter(&"stain", _colour(&"stain"))
	look.set_shader_parameter(&"is_veil", is_veil)
	rect.material = look
	add_child(rect)
	return look


func _add_drawing(how: Callable) -> void:
	var canvas: Node2D = Node2D.new()
	canvas.draw.connect(how.bind(canvas))
	add_child(canvas)


## Lies below the veil, so it can show everything.
func _draw_seen(canvas: Node2D) -> void:
	canvas.draw_rect(Rect2(plan.def.inner()), _colour(&"land"))
	_draw_drawing(canvas, _colour(&"road_seen"), false)
	for area: Rect2 in _road_areas():
		canvas.draw_rect(area, _colour(&"road_seen"))
	for place: RegionPlace in plan.places:
		var info: RegionPlaceInfo = place.info()
		var ink: Color = _colour(&"ink")
		canvas.draw_rect(Rect2(place.area()), _colour(&"building"))
		for wall: Rect2 in info.walls:
			canvas.draw_rect(Rect2(wall.position + Vector2(place.cell), wall.size), ink)


## The faded road map that somebody printed before all this.
func _draw_print(canvas: Node2D) -> void:
	var ink: Color = _colour(&"print")
	_draw_drawing(canvas, _colour(&"road"), true)
	for area: Rect2 in _road_areas():
		canvas.draw_rect(area, _colour(&"road"))
	for road: Dictionary in roads(plan):
		var area: Rect2 = Rect2(road["area"] as Rect2i)
		var is_upright: bool = (road["piece"] as Vector3i).z == 0
		var side: Vector2 = Vector2(area.size.x, 0) if is_upright else Vector2(0, area.size.y)
		var length: Vector2 = area.size - side
		for edge: Vector2 in [area.position, area.position + side]:
			canvas.draw_line(edge, edge + length, Color(ink, 0.7), 0.3, true)
	var town: Rect2 = Rect2(plan.def.inner())
	canvas.draw_rect(town, Color(ink, 0.7), false, 0.3)
	canvas.draw_rect(town.grow(3.0), Color(ink, 0.6), false, 0.35)
	canvas.draw_rect(town.grow(4.2), Color(ink, 0.4), false, 0.15)


## The water and the roads of a drawn ground plan. The printed ones have an outline, and leave
## out the trails, which no map maker knew.
func _draw_drawing(canvas: Node2D, colour: Color, is_print: bool) -> void:
	if plan.drawing == null:
		return
	var ink: Color = Color(_colour(&"print"), 0.7)
	var waters: Array[PackedVector2Array] = _shapes(plan.drawing.waters, 0.0)
	var streets: Array[PackedVector2Array] = _shapes(
		plan.drawing.roads, THINNEST_PRINTED if is_print else 0.0
	)
	for shape: PackedVector2Array in waters:
		canvas.draw_colored_polygon(shape, _colour(&"water"))
	for shape: PackedVector2Array in streets:
		canvas.draw_colored_polygon(shape, colour)
	if not is_print:
		return
	for shape: PackedVector2Array in _joined(waters) + _joined(streets):
		shape.append(shape[0])
		canvas.draw_polyline(shape, ink, 0.3, true)


## The outlines of lines with a width, cut off at the end of the region.
func _shapes(lines: Array[Dictionary], thinnest: float) -> Array[PackedVector2Array]:
	var land: Rect2 = Rect2(plan.def.inner())
	var sheet: PackedVector2Array = [
		land.position,
		Vector2(land.end.x, land.position.y),
		land.end,
		Vector2(land.position.x, land.end.y)
	]
	var result: Array[PackedVector2Array] = []
	for line: Dictionary in lines:
		var width: float = line["width"]
		if width < thinnest:
			continue
		for wide: PackedVector2Array in Geometry2D.offset_polyline(
			line["at"] as PackedVector2Array,
			width / 2.0,
			Geometry2D.JOIN_ROUND,
			Geometry2D.END_ROUND
		):
			result.append_array(Geometry2D.intersect_polygons(wide, sheet))
	return result


## One outline around everything that overlaps. The holes in it come back as outlines too.
static func _joined(shapes: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var solid: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	for shape: PackedVector2Array in shapes:
		var grown: PackedVector2Array = shape
		var apart: Array[PackedVector2Array] = []
		for other: PackedVector2Array in solid:
			var outlines: Array[PackedVector2Array] = Geometry2D.merge_polygons(grown, other)
			var outer: Array[PackedVector2Array] = outlines.filter(
				func(each: PackedVector2Array) -> bool:
					return not Geometry2D.is_polygon_clockwise(each)
			)
			if outer.size() == 1:
				grown = outer[0]
				holes.append_array(outlines.filter(Geometry2D.is_polygon_clockwise))
			else:
				apart.append(other)
		solid = apart
		solid.append(grown)
	return solid + holes


## Every stretch of road, and the squares where they meet, except below a building.
func _road_areas() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for road: Dictionary in roads(plan):
		result.append(Rect2(road["area"] as Rect2i))
	var def: RegionDef = plan.def
	if plan.drawing != null:
		return result
	for y: int in def.blocks.y + 1:
		for x: int in def.blocks.x + 1:
			var at: Vector2i = def.inner().position + Vector2i(x, y) * def.pitch()
			var area: Rect2i = Rect2i(at, Vector2i.ONE * def.road_cells)
			if not _is_built_over(plan, area):
				result.append(Rect2(area))
	return result
