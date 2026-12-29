class_name RegionPlan
extends RefCounted
## The layout of a region in one run: where each location stands and which roads are missing.
## It is saved with the run, so that a later change of the rules cannot move a house.

const VERSION: int = 1

var def: RegionDef = null
var places: Array[RegionPlace] = []
## Pieces of road that are overgrown. x and y are the block after the piece, and z is 0 for a
## road that runs north to south and 1 for one that runs west to east.
var closed: Array[Vector3i] = []
## The ground plan of this run, or null in a region that is a grid of streets.
var drawing: RegionDrawing = null
## What has happened to one part of the region in this run, as {id, cell, radius}, or empty.
var condition: Dictionary = {}


func place(location_id: StringName) -> RegionPlace:
	for each: RegionPlace in places:
		if each.location_id == location_id:
			return each
	return null


## The place that takes up a block, or null.
func place_at_block(block: Vector2i) -> RegionPlace:
	for each: RegionPlace in places:
		if each.blocks.has_point(block):
			return each
	return null


func is_free(group: Rect2i) -> bool:
	return places.all(func(each: RegionPlace) -> bool: return not each.blocks.intersects(group))


func set_condition(id: StringName, cell: Vector2i, radius: float) -> void:
	condition = {"id": id, "cell": cell, "radius": radius}


## The rules of what has happened to a part of this region, or empty.
func condition_rules() -> Dictionary:
	for rules: Dictionary in def.drawn.get("conditions", []):
		if not condition.is_empty() and rules["id"] == String(condition["id"] as StringName):
			return rules
	return {}


func cell_to_world(cell: Vector2i) -> Vector2:
	return def.corner() + (Vector2(cell) + Vector2.ONE * 0.5) * Units.PER_METRE


func world_to_cell(at: Vector2) -> Vector2i:
	return Vector2i(((at - def.corner()) / Units.PER_METRE).floor())


## Where a new run starts: the `start` marker of the start location, or else its first exit.
func start_cell() -> Vector2i:
	var home: RegionPlace = place(def.start)
	var marked: Array[Vector2i] = home.info().marker_cells(&"start")
	return home.cell + (marked if not marked.is_empty() else home.info().exits)[0]


## The marker of a crossing, or (-1, -1) if this region does not have it.
func crossing_cell(crossing_id: StringName) -> Vector2i:
	var entry: Dictionary = def.crossing(crossing_id)
	if not entry.is_empty():
		var stand: RegionPlace = place(StringName(entry["location"] as String))
		for data: Dictionary in stand.info().markers(&"crossing"):
			if StringName((data["props"] as Dictionary).get("id", "") as String) == crossing_id:
				return stand.cell + (data["cell"] as Vector2i)
	return -Vector2i.ONE


func to_dict() -> Dictionary:
	var saved_places: Array[Array] = []
	for each: RegionPlace in places:
		var numbers: Array = [
			each.cell.x, each.cell.y, each.blocks.position.x, each.blocks.position.y
		]
		saved_places.append([String(each.location_id), String(each.kind)] + numbers)
	var saved_roads: Array[Array] = []
	for piece: Vector3i in closed:
		saved_roads.append([piece.x, piece.y, piece.z])
	var data: Dictionary = {"version": VERSION, "places": saved_places, "closed": saved_roads}
	if def.layout > 1:
		data["layout"] = def.layout
	if drawing != null:
		data["drawing"] = drawing.key
	if not condition.is_empty():
		var at: Vector2i = condition["cell"]
		data["condition"] = [String(condition["id"] as StringName), at.x, at.y, condition["radius"]]
	return data


## The number of the ground plan that a saved plan was made from.
static func layout_of(data: Dictionary) -> int:
	return int(data.get("layout", 1.0) as float)


## Null when the saved plan no longer fits, because the region has a new ground plan, or a
## location is gone or has another size.
static func from_dict(region: RegionDef, data: Dictionary) -> RegionPlan:
	if layout_of(data) != region.layout:
		return null
	var plan: RegionPlan = RegionPlan.new()
	plan.def = region
	if not region.drawn.is_empty():
		plan.drawing = RegionDrawing.of(region, data.get("drawing", "") as String)
		if plan.drawing == null:
			return null
		if data.has("condition"):
			var saved: Array = data["condition"]
			plan.set_condition(
				StringName(saved[0] as String),
				Vector2i(int(saved[1] as float), int(saved[2] as float)),
				saved[3] as float
			)
	for saved: Array in data["places"]:
		var id: StringName = StringName(saved[0] as String)
		if not RegionPlaceInfo.exists(id):
			return null
		var info: RegionPlaceInfo = RegionPlaceInfo.of(id)
		var each: RegionPlace = RegionPlace.new()
		each.location_id = info.id
		each.kind = StringName(saved[1] as String)
		each.cell = Vector2i(int(saved[2] as float), int(saved[3] as float))
		each.size = info.size
		var block: Vector2i = Vector2i(int(saved[4] as float), int(saved[5] as float))
		each.blocks = Rect2i(block, region.blocks_for(info.size))
		if plan.drawing != null:
			each.blocks = region.blocks_under(each.area())
		plan.places.append(each)
	for saved: Array in data["closed"]:
		plan.closed.append(
			Vector3i(int(saved[0] as float), int(saved[1] as float), int(saved[2] as float))
		)
	return plan if RegionCheck.layout_problems(plan).is_empty() else null
