extends RefCounted
## Gives a save from before a service existed the section it lacks. A service lives as long as the
## game, so without this it would go on with what it knows from the run played before.

const BLANK: Dictionary[String, Dictionary] = {
	"world_map": {"regions": {}},
	"seen_rooms": {},
}


func migrate(data: Dictionary) -> void:
	var sections: Dictionary = data["sections"]
	for id: String in BLANK:
		if not sections.has(id):
			sections[id] = BLANK[id].duplicate(true)
