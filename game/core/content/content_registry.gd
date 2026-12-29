class_name ContentRegistry
extends RefCounted
## All definitions of one kind, such as every item.

var kind: StringName = &""

var _defs: Dictionary[StringName, ContentDef] = {}


func _init(registry_kind: StringName = &"") -> void:
	kind = registry_kind


func has(id: StringName) -> bool:
	return _defs.has(id)


## The definition, or null with an error when the ID is unknown. Definitions are shared:
## never change one at run time.
func get_def(id: StringName) -> ContentDef:
	if not _defs.has(id):
		push_error("Unknown %s ID: %s" % [kind, id])
		return null
	return _defs[id]


## Every ID in alphabetical order, so seeded random picks do not depend on file order.
func ids() -> Array[StringName]:
	var result: Array[StringName] = _defs.keys()
	result.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return result


func all() -> Array[ContentDef]:
	var result: Array[ContentDef] = []
	for id: StringName in ids():
		result.append(_defs[id])
	return result


func with_tag(tag: StringName) -> Array[ContentDef]:
	return all().filter(func(def: ContentDef) -> bool: return def.has_tag(tag))


func size() -> int:
	return _defs.size()


## Used by the loader and by tests that need a definition of their own.
func add(def: ContentDef) -> void:
	_defs[def.id] = def
