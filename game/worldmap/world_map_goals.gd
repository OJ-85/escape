class_name WorldMapGoals
extends RefCounted
## What the player knows to look for in a region: where the running quests lead, the homes they
## have claimed and the dens they have found. The map draws it by hand.

## Where an objective can be, besides a location. `home` is each home, and `anywhere` has no mark.
const NOT_A_LOCATION: Array[String] = ["home", "anywhere"]
## Around a home, and around the crossing to a goal in another region. In cells.
const HOME_REACH: float = 6.0
const CROSSING_REACH: float = 3.0


## One place to go, in cells of the region.
class Goal:
	extends RefCounted
	var area: Rect2 = Rect2()
	## The location to look for, or empty where the way leads into another region.
	var location_id: StringName = &""
	## Belongs to the quest that the display follows.
	var is_followed: bool = false


## Every place that the running quests lead to, without the hidden ones, each of them once.
static func of(quests: QuestLog, plan: RegionPlan, home_cells: Array[Vector2]) -> Array[Goal]:
	var result: Array[Goal] = []
	if quests == null:
		return result
	for id: StringName in quests.active():
		var progress: QuestProgress = quests.progress_of(id)
		if progress.def.hidden:
			continue
		for data: Dictionary in progress.def.objectives(progress.stage):
			if progress.is_objective_done(StringName(data["id"] as String)):
				continue
			if data.get("at", "") as String == "home":
				for cell: Vector2 in home_cells:
					var home: Goal = Goal.new()
					home.area = Rect2(cell, Vector2.ZERO).grow(HOME_REACH)
					home.is_followed = id == quests.tracked
					_add(result, home)
				continue
			var goal: Goal = _goal(place_of(data), plan)
			if goal != null:
				goal.is_followed = id == quests.tracked
				_add(result, goal)
	return result


## The location of an objective, or empty when it has none.
static func place_of(objective: Dictionary) -> StringName:
	var place: String = objective.get("at", objective.get("location", "")) as String
	return &"" if place in NOT_A_LOCATION else StringName(place)


## The crossing that begins the shortest way from one region to another, or empty.
static func way_to(region_id: StringName, from: RegionDef) -> StringName:
	var seen: Array[StringName] = [from.id]
	# Each {"region", "by"}, where `by` is the crossing that leads out of the first region.
	var open: Array[Dictionary] = [{"region": from.id, "by": &""}]
	while not open.is_empty():
		var here: Dictionary = open.pop_front()
		for crossing: Dictionary in RegionDef.find(here["region"] as StringName).crossings:
			var next: StringName = StringName(crossing["to"] as String)
			if next in seen or not RegionDef.exists(next):
				continue
			var by: StringName = here["by"]
			if by == &"":
				by = StringName(crossing["id"] as String)
			if next == region_id:
				return by
			seen.append(next)
			open.append({"region": next, "by": by})
	return &""


## The middle of every home in the region, in cells.
static func homes(system: HideoutSystem, plan: RegionPlan) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if system == null:
		return result
	for state: HideoutState in system.claimed():
		var middle: Vector2 = state.bounds.get_center()
		if plan.def.bounds().has_point(middle):
			result.append((middle - plan.def.corner()) / Units.PER_METRE)
	return result


## The dens that the player has been in, by location. The value tells whether it is cleared.
static func dens(system: DenSystem, plan: RegionPlan) -> Dictionary[StringName, bool]:
	var result: Dictionary[StringName, bool] = {}
	if system == null:
		return result
	for place: RegionPlace in plan.places:
		var den: DenDef = DenDef.below(place.location_id)
		if den != null and system.state_of(den.id).is_visited:
			result[place.location_id] = system.state_of(den.id).is_cleared
	return result


static func _goal(location_id: StringName, plan: RegionPlan) -> Goal:
	if location_id == &"":
		return null
	var goal: Goal = Goal.new()
	var place: RegionPlace = plan.place(location_id)
	if place != null:
		goal.location_id = location_id
		goal.area = Rect2(place.area())
		return goal
	var region_id: StringName = StringName("region." + String(location_id).get_slice(".", 1))
	if region_id == plan.def.id or not RegionDef.exists(region_id):
		return null
	var crossing: StringName = way_to(region_id, plan.def)
	if crossing == &"":
		return null
	goal.area = Rect2(Vector2(plan.crossing_cell(crossing)), Vector2.ONE).grow(CROSSING_REACH)
	return goal


## Two quests that lead to one place make one mark.
static func _add(goals: Array[Goal], goal: Goal) -> void:
	for known: Goal in goals:
		if known.area == goal.area:
			known.is_followed = known.is_followed or goal.is_followed
			return
	goals.append(goal)
