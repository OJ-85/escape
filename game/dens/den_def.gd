class_name DenDef
extends ContentDef
## A den: which place on the surface leads into it, and what it is like inside.

## Kinds of ways besides the stairs, see DenWay.
const OPEN: StringName = &"open"
const BARRED: StringName = &"barred"
const DROP: StringName = &"drop"

var name_key: StringName = &""
var shell: StringName = &""
var map: String = ""
var enter_key: StringName = &"dens.enter"
var air_points_per_second: float = 0.0
var boss: StringName = &""
var unlocks_hideout: StringName = &""
## The other ways in and out by name, each with its `kind` and texts.
var ways: Dictionary = {}


## The den below a location, or null.
static func below(location_id: StringName) -> DenDef:
	for def: DenDef in Content.registry(&"dens").all():
		if def.shell == location_id:
			return def
	return null


func way(way_name: StringName) -> Dictionary:
	return ways.get(String(way_name), {})


func kind_of(way_name: StringName) -> StringName:
	return StringName(way(way_name).get("kind", OPEN) as String)


## The compiled map of the inside, beside the file of the definition.
func load_map() -> PackedScene:
	return load(origin.get_base_dir().path_join(map + ".tscn")) as PackedScene
