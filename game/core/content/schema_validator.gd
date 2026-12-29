class_name SchemaValidator
extends RefCounted
## Checks JSON data against a small, strict subset of JSON Schema.
## Supported keywords are listed in docs/contracts/content.md. Unknown keywords are errors,
## so a schema can never promise a check that does not happen.

const KEYWORDS: Array[String] = [
	"type",
	"description",
	"properties",
	"required",
	"additionalProperties",
	"items",
	"minItems",
	"maxItems",
	"enum",
	"pattern",
	"minimum",
	"maximum",
	"x-ref",
	"x-text",
	"x-asset",
]

var errors: PackedStringArray = []
## Values to check once everything is loaded: {kind, value, where}. Kind is a registry name,
## "text" or "asset".
var references: Array[Dictionary] = []


func validate(value: Variant, schema: Dictionary, where: String = "") -> bool:
	var before: int = errors.size()
	for keyword: String in schema:
		if keyword not in KEYWORDS:
			_error(where, "schema uses the unsupported keyword '%s'" % keyword)
	if schema.has("type") and not _is_type(value, schema["type"] as String):
		_error(where, "must be of type %s" % schema["type"])
		return false
	if schema.has("enum") and value not in (schema["enum"] as Array):
		_error(where, "must be one of %s" % [schema["enum"]])
	if value is String:
		_check_string(value as String, schema, where)
	elif value is float:
		_check_number(value as float, schema, where)
	elif value is Array:
		_check_array(value as Array, schema, where)
	elif value is Dictionary:
		_check_object(value as Dictionary, schema, where)
	return errors.size() == before


func _is_type(value: Variant, type: String) -> bool:
	match type:
		"object":
			return value is Dictionary
		"array":
			return value is Array
		"string":
			return value is String
		"boolean":
			return value is bool
		"number":
			return value is float
		"integer":
			# JSON has one number type, and Godot reads it as float.
			return value is float and is_equal_approx(value as float, roundf(value as float))
	return false


func _check_string(value: String, schema: Dictionary, where: String) -> void:
	if schema.has("pattern"):
		var pattern: RegEx = RegEx.create_from_string(schema["pattern"] as String)
		if pattern.search(value) == null:
			_error(where, "'%s' does not match %s" % [value, schema["pattern"]])
	if schema.has("x-ref"):
		references.append({"kind": schema["x-ref"], "value": value, "where": where})
	if schema.has("x-text"):
		references.append({"kind": "text", "value": value, "where": where})
	if schema.has("x-asset"):
		references.append({"kind": "asset", "value": value, "where": where})


func _check_number(value: float, schema: Dictionary, where: String) -> void:
	if schema.has("minimum") and value < (schema["minimum"] as float):
		_error(where, "must be at least %s" % schema["minimum"])
	if schema.has("maximum") and value > (schema["maximum"] as float):
		_error(where, "must be at most %s" % schema["maximum"])


func _check_array(value: Array, schema: Dictionary, where: String) -> void:
	if schema.has("minItems") and value.size() < (schema["minItems"] as float):
		_error(where, "needs at least %d items" % schema["minItems"])
	if schema.has("maxItems") and value.size() > (schema["maxItems"] as float):
		_error(where, "may have at most %d items" % schema["maxItems"])
	if schema.has("items"):
		for index: int in value.size():
			validate(value[index], schema["items"] as Dictionary, "%s[%d]" % [where, index])


func _check_object(value: Dictionary, schema: Dictionary, where: String) -> void:
	for field: String in schema.get("required", []):
		if not value.has(field):
			_error(where, "is missing '%s'" % field)
	var properties: Dictionary = schema.get("properties", {})
	var extra: Variant = schema.get("additionalProperties", true)
	for field: String in value:
		var inner: String = field if where == "" else "%s.%s" % [where, field]
		if properties.has(field):
			validate(value[field], properties[field] as Dictionary, inner)
		elif extra is Dictionary:
			validate(value[field], extra as Dictionary, inner)
		elif not extra:
			_error(where, "has the unknown field '%s'" % field)


func _error(where: String, message: String) -> void:
	errors.append(message if where == "" else "%s %s" % [where, message])
