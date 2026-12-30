class_name EncounterGround
extends RefCounted
## Finds open ground for an encounter: ahead of the player, out of the picture, and with room
## for every piece. RegionFill keeps open ground connected, so the player can always get there
## and away again.

var fill: RegionFill = null

var _tuning: TuningTable = Content.tuning(&"encounters")


func _init(on: RegionFill) -> void:
	fill = on


## Where the middle can be and how far it is turned, in quarter turns, as {"at", "turn"}.
## Empty when there is no room.
func find(
	def: EncounterDef, around: Vector2, heading: Vector2, random: RandomNumberGenerator
) -> Dictionary:
	var off_the_road: Dictionary = {}
	var range_key: String = "far" if def.is_far() else "place"
	var ahead: float = heading.angle() if not heading.is_zero_approx() else random.randf() * TAU
	for index: int in _tuning.integer("place.tries"):
		# Straight ahead at first, then further and further to the sides.
		var spread: float = PI * index / _tuning.number("place.tries")
		var angle: float = ahead + random.randf_range(-spread, spread)
		var distance: float = random.randf_range(
			_tuning.number(range_key + ".nearest_m"), _tuning.number(range_key + ".farthest_m")
		)
		var cell: Vector2i = fill.plan.world_to_cell(
			around + Vector2.from_angle(angle) * Units.m(distance)
		)
		var first: int = random.randi() % 4
		for turn: int in 4:
			if not fits(def, cell, (first + turn) % 4):
				continue
			var found: Dictionary = {
				"at": fill.plan.cell_to_world(cell), "turn": (first + turn) % 4
			}
			if is_by_a_road(cell):
				return found
			if off_the_road.is_empty():
				off_the_road = found
			break
	# Out in the woods there may be no road near, and people come by there too.
	return off_the_road


## In a region without a drawn ground plan a street is never far, so there it is always true.
func is_by_a_road(cell: Vector2i) -> bool:
	if fill.plan.drawing == null:
		return true
	var reach: int = _tuning.integer("place.by_road_m")
	for y: int in [-reach, 0, reach]:
		for x: int in [-reach, 0, reach]:
			if fill.plan.drawing.has_road_at(cell + Vector2i(x, y)):
				return true
	return false


func fits(def: EncounterDef, cell: Vector2i, turn: int) -> bool:
	if not is_open(cell):
		return false
	for piece: Dictionary in def.pieces:
		if piece.get("arrives", false):
			continue
		var spots: Array[Vector2] = [offset_of(piece)]
		spots.append_array(stops_of(piece))
		for spot: Vector2 in spots:
			if not is_open(cell + Vector2i(turned(spot, turn).round())):
				return false
	return true


func is_open(cell: Vector2i) -> bool:
	if not Rect2i(Vector2i.ZERO, fill.size).has_point(cell):
		return false
	return fill.cell_kind(cell) == RegionFill.Cell.OPEN


## Metres from the middle, before turning.
static func offset_of(piece: Dictionary) -> Vector2:
	var pair: Array = piece.get("at", [0.0, 0.0])
	return Vector2(pair[0] as float, pair[1] as float)


## Where somebody on patrol walks in turn, before turning.
static func stops_of(piece: Dictionary) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for pair: Array in piece.get("walks", []):
		result.append(Vector2(pair[0] as float, pair[1] as float))
	return result


static func turned(offset: Vector2, turn: int) -> Vector2:
	return offset.rotated(turn * PI / 2.0)
