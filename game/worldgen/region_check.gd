class_name RegionCheck
extends RefCounted
## Finds everything that is wrong with a laid out region. An empty list means it can be played.


## Checks the plan on its own, which is quick.
static func layout_problems(plan: RegionPlan) -> PackedStringArray:
	var problems: PackedStringArray = []
	var inner: Rect2i = plan.def.inner()
	var grid: Rect2i = Rect2i(Vector2i.ZERO, plan.def.blocks)
	for index: int in plan.places.size():
		var place: RegionPlace = plan.places[index]
		var id: StringName = place.location_id
		if not inner.encloses(place.area()):
			problems.append("%s is outside the region" % id)
		if not grid.encloses(place.blocks):
			problems.append("%s is outside the street grid" % id)
		for other: RegionPlace in plan.places.slice(index + 1):
			if other.location_id == id:
				problems.append("%s is placed twice" % id)
			if other.area().grow(1).intersects(place.area()):
				problems.append("%s and %s touch" % [id, other.location_id])
	for entry: Dictionary in plan.def.landmarks + plan.def.crossings:
		if plan.place(StringName(entry["location"] as String)) == null:
			problems.append("%s is missing" % entry["location"])
	if not problems.is_empty():
		return problems
	if plan.place(plan.def.start) == null:
		problems.append("the start %s is missing" % plan.def.start)
	for entry: Dictionary in plan.def.crossings:
		if plan.crossing_cell(StringName(entry["id"] as String)) == -Vector2i.ONE:
			problems.append("%s has no marker for %s" % [entry["location"], entry["id"]])
	for id: StringName in RegionRoofways.cut_off(plan):
		problems.append("the roof of %s is cut off from the others" % id)
	return problems


## Walks from the start to every exit of every location and to every crossing. Doors count as
## open. mapc has made sure that everything inside a location can be reached from its exits.
static func reach_problems(fill: RegionFill) -> PackedStringArray:
	var problems: PackedStringArray = []
	var plan: RegionPlan = fill.plan
	var seen: PackedByteArray = fill.reachable_from(plan.start_cell())
	for place: RegionPlace in plan.places:
		var info: RegionPlaceInfo = place.info()
		for type: StringName in [&"exit", &"crossing"]:
			for cell: Vector2i in info.marker_cells(type):
				var at: Vector2i = place.cell + cell
				if seen[at.y * fill.size.x + at.x] == 0:
					problems.append("the %s of %s cannot be reached" % [type, place.location_id])
	return problems
