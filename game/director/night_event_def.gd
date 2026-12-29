class_name NightEventDef
extends NightContentDef
## Something that can happen during a night, from content/night_events.

var script_path: String = ""
var params: Dictionary = {}
var needs_home: bool = false
var from_hour: float = 23.0
var to_hour: float = 5.0


## `script` itself is a property of every object, so the field needs another name here.
func populate(data: Dictionary) -> void:
	super(data)
	script_path = data["script"] as String


func create() -> NightEvent:
	var event: NightEvent = (load(script_path) as GDScript).new() as NightEvent
	event.def = self
	return event


func param(key: String) -> float:
	if not params.has(key):
		push_error("%s has no param %s" % [id, key])
		return 0.0
	return params[key] as float
