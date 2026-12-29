class_name CompanionDef
extends ContentDef
## Somebody who can be rescued and come along, from content/companions.
## See docs/features/companions.md.

const KIND: StringName = &"companions"

var npc: StringName = &""
var skill: StringName = &""
var found: Dictionary = {}


static func all() -> Array[CompanionDef]:
	var result: Array[CompanionDef] = []
	for def: ContentDef in Content.registry(KIND).all():
		result.append(def as CompanionDef)
	return result


func name_key() -> StringName:
	return (Content.registry(&"npcs").get_def(npc) as NpcDef).name_key


## Where they wait for help, or null while that place is not part of the world.
func find_spot(tree: SceneTree) -> StorySpot:
	if found.has("place"):
		return StorySpot.find(tree, StringName(found["place"] as String))
	for node: Node in tree.get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if location.location_id == StringName(found["location"] as String):
			return StorySpot.at(location.cell_to_world(cell()), level())
	return null


func cell() -> Vector2i:
	var pair: Array = found["cell"]
	return Vector2i(int(pair[0] as float), int(pair[1] as float))


func level() -> Layers.Level:
	return (
		Layers.LEVEL_NAMES.find(StringName(found.get("level", "street") as String)) as Layers.Level
	)
