class_name ContentDef
extends Resource
## Base of every definition loaded from JSON. A subclass declares typed variables with the
## same names as the JSON fields, and they are filled in automatically.

var id: StringName = &""
var tags: Array[StringName] = []
## The JSON file this came from.
var origin: String = ""


func has_tag(tag: StringName) -> bool:
	return tag in tags


## Copies JSON fields into variables of the same name. The schema has checked them already.
func populate(data: Dictionary) -> void:
	for property: Dictionary in get_property_list():
		var usage: int = property["usage"]
		var field: String = property["name"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and data.has(field):
			_assign(field, property["type"] as int, data[field])
	_loaded()


## Override to compute values once all fields are set.
func _loaded() -> void:
	pass


func _assign(field: String, type: int, value: Variant) -> void:
	match type:
		TYPE_ARRAY:
			# assign() converts the elements to the array's declared type.
			(get(field) as Array).assign(value as Array)
		TYPE_VECTOR2:
			var pair: Array = value
			set(field, Vector2(pair[0] as float, pair[1] as float))
		TYPE_VECTOR2I:
			var pair: Array = value
			set(field, Vector2i(int(pair[0] as float), int(pair[1] as float)))
		TYPE_COLOR:
			set(field, Color.html(value as String))
		TYPE_NIL:
			set(field, value)
		_:
			set(field, type_convert(value, type))
