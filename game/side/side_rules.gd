extends StoryRule
## `side_reveal` writes the name of a location on the paper map, because somebody told the
## player where it is.


func apply(_rule: StringName, args: Dictionary) -> void:
	var location: StringName = id_in(args, "location")
	var region: StringName = StringName("region." + String(location).get_slice(".", 1))
	if RegionDef.exists(region):
		WorldMapService.current().record_of(RegionDef.find(region)).visit(location)
