extends RefCounted
## Console commands of the regions.

const USAGE: String = "region [new <name> [seed] | visit <location> | open | cross]"
const TEST_SLOT: StringName = &"region_test"


func _init() -> void:
	Debug.register(&"region", USAGE, "Start a region, go to a place, use its crossings", _run)


func _run(words: PackedStringArray) -> String:
	var command: String = words[0] if not words.is_empty() else ""
	if command == "new" and words.size() > 1:
		return _new(words)
	var play: RegionPlay = RegionPlay.current(Debug.get_tree())
	if play == null:
		return "No region is open. " + USAGE
	match command:
		"":
			return _describe(play)
		"visit" when words.size() > 1:
			return _visit(play, words[1])
		"open":
			for crossing: Dictionary in play.plan.def.crossings:
				RegionService.current().open_crossing(StringName(crossing["id"] as String))
			return "Opened every crossing of this region"
		"cross":
			if play.plan.def.crossings.is_empty():
				return "This region has no crossing"
			var id: StringName = StringName(play.plan.def.crossings[0]["id"] as String)
			RegionService.current().travel(id)
			return "Using %s" % id
	return "Usage: " + USAGE


## In a slot of its own, so that it never replaces a real run.
func _new(words: PackedStringArray) -> String:
	var id: StringName = StringName("region." + words[1])
	if not RegionDef.exists(id):
		return "Unknown region: %s" % id
	RegionPlay.play_instead(id)
	var run_seed: int = words[2].to_int() if words.size() > 2 else FlowService.random_seed()
	(Services.other(&"flow") as FlowService).new_game(TEST_SLOT, run_seed)
	return "Starting %s with seed %d" % [id, run_seed]


func _describe(play: RegionPlay) -> String:
	var lines: PackedStringArray = ["%s, seed %d" % [play.plan.def.id, Rng.run_seed]]
	for place: RegionPlace in play.plan.places:
		lines.append("%s in block %s" % [place.location_id, place.blocks.position])
	for type: int in play.crowd.population.types.size():
		var name: StringName = play.crowd.population.types[type]
		lines.append("%d %s roam here" % [play.crowd.population.total(type), name])
	lines.append("%d of them are near" % play.crowd.live_count())
	return "\n".join(lines)


func _visit(play: RegionPlay, name: String) -> String:
	for place: RegionPlace in play.plan.places:
		if String(place.location_id).ends_with("." + name):
			var cell: Vector2i = place.cell + place.info().exits[0]
			play.player.call(&"place", play.plan.cell_to_world(cell), Layers.Level.STREET)
			return "At %s" % place.location_id
	return "There is no %s in this region" % name
