extends Node
## Autoload `Settings`: the player's preferences, kept apart from saves.
## Settings are defined in content/settings. Changes are announced on Events.app.

const PATH: String = "user://settings.cfg"
const SECTION: String = "settings"

var _values: Dictionary[StringName, Variant] = {}


func _ready() -> void:
	load_file()


func value(id: StringName) -> Variant:
	if _values.has(id):
		return _values[id]
	var def: SettingDef = Content.registry(&"settings").get_def(id) as SettingDef
	return def.default if def != null else null


func number(id: StringName) -> float:
	return value(id) as float


func is_on(id: StringName) -> bool:
	return value(id) as bool


func set_value(id: StringName, new_value: Variant) -> void:
	if value(id) == new_value:
		return
	_values[id] = new_value
	Events.app.setting_changed.emit(id, new_value)


func reset_to_default(id: StringName) -> void:
	var def: SettingDef = Content.registry(&"settings").get_def(id) as SettingDef
	if def != null:
		set_value(id, def.default)
		_values.erase(id)


## Settings screens call this when they close.
func save_file() -> Error:
	var file: ConfigFile = ConfigFile.new()
	for id: StringName in _values:
		file.set_value(SECTION, id, _values[id])
	return file.save(PATH)


## A missing or damaged file means default settings, never a failed start.
func load_file() -> void:
	_values.clear()
	var file: ConfigFile = ConfigFile.new()
	if file.load(PATH) != OK or not file.has_section(SECTION):
		return
	for id: String in file.get_section_keys(SECTION):
		if Content.registry(&"settings").has(StringName(id)):
			_values[StringName(id)] = file.get_value(SECTION, id)
