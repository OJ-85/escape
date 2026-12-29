class_name DenDef
extends ContentDef
## A den: which place on the surface leads into it, and what it is like inside.

var name_key: StringName = &""
var shell: StringName = &""
var map: String = ""
var enter_key: StringName = &"dens.enter"
var air_points_per_second: float = 0.0
var boss: StringName = &""
var unlocks_hideout: StringName = &""


## The den below a location, or null.
static func below(location_id: StringName) -> DenDef:
	for def: DenDef in Content.registry(&"dens").all():
		if def.shell == location_id:
			return def
	return null


## The compiled map of the inside, beside the file of the definition.
func load_map() -> PackedScene:
	return load(origin.get_base_dir().path_join(map + ".tscn")) as PackedScene
