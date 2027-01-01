class_name UiBackdropJourney
extends RefCounted
## Only successful arrivals advance the title screen. Remember these separately
## from a run so that starting over or losing a one-life run keeps the view.

const FIRST := &"region.millrace"
const ACTS := {
	FIRST: 1,
	&"region.brennock": 2,
	&"region.stacks": 2,
	&"region.coldwater": 2,
	&"region.buffer": 3
}

var _path: String
var _visited := PackedStringArray()


func _init(folder: String = "user://") -> void:
	var account := Services.platform.user_id().validate_filename()
	_path = folder.path_join("line_%s.cfg" % account)
	var record := ConfigFile.new()
	if record.load(_path) == OK:
		var list: Variant = record.get_value("line", "visited", PackedStringArray())
		if list is PackedStringArray:
			_visited = list


func arrive(region: StringName) -> void:
	if not ACTS.has(region) or String(region) in _visited:
		return
	_visited.append(String(region))
	var record := ConfigFile.new()
	record.set_value("line", "visited", _visited)
	record.save(_path)


func act() -> int:
	var best := 1
	for id: String in _visited:
		if Assets.has(picture(StringName(id))):
			best = maxi(best, ACTS.get(StringName(id), 1) as int)
	return best


func known(region: StringName, crossing: bool) -> StringName:
	if ACTS.has(region) and Assets.has(picture(region)):
		# A restored run standing in this region has already reached it.
		# A transfer save names the destination before any arrival.
		if not crossing or String(region) in _visited:
			return region
	return FIRST


static func picture(region: StringName) -> StringName:
	return StringName("sprite.screens.loading_" + String(region).trim_prefix("region."))
