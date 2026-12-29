class_name TuningTable
extends RefCounted
## The tunable numbers of one feature, from content/tuning/<feature>.json.
## Nested values are reached with dots: `number("walk.speed_mps")`.

var _feature: StringName = &""
var _values: Dictionary = {}
var _overrides: Dictionary[String, Variant] = {}
## Values by their whole key. Hundreds are read in every frame, and splitting the key is slow.
var _found: Dictionary[String, Variant] = {}


func _init(feature: StringName = &"", values: Dictionary = {}) -> void:
	_feature = feature
	_values = values


func number(key: String) -> float:
	var value: Variant = _find(key)
	if value is float or value is int:
		return value as float
	push_error("Tuning %s.%s is missing or not a number" % [_feature, key])
	return 0.0


func integer(key: String) -> int:
	return roundi(number(key))


func numbers(key: String) -> Array[float]:
	var result: Array[float] = []
	var value: Variant = _find(key)
	if value is Array:
		result.assign(value as Array)
	else:
		push_error("Tuning %s.%s is missing or not a list" % [_feature, key])
	return result


## A nested table as it stands in the file, without overrides.
func table(key: String) -> Dictionary:
	var value: Variant = _find(key)
	if value is Dictionary:
		return value as Dictionary
	push_error("Tuning %s.%s is missing or not a table" % [_feature, key])
	return {}


## Replaces a value until clear_overrides. For difficulty modes, debug commands and tests.
func override(key: String, value: Variant) -> void:
	_overrides[key] = value


func clear_overrides() -> void:
	_overrides.clear()


func _find(key: String) -> Variant:
	if _overrides.has(key):
		return _overrides[key]
	if _found.has(key):
		return _found[key]
	var current: Variant = _values
	for part: String in key.split("."):
		if not current is Dictionary or not (current as Dictionary).has(part):
			return null
		current = (current as Dictionary)[part]
	_found[key] = current
	return current
