class_name ContentLoader
extends RefCounted
## Reads and checks every definition below a content folder. Used by the Content autoload.

const RESERVED: Array[String] = ["text", "extensions", "tuning", "locations"]
const ID_PATTERN: String = "^%s(\\.[a-z0-9_]+)+$"

var registries: Dictionary[StringName, ContentRegistry] = {}
var errors: PackedStringArray = []
## Asset IDs named in content that have no manifest entry yet. Not an error.
var missing_assets: PackedStringArray = []

var _references: Array[Dictionary] = []


func load_from(root: String) -> void:
	for folder: String in DirAccess.get_directories_at(root):
		if folder not in RESERVED and not folder.begins_with("_"):
			_load_kind(StringName(folder), root.path_join(folder))
	_check_references()


func _load_kind(kind: StringName, folder: String) -> void:
	var settings: Dictionary = _read(folder.path_join("_schema/kind.json"), true)
	if settings.is_empty():
		errors.append("%s has no _schema/kind.json" % folder)
		return
	# A feature with its own file format loads its folder itself.
	if settings.get("custom", false):
		return
	var registry: ContentRegistry = ContentRegistry.new(kind)
	registries[kind] = registry
	var schema: Dictionary = _read(folder.path_join("_schema/schema.json"))
	var script: GDScript = load(settings["def"] as String) as GDScript
	var id_pattern: RegEx = RegEx.create_from_string(ID_PATTERN % settings["id_prefix"])
	for path: String in _json_files(folder):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		var items: Array = parsed as Array if parsed is Array else [parsed]
		for item: Variant in items:
			_load_def(registry, schema, script, id_pattern, path, item)


func _load_def(
	registry: ContentRegistry,
	schema: Dictionary,
	script: GDScript,
	id_pattern: RegEx,
	path: String,
	item: Variant
) -> void:
	if not item is Dictionary:
		errors.append("%s is not valid JSON, or not an object or array of objects" % path)
		return
	var data: Dictionary = item
	var id: String = str(data.get("id", ""))
	if id_pattern.search(id) == null:
		errors.append("%s: the ID '%s' does not match %s" % [path, id, id_pattern.get_pattern()])
		return
	if registry.has(StringName(id)):
		errors.append("%s: %s is already defined in %s" % [path, id, registry.get_def(id).origin])
		return
	var validator: SchemaValidator = SchemaValidator.new()
	validator.validate(data, schema)
	for message: String in validator.errors:
		errors.append("%s (%s): %s" % [path, id, message])
	if not validator.errors.is_empty():
		return
	for link: Dictionary in validator.references:
		link["origin"] = "%s (%s)" % [path, id]
		_references.append(link)
	var def: ContentDef = script.new() as ContentDef
	def.origin = path
	def.populate(data)
	registry.add(def)


func _check_references() -> void:
	for link: Dictionary in _references:
		var value: String = link["value"]
		var kind: String = link["kind"]
		var known: bool = false
		match kind:
			"text":
				known = Localization.has_key(StringName(value))
			"asset":
				known = Assets.has(StringName(value))
				if not known:
					missing_assets.append(value)
					continue
			_:
				var registry: ContentRegistry = registries.get(StringName(kind))
				known = registry != null and registry.has(StringName(value))
		if not known:
			var where: Array = [link["origin"], link["where"], kind, value]
			errors.append("%s: %s names the unknown %s '%s'" % where)


func _json_files(folder: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() == "json":
			result.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		if not sub.begins_with("_"):
			result.append_array(_json_files(folder.path_join(sub)))
	return result


func _read(path: String, optional: bool = false) -> Dictionary:
	if not FileAccess.file_exists(path):
		if not optional:
			errors.append("%s is missing" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed as Dictionary
	errors.append("%s is not a JSON object" % path)
	return {}
