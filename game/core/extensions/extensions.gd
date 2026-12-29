extends Node
## Autoload `Extensions`: features plug into shared places by adding a registration file
## `content/extensions/<slot>/<feature>.json`. See docs/contracts/extensions.md.

const ROOT: String = "res://content/extensions"
const SLOTS_FOLDER: String = "_slots"
const CORE_SLOTS: Array[StringName] = [
	&"player",
	&"hud",
	&"world_systems",
	&"workbench_panels",
	&"pause_tabs",
	&"debug_overlays",
	&"debug_commands",
	&"services",
	&"scenes",
	&"event_domains",
]

var _slots: Dictionary[StringName, Array] = {}


func _init() -> void:
	load_from(ROOT)


## Reads every registration below a folder. Called once at start, and by tests.
func load_from(root: String) -> void:
	_slots.clear()
	for slot: StringName in CORE_SLOTS:
		_slots[slot] = []
	_declare_slots(root.path_join(SLOTS_FOLDER))
	for slot: String in DirAccess.get_directories_at(root):
		if slot == SLOTS_FOLDER:
			continue
		if not _slots.has(StringName(slot)):
			push_error("Unknown extension slot folder: %s" % root.path_join(slot))
			continue
		for file: String in DirAccess.get_files_at(root.path_join(slot)):
			if file.get_extension() == "json":
				_load_file(StringName(slot), root.path_join(slot).path_join(file))
		_slots[StringName(slot)].sort_custom(_comes_before)


## Every entry of a slot, lowest order first.
func entries(slot: StringName) -> Array[ExtensionEntry]:
	var result: Array[ExtensionEntry] = []
	if not _slots.has(slot):
		push_error("Unknown extension slot: %s" % slot)
		return result
	result.assign(_slots[slot])
	return result


## The entry with this ID, or null. The highest order wins, so a feature can replace a default.
func pick(slot: StringName, id: StringName) -> ExtensionEntry:
	var found: ExtensionEntry = null
	for entry: ExtensionEntry in entries(slot):
		if entry.id == id:
			found = entry
	return found


## Creates every entry of a slot as a child of the host.
func attach(slot: StringName, host: Node) -> Array[Node]:
	var nodes: Array[Node] = []
	for entry: ExtensionEntry in entries(slot):
		var node: Node = entry.create() as Node
		if node == null:
			continue
		node.name = String(entry.id).to_pascal_case()
		host.add_child(node)
		nodes.append(node)
	return nodes


## Slots that features declare for others, in _slots/<feature>.json: {"slots": ["name"]}.
func _declare_slots(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file: String in DirAccess.get_files_at(folder):
		for slot: String in _read_object(folder.path_join(file)).get("slots", []):
			_slots[StringName(slot)] = []


func _load_file(slot: StringName, path: String) -> void:
	for item: Variant in _read_object(path).get("entries", []):
		var data: Dictionary = item as Dictionary
		var entry: ExtensionEntry = ExtensionEntry.new()
		entry.slot = slot
		entry.origin = path
		entry.id = StringName(data.get("id", "") as String)
		entry.resource_path = data.get("scene", data.get("script", "")) as String
		entry.order = int(data.get("order", 0) as float)
		entry.params = data.get("params", {})
		if entry.id == &"" or not ResourceLoader.exists(entry.resource_path):
			push_error("%s: every entry needs an id and an existing scene or script" % path)
			continue
		_slots[slot].append(entry)


func _read_object(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed as Dictionary
	push_error("%s is not a JSON object" % path)
	return {}


## The ID breaks ties, so the result never depends on file order.
func _comes_before(a: ExtensionEntry, b: ExtensionEntry) -> bool:
	return a.order < b.order if a.order != b.order else String(a.id) < String(b.id)
