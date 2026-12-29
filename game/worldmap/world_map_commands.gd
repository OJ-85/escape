extends RefCounted
## Console commands of the map.

const USAGE: String = "map [reveal | clear]"


func _init() -> void:
	Debug.register(&"map", USAGE, "Explore the whole map, or forget all maps", _run)


func _run(words: PackedStringArray) -> String:
	var service: WorldMapService = WorldMapService.current()
	var record: WorldMapRecord = service.record()
	if record == null:
		return "There is no map of this place"
	match "" if words.is_empty() else words[0]:
		"":
			var share: float = record.explored_share(service.plan.def.inner())
			return "Explored %.0f%%, %d notes" % [share * 100.0, record.notes.size()]
		"reveal":
			for place: RegionPlace in service.plan.places:
				record.visit(place.location_id)
			record.explore_all()
			return "The whole map is explored"
		"clear":
			service.reset()
			return "All maps are blank"
	return "Usage: " + USAGE
