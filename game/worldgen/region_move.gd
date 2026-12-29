class_name RegionMove
extends RefCounted
## Takes a saved run along when its region is laid out anew after an update. Whatever was inside
## a place moves with that place. What was on a street goes to the nearest place that is still
## there. Doors, crates and dens need nothing, because they are saved by location.
##
## It reads only the ID and the cell of the old places, so a plan may change its other fields.

## No region of the first layouts was larger, in cells. Their saves do not say.
const OLD_SIZE: Vector2i = Vector2i(360, 360)
const PLAYER_ID: StringName = &"player"
## Places in the state of things and systems that are written as [x, y].
const POINT_KEYS: Array[String] = [
	"position", "home", "wake_at", "pack_at", "last_bed", "shore", "door"
]
## The sections that keep the player in a map of its own, below a door.
const INSIDES: Array[StringName] = [&"dens", &"under"]
const GONE: Vector2 = Vector2.INF

var plan: RegionPlan = null

## The corner of each old place, in the world.
var _old: Dictionary[StringName, Vector2] = {}


func _init(saved_plan: Dictionary, to: RegionPlan) -> void:
	plan = to
	for entry: Array in saved_plan["places"]:
		var cell: Vector2 = Vector2(entry[2] as float, entry[3] as float)
		_old[StringName(entry[0] as String)] = plan.def.corner() + cell * Units.PER_METRE


## Whether a point was in this region.
func covers(point: Vector2) -> bool:
	var size: Vector2 = Vector2(OLD_SIZE.max(plan.def.size_cells())) * Units.PER_METRE
	return Rect2(plan.def.corner(), size).has_point(point)


## The place that stood at a point, or empty.
func place_at(point: Vector2) -> StringName:
	for id: StringName in _old:
		if _distance_to(id, point) <= 0.0:
			return id
	return &""


## How far a place has moved, or GONE.
func shift_of(location_id: StringName) -> Vector2:
	var place: RegionPlace = plan.place(location_id)
	if place == null or not _old.has(location_id):
		return GONE
	return plan.def.corner() + Vector2(place.cell) * Units.PER_METRE - _old[location_id]


## Whether what is at a point can stay where it is within its place.
func keeps(point: Vector2) -> bool:
	return shift_of(place_at(point)) != GONE


## Where a point of the old region is now.
func moved(point: Vector2) -> Vector2:
	if not covers(point):
		return point
	if keeps(point):
		return point + shift_of(place_at(point))
	var best: StringName = &""
	for id: StringName in _old:
		if shift_of(id) != GONE and not RegionPlaceInfo.of(id).exits.is_empty():
			if best == &"" or _distance_to(id, point) < _distance_to(best, point):
				best = id
	if best == &"":
		return plan.cell_to_world(plan.start_cell())
	return _nearest_exit(plan.place(best), point + shift_of(best))


## Rewrites a loaded save before the world is built from it.
func apply(records: Dictionary, sections: Dictionary) -> void:
	# Whoever is below a door has to stay below it.
	var below: Vector2 = GONE
	for id: StringName in INSIDES:
		var inside: Dictionary = sections.get(id, {})
		if inside.get("inside"):
			var door: Vector2 = _point(inside["door"] as Array)
			if covers(door):
				below = moved(door) - door
	for id: StringName in records.keys():
		if id == PLAYER_ID:
			_move_player(records[id]["state"] as Dictionary, below)
		elif not _move_record(id, records[id] as Dictionary):
			records.erase(id)
	for id: Variant in sections:
		_move_points(sections[id] as Dictionary)
	_move_hideouts(sections.get(&"hideouts", {}) as Dictionary)


## The notes of the paper map, in cells of the region. Those on a street have lost their meaning.
func moved_notes(notes: Array) -> Array:
	var kept: Array = []
	for note: Array in notes:
		var at: Vector2 = Vector2(note[0] as float, note[1] as float) * Units.PER_METRE
		at += plan.def.corner()
		if keeps(at):
			var cell: Vector2 = (moved(at) - plan.def.corner()) / Units.PER_METRE
			kept.append([cell.x, cell.y] + note.slice(2))
	return kept


