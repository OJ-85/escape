class_name NpcResident
extends RefCounted
## One person in the world, whether they are in play just now or not. Kept by NpcSystem.

var key: StringName = &""
var def: NpcDef = null
var home: StorySpot = null
var is_dead: bool = false
## Health while out of play. Below zero means unhurt.
var health: float = -1.0
var body: Npc = null
## False until the first time they appear, when nobody can have noticed that they were missing.
var was_seen: bool = false

## Places do not move, and finding one means going through every map.
var _spots: Dictionary[StringName, StorySpot] = {}


func is_present() -> bool:
	return is_instance_valid(body) and body.is_inside_tree()


## Where the schedule wants them now, or null while they are away.
func wanted_spot(tree: SceneTree) -> StorySpot:
	var entry: Dictionary = def.entry_at(GameClock.hour())
	if entry.get("away", false):
		return null
	if not entry.has("place"):
		return home
	var place: StringName = StringName(entry["place"] as String)
	if not _spots.has(place):
		var spot: StorySpot = StorySpot.find(tree, place)
		if spot == null:
			return home
		_spots[place] = spot
	return _spots[place]
