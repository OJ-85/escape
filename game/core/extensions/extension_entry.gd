class_name ExtensionEntry
extends RefCounted
## One registration in an extension slot.

var id: StringName = &""
var slot: StringName = &""
## Path of a scene (.tscn) or script (.gd).
var resource_path: String = ""
var order: int = 0
var params: Dictionary = {}
## The file that registered it, for error messages.
var origin: String = ""


## A new instance of the scene or script. `extension_setup(params)` is called if it exists.
func create() -> Object:
	var resource: Resource = load(resource_path)
	var instance: Object = null
	if resource is PackedScene:
		instance = (resource as PackedScene).instantiate()
	elif resource is GDScript:
		instance = (resource as GDScript).new()
	if instance == null:
		push_error("%s: cannot create %s" % [origin, resource_path])
		return null
	if instance.has_method(&"extension_setup"):
		instance.call(&"extension_setup", params)
	return instance