func _move_player(state: Dictionary, below: Vector2) -> void:
	var at: Vector2 = _point(state["position"] as Array)
	var level: Layers.Level = int(state["level"] as float) as Layers.Level
	if level == Layers.Level.BELOW and below != GONE:
		state["position"] = _pair(at + below)
		return
	if not covers(at):
		return
	if not keeps(at):
		level = Layers.Level.STREET
		state["level"] = level
	at = moved(at)
	state["position"] = _pair(_free_spot(at) if level == Layers.Level.STREET else at)


## Returns false for what has no place in the new layout.
func _move_record(id: StringName, record: Dictionary) -> bool:
	if record.has("scene"):
		var at: Vector2 = _point(record["position"] as Array)
		var state: Dictionary = record["state"]
		if not covers(at):
			return true
		# They would all stand at one door. The night and the streets send new ones.
		if String(state.get("def", "")).begins_with("enemy.") and not keeps(at):
			return false
		record["position"] = _pair(moved(at))
		_move_points(state)
		return true
	var shift: Vector2 = shift_of(_location_of(id))
	var own: Dictionary = record["state"] if record["state"] is Dictionary else {}
	if shift != GONE and own.has("position") and own.has("home"):
		var home: Vector2 = _point(own["home"] as Array)
		var at: Vector2 = _point(own["position"] as Array)
		var is_astray: bool = place_at(at) != place_at(home)
		own["position"] = _pair((home if is_astray else at) + shift)
		own["home"] = _pair(home + shift)
	return true


## The place that a thing on a map belongs to. The inside of a den belongs to its shell.
func _location_of(save_id: StringName) -> StringName:
	var words: PackedStringArray = String(save_id).split(".")
	if words.size() < 3:
		return &""
	for def: DenDef in Content.registry(&"dens").all():
		if words[1] == def.map and String(def.shell).get_slice(".", 1) == words[0]:
			return def.shell
	return StringName("%s%s.%s" % [MapMarker.LOCATION_PREFIX, words[0], words[1]])


func _move_points(state: Dictionary) -> void:
	for key: Variant in state:
		var value: Variant = state[key]
		if value is Dictionary:
			_move_points(value as Dictionary)
		elif value is Array and str(key) in POINT_KEYS and (value as Array).size() == 2:
			state[key] = _pair(moved(_point(value as Array)))


## A home knows its area before its map is built.
func _move_hideouts(state: Dictionary) -> void:
	for hideout: Dictionary in (state.get("hideouts", {}) as Dictionary).values():
		var box: Array = hideout["bounds"]
		var middle: Vector2 = _point(box) + Vector2(box[2] as float, box[3] as float) / 2.0
		if covers(middle) and keeps(middle):
			var corner: Vector2 = _point(box) + shift_of(place_at(middle))
			hideout["bounds"] = [corner.x, corner.y, box[2], box[3]]


## The nearest ground to stand on inside a place, for a place that was rebuilt inside.
func _free_spot(at: Vector2) -> Vector2:
	var cell: Vector2i = plan.world_to_cell(at)
	for place: RegionPlace in plan.places:
		if not place.area().has_point(cell):
			continue
		var info: RegionPlaceInfo = place.info()
		if info.is_open(cell - place.cell):
			return at
		var best: Vector2 = GONE
		for index: int in info.open.size():
			if info.open[index] == 1:
				var free: Vector2i = Vector2i(
					index % info.size.x, floori(index / float(info.size.x))
				)
				var spot: Vector2 = plan.cell_to_world(place.cell + free)
				if best == GONE or spot.distance_to(at) < best.distance_to(at):
					best = spot
		return at if best == GONE else best
	return at


func _nearest_exit(place: RegionPlace, at: Vector2) -> Vector2:
	var best: Vector2 = GONE
	for exit: Vector2i in place.info().exits:
		var spot: Vector2 = plan.cell_to_world(place.cell + exit)
		if best == GONE or spot.distance_to(at) < best.distance_to(at):
			best = spot
	return best


## From an old place to a point. A place that has left the game is as small as its corner.
func _distance_to(id: StringName, point: Vector2) -> float:
	var size: Vector2 = Vector2.ZERO
	if RegionPlaceInfo.exists(id):
		size = Vector2(RegionPlaceInfo.of(id).size) * Units.PER_METRE
	return point.distance_to(point.clamp(_old[id], _old[id] + size))


static func _point(pair: Array) -> Vector2:
	return Vector2(pair[0] as float, pair[1] as float)


static func _pair(point: Vector2) -> Array:
	return [point.x, point.y]
