extends Node
## Autoload `Content`: every definition in content/, found by scanning folders.
## See docs/contracts/content.md.

const ROOT: String = "res://content"

## Shorthands for kinds that many features use. Any other kind: `Content.registry(&"kind")`.
var items: ContentRegistry:
	get:
		return registry(&"items")
var enemies: ContentRegistry:
	get:
		return registry(&"enemies")
var weapons: ContentRegistry:
	get:
		return registry(&"weapons")
var recipes: ContentRegistry:
	get:
		return registry(&"recipes")
var loot: ContentRegistry:
	get:
		return registry(&"loot")
var perks: ContentRegistry:
	get:
		return registry(&"perks")
var quests: ContentRegistry:
	get:
		return registry(&"quests")
var noises: ContentRegistry:
	get:
		return registry(&"noise")

var errors: PackedStringArray = []
var missing_assets: PackedStringArray = []

var _registries: Dictionary[StringName, ContentRegistry] = {}
var _tuning: Dictionary[StringName, TuningTable] = {}


func _init() -> void:
	var loader: ContentLoader = ContentLoader.new()
	loader.load_from(ROOT)
	_registries = loader.registries
	errors = loader.errors
	missing_assets = loader.missing_assets
	for message: String in errors:
		push_error(message)


## A kind that no feature has added yet gives an empty registry.
func registry(kind: StringName) -> ContentRegistry:
	if not _registries.has(kind):
		_registries[kind] = ContentRegistry.new(kind)
	return _registries[kind]


func kinds() -> Array[StringName]:
	return _registries.keys()


## The tunable numbers in content/tuning/<feature>.json.
func tuning(feature: StringName) -> TuningTable:
	if not _tuning.has(feature):
		var path: String = "%s/tuning/%s.json" % [ROOT, feature]
		var parsed: Variant = null
		if FileAccess.file_exists(path):
			parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			push_error("%s is missing or not a JSON object" % path)
			parsed = {}
		_tuning[feature] = TuningTable.new(feature, parsed as Dictionary)
	return _tuning[feature]
