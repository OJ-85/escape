extends NightEvent
## A pack of Nightjars lands on a roof nearby and takes up the player's trail.


func begin() -> bool:
	var here: Vector2 = director.player().global_position
	var perch: Vector2 = _find_perch(here)
	var level: Layers.Level = Layers.Level.ROOF
	if perch == NightEntry.NOWHERE:
		perch = director.entry_finder().find(here, director.random())
		level = Layers.Level.STREET
	if perch == NightEntry.NOWHERE:
		return false
	var extra: int = floori(GameClock.day() / def.param("days_per_extra"))
	for index: int in mini(roundi(def.param("smallest")) + extra, roundi(def.param("largest"))):
		var place: Vector2 = perch + Vector2.from_angle(index * TAU / 4.0) * Units.m(0.5)
		var hunter: Infected = director.spawn(&"enemy.nightjar", place, level)
		var mind: NightjarBehaviour = hunter.behaviour as NightjarBehaviour
		mind.pack = NightjarPack.join(hunter)
		mind.pack.spot(director.player())
	end()
	return true


## A place on a roof at the right distance, out of the player's sight.
func _find_perch(here: Vector2) -> Vector2:
	var location: MapLocation = NightMapGrid.location_at(director.get_tree(), here)
	if location == null:
		return NightEntry.NOWHERE
	var tuning: TuningTable = Content.tuning(&"director")
	var random: RandomNumberGenerator = director.random()
	for _try: int in 60:
		var distance: float = random.randf_range(
			tuning.number("spawn.minimum_m"), tuning.number("spawn.maximum_m")
		)
		var at: Vector2 = here + Vector2.from_angle(random.randf() * TAU) * Units.m(distance)
		var cell: Vector2i = location.world_to_cell(at)
		if NightMapGrid.of(location).is_open(cell, Layers.Level.ROOF):
			return location.cell_to_world(cell)
	return NightEntry.NOWHERE
